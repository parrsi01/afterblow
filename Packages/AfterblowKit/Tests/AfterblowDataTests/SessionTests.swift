import Testing
import AfterblowEngine
@testable import AfterblowData

@Suite("Fight plans")
struct PlanTests {
    @Test func storyPlansFollowTheChapter() throws {
        let first = try #require(Story.chapter(1))
        let plan = FightPlan.story(first, difficulty: .standard, seed: 5)
        #expect(plan.isTutorial && !plan.setup.powerUps && plan.setup.first == .juno && plan.setup.second == .bram)
        let last = try #require(Story.chapter(16))
        let final = FightPlan.story(last, difficulty: .tough, seed: 5)
        #expect(final.setup.secondHealth > 1 && final.skill == .master && !final.isTutorial)
    }

    @Test func freestyleFillsInWhatWasLeftToChance() {
        var choice = Freestyle()
        choice.player = .mika
        let unlocked = FighterID.allCases.filter { $0 != .warden }
        for seed in 0..<200 {
            let plan = FightPlan.freestyle(choice, unlocked: unlocked, seed: UInt64(seed))
            #expect(plan.setup.second != .mika && plan.setup.second != .warden)
        }
        choice.opponent = .mika
        choice.mode = .training
        let plan = FightPlan.freestyle(choice, unlocked: unlocked, seed: 1)
        #expect(plan.setup.second == .mika && plan.setup.training && plan.setup.roundSeconds == 0 && plan.kind == .training)
    }

    @Test func theDailyBoutIsTheSameForTheSameDay() {
        let today = DailyBout(day: "2026-12-22")
        #expect(today == DailyBout(day: "2026-12-22"))
        #expect(today.player != today.opponent && today.player != .warden && today.opponent != .warden)
        let pairings = Set((1...28).map { day in
            let bout = DailyBout(day: "2027-02-\(day)")
            return "\(bout.player)-\(bout.opponent)"
        })
        #expect(pairings.count > 14)
    }

    @Test func winningScoresMoreThanAnyLoss() {
        let loss = DailyBout.score(won: false, healthShare: 0, secondsLeft: 0, echoHits: 100, bestCombo: 100)
        let win = DailyBout.score(won: true, healthShare: 0.01, secondsLeft: 0, echoHits: 0, bestCombo: 0)
        #expect(win > loss)
        #expect(DailyBout.score(won: true, healthShare: 1, secondsLeft: 30, echoHits: 2, bestCombo: 4) == 2430)
    }

    @Test func onlyTheBestScoreOfADayIsKept() {
        var profile = PlayerProfile()
        let first = profile.record(daily: "2026-12-22", score: 900)
        let second = profile.record(daily: "2026-12-22", score: 800)
        #expect(first && !second && profile.bestDaily == 900)

    }
}

@Suite("Fight session")
struct SessionTests {
    private func plan(_ kind: FightKind = .watch, seed: UInt64 = 3) -> FightPlan {
        FightPlan(kind: kind, setup: MatchSetup(first: .juno, second: .bram, roundsToWin: 1, seed: seed),
                  skill: .hard, stage: .market)
    }

    /// Ten minutes of ticks is far longer than any match.
    private func finish(_ session: inout FightSession) {
        var ticks = 0
        while !session.isOver && ticks < 36_000 {
            session.advance([])
            ticks += 1
        }
    }

    @Test func aWatchedFightPlaysItselfToTheEndTheSameWayTwice() {
        var one = FightSession(plan: plan()), two = FightSession(plan: plan())
        finish(&one)
        finish(&two)
        #expect(one.isOver && one.match.digest == two.match.digest && one.record == two.record)
        #expect(!one.countsForRecords)
    }

    @Test func theOtherSideFightsBackOnlyOutsideTraining() {
        var training = FightSession(plan: FightPlan(
            kind: .training,
            setup: MatchSetup(first: .juno, second: .bram, roundSeconds: 0, training: true, seed: 2),
            skill: .hard, stage: .market))
        let health = training.match.fighters[0].health
        for _ in 0..<900 { training.advance([]) }
        #expect(training.match.fighters[0].health == health)

        var fight = FightSession(plan: plan(.freestyle))
        for _ in 0..<900 { fight.advance([]) }
        #expect(fight.match.fighters[0].health < fight.match.fighters[0].maxHealth)
    }

    @Test func lessonsLeadIntoTheRealFight() {
        var session = FightSession(plan: plan(.story(chapter: 1)), teaching: true)
        #expect(session.isTeaching && session.match.setup.training)
        var ticks = 0
        while session.isTeaching && ticks < 3000 {
            // Does whatever the current lesson asks for, pressing and letting go.
            let tap = ticks % 20 < 4
            let buttons: Buttons = switch session.lesson?.goal {
            case .walk: ticks % 120 < 60 ? .left : .right
            case .jump: tap ? .up : []
            case .attack: tap ? .light : []
            case .guardUp: .block
            case .special: tap ? .special : []
            case .echo: tap ? .echo : []
            case .surge: tap ? .surge : []
            case nil: []
            }
            session.advance(buttons)
            ticks += 1
        }
        #expect(!session.isTeaching, "stuck on \(session.lesson?.title ?? "nothing") after \(ticks) ticks")
        #expect(!session.match.setup.training && session.match.round == 1)
    }

    @Test func skippingTheLessonsStartsTheFight() {
        var session = FightSession(plan: plan(.story(chapter: 1)), teaching: true)
        session.skipLessons()
        #expect(!session.isTeaching && !session.match.setup.training)
    }
}
