import AfterblowArt
import AfterblowData
import AfterblowEngine
import AfterblowSound
import AfterblowStore
import Combine
import SwiftUI

/// The state of the app and everything that can happen to it.
///
/// Views read from it and call its methods. It owns the profile and the services.
@MainActor
final class AppModel: ObservableObject {
    @Published private(set) var screen = Screen.title
    @Published private(set) var profile: PlayerProfile
    /// Something went wrong with the saved game and the player should know.
    @Published var storageNotice: String?

    let configuration: AppConfiguration
    let store: StoreModel
    let sound = SoundPlayer()
    let haptics = Haptics()
    /// Fight graphics, kept between a fight and its rematch.
    let textures = Textures()
    let gameCenter: GameCenter

    private let profiles: ProfileStore
    private let saver: ProfileSaver
    private var revision = 0
    private var subscriptions: Set<AnyCancellable> = []

    init(configuration: AppConfiguration = .current()) {
        self.configuration = configuration
        profiles = Self.makeProfileStore(configuration)
        saver = ProfileSaver(store: profiles)

        // A few kilobytes from local storage: quicker than showing a loading state.
        let loaded = profiles.load()
        var profile = loaded.profile
        #if DEBUG
        if configuration.unlocksEverything {
            profile.completedChapters = Set(Story.chapters.map(\.id))
            profile.seenPrologue = true
        }
        #endif
        self.profile = profile
        store = configuration.makeStore()
        gameCenter = GameCenter(isAvailable: configuration.isGameCenterEnabled)
        switch loaded {
        case .fresh, .loaded: break
        case .recovered: storageNotice = "Your save was damaged. The one before it has been restored."
        case .lost: storageNotice = "Your save could not be read, so the game starts fresh. Sorry."
        }
        // The store announces changes itself; screens that show it listen through this.
        store.objectWillChange
            .sink { [weak self] in self?.objectWillChange.send() }
            .store(in: &subscriptions)
        applySettings()
    }

    private static func makeProfileStore(_ configuration: AppConfiguration) -> ProfileStore {
        #if DEBUG
        if configuration.usesTemporaryProfile { return ProfileStore(storage: MemoryStorage()) }
        #endif
        // Application Support is always there on iOS; memory is only a last resort.
        guard let files = try? FileStorage.standard() else { return ProfileStore(storage: MemoryStorage()) }
        return ProfileStore(storage: files)
    }

    // MARK: Start and lifecycle

    /// Work that can wait until the first frame is on screen.
    func start() async {
        gameCenter.authenticate()
        #if DEBUG
        if configuration.startsWatching || configuration.bout != nil {
            var choice = configuration.bout ?? profile.freestyle
            if configuration.startsWatching { choice.mode = .watch }
            fight(freestyle: choice)
        }
        #endif
        async let soundIsReady: Void = sound.prepare()
        async let storeIsReady: Void = store.start()
        async let picturesAreReady: Void = Pictures.warmBackdrops()
        _ = await (soundIsReady, storeIsReady, picturesAreReady)
    }

    func didBecomeActive() {
        sound.activate()
        Task { await store.refreshEntitlements() }
    }

    func didEnterBackground() {
        sound.deactivate()
    }

    // MARK: Profile

    /// Every change goes through here so that it is saved.
    func update(_ change: (inout PlayerProfile) -> Void) {
        var next = profile
        change(&next)
        guard next != profile else { return }
        profile = next
        applySettings()
        save()
    }

    private func save() {
        revision += 1
        let snapshot = profile, number = revision
        Task {
            if await !saver.save(snapshot, revision: number) {
                storageNotice = "Your progress could not be saved. Check that the device has free space."
            }
        }
    }

    private func applySettings() {
        if gameCenter.isWanted != profile.settings.gameCenter {
            gameCenter.isWanted = profile.settings.gameCenter
            gameCenter.authenticate()
        }
        sound.areEffectsEnabled = profile.settings.sound
        sound.isMusicEnabled = profile.settings.music
        haptics.isEnabled = profile.settings.haptics
    }

    // MARK: Unlocks

    var isPremium: Bool { store.entitlements.isPremium }

    var availableFighters: [FighterID] {
        FighterID.allCases.filter { Unlocks.isAvailable($0, in: profile) }
    }

    func hasSecondColors(_ fighter: FighterID) -> Bool {
        Unlocks.hasSecondColors(fighter, in: profile, premium: isPremium)
    }

    // MARK: Moving around

