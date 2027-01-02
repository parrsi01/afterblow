import Foundation
import Testing
import AfterblowEngine
@testable import AfterblowData

@Suite("Profile")
struct ProfileTests {
    @Test func aSaveComesBackAsItWas() throws {
        var profile = PlayerProfile()
        profile.settings.controlSize = .large
        profile.freestyle.opponent = .wen
        profile.freestyle.mode = .training
        profile.add(MatchRecord(fighter: .juno, won: true, knockouts: 2, echoHits: 5, surges: 1, bestCombo: 7, chapter: 1))
        let storage = MemoryStorage()
        let store = ProfileStore(storage: storage)
        try store.save(profile)
        #expect(store.load() == .loaded(profile))
    }

    @Test func aDamagedSaveFallsBackToTheOneBefore() throws {
        let storage = MemoryStorage()
        let store = ProfileStore(storage: storage)
        var first = PlayerProfile()
        first.wins = 3
        try store.save(first)
        var second = first
        second.wins = 4
        try store.save(second)
        try storage.write(Data("not a save".utf8))
        // The broken write moved the second save into the backup.
        #expect(store.load() == .recovered(second))
    }

    @Test func nothingSavedIsFreshAndTwoBrokenFilesAreLost() {
        #expect(ProfileStore(storage: MemoryStorage()).load() == .fresh)
        let broken = MemoryStorage(current: Data("{".utf8), backup: Data("[]".utf8))
        #expect(ProfileStore(storage: broken).load() == .lost)
    }

    @Test func missingAndUnknownValuesTakeTheirDefaults() throws {
        let data = Data(#"{"version":1,"wins":2,"settings":{"sound":false,"controlSize":"huge"}}"#.utf8)
        let profile = try JSONDecoder().decode(PlayerProfile.self, from: data)
        #expect(profile.wins == 2 && !profile.settings.sound)
        #expect(profile.settings.controlSize == .medium && profile.settings.music)
        #expect(profile.freestyle == Freestyle())
    }

    @Test func resettingKeepsSettings() {
        var profile = PlayerProfile()
        profile.settings.music = false
        profile.wardrobe[.mika] = .ink
        profile.add(MatchRecord(fighter: .mika, won: true, chapter: 2))
        profile.resetProgress()
        #expect(!profile.settings.music && profile.matches == 0 && profile.completedChapters.isEmpty)
        #expect(profile.wardrobe[.mika] == .ink)
    }
}

@Suite("Unlocks")
struct UnlockTests {
    @Test func chaptersOpenOneAtATime() {
        var profile = PlayerProfile()
        #expect(Unlocks.isOpen(chapter: 1, in: profile) && !Unlocks.isOpen(chapter: 2, in: profile))
        profile.add(MatchRecord(fighter: .juno, won: false, chapter: 1))
        #expect(!Unlocks.isOpen(chapter: 2, in: profile))
        profile.add(MatchRecord(fighter: .juno, won: true, chapter: 1))
        #expect(Unlocks.isOpen(chapter: 2, in: profile) && Unlocks.nextChapter(in: profile) == 2)
    }

    @Test func theWardenIsEarnedByFinishingTheStory() {
        var profile = PlayerProfile()
        #expect(!Unlocks.isAvailable(.warden, in: profile))
        #expect(Unlocks.isAvailable(.bolt, in: profile))
        profile.completedChapters = Set(1...Unlocks.finalChapter)
        #expect(Unlocks.isAvailable(.warden, in: profile))
    }
}

@Suite("Wardrobe")
struct WardrobeTests {
    private let nothing = Goods()

    @Test func whatIsPickedIsWornAndSaved() throws {
        var profile = PlayerProfile()
        profile.wardrobe[.juno] = .candy
        profile.wardrobe[.bram] = .second
        profile.wardrobe.echoStyle = .void
        let copy = try JSONDecoder().decode(PlayerProfile.self, from: JSONEncoder().encode(profile))
        #expect(copy == profile && copy.wardrobe[.juno] == .candy && copy.wardrobe[.mika] == .first)
        let bought = Goods(colors: [.candy], echoes: [.void])
        #expect(Unlocks.look(of: .juno, in: copy, bought: bought) == Look(colors: .candy, echo: .void))
        // Not earned yet, so not worn.
        #expect(Unlocks.look(of: .bram, in: copy, bought: bought) == Look(colors: .first, echo: .void))
    }

