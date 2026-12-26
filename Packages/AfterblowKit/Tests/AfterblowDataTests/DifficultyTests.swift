import Testing
@testable import AfterblowData
@testable import AfterblowEngine

/// Whether somebody new can win, played by the beginners in `Beginners.swift`. The numbers here
/// are floors with some air below what was measured; `beginnersReport` prints the real ones.
@Suite("Difficulty")
struct DifficultyTests {
    private func chapter(_ id: Int, _ difficulty: StoryDifficulty = .standard, losses: Int = 0) -> (UInt64) -> FightPlan {
        { .story(Story.chapters[id - 1], difficulty: difficulty, losses: losses, seed: $0) }
    }

    @Test func thePlayerWinsTheirFirstFightWhateverTheyPress() {
        #expect(share(.masher, tries: 24, chapter(1)) >= 0.9)
        #expect(share(.learner, tries: 24, chapter(1)) >= 0.9)
        // Even with one button.
        #expect(share(.tapper, tries: 24, chapter(1)) >= 0.5)
    }

    @Test func theSecondFightIsNoWall() {
        #expect(share(.masher, tries: 24, chapter(2)) >= 0.8)
        #expect(share(.learner, tries: 24, chapter(2)) >= 0.8)
    }

    @Test func whoeverKeepsLosingGetsThroughIntheEnd() {
        let first = share(.learner, tries: 24, chapter(16)), later = share(.learner, tries: 24, chapter(16, losses: 6))
        #expect(later >= 0.4 && later > first)
        #expect(share(.learner, tries: 24, chapter(16, .relaxed)) >= 0.7)
    }

    @Test func anEasyRivalIsEasy() {
        #expect(share(.masher, tries: 24) { .freestyle(Freestyle(), unlocked: FighterID.allCases.filter { $0 != .warden }, seed: $0) } >= 0.7)
    }

    /// Enough for the first fights, and never the best way to play.
    @Test func oneButtonIsNotEnoughForLong() {
        func share(_ kind: Beginner.Kind, _ skill: Skill) -> Double {
            var choice = Freestyle()
            choice.skill = skill
            return AfterblowDataTests.share(kind, tries: 40) { .freestyle(choice, unlocked: FighterID.allCases.filter { $0 != .warden }, seed: $0) }
        }
        #expect(share(.tapper, .normal) < share(.masher, .normal))
        #expect(share(.tapper, .hard) <= 0.15)
    }

    @Test func rivalsTireOnlyWhereTheyShould() {
        for difficulty in [StoryDifficulty.relaxed, .standard] {
            #expect(difficulty.vigor(0.8, losses: 1) < difficulty.vigor(0.8, losses: 0))
            #expect(difficulty.vigor(0.8, losses: 60) == difficulty.vigor(0.8, losses: 6))
            #expect(difficulty.vigor(0.4, losses: 60) >= 0.35)
        }
        #expect(StoryDifficulty.relaxed.vigor(0.8, losses: 0) < StoryDifficulty.standard.vigor(0.8, losses: 0))
        #expect(StoryDifficulty.tough.vigor(0.65, losses: 9) == 1)
    }

    @Test func defeatsAreCountedUntilTheChapterIsWon() {
        var profile = PlayerProfile()
        for _ in 0..<2 { profile.add(MatchRecord(fighter: .juno, won: false, chapter: 5)) }
        profile.add(MatchRecord(fighter: .juno, won: false))
        #expect(profile.chapterLosses == [5: 2])
        profile.add(MatchRecord(fighter: .juno, won: true, chapter: 5))
        #expect(profile.chapterLosses.isEmpty && profile.completedChapters == [5])
    }

    @Test func theWeekGetsHarder() {
        // A Thursday, the first day of a leap year's March, and the turn of a year.
        #expect(DailyBout.weekday("2026-12-24") == 4 && DailyBout.weekday("2028-03-01") == 3 && DailyBout.weekday("2027-01-01") == 5)
        #expect(DailyBout.weekday("tomorrow") == nil && DailyBout.weekday("2027-13-01") == nil)
        let week = (21...27).map { DailyBout(day: "2026-12-\($0)").skill }
        #expect(week == [.easy, .easy, .normal, .normal, .normal, .hard, .hard])
    }
}

@Suite("Advice")
struct AdviceTests {
    /// Stands about for a whole fight and presses what it is told.
    private func notes(_ skill: Skill = .hard, seed: UInt64 = 4, _ buttons: (Int, Match) -> Buttons) -> FightNotes {
        var session = FightSession(plan: FightPlan(
            kind: .freestyle, setup: MatchSetup(first: .juno, second: .bram, seed: seed), skill: skill, stage: .mill))
        var tick = 0
        while !session.isOver, tick < 36_000 {
            session.advance(buttons(tick, session.match))
            tick += 1
        }
        return session.notes
    }

    @Test func whoeverNeverCalledTheirEchoIsToldAboutIt() {
        let notes = notes { _, _ in [] }
        #expect(notes.echoes == 0 && notes.taken > 0 && notes.idleEcho >= 300)
        #expect(notes.advice(for: .juno).hasPrefix("Your afterblow was ready for \(notes.idleEcho / 60) seconds."))
    }

    @Test func whoeverUsesTheEchoHearsSomethingElse() {
        let notes = notes { tick, _ in tick % 30 < 3 ? .echo : [] }
        #expect(notes.echoes > 0 && !notes.advice(for: .juno).hasPrefix("Your afterblow was ready"))
    }

    @Test func standingBehindAGuardIsNotEnough() {
        // Always guarding high: what gets through are throws and low kicks.
        let notes = notes { tick, _ in tick % 60 < 3 ? [.block, .echo] : .block }
        #expect(notes.guarded > 0 && notes.thrown + notes.underGuard > 0)
        let words = notes.advice(for: .juno)
        #expect(words.contains("thrown") || words.contains("under your guard"), "\(words) \(notes)")
    }

    @Test func whoeverOnlyJabsIsFoundOut() {
        let notes = notes { tick, match in
            let toward: Buttons = match.fighters[1].x > match.fighters[0].x ? .right : .left
            return tick % 14 < 3 ? [toward, .light] : tick % 90 == 0 ? .echo : toward
        }
        #expect(notes.jabs == notes.swings && notes.swings >= 12)
        #expect(notes.advice(for: .juno).contains("LIGHT and nothing else"), "\(notes)")
    }

    @Test func everyWordOfAdviceFitsIntoTwoLines() {
        for skill in Skill.allCases {
            for seed in 1...6 {
                let notes = notes(skill, seed: UInt64(seed)) { tick, match in
                    tick % (seed * 9) < 3 ? [.light, .heavy, .special, .echo, .surge, .block][(tick / 9 + seed) % 6] : []
                }
                for fighter in [FighterID.juno, .bram, .nova] { #expect(notes.advice(for: fighter).count <= 96) }
            }
        }
    }
}
