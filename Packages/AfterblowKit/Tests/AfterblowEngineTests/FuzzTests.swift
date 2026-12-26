import Foundation
import Testing
@testable import AfterblowEngine

/// Presses buttons the way no person would: at random, held down, hammered, or not at all.
private struct Masher {
    enum Habit: CaseIterable { case noise, holding, hammering, showingOff, throwing, asleep }

    let habit: Habit
    private var dice: Dice
    private var buttons: Buttons = []
    private var left = 0

    init(_ habit: Habit, seed: UInt64) {
        self.habit = habit
        dice = Dice(seed: seed)
    }

    mutating func input() -> Buttons {
        left -= 1
        if left > 0 { return buttons }
        let any = Buttons(rawValue: UInt16(dice.int(0...0x3FF)))
        let tricks: [Buttons] = [.echo, .surge, .special, [.down, .special], [.echo, .surge], [.up, .special], .left, .right, [.right, .heavy]]
        let holds: [Buttons] = [[.block, .light], [.block, .heavy], [.left, .block, .light], .left, .right]
        switch habit {
        case .noise: (buttons, left) = (any, 1)
        case .holding: (buttons, left) = (any, dice.int(1...40))
        case .hammering: (buttons, left) = (buttons.isEmpty ? any : [], 1)
        case .showingOff: (buttons, left) = (buttons.isEmpty ? dice.pick(tricks) : [], dice.int(1...6))
        case .throwing: (buttons, left) = (buttons.isEmpty ? dice.pick(holds) : [], dice.int(1...8))
        case .asleep: (buttons, left) = ([], 60)
        }
        return buttons
    }
}

/// Both sides of a fight, each played by a masher or by the computer.
private struct Rivals {
    private var mashers: [Masher]
    private var pilots: [Pilot?]

    init(_ dice: inout Dice) {
        mashers = [0, 1].map { _ in Masher(dice.pick(Masher.Habit.allCases), seed: dice.next()) }
        pilots = [0, 1].map { _ in dice.chance(0.35) ? Pilot(skill: dice.pick(Skill.allCases), seed: dice.next()) : nil }
    }

    mutating func inputs(_ match: Match) -> [Buttons] {
        [0, 1].map { side in pilots[side]?.input(side: side, match: match) ?? mashers[side].input() }
    }
}

/// Short and long, weak and strong, with and without everything that can be switched.
private func wildSetup(_ dice: inout Dice) -> MatchSetup {
    var setup = MatchSetup(
        first: dice.pick(FighterID.allCases), second: dice.pick(FighterID.allCases), roundsToWin: dice.int(1...3),
        roundSeconds: dice.pick([0, 1, 5, 30, 60]), powerUps: dice.chance(0.6), training: dice.chance(0.15), seed: dice.next())
    setup.firstHealth = dice.pick([1, 1, 0.1, 0.5, 4])
    setup.secondHealth = dice.pick([1, 1, 0.1, 0.5, 4])
    setup.firstPower = dice.pick([1, 1, 0.2, 12])
    setup.secondPower = dice.pick([1, 1, 0.2, 12])
    if dice.chance(0.3) { setup.firstPerks = Set(Perk.allCases.filter { _ in dice.chance(0.4) }) }
    if dice.chance(0.3) { setup.firstLunch = dice.pick(PickupKind.allCases) }
    if dice.chance(0.4) { setup.cutscenes = .short }
    if dice.chance(0.4) {
        setup.firstStart = .init(health: dice.pick([0, 0.01, 0.3, 1]), surge: dice.pick([0, 50, 100]), charge: dice.pick([0, 50, 100]))
    }
    return setup
}

/// What must never be true, after any tick of any fight.
private func faults(_ match: Match) -> [String] {
    var faults: [String] = []
    for (side, me) in match.fighters.enumerated() {
        func fault(_ what: String) { faults.append("\(what): side \(side) \(me.spec.id) \(me.stance) \(me.move?.name ?? "") \(me.time)") }
        if !(abs(me.x) <= Arena.halfWidth - me.spec.width / 2 + 0.001 && me.y >= 0 && me.y < 260) { fault("outside at \(me.x) \(me.y)") }
        if !(me.health >= 0 && me.health <= me.maxHealth) { fault("health \(me.health)") }
        if !(me.surge >= 0 && me.surge <= 100 && me.charge >= 0 && me.charge <= 100) { fault("bars \(me.surge) \(me.charge)") }
        if me.isFree && me.y != 0 { fault("standing in the air") }
        // Nobody is stuck in anything but standing, walking, crouching and guarding.
        let longest = switch me.stance {
        case .idle, .walking, .crouching, .guarding, .victory, .defeat: Int.max
        case .attacking, .airborne, .launched: 100
        case .hurt, .blockstun, .down, .rising: 60
        case .stepping: Fighter.stepTicks
        }
        if match.phase == .fighting, me.time > longest { fault("stuck") }
    }
    if match.phase == .fighting, abs(match.fighters[0].x - match.fighters[1].x) > Arena.maxSeparation + 0.001 { faults.append("too far apart") }
    if match.freeze < 0 || match.freeze > 40 || (match.freeze == 0 && match.holder != nil) { faults.append("freeze \(match.freeze)") }
    if match.phase != .fighting, !match.echoes.isEmpty || !match.projectiles.isEmpty || !match.pickups.isEmpty { faults.append("left over") }
    if let scene = match.cinema, match.phase != .fighting || scene.time >= scene.total { faults.append("cinema \(scene.time) in \(match.phase)") }
    if match.echoes.count == 2, match.echoes[0].owner == match.echoes[1].owner { faults.append("two echoes of one fighter") }
    return faults
}

