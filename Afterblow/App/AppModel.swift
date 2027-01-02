import AfterblowArt
import AfterblowData
import AfterblowEngine
import AfterblowSound
import AfterblowStore
import Combine
import SwiftUI
import UIKit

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
    /// Today, as in `DailyBout`. It changes at midnight, even if the game was left open.
    @Published private(set) var day = AppModel.dayKey(Date())
    /// Reduce Motion in the settings of the device.
    @Published private(set) var deviceReducesMotion = UIAccessibility.isReduceMotionEnabled
    /// Something to say, or to ask before it is done. The root view shows it. A second alert
    /// further down the tree would never appear, so every question goes through here.
    @Published var question: Question?
    /// Matches two players on this screen have won against each other, since they picked their fighters.
    @Published private(set) var duels = [0, 0]

    let configuration: AppConfiguration
    let store: StoreModel
    let ads: AdModel
    let sound = SoundPlayer()
    let haptics = Haptics()
    let pads = GamePads()
    /// Fight graphics, kept between a fight and its rematch.
    let textures = Textures()
    let gameCenter: GameCenter
    /// Whoever was looked at last among the fighters and in the shop.
    lazy var shownFighter = favorite

    private let profiles: ProfileStore
    private let saver: ProfileSaver
    private var revision = 0
    private var subscriptions: Set<AnyCancellable> = []
    /// Fights that are running, while the screen must not go dark.
    private var awake: Set<ObjectIdentifier> = []
    /// A good moment to ask for a review has come, and waits for a quiet screen.
    private var wantsReview = false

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
        for day in 0..<configuration.days { _ = profile.record(daily: "2020-01-\(day + 10)", score: 100) }
        if let outfit = configuration.outfit {
            for fighter in FighterID.allCases { profile.wardrobe[fighter] = outfit.colors }
            profile.wardrobe.echoStyle = outfit.echo
        }
        for name in configuration.gear.reversed() {
            if let perk = Perk(rawValue: name) { profile.locker.pack(perk, room: 2) }
            if let kind = PickupKind(rawValue: name) { profile.locker.lunch = kind }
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
        pads.objectWillChange
            .sink { [weak self] in self?.objectWillChange.send() }
            .store(in: &subscriptions)
        // A question is answered on the glass, not by whatever lies under it.
        pads.isBlocked = { [weak self] in self?.question != nil }
        observeDevice()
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
        #if !targetEnvironment(macCatalyst)
        if configuration.showsVirtualPad { pads.showVirtualPad() }
        #endif
        if configuration.startsWatching || configuration.bout != nil {
            var choice = configuration.bout ?? profile.freestyle
            if configuration.startsWatching { choice.mode = .watch }
            if configuration.startsDuel { choice.mode = .duel }
            if configuration.startsTraining { choice.mode = .training }
            // Dressed in what the store has sold: it has to answer before they walk in.
            if !configuration.owned.isEmpty { await store.refreshEntitlements() }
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
        checkDay()
        sound.activate()
        Task { await store.refreshEntitlements() }
        // There may be one now, or a connection.
        Task { await ads.prepare() }
    }

    func didEnterBackground() {
        sound.deactivate()
    }

    private func observeDevice() {
        let center = NotificationCenter.default
        for name in [Notification.Name.NSCalendarDayChanged, UIApplication.significantTimeChangeNotification] {
            center.publisher(for: name)
                .receive(on: DispatchQueue.main)
                .sink { [weak self] _ in self?.checkDay() }
                .store(in: &subscriptions)
        }
        center.publisher(for: UIAccessibility.reduceMotionStatusDidChangeNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.deviceReducesMotion = UIAccessibility.isReduceMotionEnabled }
            .store(in: &subscriptions)
    }

    /// After midnight there is a new Daily Bout, and what was borrowed goes back.
    private func checkDay() {
        let now = Self.dayKey(Date())
        if now != day { day = now }
    }

    /// Nobody touches the screen while two computer players fight, or with a game controller in
    /// their hands. Several can ask at once: a rematch begins before the last fight is gone.
    func keepAwake(_ isOn: Bool, for fight: AnyObject) {
        if isOn { awake.insert(ObjectIdentifier(fight)) } else { awake.remove(ObjectIdentifier(fight)) }
        UIApplication.shared.isIdleTimerDisabled = !awake.isEmpty
    }

    // MARK: Profile

    /// What the player has set, together with what the device asks for.
    var settings: GameSettings {
        var settings = profile.settings
        settings.reducedMotion = settings.reducedMotion || deviceReducesMotion
        return settings
    }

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
    var bought: Goods {
        let owned = store.entitlements.goods
        return profile.borrowed(on: day).map(owned.union) ?? owned
    }

    func has(_ extra: Extra) -> Bool { bought.extras.contains(extra) }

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

    // MARK: What to take along

    func owns(_ perk: Perk) -> Bool { Unlocks.owns(perk, in: profile, bought: bought) }

    /// The perks that go along, how many there can be, and what is in the lunch box.
    var bag: [Perk] { Unlocks.bag(in: profile, bought: bought) }
    var room: Int { Unlocks.room(bought: bought) }
    var lunch: PickupKind? { Unlocks.lunch(in: profile, bought: bought) }

    /// Into the bag, or out of it again.
    func toggle(_ perk: Perk) {
        guard owns(perk) else { return click(.denied) }
        let isPacked = bag.contains(perk), room = room
        click(isPacked ? .back : .confirm)
        update { profile in
            if isPacked { profile.locker.unpack(perk) } else { profile.locker.pack(perk, room: room) }
        }
    }

    /// The fight as the player goes into it: what they wear and carry, and how much of a surge
    /// they want to see.
    private func dressed(_ plan: FightPlan) -> FightPlan {
        var ready = plan.wearing(look(of: plan.setup.first)).carrying(bag, lunch: lunch)
        ready.hasStar = has(.star)
        ready.setup.cutscenes = profile.settings.showsCutscenes ? .full : .short
        return ready
    }

    // MARK: Shop

    func openShop(_ product: ProductID? = nil) {
        guard store.isEnabled else { return }
        go(.shop(product, back: screen), .confirm)
    }

    /// Somebody tapped a product on the App Store page. Nobody is pulled out of a fight for
    /// it: the shop opens at the next menu, and only once nothing else is being bought.
    private func followRequest() {
        guard let product = store.requested, store.activity == nil else { return }
        var back = screen
        if case .shop(_, let place) = screen { back = place } else if !screen.isMenu { return }
        store.requested = nil
        show(.shop(product, back: back))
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
        !store.entitlements.has(product) && profile.borrowed(on: day) == product.contents
    }

    /// One thing a day can be tried without buying it. The Supporter Pack is not for a day.
    func canBorrow(_ product: ProductID) -> Bool {
        ads.canOffer && product != .supporter && !store.entitlements.has(product) && profile.borrowed(on: day) == nil
    }

    func borrow(_ product: ProductID) async {
        click()
        guard canBorrow(product), await watchAd() else { return }
        checkDay()
        update { $0.borrow(product.contents, on: day) }
        haptics.play(.success)
    }

    /// Whether the bout that ended the Long Night can be fought once more: with the Night Kit, or
    /// for an ad.
    var canTryNightAgain: Bool { profile.canTryNightAgain && (has(.nightKit) || ads.canOffer) }

    func tryNightAgain() async {
        click()
        guard canTryNightAgain else { return }
        if !has(.nightKit) { guard await watchAd() else { return } }
        update { $0.tryNightAgain() }
        fightNight()
    }

    // MARK: Moving around

    func show(_ next: Screen) {
        screen = next
        defer {
            followRequest()
            askForReview()
        }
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
        // Whoever is new goes straight on into the first chapter. The others came for the words.
        let isNew = !profile.completedChapters.contains(1)
        show(.conversation(Conversation(
            lines: Story.prologue, stage: .cove, next: isNew ? .chapter(1) : .story, title: "Prologue")))
    }

    func open(chapter: Chapter) {
        guard Unlocks.isOpen(chapter: chapter.id, in: profile) else {
            click(.denied)
            return
        }
        click(.confirm)
        tell(chapter)
    }

    private func tell(_ chapter: Chapter) {
        show(.conversation(Conversation(
            lines: chapter.before, stage: chapter.stage, left: chapter.player, right: chapter.opponent,
            next: .fight(plan(for: chapter)), title: "\(chapter.id). \(chapter.title)")))
    }

    /// The fight of a chapter as it is right now: a rival who keeps winning gets tired.
    private func plan(for chapter: Chapter) -> FightPlan {
        dressed(.story(
            chapter, difficulty: profile.settings.storyDifficulty, losses: profile.chapterLosses[chapter.id] ?? 0,
            seed: freshSeed()))
    }

    func finish(_ conversation: Conversation) {
        switch conversation.next {
        case .fight(let plan):
            show(.versus(plan))
        case .chapter(let id):
            if let chapter = Story.chapter(id) { tell(chapter) } else { show(.story) }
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
        duels = [0, 0]
        let plan = dressed(.freestyle(choice, unlocked: availableFighters, seed: freshSeed()))
        click(.confirm)
        show(.versus(plan))
    }

    var today: DailyBout { DailyBout(day: day) }

    static func dayKey(_ date: Date) -> String {
        let parts = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    func fightDaily() {
        checkDay()
        click(.confirm)
        show(.versus(dressed(.daily(today))))
    }

    /// The Long Night: a new one, or the next bout of the one that is going on.
    func startNight(as fighter: FighterID) {
        guard Unlocks.isAvailable(fighter, in: profile) else { return click(.denied) }
        let hasKit = has(.nightKit)
        update { $0.startNight(as: fighter, seed: freshSeed(), hasKit: hasKit) }
        shownFighter = fighter
        // With the Night Kit there is something to pick before the first bout.
        if profile.night?.isChoosing == true { go(.night, .confirm) } else { fightNight() }
    }

    func fightNight() {
        guard let night = profile.night, !night.isChoosing else { return }
        click(.confirm)
        show(.versus(dressed(.night(night))))
    }

    func begin(_ plan: FightPlan) {
        show(.fight(plan, UUID()))
    }

    /// `skill` is for whoever wants the same rival to fight back harder, or less hard.
    func rematch(_ plan: FightPlan, skill: Skill? = nil) {
        click(.confirm)
        var next = plan
        // Same pairing, new dice; the daily bout and a night stay exactly the same.
        switch plan.kind {
        case .daily, .night: break
        case .story(let id): if let chapter = Story.chapter(id) { next = self.plan(for: chapter) }
        case .freestyle, .training, .watch, .duel: next.setup.seed = freshSeed()
        }
        if let skill {
            update { $0.freestyle.skill = skill }
            next.skill = skill
        }
        // Something new may have been put on between the two.
        show(.fight(next.kind == .duel ? next : dressed(next), UUID()))
    }

    /// Out of a fight before it is decided.
    func leave(_ session: FightSession) {
        switch session.plan.kind {
        case .story: go(.story, .back)
        case .freestyle, .training, .watch, .duel: go(.freestyle, .back)
        case .daily: go(.daily, .back)
        case .night:
            // The night waits, but it does not heal anybody who steps outside for a moment.
            update { $0.leaveNightBout(healthLeft: session.healthShare) }
            go(.night, .back)
        }
    }

    /// Records a finished match and says what came of it.
    func finished(_ session: FightSession) -> Outcome {
        let setup = session.plan.setup
        let side = session.match.winner ?? 0
        var outcome = Outcome(
            plan: session.plan, winner: side == 0 ? setup.first : setup.second,
            loser: side == 0 ? setup.second : setup.first, winnerSide: side, won: session.won,
            record: session.record)
        if session.plan.kind == .duel { duels[side] += 1 }
        if session.countsForRecords {
            let before = (profile: profile, fighters: availableFighters)
            var newBest = false
            let hasKit = has(.nightKit)
            update { profile in
                profile.add(session.record)
                profile.night?.hasKit = hasKit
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
            if availableFighters.count > before.fighters.count { outcome.unlocked.append(Arrival("The Warden joins the roster")) }
            outcome.unlocked += Unlocks.news(for: setup.first, from: before.profile, to: profile, bought: bought)
            if !session.won { outcome.advice = session.notes.advice(for: setup.first) }
            if case .story(let id) = session.plan.kind, let chapter = Story.chapter(id) {
                if profile.settings.storyDifficulty.tires(chapter.vigor, losses: profile.chapterLosses[id] ?? 0) {
                    let rival = chapter.opponent == .warden ? chapter.opponent.spec.name : chapter.opponent.spec.short
                    outcome.relief = "\(rival) is getting tired: a little weaker next time."
                }
                let isFirstWin = session.won && !before.profile.completedChapters.contains(id)
                if isFirstWin, Self.milestones.contains(id) { wantsReview = true }
            }
        }
        return outcome
    }

    // MARK: Reviews

    /// The chapters after which somebody has seen enough of the game to have an opinion, and
    /// has just won something.
    private static let milestones: Set<Int> = [4, 10, Unlocks.finalChapter]

    /// Asks on a quiet screen, never in the middle of the story. The system decides whether
    /// the question really appears: three times a year at the most.
    private func askForReview() {
        guard wantsReview, screen.isMenu else { return }
        wantsReview = false
        #if DEBUG
        if configuration.usesTemporaryProfile { return }
        #endif
        Task {
            await Task.pause(1.5)
            if screen.isMenu, question == nil { Compatibility.askForReview() }
        }
    }

    // MARK: Settings

    func resetProgress() {
        update { $0.resetProgress() }
        // The Warden is locked again, and must not be the one the menus still have in mind.
        shownFighter = favorite
    }
}
