import Foundation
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

    /// Two people: no computer player touches a button, and nothing goes on record.
    @Test func aDuelHasTwoPlayers() {
        var choice = Freestyle()
        choice.mode = .duel
        choice.opponent = .rook
        choice.roundsToWin = 1
        let plan = FightPlan.freestyle(choice, unlocked: FighterID.allCases, seed: 3)
        #expect(plan.kind == .duel && plan.setup.span < Arena.maxSeparation && !plan.setup.training)
        var session = FightSession(plan: plan)
        for _ in 0..<(Match.introTicks + 120) { session.advance([]) }
        let start = session.match.fighters.map(\.x)
        #expect(session.match.phase == .fighting && start == [-Arena.startOffset, Arena.startOffset])
        for _ in 0..<30 { session.advance(.left, .right) }
        #expect(session.match.fighters[0].x < start[0] && session.match.fighters[1].x > start[1])
        for _ in 0..<400 { session.advance(.left, .right) }
        #expect(session.match.fighters[1].x - session.match.fighters[0].x <= plan.setup.span + 0.001)
        // The second player wins alone against nobody.
        for tick in 0..<9000 where !session.isOver {
            let ahead: Buttons = session.match.fighters[0].x < session.match.fighters[1].x ? .left : .right
            session.advance([], tick % 12 < 2 ? .heavy : ahead)
        }
        #expect(session.isOver && !session.won && session.match.winner == 1 && !session.countsForRecords)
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

    @Test func aDayWithoutAPointCountsButIsNoBest() {
        var profile = PlayerProfile()
        let isBest = profile.record(daily: "2026-12-23", score: 0)
        #expect(!isBest && profile.daily["2026-12-23"] == 0)
    }

    @Test func theBestDailyScoreEverIsNeverForgotten() {
        var profile = PlayerProfile()
        _ = profile.record(daily: "2026-01-01", score: 2500)
        for day in 1...400 { _ = profile.record(daily: "2027-\(String(format: "%04d", day))", score: 900 + day) }
        #expect(profile.daily.count == 366 && profile.bestDaily == 2500 && profile.daily["2027-0400"] == 1300)
    }
}

@Suite("The Long Night")
struct NightTests {
    @Test func everybodyComesOnceBeforeAnybodyComesTwice() {
        var night = LongNight(player: .juno, seed: 11), met: [FighterID] = []
        for bout in 1...40 {
            #expect(night.opponent != .juno)
            #expect((night.opponent == .warden) == (bout % 10 == 0), "bout \(bout)")
            if night.opponent != .warden { met.append(night.opponent) }
            night.win(healthLeft: 0.5)
            night.take(night.offer[0])
        }
        #expect(Set(met.prefix(18)).count == 18 && Set(met[18..<36]).count == 18)
        // The keeper meets no copy of himself.
        var keeper = LongNight(player: .warden, seed: 3)
        for _ in 0..<20 {
            #expect(keeper.opponent != .warden)
            keeper.win(healthLeft: 1)
            if let gift = keeper.offer.first { keeper.take(gift) }
            #expect(!keeper.isChoosing)
        }
        // By now he has everything, and the night goes on without a choice.
        #expect(keeper.offer.isEmpty && keeper.wins == 20)
    }

    @Test func itGetsHarderAndHealthRunsOut() {
        var night = LongNight(player: .mika, seed: 4)
        #expect(night.skill == .easy && night.setup.firstStart.health == 1 && night.setup.secondHealth < 0.6)
        night.win(healthLeft: 0.4)
        #expect(abs(night.health - 0.6) < 0.001 && night.isChoosing && night.wins == 1)
        var before = night.setup
        for _ in 0..<15 {
            night.win(healthLeft: 0.5)
            #expect(night.setup.secondHealth >= before.secondHealth && night.setup.secondPower >= before.secondPower)
            before = night.setup
        }
        #expect(night.skill == .master && night.setup.secondHealth > 1.2 && night.setup.secondPower > 1.1)
        let match = Match(setup: LongNight(player: .mika, seed: 4).setup)
        #expect(match.fighters[0].health == match.fighters[0].maxHealth && match.fighters.map(\.charge) == [50, 50])
        let tired = Match(setup: night.setup)
        #expect(abs(tired.fighters[0].health / tired.fighters[0].maxHealth - night.health) < 0.001)
    }