    @Test func aRefundUndressesEverybodyUntilItIsBoughtAgain() {
        var profile = PlayerProfile()
        profile.wardrobe[.juno] = .ink
        profile.wardrobe.echoStyle = .prism
        #expect(Unlocks.look(of: .juno, in: profile, bought: nothing) == Look())
        #expect(Unlocks.look(of: .juno, in: profile, bought: Goods(colors: [.ink], echoes: [.prism])) == Look(colors: .ink, echo: .prism))
    }

    @Test func colorsAreEarnedByWinningAndByTheStory() {
        var profile = PlayerProfile()
        for _ in 0..<2 { profile.add(MatchRecord(fighter: .dex, won: true)) }
        #expect(!Unlocks.owns(.second, for: .dex, in: profile, bought: nothing))
        #expect(Unlocks.owns(.second, for: .dex, in: profile, bought: Goods(colors: [.second])))
        #expect(Unlocks.progress(ColorSet.gold.origin, as: .dex, in: profile) == (2, 25))
        profile.add(MatchRecord(fighter: .dex, won: true))
        #expect(Unlocks.owns(.second, for: .dex, in: profile, bought: nothing))
        #expect(!Unlocks.owns(.second, for: .juno, in: profile, bought: nothing))
        #expect(!Unlocks.owns(.frozen, for: .juno, in: profile, bought: nothing))
        profile.completedChapters = Set(1...Unlocks.finalChapter)
        #expect(FighterID.allCases.allSatisfy { Unlocks.owns(.frozen, for: $0, in: profile, bought: nothing) })
        for _ in 0..<22 { profile.add(MatchRecord(fighter: .dex, won: true)) }
        #expect(Unlocks.owns(.gold, for: .dex, in: profile, bought: nothing))
        #expect(!Unlocks.owns(.midnight, for: .dex, in: profile, bought: nothing))
    }

    @Test func echoesAreEarnedByUsingThemAndByComingBack() {
        var profile = PlayerProfile()
        #expect(Unlocks.owns(.tide, in: profile, bought: nothing) && !Unlocks.owns(.clockwork, in: profile, bought: nothing))
        profile.add(MatchRecord(fighter: .juno, won: false, echoHits: 100))
        #expect(Unlocks.owns(.clockwork, in: profile, bought: nothing))
        for day in 1...7 {
            #expect(!Unlocks.owns(.meadow, in: profile, bought: nothing))
            _ = profile.record(daily: "2027-01-0\(day)", score: 10)
        }
        #expect(Unlocks.owns(.meadow, in: profile, bought: nothing))
        #expect(!Unlocks.owns(.ember, in: profile, bought: nothing))
    }

    @Test func whatIsBorrowedIsTheirsUntilTheDayIsOver() throws {
        var profile = PlayerProfile()
        profile.wardrobe[.juno] = .ink
        #expect(profile.borrowed(on: "2026-12-24") == nil)
        profile.borrow(Goods(colors: [.ink]), on: "2026-12-24")
        let copy = try JSONDecoder().decode(PlayerProfile.self, from: JSONEncoder().encode(profile))
        let today = try #require(copy.borrowed(on: "2026-12-24"))
        #expect(copy == profile && today == Goods(colors: [.ink]))
        #expect(Unlocks.look(of: .juno, in: copy, bought: today).colors == .ink)
        // The next morning it is back on its shelf, and Juno in her own colors.
        #expect(copy.borrowed(on: "2026-12-25") == nil)
        #expect(Unlocks.look(of: .juno, in: copy, bought: copy.borrowed(on: "2026-12-25") ?? Goods()).colors == .first)
        // Erasing progress takes nothing away that was already given.
        var erased = profile
        erased.resetProgress()
        #expect(erased.borrowed(on: "2026-12-24") == today)
    }

    @Test func thePlayerHearsAboutWhatIsNew() {
        var before = PlayerProfile()
        before.add(MatchRecord(fighter: .wen, won: true))
        before.add(MatchRecord(fighter: .wen, won: true, echoHits: 98))
        var after = before
        after.add(MatchRecord(fighter: .wen, won: true, echoHits: 3))
        let news = Unlocks.news(for: .wen, from: before, to: after, bought: nothing)
        #expect(news.map(\.text) == ["Second colors for \(FighterID.wen.spec.short)", "Clockwork afterblow"])
        #expect(Unlocks.news(for: .wen, from: after, to: after, bought: nothing).isEmpty)
        // What was bought is no news.
        #expect(Unlocks.news(for: .wen, from: before, to: after, bought: Goods(colors: [.second])).map(\.text) == ["Clockwork afterblow"])

        // Each can be put on by itself, and says so once it is on.
        #expect(news.allSatisfy(\.isWearable) && !Arrival("The Warden joins the roster").isWearable)
        #expect(news.map { $0.isWorn(in: Look()) } == [false, false])
        #expect(news.map { $0.isWorn(in: Look(colors: .second)) } == [true, false])
        #expect(news.map { $0.isWorn(in: Look(colors: .gold, echo: .clockwork)) } == [false, true])
    }

