/// How well the computer plays.
public enum Skill: Int, Sendable, CaseIterable, Codable {
    case easy, normal, hard, master

    public var title: String {
        switch self {
        case .easy: "Easy"
        case .normal: "Normal"
        case .hard: "Hard"
        case .master: "Master"
        }
    }

    public var harder: Skill? { Skill(rawValue: rawValue + 1) }
    public var easier: Skill? { Skill(rawValue: rawValue - 1) }

    /// Ticks before it notices what the opponent started.
    var reaction: Int { [24, 16, 10, 6][rawValue] }
    /// Chance of dealing with a threat it noticed.
    var guarding: Double { [0.3, 0.55, 0.78, 0.9][rawValue] }
    /// Ticks it hesitates between two ideas. This is what somebody new notices most: `Beginners.swift`
    /// in the tests measures who can win against it.
    var pause: ClosedRange<Int> { [40...80, 18...42, 4...14, 1...8][rawValue] }
    var combos: Double { [0.12, 0.45, 0.75, 0.92][rawValue] }
    var echoSense: Double { [0.12, 0.45, 0.8, 0.95][rawValue] }
    var surgeSense: Double { [0.2, 0.55, 0.8, 0.95][rawValue] }
}

/// The computer player. It only presses buttons, like a person, and sees what is on screen.
public struct Pilot: Sendable {
    public let skill: Skill
    private var dice: Dice
    /// Buttons still to be pressed, each for a number of ticks.
    private var plan: [(buttons: Buttons, ticks: Int)] = []
    private var idle = 20
    private var judged = -1
    private var judgedShot = -1
    private var judgedEcho = -1
    /// The blow for which it has made up its mind whether to go on.
    private var judgedCombo = -1
    private var guardTicks = 0
    private var guardButtons: Buttons = []
    /// What the other side has hit out with lately, and the last blow that is in there.
    private var habits: [MoveSlot] = []
    private var noted = -1
    /// The blow it has already made them pay for, or decided not to.
    private var punished = -1

    public init(skill: Skill, seed: UInt64) {
        self.skill = skill
        dice = Dice(seed: seed &* 0x9E37_79B9_7F4A_7C15 &+ 0x1234)
    }

    public mutating func input(side: Int, match: Match) -> Buttons {
        guard match.phase == .fighting else {
            plan.removeAll()
            guardTicks = 0
            idle = dice.int(4...18)
            return []
        }
        let me = match.fighters[side]
        let foe = match.fighters[1 - side]
        let toward: Buttons = foe.x >= me.x ? .right : .left
        let away: Buttons = toward == .right ? .left : .right

        if foe.stance == .attacking, foe.attackSerial != noted, let slot = foe.slot {
            noted = foe.attackSerial
            habits.append(slot)
            if habits.count > 6 { habits.removeFirst() }
        }
        if let reaction = defend(side: side, match: match, away: away) { return reaction }

        if !plan.isEmpty {
            let buttons = plan[0].buttons
            plan[0].ticks -= 1
            if plan[0].ticks <= 0 { plan.removeFirst() }
            return buttons
        }

        // Their fist is still out, and it was the one everybody had seen coming.
        if expectsJabs, me.isFree, foe.isPullingBack, foe.attackSerial != punished {
            punished = foe.attackSerial
            let gap = abs(foe.x - me.x) - (me.spec.width + foe.spec.width) / 2
            if gap < me.spec.move(for: .light1).reach + 10, dice.chance(skill.combos) {
                press(.light, then: 5)
                return input(side: side, match: match)
            }
        }

        // Follow up a blow that landed without waiting.
        if me.stance == .attacking, me.connected, let slot = me.slot, me.attackSerial != judgedCombo {
            judgedCombo = me.attackSerial
            if dice.chance(skill.combos) {
                followUp(me: me, foe: foe, slot: slot, toward: toward)
                if !plan.isEmpty { return input(side: side, match: match) }
            }
            idle = 8
        }

        // With springs on, a jump that is about to end can go on.
        if me.canLeapAgain, me.vy < 0.6, dice.chance(skill.combos * 0.1) {
            press([.up, dice.chance(0.7) ? toward : away])
            return input(side: side, match: match)
        }

        if idle > 0 {
            idle -= 1
            return []
        }
        guard me.isFree else { return [] }
        choose(side: side, match: match, toward: toward, away: away)
        idle = dice.int(skill.pause)
        return plan.first?.buttons ?? []
    }

    // MARK: Planning