    @Test func giftsDoWhatTheySay() {
        for gift in LongNight.Gift.allCases {
            // Look for a night in which it is offered after the first bout.
            guard var night = (1...60).lazy.map({ seed -> LongNight in
                var night = LongNight(player: .rook, seed: UInt64(seed))
                night.win(healthLeft: 0.2)
                return night
            }).first(where: { $0.offer.contains(gift) }) else { Issue.record("\(gift) is never offered"); continue }
            #expect(Set(night.offer).count == 3)
            let before = night.setup
            night.take(gift)
            #expect(!night.isChoosing && night.gifts == [gift])
            let after = night.setup
            switch gift {
            case .breath: #expect(after.firstStart.health > before.firstStart.health + 0.4)
            case .hide: #expect(after.firstHealth > 1)
            case .fists: #expect(after.firstPower > 1)
            case .memory: #expect(after.firstStart.charge == 100 && Match(setup: after).fighters[0].charge == 100)
            case .fuse: #expect(after.firstStart.surge == 50 && Match(setup: after).fighters[0].surge == 50)
            case .bandage:
                night.win(healthLeft: 0.2)
                #expect(abs(night.health - 0.6) < 0.001 && !night.offer.contains(.bandage))
            }
            // One each, whatever is asked for.
            let gifts = night.gifts.count
            if !night.isChoosing { night.take(gift) }
            #expect(night.gifts.count == gifts)
        }
    }

    @Test func aNightIsKeptBetweenBoutsAndEndsWithTheFirstDefeat() throws {
        var profile = PlayerProfile()
        profile.night = LongNight(player: .wen, seed: 21)
        let first = profile.nightBout(won: true, healthLeft: 0.7), second = profile.nightBout(won: true, healthLeft: 0.6)
        #expect(first && second && profile.bestNight == 2 && profile.bestNight(of: .wen) == 2 && profile.bestNight(of: .juno) == 0)
        let copy = try JSONDecoder().decode(PlayerProfile.self, from: JSONEncoder().encode(profile))
        #expect(copy == profile && copy.night?.opponent == profile.night?.opponent && copy.night?.offer == profile.night?.offer)
        let lost = profile.nightBout(won: false, healthLeft: 0)
        #expect(!lost && profile.night == nil && profile.bestNight == 2)
        // A shorter night is no record.
        profile.night = LongNight(player: .juno, seed: 5)
        let short = profile.nightBout(won: true, healthLeft: 1)
        #expect(!short && profile.bestNight == 2 && profile.bestNight(of: .juno) == 1)
    }

    /// Walking out used to be a free new try.
    @Test func leavingABoutNeverHelps() {
        var profile = PlayerProfile()
        profile.startNight(as: .wen, seed: 21)
        _ = profile.nightBout(won: true, healthLeft: 0.5)
        profile.night?.take(.hide)
        let before = profile.night
        profile.leaveNightBout(healthLeft: 0.3)
        #expect(profile.night?.health == 0.3 && profile.night?.opponent == before?.opponent && profile.night?.wins == 1)
        // Neither does leaving in better health than one came in, or with nothing left.
        profile.leaveNightBout(healthLeft: 1)
        #expect(profile.night?.health == 0.3)
        profile.leaveNightBout(healthLeft: 0)
        #expect(profile.night?.health == 0.01)
        profile.night = nil
        profile.leaveNightBout(healthLeft: 0.5)
        #expect(profile.night == nil)
    }