    func show(_ next: Screen) {
        screen = next
        switch next {
        case .fight:
            break
        case .conversation(let talk):
            sound.music(talk.stage == .clock ? .midnight : .tollhaven)
        case .versus:
            sound.music(nil)
        default:
            sound.music(.tollhaven)
        }
    }

    /// A button was pressed: a click and a tick.
    func click(_ effect: SoundEffect = .select) {
        sound.play(effect)
        haptics.play(.tap)
    }

    func go(_ next: Screen, _ effect: SoundEffect = .select) {
        click(effect)
        show(next)
    }

    // MARK: Story

    func openStory() {
        click(.confirm)
        if profile.seenPrologue {
            show(.story)
        } else {
            playPrologue()
        }
    }

    func playPrologue() {
        update { $0.seenPrologue = true }
        show(.conversation(Conversation(
            lines: Story.prologue, stage: .cove, next: .story, title: "Prologue")))
    }

    func open(chapter: Chapter) {
        guard Unlocks.isOpen(chapter: chapter.id, in: profile) else {
            click(.denied)
            return
        }
        click(.confirm)
        let plan = FightPlan.story(chapter, difficulty: profile.settings.storyDifficulty, seed: freshSeed())
        show(.conversation(Conversation(
            lines: chapter.before, stage: chapter.stage, left: chapter.player, right: chapter.opponent,
            next: .fight(plan), title: "\(chapter.id). \(chapter.title)")))
    }

    func finish(_ conversation: Conversation) {
        switch conversation.next {
        case .fight(let plan):
            show(.versus(plan))
        case .story:
            show(.story)
        case .epilogue:
            show(.conversation(Conversation(
                lines: Story.epilogue, stage: .clock, left: .juno, right: .warden, next: .title,
                title: "Midnight")))
        case .title:
            show(.title)
        }
    }

    /// After winning a chapter: the words that follow it.
    func continueStory(after chapter: Int) {
        click(.confirm)
        guard let chapter = Story.chapter(chapter) else { return show(.story) }
        let isLast = chapter.id == Unlocks.finalChapter
        show(.conversation(Conversation(
            lines: chapter.after, stage: chapter.stage, left: chapter.player, right: chapter.opponent,
            next: isLast ? .epilogue : .story, title: "\(chapter.id). \(chapter.title)")))
    }

    // MARK: Fights

    private func freshSeed() -> UInt64 { UInt64.random(in: 1...UInt64.max) }

    func fight(freestyle choice: Freestyle) {
        update { $0.freestyle = choice }
        let plan = FightPlan.freestyle(choice, unlocked: availableFighters, seed: freshSeed())
        click(.confirm)
        show(.versus(plan))
    }

    var today: DailyBout { DailyBout(day: Self.dayKey(Date())) }

    static func dayKey(_ date: Date) -> String {
        let parts = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    func fightDaily() {
        click(.confirm)
        show(.versus(.daily(today)))
    }

    func begin(_ plan: FightPlan) {
        show(.fight(plan, UUID()))
    }

    func rematch(_ plan: FightPlan) {
        click(.confirm)
        var next = plan
        // Same pairing, new dice; the daily bout stays exactly the same.
        if case .daily = plan.kind {} else { next.setup.seed = freshSeed() }
        show(.fight(next, UUID()))
    }

    /// Records a finished match and says what came of it.
    func finished(_ session: FightSession) -> Outcome {
        let setup = session.plan.setup
        let side = session.match.winner ?? 0
        var outcome = Outcome(
            plan: session.plan, winner: side == 0 ? setup.first : setup.second,
            loser: side == 0 ? setup.second : setup.first, winnerSide: side, won: session.won,
            record: session.record)
        if session.countsForRecords {
            let before = (profile: profile, fighters: availableFighters)
            var newBest = false
            update { profile in
                profile.add(session.record)
                if case .daily(let day) = session.plan.kind {
                    newBest = profile.record(daily: day, score: session.score)
                }
            }
            if case .daily = session.plan.kind {
                outcome.score = session.score
                outcome.isNewBest = newBest
                gameCenter.submit(daily: session.score)
            }
            if availableFighters.count > before.fighters.count {
                outcome.unlocked = "The Warden has joined the roster."
            } else if session.won,
                      !Unlocks.hasSecondColors(setup.first, in: before.profile, premium: isPremium),
                      hasSecondColors(setup.first) {
                outcome.unlocked = "Second colours for \(setup.first.spec.short)."
            }
        }
        return outcome
    }

    // MARK: Settings

    func resetProgress() {
        update { $0.resetProgress() }
    }
}