@Suite struct Fuzz {
    /// More of them with `AFTERBLOW_FUZZ=500`.
    static let runs = 0..<(Int(ProcessInfo.processInfo.environment["AFTERBLOW_FUZZ"] ?? "") ?? 16)

    @Test(arguments: runs)
    func nothingBreaksWhateverIsPressed(_ run: Int) {
        var dice = Dice(seed: UInt64(run) &* 7919 &+ 5)
        let setup = wildSetup(&dice)
        var match = Match(setup: setup), twin = match, rivals = Rivals(&dice)
        while match.phase != .matchOver, match.tick < 4000 {
            let before = match, inputs = rivals.inputs(match)
            match.step(inputs)
            twin.step(inputs)
            #expect(match.digest == twin.digest)
            let faults = faults(match)
            guard faults.isEmpty else {
                Issue.record("run \(run) tick \(match.tick): \(faults)")
                return
            }
            for event in match.events {
                switch event {
                case .hit(let victim, _, _, _, _, _, _):
                    #expect(before.phase == .fighting && before.fighters[victim].health > 0, "run \(run) hits somebody who is out")
                case .roundStart:
                    for (side, me) in match.fighters.enumerated() {
                        // Nothing comes along but the surge, and the start if nothing is decided yet.
                        let start = side == 0 && match.wins == [0, 0] ? setup.firstStart : .init()
                        #expect(me.health == me.maxHealth * max(0.01, start.health) && me.charge == start.charge)
                        #expect(me.surge == max(start.surge, before.fighters[side].surge))
                        #expect(me.boosts == Boosts() && me.comboHits == 0 && me.juggle == 0 && me.hitKeys.isEmpty && match.echoStart(side) == nil)
                    }
                default: break
                }
            }
        }
    }

    /// Swapping the sides changes nothing: neither is favored. Left out are warps, lobs, hooks
    /// and rain, which depend on who moves first within a tick or fall in a fixed pattern. Among
    /// hundreds of runs a few still differ: two bodies on one spot by the wall are such a tie too.
    @Test(arguments: runs)
    func aFightSeenInAMirrorIsTheSameFight(_ run: Int) {
        func flip(_ buttons: Buttons) -> Buttons {
            buttons.subtracting([.left, .right])
                .union(buttons.contains(.left) ? .right : []).union(buttons.contains(.right) ? .left : [])
        }
        let aiming: [Move.Kind] = [.warp, .lob, .pull, .rain]
        let roster = FighterID.allCases.filter { id in
            ![id.spec.special, id.spec.downSpecial, id.spec.superMove].contains { aiming.contains($0.kind) }
        }
        var dice = Dice(seed: UInt64(run) &* 104_729 &+ 9)
        let first = dice.pick(roster), second = dice.pick(roster)
        var match = Match(setup: MatchSetup(first: first, second: second, powerUps: false))
        var mirror = Match(setup: MatchSetup(first: second, second: first, powerUps: false))
        var rivals = Rivals(&dice)
        while match.phase != .matchOver, match.tick < 4000 {
            // Left and right at once would jump to the right. No stick can do that.
            let inputs = rivals.inputs(match).map { $0.isSuperset(of: [.left, .right]) ? $0.subtracting([.left, .right]) : $0 }
            match.step(inputs)
            mirror.step([flip(inputs[1]), flip(inputs[0])])
            for side in 0..<2 {
                let me = match.fighters[side], other = mirror.fighters[1 - side]
                guard abs(me.x + other.x) < 0.01, abs(me.y - other.y) < 0.01, me.health == other.health,
                      me.stance == other.stance, me.charge == other.charge, abs(me.surge - other.surge) < 0.001
                else {
                    Issue.record("run \(run) \(first) \(second) tick \(match.tick): \(match.events) in the mirror \(mirror.events)")
                    return
                }
            }
        }
    }

    /// Standing still, guarding or backing off is no way to a draw, or to a match without end.
    @Test(arguments: Skill.allCases)
    func theComputerBeatsWhoeverOnlyWaits(_ skill: Skill) {
        for (index, foe) in FighterID.allCases.enumerated() where index % 3 == 0 {
            let waiting: Buttons = [[], .block, [.block, .down], .left][index % 4]
            var match = Match(setup: MatchSetup(first: .juno, second: foe, roundsToWin: 1, seed: UInt64(index)))
            var pilot = Pilot(skill: skill, seed: UInt64(index))
            while match.phase != .matchOver, match.tick < 5000 { match.step([waiting, pilot.input(side: 1, match: match)]) }
            #expect(match.winner == 1 && match.round == 1, "\(foe)")
        }
    }
}