    @Test func perksAreEarnedByPlayingAndTheBagHoldsOne() throws {
        var profile = PlayerProfile()
        #expect(!Perk.allCases.contains { Unlocks.owns($0, in: profile, bought: nothing) })
        let before = profile
        profile.add(MatchRecord(fighter: .dex, won: true, knockouts: 2, echoHits: 40, surges: 15, bestCombo: 8))
        #expect(Set(Perk.allCases.filter { Unlocks.owns($0, in: profile, bought: nothing) }) == [.laces, .stopwatch, .sauce])
        #expect(Unlocks.news(for: .dex, from: before, to: profile, bought: nothing).compactMap(\.perk) == [.laces, .stopwatch, .sauce])
        for _ in 0..<13 { profile.add(MatchRecord(fighter: .juno, won: true, knockouts: 2)) }
        for day in 1...3 { _ = profile.record(daily: "2027-01-0\(day)", score: 10) }
        #expect(Perk.allCases.allSatisfy { Unlocks.owns($0, in: profile, bought: nothing) }, "all of them without paying")
        // Without the gym bag the last one packed goes along.
        profile.locker.pack(.tape, room: 2)
        profile.locker.pack(.laces, room: 2)
        #expect(Unlocks.bag(in: profile, bought: nothing) == [.laces])
        #expect(Unlocks.bag(in: profile, bought: Goods(extras: [.gymBag])) == [.laces, .tape])
        let copy = try JSONDecoder().decode(PlayerProfile.self, from: JSONEncoder().encode(profile))
        #expect(copy == profile)
        profile.locker.pack(.sauce, room: 2)
        #expect(profile.locker.perks == [.sauce, .laces])
        profile.locker.unpack(.sauce)
        #expect(profile.locker.perks == [.laces])
    }

    @Test func theGymBagOpensEverythingAndTheLunchBoxHasToBeBought() {
        var profile = PlayerProfile()
        profile.locker.pack(.tape, room: 1)
        profile.locker.lunch = .millCat
        #expect(Unlocks.bag(in: profile, bought: nothing).isEmpty && Unlocks.lunch(in: profile, bought: nothing) == nil)
        #expect(Unlocks.bag(in: profile, bought: Goods(extras: [.gymBag])) == [.tape])
        #expect(Unlocks.lunch(in: profile, bought: Goods(extras: [.lunchBox])) == .millCat)
        // It can be borrowed like anything else.
        profile.borrow(Goods(extras: [.lunchBox]), on: "2026-12-26")
        #expect(profile.borrowed(on: "2026-12-26") == Goods(extras: [.lunchBox]))
    }