    @Test func theLastBoutOfANightCanBeFoughtOnceMore() throws {
        var profile = PlayerProfile()
        profile.startNight(as: .wen, seed: 21)
        _ = profile.nightBout(won: true, healthLeft: 0.7)
        let before = try #require(profile.night)
        #expect(!profile.canTryNightAgain)
        _ = profile.nightBout(won: false, healthLeft: 0)
        #expect(profile.night == nil && profile.canTryNightAgain)
        // It survives a restart, and brings back the same moment: rival, health, gifts and dice.
        profile = try JSONDecoder().decode(PlayerProfile.self, from: JSONEncoder().encode(profile))
        profile.tryNightAgain()
        #expect(profile.night == before && !profile.canTryNightAgain)
        #expect(profile.night?.setup.seed == before.setup.seed)
        // Once a night: the next defeat is the end of it.
        _ = profile.nightBout(won: true, healthLeft: 0.5)
        _ = profile.nightBout(won: false, healthLeft: 0)
        #expect(profile.night == nil && !profile.canTryNightAgain)
        // A new night has its own.
        profile.startNight(as: .wen, seed: 22)
        #expect(!profile.canTryNightAgain && profile.night?.wins == 0)
        _ = profile.nightBout(won: false, healthLeft: 0)
        #expect(profile.canTryNightAgain)
        profile.startNight(as: .juno, seed: 23)
        #expect(!profile.canTryNightAgain && profile.fallenNight == nil)
    }

    /// How long computers of each skill last: a report to look at, not a check.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["AFTERBLOW_REPORT"] != nil))
    func nightReport() {
        for skill in Skill.allCases {
            var lengths: [Int] = []
            for seed in 1...20 {
                var night = LongNight(player: FighterID.allCases[seed % 19], seed: UInt64(seed) * 77)
                while night.wins < 40 {
                    var match = Match(setup: night.setup)
                    var pilots = [Pilot(skill: skill, seed: UInt64(seed)), Pilot(skill: night.skill, seed: UInt64(seed) + 500)]
                    while match.phase != .matchOver {
                        match.step([pilots[0].input(side: 0, match: match), pilots[1].input(side: 1, match: match)])
                    }
                    guard match.winner == 0 else { break }
                    night.win(healthLeft: match.fighters[0].health / match.fighters[0].maxHealth)
                    if night.isChoosing { night.take(night.offer[seed % night.offer.count]) }
                }
                lengths.append(night.wins)
            }
            lengths.sort()
            print("NIGHT \(skill.title): \(lengths) middle \(lengths[10])")
        }
    }
}

@Suite("Fight session")
struct SessionTests {
    private func plan(_ kind: FightKind = .watch, seed: UInt64 = 3) -> FightPlan {
        FightPlan(kind: kind, setup: MatchSetup(first: .juno, second: .bram, roundsToWin: 1, seed: seed),
                  skill: .hard, stage: .mill)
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

    /// From the last blow on there is nothing left to pause, restart or walk away from.
    @Test func aFightIsDecidedBeforeItIsOver() {
        var session = FightSession(plan: plan())
        #expect(!session.isDecided)
        var decided = 0, over = 0
        while !session.isOver, over < 36_000 {
            session.advance([])
            over += 1
            if session.isDecided, decided == 0 { decided = over }
        }
        #expect(session.isOver && over - decided >= Match.roundOverTicks)
    }

    @Test func theOtherSideFightsBackOnlyOutsideTraining() {
        var training = FightSession(plan: FightPlan(
            kind: .training,
            setup: MatchSetup(first: .juno, second: .bram, roundSeconds: 0, training: true, seed: 2),
            skill: .hard, stage: .mill))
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
            case .signature: tap ? [.right, .heavy] : .right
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
        // The bell, the banner and the camera wait for this.
        let first = session.advance([]), second = session.advance([])
        #expect(first == [.roundStart(1)] && second.isEmpty && session.match.phaseTime == 1)
    }

    /// Whoever it is and whatever they press first, every lesson can be finished.
    @Test(arguments: FighterID.allCases)
    func noLessonIsADeadEnd(_ fighter: FighterID) {
        let setup = MatchSetup(first: fighter, second: .bram, seed: 5)
        var session = FightSession(plan: FightPlan(kind: .story(chapter: 1), setup: setup, skill: .easy, stage: .mill), teaching: true)
        var dice = Dice(seed: 12), buttons: Buttons = [], left = 0, ticks = 0
        while session.isTeaching, ticks < 60 * 120 {
            if left == 0 {
                // Lets go in between, and now and then holds on to one thing for a while.
                buttons = buttons.isEmpty ? Buttons(rawValue: 1 << UInt16(dice.int(0...9))) : []
                left = dice.chance(0.1) ? 50 : dice.int(1...8)
            }
            session.advance(buttons)
            left -= 1
            ticks += 1
        }
        #expect(!session.isTeaching, "stuck on \(session.lesson?.title ?? "nothing")")
    }
}
