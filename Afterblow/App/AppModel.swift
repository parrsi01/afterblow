import AfterblowArt
import AfterblowData
import AfterblowEngine
import AfterblowSound
import AfterblowStore
import Combine
import SwiftUI

/// An alert: only something to say, or a question with a yes that cannot be taken back.
struct Question: Identifiable {
    let id = UUID()
    var title: String, message: String
    var yes: String?
    var no = "OK"
    var action: @MainActor () -> Void = {}

    static func savedGame(_ message: String) -> Question { Question(title: "Saved game", message: message) }

    @MainActor var alert: Alert {
        guard let yes else { return Alert(title: Text(title), message: Text(message), dismissButton: .default(Text(no))) }
        return Alert(
            title: Text(title), message: Text(message),
            primaryButton: .destructive(Text(yes)) { action() }, secondaryButton: .cancel(Text(no)))
    }
}

/// The state of the app and everything that can happen to it.
///
/// Views read from it and call its methods. It owns the profile and the services.
@MainActor
final class AppModel: ObservableObject {
    @Published private(set) var screen = Screen.title
    @Published private(set) var profile: PlayerProfile
    /// Something to say, or to ask before it is done. The root view shows it. A second alert
    /// further down the tree would never appear, so every question goes through here.
    @Published var question: Question?