    /// What is in the locker helps against the computer, and only there.
    @Test func gearStaysAtHomeWhereEverybodyIsTheSame() {
        let setup = MatchSetup(first: .juno, second: .bram, seed: 1)
        func plan(_ kind: FightKind) -> MatchSetup {
            FightPlan(kind: kind, setup: setup, skill: .normal, stage: .mill).carrying([.tape, .laces], lunch: .mend).setup
        }
        for kind in [FightKind.duel, .daily(day: "2026-12-26"), .watch] { #expect(plan(kind) == setup) }
        for kind in [FightKind.story(chapter: 3), .freestyle, .night(wins: 2)] {
            #expect(plan(kind).firstPerks == [.tape, .laces] && plan(kind).firstLunch == .mend)
        }
    }

    @Test func twinsNeverLookTheSameAndTheRivalsEchoIsAlwaysRose() {
        let plan = FightPlan(kind: .freestyle, setup: MatchSetup(first: .juno, second: .juno, seed: 1), skill: .normal, stage: .mill)
        for colors in ColorSet.allCases {
            let looks = plan.wearing(Look(colors: colors, echo: .void)).looks
            #expect(looks[0] == Look(colors: colors, echo: .void))
            #expect(looks[1].colors != colors && looks[1].echo == .rose)
        }
        #expect(plan.looks[0] == Look() && plan.looks[1].colors == .second)
    }

    /// A save from a version that knows more than this one.
    @Test func unknownThingsInTheWardrobeAreLeftAlone() throws {
        let data = Data(#"{"version":1,"wardrobe":{"colors":{"juno":"plaid","rook":"gold"},"echo":"glitter"}}"#.utf8)
        let profile = try JSONDecoder().decode(PlayerProfile.self, from: data)
        #expect(profile.wardrobe[.juno] == .first && profile.wardrobe[.rook] == .gold && profile.wardrobe.echoStyle == .tide)
        let saved = String(decoding: try JSONEncoder().encode(profile), as: UTF8.self)
        #expect(saved.contains("plaid") && saved.contains("glitter"))
    }
}

@Suite("Story")
struct StoryTests {
    @Test func chaptersAreNumberedInOrderAndEveryFighterAppears() {
        #expect(Story.chapters.map(\.id) == Array(1...Story.chapters.count))
        let fought = Set(Story.chapters.flatMap { [$0.player, $0.opponent] })
        #expect(fought == Set(FighterID.allCases), "missing \(Set(FighterID.allCases).subtracting(fought))")
        #expect(Story.chapters.last?.opponent == .warden)
    }

    @Test func everyoneIsAtHomeWhereTheStoryMeetsThem() {
        #expect(Story.home(of: .bram) == .mill)
        #expect(Story.home(of: .warden) == .clock)
        // Those who are nobody's opponent, where they fight themselves.
        #expect(Story.home(of: .rook) == .frost)
        #expect(Set(FighterID.allCases.map(Story.home)).count == StageID.allCases.count)
    }

    @Test func onlyTheFightersInTheRoomSpeak() {
        for chapter in Story.chapters {
            for line in chapter.before + chapter.after {
                if let speaker = line.speaker {
                    #expect(speaker == chapter.player || speaker == chapter.opponent, "chapter \(chapter.id): \(line.text)")
                }
            }
        }
    }

    @Test func difficultyShiftsOneStepAndStopsAtTheEnds() {
        #expect(StoryDifficulty.relaxed.adjusted(.easy) == .easy)
        #expect(StoryDifficulty.relaxed.adjusted(.hard) == .normal)
        #expect(StoryDifficulty.tough.adjusted(.hard) == .master)
        #expect(StoryDifficulty.standard.adjusted(.normal) == .normal)
    }

    @Test func theLessonsAreFinishedByDoingThem() {
        var tracker = LessonTracker()
        var x = 0.0
        while tracker.lesson?.goal == .walk(distance: 60) {
            x += 2
            _ = tracker.observe(x: x, buttons: .right, events: [])
            #expect(x < 200)
        }
        let jumped = tracker.observe(x: x, buttons: .up, events: [.jump(side: 0)])
        #expect(jumped)
        for _ in 0..<4 { _ = tracker.observe(x: x, buttons: .light, events: [.attack(side: 0, slot: .light1)]) }
        // A kick without pushing toward them is not the big swing, and the hint says so.
        let asked = tracker.hint
        _ = tracker.observe(x: x, buttons: .heavy, events: [.attack(side: 0, slot: .heavy)])
        #expect(tracker.lesson?.goal == .signature && tracker.hint != asked)
        _ = tracker.observe(x: x, buttons: [.right, .heavy], events: [.attack(side: 0, slot: .signature)])
        for _ in 0..<40 { _ = tracker.observe(x: x, buttons: .block, events: []) }
        _ = tracker.observe(x: x, buttons: .special, events: [.special(side: 0, name: "Parcel Toss")])
        // Calling the echo is not enough: it has to hit. After a miss there is another hint.
        let first = tracker.hint
        _ = tracker.observe(x: x, buttons: .echo, events: [.echo(side: 0)])
        #expect(tracker.lesson?.goal == .echo && tracker.hint == first)
        _ = tracker.observe(x: x, buttons: [], events: [.echoEnded(side: 0)])
        #expect(tracker.lesson?.goal == .echo && tracker.hint != first)
        _ = tracker.observe(x: x, buttons: [], events: [.hit(victim: 1, x: 0, y: 0, damage: 20, heavy: false, fromEcho: true, slot: .light1)])
        #expect(tracker.lesson?.goal == .surge)
        _ = tracker.observe(x: x, buttons: .surge, events: [.surge(side: 0, name: "Last Delivery")])
        #expect(tracker.isFinished)
    }
}
