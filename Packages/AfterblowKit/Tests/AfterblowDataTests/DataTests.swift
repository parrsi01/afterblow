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
        profile.add(MatchRecord(fighter: .mika, won: true, chapter: 2))
        profile.resetProgress()
        #expect(!profile.settings.music && profile.matches == 0 && profile.completedChapters.isEmpty)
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

    @Test func secondColoursTakeThreeWinsOrPremium() {
        var profile = PlayerProfile()
        #expect(!Unlocks.hasSecondColors(.dex, in: profile, premium: false))
        #expect(Unlocks.hasSecondColors(.dex, in: profile, premium: true))
        for _ in 0..<3 { profile.add(MatchRecord(fighter: .dex, won: true)) }
        #expect(Unlocks.hasSecondColors(.dex, in: profile, premium: false))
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
        for _ in 0..<3 { _ = tracker.observe(x: x, buttons: .light, events: [.attack(side: 0, slot: .light1)]) }
        for _ in 0..<40 { _ = tracker.observe(x: x, buttons: .block, events: []) }
        _ = tracker.observe(x: x, buttons: .special, events: [.special(side: 0, name: "Parcel Toss")])
        _ = tracker.observe(x: x, buttons: .echo, events: [.echo(side: 0)])
        #expect(!tracker.isFinished)
        _ = tracker.observe(x: x, buttons: .surge, events: [.surge(side: 0, name: "Last Delivery")])
        #expect(tracker.isFinished)
    }
}