    let configuration: AppConfiguration
    let store: StoreModel
    let ads: AdModel
    let sound = SoundPlayer()
    let haptics = Haptics()
    /// Fight graphics, kept between a fight and its rematch.
    let textures = Textures()
    let gameCenter: GameCenter
    /// Whoever was looked at last among the fighters and in the shop.
    lazy var shownFighter = favorite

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
        if let night = configuration.night { profile.night = night }
        if let outfit = configuration.outfit {
            for fighter in FighterID.allCases { profile.wardrobe[fighter] = outfit.colors }
            profile.wardrobe.echoStyle = outfit.echo
        }
        #endif
        self.profile = profile
        store = configuration.makeStore()
        ads = configuration.makeAds()
        gameCenter = GameCenter(isAvailable: configuration.isGameCenterEnabled)
        switch loaded {
        case .fresh, .loaded: break
        case .recovered: question = .savedGame("Your save was damaged. The one before it has been restored.")
        case .lost: question = .savedGame("Your save could not be read, so the game starts fresh. Sorry.")
        }
        // The store announces changes itself; screens that show it listen through this.
        store.objectWillChange
            .sink { [weak self] in
                self?.objectWillChange.send()
                // It announces them just before they happen.
                Task { [weak self] in self?.followRequest() }
            }
            .store(in: &subscriptions)
        ads.objectWillChange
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
            // Dressed in what the store has sold: it has to answer before they walk in.
            if configuration.outfit != nil { await store.refreshEntitlements() }
            fight(freestyle: choice)
        }
        #endif
        async let soundIsReady: Void = sound.prepare()
        async let storeIsReady: Void = store.start()
        async let picturesAreReady: Void = Pictures.warmBackdrops()
        async let adIsReady: Void = ads.prepare()
        _ = await (soundIsReady, storeIsReady, picturesAreReady, adIsReady)
    }

    func didBecomeActive() {
        sound.activate()
        Task { await store.refreshEntitlements() }
        // There may be one now, or a connection.
        Task { await ads.prepare() }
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
                question = .savedGame("Your progress could not be saved. Check that the device has free space.")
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

    var availableFighters: [FighterID] {
        FighterID.allCases.filter { Unlocks.isAvailable($0, in: profile) }
    }

    /// Whoever the player fought with last in a match of their own making.
    var favorite: FighterID {
        let player = profile.freestyle.player
        return Unlocks.isAvailable(player, in: profile) ? player : .juno
    }

    // MARK: What to wear

    /// What the shop has given the player, and what they have borrowed from it for today.
    var bought: Costumes {
        let owned = store.entitlements.costumes
        return profile.borrowed(on: Self.dayKey(Date())).map(owned.union) ?? owned
    }

    func owns(_ colors: ColorSet, for fighter: FighterID) -> Bool {
        Unlocks.owns(colors, for: fighter, in: profile, bought: bought)
    }

    func owns(_ echo: EchoStyle) -> Bool { Unlocks.owns(echo, in: profile, bought: bought) }

    func look(of fighter: FighterID) -> Look { Unlocks.look(of: fighter, in: profile, bought: bought) }

    func wear(_ colors: ColorSet, on fighters: [FighterID]) {
        update { profile in
            for fighter in fighters where Unlocks.owns(colors, for: fighter, in: profile, bought: bought) {
                profile.wardrobe[fighter] = colors
            }
        }
    }

    func wear(_ echo: EchoStyle) {
        guard owns(echo) else { return }
        update { $0.wardrobe.echoStyle = echo }
    }

    private func dressed(_ plan: FightPlan) -> FightPlan { plan.wearing(look(of: plan.setup.first)) }

    // MARK: Shop

    func openShop(_ product: ProductID? = nil) {
        guard store.isEnabled else { return }
        go(.shop(product, back: screen), .confirm)
    }

    /// Somebody tapped a product on the App Store page. Nobody is pulled out of a fight for
    /// it: the shop opens at the next menu.
    private func followRequest() {
        guard let product = store.requested, screen.isMenu else { return }
        store.requested = nil
        show(.shop(product, back: screen))
        Task { await store.purchase(product) }
    }

    // MARK: Ads

    /// Plays the ad that is ready. Returns whether the player gets what it was for.
    private func watchAd() async -> Bool {
        // The ad has its own sound.
        sound.deactivate()
        let earned = await ads.watch()
        sound.activate()
        Task { await ads.prepare() }
        return earned
    }

    /// Whether this is what the player has borrowed for today.
    func hasBorrowed(_ product: ProductID) -> Bool {
        !store.entitlements.has(product) && profile.borrowed(on: Self.dayKey(Date())) == product.contents
    }

    /// One thing a day can be worn without buying it. Premium is not for a day.
    func canBorrow(_ product: ProductID) -> Bool {
        ads.canOffer && product != .premium && !store.entitlements.has(product) && profile.borrowed(on: Self.dayKey(Date())) == nil
    }

    func borrow(_ product: ProductID) async {
        click()
        guard canBorrow(product), await watchAd() else { return }
        update { $0.borrow(product.contents, on: Self.dayKey(Date())) }
        haptics.play(.success)
    }

    /// Whether the bout that ended the Long Night can be fought once more.
    var canTryNightAgain: Bool { ads.canOffer && profile.canTryNightAgain }

    func tryNightAgain() async {
        click()
        guard canTryNightAgain, await watchAd() else { return }
        update { $0.tryNightAgain() }
        fightNight()
    }

    // MARK: Moving around

    func show(_ next: Screen) {
        screen = next
        defer { followRequest() }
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
        let plan = dressed(.story(chapter, difficulty: profile.settings.storyDifficulty, seed: freshSeed()))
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
        let plan = dressed(.freestyle(choice, unlocked: availableFighters, seed: freshSeed()))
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
        show(.versus(dressed(.daily(today))))
    }

    /// The Long Night: a new one, or the next bout of the one that is going on.
    func startNight(as fighter: FighterID) {
        update { $0.startNight(as: fighter, seed: freshSeed()) }
        shownFighter = fighter
        fightNight()
    }

    func fightNight() {
        guard let night = profile.night, !night.isChoosing else { return }
        click(.confirm)
        show(.versus(dressed(.night(night))))
    }

    func begin(_ plan: FightPlan) {
        show(.fight(plan, UUID()))
    }

    func rematch(_ plan: FightPlan) {
        click(.confirm)
        var next = plan
        // Same pairing, new dice; the daily bout and a night stay exactly the same.
        switch plan.kind {
        case .daily, .night: break
        case .story, .freestyle, .training, .watch: next.setup.seed = freshSeed()
        }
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
                switch session.plan.kind {
                case .daily(let day): newBest = profile.record(daily: day, score: session.score)
                case .night: newBest = profile.nightBout(won: session.won, healthLeft: session.healthShare)
                default: break
                }
            }
            outcome.isNewBest = newBest
            if case .daily = session.plan.kind {
                outcome.score = session.score
                gameCenter.submit(daily: session.score)
            }
            if availableFighters.count > before.fighters.count { outcome.unlocked.append("The Warden joins the roster") }
            outcome.unlocked += Unlocks.news(for: setup.first, from: before.profile, to: profile, bought: bought)
        }
        return outcome
    }

    // MARK: Settings

    func resetProgress() {
        update { $0.resetProgress() }
    }
}