    private mutating func press(_ buttons: Buttons, then wait: Int = 2) {
        plan.append((buttons, 2))
        plan.append(([], wait))
    }

    /// Two quick taps: a step to that side.
    private mutating func twice(_ way: Buttons) {
        press(way)
        press(way, then: 12)
    }

    private mutating func hold(_ buttons: Buttons, _ ticks: Int) {
        plan.append((buttons, ticks))
    }

    private mutating func followUp(me: Fighter, foe: Fighter, slot: MoveSlot, toward: Buttons) {
        // Not into a guard that holds.
        let open = foe.stance != .blockstun && foe.stance != .guarding
        if open, me.surge >= 100, slot.isNormal || slot.isSpecial, me.y == 0, dice.chance(skill.surgeSense * 0.45) {
            press(.surge)
            return
        }
        /// Into a special that makes sense from right here.
        func special() {
            if dice.chance(0.3), me.spec.downSpecial.kind != .counter, me.spec.downSpecial.kind != .buff {
                press([.down, .special])
            } else {
                press(.special)
            }
        }
        switch slot {
        case .light1: press(.light, then: 4)
        case .light2: press(dice.chance(0.75) ? .light : .heavy, then: 4)
        case .light3, .heavy: if open, dice.chance(0.6) { press(.heavy, then: 6) } else { special() }
        case .crouchLight: press(dice.chance(0.5) ? [.down, .heavy] : .light)
        case .signature:
            if me.spec.signature.isLauncher, foe.stance == .launched {
                // Up after them: two blows in the air, and down together.
                press([.up, toward], then: 8)
                press(.light, then: 5)
                press(.heavy, then: 6)
                if dice.chance(skill.combos) { press(.special, then: 4) }
            } else if open {
                special()
            }
        case .airLight: press(.heavy, then: 4)
        case .airHeavy: if dice.chance(0.5) { press(.special, then: 4) }
        default: break
        }
    }

    // MARK: Defence

    /// A jab is too quick for anybody to see it coming. But whoever does nothing else is found out,
    /// by a computer as by a person.
    private var expectsJabs: Bool {
        habits.count >= 5 && habits.allSatisfy { $0 == .light1 || $0 == .light2 || $0 == .light3 || $0 == .crouchLight }
    }

    private mutating func defend(side: Int, match: Match, away: Buttons) -> Buttons? {
        let me = match.fighters[side]
        let foe = match.fighters[1 - side]
        if guardTicks > 0 {
            // Nothing more comes after the third one, so that is the time to hit back.
            if expectsJabs, foe.slot == .light3, foe.isPullingBack { guardTicks = 0 } else {
                guardTicks -= 1
                return guardButtons
            }
        }
        guard me.isFree || me.stance == .blockstun else { return nil }
        let gap = abs(foe.x - me.x) - (me.spec.width + foe.spec.width) / 2

        // A blow the opponent is throwing.
        let reaction = expectsJabs ? skill.reaction / 5 : skill.reaction
        if foe.stance == .attacking, let move = foe.move, foe.attackSerial != judged, foe.time >= reaction,
           foe.time < move.startup + move.active, move.kind.closesIn, gap < move.reachEstimate + 12 {
            judged = foe.attackSerial
            if move.guardType == .unblockable {
                if dice.chance(skill.guarding) {
                    plan.removeAll()
                    press([.up, away], then: 12)
                }
            } else if dice.chance(skill.guarding) {
                if me.spec.downSpecial.kind == .counter, dice.chance(0.5), move.startup > 6 {
                    plan.removeAll()
                    press([.down, .special], then: 20)
                } else {
                    plan.removeAll()
                    guardButtons = move.guardType == .low ? [.block, .down] : [.block]
                    guardTicks = expectsJabs ? 24 : max(8, min(36, move.startup + move.active - foe.time + 4))
                    return guardButtons
                }
            }
        }
        // Things in flight.
        for shot in match.projectiles where shot.owner != side && shot.age >= skill.reaction && shot.id != judgedShot {
            let distance = abs(shot.x - me.x) - me.spec.width / 2
            let coming = (me.x - shot.x) * shot.vx > 0 || (shot.flight == .drop && distance < 14)
            guard coming, distance < 46, shot.y < me.spec.height + 30 else { continue }
            judgedShot = shot.id
            if dice.chance(skill.guarding) {
                plan.removeAll()
                if (shot.flight == .straight && dice.chance(0.25)) || (shot.flight == .run && dice.chance(0.5)) {
                    press([.up, away == .left ? .right : .left], then: 14)
                } else {
                    guardButtons = shot.flight == .wave || shot.flight == .run ? [.block, .down] : [.block]
                    guardTicks = 16
                    return guardButtons
                }
            }
        }
        // The opponent's past.
        if let threat = match.echoThreat(to: side), threat.key != judgedEcho {
            judgedEcho = threat.key
            if dice.chance(skill.guarding * 0.75) {
                plan.removeAll()
                guardButtons = threat.low ? [.block, .down] : [.block]
                guardTicks = threat.ticks + 6
                return guardButtons
            }
        }
        return nil
    }

