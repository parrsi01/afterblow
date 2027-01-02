import Foundation
import Testing
@testable import AfterblowData
@testable import AfterblowEngine

/// People who hold the game for the first time, as well as a machine can play them.
///
/// None of them reads the opponent the way `Pilot` does. They are here to see whether somebody
/// new can win at all: see `beginnersReport`, and the tests in `DifficultyTests`.
struct Beginner {
    enum Kind: String, CaseIterable {
        /// Pushes the stick about and hits every button. Never guards.
        case masher
        /// Walks up to the rival and taps LIGHT, nothing else.
        case tapper
        /// Has understood the lessons: guards now and then, calls the echo and the surge when they are ready.
        case learner
    }

    let kind: Kind
    private var dice: Dice
    private var direction: Buttons = [], directionTicks = 0
    private var tap: Buttons = [], tapTicks = 0, rest = 10
    private var guardTicks = 0, seen = -1

    init(_ kind: Kind, seed: UInt64) {
        self.kind = kind
        dice = Dice(seed: seed &* 0x9E37_79B9_7F4A_7C15 &+ 0xBE61)
    }

    mutating func buttons(_ match: Match) -> Buttons {
        guard match.phase == .fighting else { return [] }
        let me = match.fighters[0], foe = match.fighters[1]
        let toward: Buttons = foe.x >= me.x ? .right : .left, away: Buttons = toward == .right ? .left : .right
        let gap = abs(foe.x - me.x) - (me.spec.width + foe.spec.width) / 2

        if kind == .learner {
            if guardTicks > 0 {
                guardTicks -= 1
                return .block
            }
            // Slow to see it, and right about every third time.
            if foe.stance == .attacking, foe.attackSerial != seen, foe.time >= 14, gap < 70 {
                seen = foe.attackSerial
                if dice.chance(0.35) {
                    guardTicks = 24
                    return .block
                }
            }
        }

        directionTicks -= 1
        if directionTicks <= 0 {
            directionTicks = dice.int(12...34)
            let roll = dice.unit()
            switch kind {
            case .masher: direction = roll < 0.5 ? toward : roll < 0.68 ? [] : roll < 0.82 ? away : roll < 0.93 ? [.up, toward] : .down
            case .tapper: direction = gap > 8 ? toward : []
            case .learner: direction = gap > 26 ? (roll < 0.8 ? toward : [.up, toward]) : roll < 0.6 ? [] : roll < 0.8 ? away : toward
            }
        }
        if tapTicks > 0 {
            tapTicks -= 1
        } else if rest > 0 {
            rest -= 1
            tap = []
        } else {
            tapTicks = 3
            rest = dice.int(kind == .learner ? 8...26 : 6...18)
            let roll = dice.unit()
            switch kind {
            case .masher: tap = roll < 0.4 ? .light : roll < 0.64 ? .heavy : roll < 0.82 ? .special : roll < 0.92 ? .echo : .surge
            case .tapper: tap = .light
            case .learner:
                tap = match.canEcho(0) && roll < 0.5 ? .echo : me.surge >= 100 && roll < 0.7 ? .surge
                    : gap > 40 ? (roll < 0.35 ? .special : []) : roll < 0.6 ? .light : roll < 0.85 ? .heavy : .special
            }
        }
        return direction.union(tap)
    }
}

/// How one kind of beginner fares: the share of matches won.
func share(_ kind: Beginner.Kind, tries: Int, _ plan: (UInt64) -> FightPlan) -> Double {
    var won = 0
    for seed in 1...UInt64(tries) {
        var session = FightSession(plan: plan(seed)), player = Beginner(kind, seed: seed)
        var ticks = 0
        while !session.isOver, ticks < 60 * 60 * 8 {
            session.advance(player.buttons(session.match))
            ticks += 1
        }
        won += session.won ? 1 : 0
    }
    return Double(won) / Double(tries)
}

/// The same for somebody with practice: a computer of that skill at the player's buttons.
func share(_ skill: Skill, tries: Int, _ plan: (UInt64) -> FightPlan) -> Double {
    var won = 0
    for seed in 1...UInt64(tries) {
        var session = FightSession(plan: plan(seed)), player = Pilot(skill: skill, seed: seed &+ 4711)
        var ticks = 0
        while !session.isOver, ticks < 60 * 60 * 8 {
            session.advance(player.input(side: 0, match: session.match))
            ticks += 1
        }
        won += session.won ? 1 : 0
    }
    return Double(won) / Double(tries)
}

/// Not a check: prints who wins what. Run with `AFTERBLOW_BEGINNERS=200`.
@Test(.enabled(if: ProcessInfo.processInfo.environment["AFTERBLOW_BEGINNERS"] != nil))
func beginnersReport() {
    let tries = Int(ProcessInfo.processInfo.environment["AFTERBLOW_BEGINNERS"] ?? "") ?? 100
    func line(_ title: String, _ plan: @escaping (UInt64) -> FightPlan) {
        let shares = Beginner.Kind.allCases.map { share($0, tries: tries, plan) } + [Skill.normal, .hard, .master].map { share($0, tries: tries, plan) }
        print(title.padding(toLength: 32, withPad: " ", startingAt: 0) + shares.map { String(format: "%7.0f%%", $0 * 100) }.joined())
    }
    print("".padding(toLength: 32, withPad: " ", startingAt: 0) + "  masher  tapper learner  normal    hard  master")
    for difficulty in StoryDifficulty.allCases {
        for chapter in Story.chapters {
            line("\(difficulty.title) \(chapter.id) \(chapter.opponent.spec.short) \(chapter.skill.title)") { .story(chapter, difficulty: difficulty, seed: $0) }
        }
    }
    for skill in Skill.allCases {
        var choice = Freestyle()
        choice.skill = skill
        line("Freestyle \(skill.title)") { .freestyle(choice, unlocked: FighterID.allCases.filter { $0 != .warden }, seed: $0) }
    }
    for day in 21...27 { line("Daily Bout, day \(day - 20)") { .daily(DailyBout(day: String(format: "%04d-12-%02d", 2026 + Int($0) % 1, day))) } }
}