    // MARK: Offence

    private mutating func choose(side: Int, match: Match, toward: Buttons, away: Buttons) {
        let me = match.fighters[side]
        let foe = match.fighters[1 - side]
        let gap = abs(foe.x - me.x) - (me.spec.width + foe.spec.width) / 2

        if match.canEcho(side), let ticks = match.echoWouldConnect(side), ticks < 110, dice.chance(skill.echoSense) {
            press(.echo)
            return
        }
        if me.surge >= 100, superReaches(me.spec.superMove, gap: gap), dice.chance(skill.surgeSense) {
            press(.surge, then: 24)
            return
        }
        if let pickup = match.pickups.first, pickup.y < 60,
           abs(pickup.x - me.x) < abs(pickup.x - foe.x) + 40, dice.chance(0.65) {
            let distance = pickup.x - me.x
            hold(distance > 0 ? .right : .left, max(6, min(60, Int(abs(distance) / me.spec.walk))))
            return
        }
        if foe.stance == .down || foe.stance == .rising {
            if gap > 50 { hold(toward, 14) } else { hold(away, 8) }
            return
        }
        // Anti-air.
        if foe.y > 20, gap < 56, dice.chance(skill.guarding) {
            if me.spec.downSpecial.kind == .rising {
                press([.down, .special], then: 16)
            } else {
                press(.heavy, then: 10)
            }
            return
        }

        // Somebody who is seeing stars does not get away.
        if foe.staggered, foe.stance == .hurt, foe.stun > 12, dice.chance(skill.combos) {
            if gap > me.spec.move(for: .light1).reach { hold(toward, 5) }
            press(.light, then: 6)
            return
        }

        // Weigh what could be done from here, then pick one.
        var options: [(weight: Double, choice: Choice)] = []
        /// How far the quick ones and the long ones go.
        let poke = me.spec.move(for: .light1).reach, long = max(me.spec.move(for: .heavy).reach, me.spec.signature.reach)
        let trapOut = match.projectiles.contains { $0.owner == side && $0.flight == .trap }
        let hurt = me.health < me.maxHealth * 0.85
        let special = usefulness(me.spec.special, gap: gap, hurt: hurt, trapOut: trapOut)
        let down = usefulness(me.spec.downSpecial, gap: gap, hurt: hurt, trapOut: trapOut)
        options.append((special * 0.34, .special))
        options.append((down * 0.26, .downSpecial))
        if gap > 120 {
            options.append((0.34, .approach))
            options.append((0.10, .step))
            options.append((0.08, .jumpIn))
        } else if gap > max(46, poke + 8) {
            options.append((0.26, .approach))
            options.append((0.08, .step))
            options.append((0.14, .jumpAttack))
            options.append((gap < long + 10 ? 0.07 : 0, .heavy))
            options.append((gap < long + 10 ? 0.07 : 0, .signature))
            options.append((0.10, .retreat))
        } else {
            let close = gap < poke
            options.append((close ? 0.30 : 0.06, .chain))
            options.append((close ? 0.16 : 0.04, .low))
            options.append((0.09, .heavy))
            options.append((0.06, .signature))
            options.append((0.07, .sweep))
            options.append((gap < 24 ? (foe.stance == .guarding ? 0.6 : 0.09) : 0, .toss))
            options.append((close ? 0 : 0.14, .approach))
            options.append((0.07, .retreat))
            options.append((0.03, .hop))
            options.append((0.05, .guardUp))
        }
        let ahead: Double = toward == .right ? 1 : -1
        let trapAhead = match.projectiles.contains {
            $0.owner != side && $0.flight == .trap && ($0.x - me.x) * ahead > 0 && abs($0.x - me.x) < 40
        }
        perform(pick(options), toward: toward, away: away, trapAhead: trapAhead && dice.chance(skill.guarding))
    }

    private enum Choice {
        case special, downSpecial, approach, step, retreat, hop, jumpIn, jumpAttack, chain, low, heavy, signature, sweep, toss, guardUp
    }

    private mutating func pick(_ options: [(weight: Double, choice: Choice)]) -> Choice {
        var roll = dice.unit() * options.reduce(0) { $0 + $1.weight }
        for option in options {
            roll -= option.weight
            if roll < 0 { return option.choice }
        }
        return .approach
    }

    private mutating func perform(_ choice: Choice, toward: Buttons, away: Buttons, trapAhead: Bool) {
        switch choice {
        case .special: press(.special, then: 12)
        case .downSpecial: press([.down, .special], then: 12)
        case .approach:
            if trapAhead { press([.up, toward], then: 14) } else { hold(toward, dice.int(8...24)) }
        case .step: trapAhead ? hold(toward, 6) : twice(toward)
        case .retreat: hold(away, dice.int(8...18))
        case .hop: twice(away)
        case .signature: press([toward, .heavy], then: 10)
        case .jumpIn: press([.up, toward], then: 14)
        case .jumpAttack:
            press([.up, toward], then: 13)
            press(dice.chance(0.3) ? .light : dice.chance(skill.combos * 0.4) ? .special : .heavy, then: 12)
        case .chain:
            // Whether more follows is decided once it has landed.
            press(.light, then: 7)
        case .low:
            press([.down, .light], then: 7)
            if dice.chance(skill.combos) { press([.down, .heavy], then: 10) }
        case .heavy: press(.heavy, then: 6)
        case .sweep: press([.down, .heavy], then: 12)
        case .toss: press([.block, .heavy], then: 6)
        case .guardUp: hold([.block], dice.int(8...18))
        }
    }

    /// How sensible a special is at this distance, from 0 to about 1.
    private func usefulness(_ move: Move, gap: Double, hurt: Bool, trapOut: Bool) -> Double {
        switch move.kind {
        case .shot, .wave: gap > 56 ? 1 : 0.3
        case .lob: gap > 40 && gap < 220 ? 1 : 0.2
        case .boomerang: gap > 40 ? 0.95 : 0.4
        case .pull: gap > 30 && gap < 140 ? 1 : 0.2
        case .rain: gap > 40 ? 0.9 : 0.35
        case .trap: trapOut ? 0 : (gap > 40 ? 0.8 : 0.15)
        case .dash: gap > 20 && gap < 120 ? 1 : 0.1
        case .dive: gap > 30 && gap < 110 ? 0.8 : 0.1
        case .spin: gap < 56 ? 1 : 0.15
        case .flurry: gap < 30 ? 0.95 : 0.05
        case .grab: gap < 16 ? 1.1 : 0
        case .beam: gap < move.reach - 16 ? 0.85 : 0.05
        case .burst: gap < move.reach - 4 ? 0.9 : 0
        case .rising: gap < 18 ? 0.35 : 0
        case .counter: gap < 40 ? 0.2 : 0
        case .warp: gap > 30 ? 0.8 : 0.4
        case .buff: hurt && gap > 70 ? 1.2 : 0
        case .strike, .slam, .airShot: 0.3
        }
    }

    private func superReaches(_ move: Move, gap: Double) -> Bool {
        switch move.kind {
        case .beam: gap < move.reach - 30
        case .rain, .warp: true
        case .wave: gap < 170
        case .burst: gap < move.reach - 6
        case .dash: gap < 90
        case .grab: gap < move.reach - 14
        case .flurry: gap < move.reach + 18
        default: gap < 60
        }
    }
}

private extension Fighter {
    /// Their blow is over, but they are not ready for the next one yet.
    var isPullingBack: Bool {
        guard stance == .attacking, let move else { return false }
        return time >= move.startup + move.active
    }
}

extension Move.Kind {
    /// Attacks that reach the opponent with the attacker's own body or right around it.
    var closesIn: Bool {
        switch self {
        case .strike, .dash, .rising, .dive, .warp, .grab, .flurry, .spin, .beam, .counter, .burst, .slam: true
        case .shot, .lob, .boomerang, .trap, .wave, .rain, .pull, .buff, .airShot: false
        }
    }

    public var isRanged: Bool {
        switch self {
        case .shot, .lob, .boomerang, .wave, .rain, .pull, .airShot: true
        default: false
        }
    }
}

extension Move {
    /// Roughly how far ahead of the body the move can hit, counting movement.
    var reachEstimate: Double {
        switch kind {
        case .dash, .dive: reach + speed * Double(active) * 0.9
        case .flurry, .spin: reach + speed * Double(active) * 0.8
        case .warp: 200
        default: reach
        }
    }
}
