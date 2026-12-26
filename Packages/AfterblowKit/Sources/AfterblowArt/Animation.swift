import AfterblowEngine

/// One named drawing of a fighter. The same key always gives the same picture.
public struct PoseKey: Sendable, Hashable {
    public enum Action: String, Sendable, Hashable, CaseIterable {
        case idle, walk, crouch, rise, fall, guardHigh, guardLow
        /// Taking a light blow, a heavy one, and one while crouching.
        case hurt, jolt, hurtLow
        case launched, down, getUp, victory, defeat
        case jab, cross, finisher, heavy, lowPoke, sweep, airKnee, airKick, toss
        case special, downSpecial, superMove
        /// The blow with the tool of the trade, and quick steps closer and back.
        case signature, step, hop

        init(_ slot: MoveSlot) {
            self = switch slot {
            case .light1: .jab
            case .light2: .cross
            case .light3: .finisher
            case .heavy: .heavy
            case .crouchLight: .lowPoke
            case .sweep: .sweep
            case .airLight: .airKnee
            // Whatever SPECIAL does in the air, it starts as a kick.
            case .airHeavy, .airSpecial: .airKick
            case .toss: .toss
            case .special: .special
            case .downSpecial: .downSpecial
            case .superMove: .superMove
            case .signature: .signature
            }
        }

        var slot: MoveSlot? { MoveSlot.allCases.first { Action($0) == self } }
    }

    public var action: Action
    public var frame: Int

    public init(_ action: Action, _ frame: Int = 0) {
        self.action = action
        self.frame = frame
    }

    // MARK: How many drawings there are

    /// Drawings of one attack: winding up, striking, and settling back.
    struct Parts: Equatable {
        let wind: Int, strike: Int, settle: Int
        var total: Int { wind + strike + settle }

        init(_ wind: Int, _ strike: Int, _ settle: Int) {
            self.wind = wind
            self.strike = strike
            self.settle = settle
        }
    }

    /// `Tools/Blender/acts.py` draws exactly these; a test compares them with the files.
    static func parts(_ slot: MoveSlot, _ kind: Move.Kind) -> Parts {
        switch slot {
        case .light1, .light2: return Parts(2, 2, 4)
        case .light3: return Parts(3, 3, 5)
        case .heavy: return Parts(4, 3, 6)
        case .crouchLight: return Parts(2, 2, 3)
        case .sweep: return Parts(4, 3, 5)
        case .airLight: return Parts(2, 2, 2)
        case .airHeavy: return Parts(3, 2, 3)
        case .toss: return Parts(2, 4, 5)
        case .signature: return Parts(4, 3, 6)
        case .airSpecial: return Parts(3, 2, 3)
        case .special, .downSpecial, .superMove: break
        }
        return switch kind {
        case .shot, .boomerang, .pull, .wave: Parts(4, 2, 5)
        case .lob: Parts(5, 2, 5)
        case .trap: Parts(4, 2, 4)
        case .rain, .burst, .warp, .beam: Parts(4, 3, 4)
        case .dash: Parts(3, 3, 5)
        case .rising: Parts(2, 5, 4)
        case .dive: Parts(3, 2, 3)
        case .spin: Parts(3, 8, 3)
        case .flurry: Parts(2, 9, 4)
        case .grab: Parts(3, 4, 6)
        case .counter: Parts(2, 2, 3)
        case .buff: Parts(4, 3, 3)
        case .strike: Parts(4, 3, 6)
        case .slam, .airShot: Parts(3, 2, 3)
        }
    }

    public static func count(_ action: Action, for spec: FighterSpec) -> Int {
        if let slot = action.slot { return parts(slot, spec.move(for: slot).kind).total }
        return switch action {
        case .idle, .walk: 8
        case .rise, .hurt, .defeat: 4
        case .jolt, .getUp: 5
        case .launched: 6
        case .victory: 10
        default: 3
        }
    }

    /// Every drawing a fighter has.
    public static func all(for spec: FighterSpec) -> [PoseKey] {
        Action.allCases.flatMap { action in (0..<count(action, for: spec)).map { PoseKey(action, $0) } }
    }

    // MARK: Which drawing for which moment

    /// The drawing for a fighter's state, live or from an echo's record.
    public static func of(_ spec: FighterSpec, _ now: Snapshot) -> PoseKey {
        let time = now.time
        switch now.stance {
        case .idle: return PoseKey(.idle, time / 7 % 8)
        case .walking:
            // One cycle covers as much ground as the drawn stride, so that feet do not slide.
            let speed = spec.walk * (now.walking < 0 ? 0.82 : 1)
            let step = Int(Double(time) * speed / 6.6) % 8
            return PoseKey(.walk, now.walking < 0 ? 7 - step : step)
        case .crouching: return PoseKey(.crouch, time < 2 ? 0 : time < 5 ? 1 : 2)
        case .stepping: return PoseKey(now.walking < 0 ? .hop : .step, time < 3 ? 0 : time < 11 ? 1 : 2)
        case .airborne: return inTheAir(spec, now.vy)
        case .guarding: return PoseKey(now.crouched ? .guardLow : .guardHigh, time < 2 ? 0 : 1)
        case .blockstun: return PoseKey(now.crouched ? .guardLow : .guardHigh, time < 5 ? 2 : 1)
        case .hurt:
            let gone = Double(time) / Double(max(1, time + now.stun))
            if now.crouched { return PoseKey(.hurtLow, time < 3 ? 0 : gone < 0.65 ? 1 : 2) }
            if now.jolted {
                return PoseKey(.jolt, time < 3 ? 0 : time < 7 ? 1 : gone < 0.62 ? 2 : gone < 0.85 ? 3 : 4)
            }
            return PoseKey(.hurt, time < 2 ? 0 : gone < 0.5 ? 1 : gone < 0.8 ? 2 : 3)
        case .launched: return PoseKey(.launched, min(5, time / 4))
        case .down: return lying(time)
        case .rising: return PoseKey(.getUp, min(4, time * 5 / 16))
        case .victory: return victory(time)
        case .defeat:
            if now.beaten { return lying(time) }
            return PoseKey(.defeat, time < 16 ? time / 8 : 2 + (time - 16) / 22 % 2)
        case .attacking:
            guard let slot = now.slot else { return PoseKey(.idle) }
            return attack(spec, slot, time: time, landed: now.landed, riposte: now.riposte)
        }
    }

    /// Six drawings to get there, then the last four over and over.
    static func victory(_ time: Int) -> PoseKey { PoseKey(.victory, time < 36 ? time / 6 : 6 + (time - 36) / 9 % 4) }

    private static func lying(_ time: Int) -> PoseKey { PoseKey(.down, time < 5 ? 0 : time < 9 ? 1 : 2) }

    /// Up and down again by speed, so that every jump plays through whatever its height.
    private static func inTheAir(_ spec: FighterSpec, _ vy: Double) -> PoseKey {
        let share = 1 - vy / max(1, spec.jump)
        if vy > 0 { return PoseKey(.rise, max(0, min(3, Int(share * 4.4)))) }
        return PoseKey(.fall, max(0, min(2, Int((share - 1) * 3.4))))
    }

    /// Splits a move into wind-up, strike and settling, and picks the drawing for `t`.
    static func attack(_ spec: FighterSpec, _ slot: MoveSlot, time t: Int, landed: Bool, riposte: Bool) -> PoseKey {
        let move = spec.move(for: slot)
        if riposte {
            // The blow that answers one caught by a counter stance.
            return blow(.finisher, parts(.light3, .strike), startup: 3, active: 5, total: 26, t)
        }
        let action = Action(slot), parts = parts(slot, move.kind)
        let start = move.startup, end = move.startup + move.active, total = move.total

        func wind(_ until: Int) -> PoseKey { PoseKey(action, spread(t, until, parts.wind)) }
        func strike(_ index: Int) -> PoseKey { PoseKey(action, parts.wind + min(parts.strike - 1, max(0, index))) }
        func settle(from: Int, skipping: Int = 0) -> PoseKey {
            PoseKey(action, parts.wind + parts.strike + skipping + spread(t - from, total - from, parts.settle - skipping))
        }

        switch move.kind {
        case .strike, .shot, .lob, .boomerang, .pull, .trap, .wave, .airShot:
            return blow(action, parts, startup: start, active: move.active, total: total, t)
        case .grab:
            // Whoever has hold of somebody is drawn by `holding`; this is before and after.
            if t < start { return wind(start) }
            if landed { return settle(from: start) }
            return t < end + 3 ? strike(0) : settle(from: end + 3, skipping: 2)
        case .dash:
            if t < start { return wind(start) }
            return t < end ? strike((t - start) * parts.strike / move.active) : settle(from: end)
        case .rising:
            if t < start { return wind(start) }
            return t < end ? strike((t - start) * (parts.strike + 1) / move.active) : settle(from: end)
        case .dive, .slam:
            if t < start { return wind(start) }
            return t < end ? strike((t - start) / 4 % 2) : settle(from: end)
        case .spin:
            if t < start { return wind(start) }
            if t < end {
                // Whole turns, so that the last one ends where the first began.
                let turns = max(1, (move.active + 8) / 16)
                return strike((t - start) * parts.strike * turns / move.active % parts.strike)
            }
            return settle(from: end)
        case .flurry:
            if t < start { return wind(start) }
            // The blow that sends them flying comes last.
            if t < end { return strike(t >= end - 6 ? parts.strike - 1 : (t - start) / 3 % (parts.strike - 1)) }
            return settle(from: end)
        case .beam:
            if t < start { return wind(start) }
            return t < end + 2 ? strike((t - start) / 3 % parts.strike) : settle(from: end + 2)
        case .rain:
            if t < start - 2 { return wind(start - 2) }
            if t < end + 6 { return strike(t < start ? 0 : t < start + 3 ? 1 : 2) }
            return settle(from: end + 6)
        case .burst:
            if t < start { return wind(start) }
            if t < end + 6 { return strike(t < start + 3 ? 0 : 1 + (t - start) / 4 % 2) }
            return settle(from: end + 6)
        case .counter:
            if t < start { return wind(start) }
            return t < end ? strike((t - start) / 10 % 2) : settle(from: end)
        case .buff:
            if t < start { return wind(start) }
            return t < end + 4 ? strike((t - start) / 2) : settle(from: end + 4)
        case .warp:
            // Gone by the time the body changes places, then in the middle of a blow.
            if t < start - 4 { return wind(start - 4) }
            if t < start { return strike((t - start + 4) / 2) }
            if t >= end + 3 { return settle(from: end + 3) }
            guard move.count > 1, t < end else { return strike(2) }
            let within = (t - start) % 6
            return within < 4 ? strike(within) : PoseKey(action, within - 3)
        }
    }

    /// A blow lands on its last strike drawing; the ones before it fly past just before.
    private static func blow(
        _ action: Action, _ parts: Parts, startup: Int, active: Int, total: Int, _ t: Int
    ) -> PoseKey {
        let pace = startup >= 10 ? 2 : 1
        let swing = min(startup - 1, (parts.strike - 1) * pace)
        if t < startup - swing { return PoseKey(action, spread(t, startup - swing, parts.wind)) }
        if t < startup { return PoseKey(action, parts.wind + min(parts.strike - 1, (t - startup + swing) / pace)) }
        // Held a little longer than it hurts, so that the eye catches it.
        let held = startup + active + pace
        if t < held { return PoseKey(action, parts.wind + parts.strike - 1) }
        return PoseKey(action, parts.wind + parts.strike + spread(t - held, total - held, parts.settle))
    }

    /// Which of `count` drawings to show when `length` ticks are shared out evenly.
    private static func spread(_ t: Int, _ length: Int, _ count: Int) -> Int {
        min(count - 1, max(0, t * count / max(1, length)))
    }

    /// The thrower's drawing and the victim's while one has hold of the other, and where
    /// the victim is: units in front of the thrower's middle and above the floor.
    public static func holding(
        _ spec: FighterSpec, _ slot: MoveSlot, progress: Double
    ) -> (thrower: PoseKey, victim: PoseKey, ahead: Double, up: Double) {
        let parts = parts(slot, spec.move(for: slot).kind)
        let p = min(1, max(0, progress))
        let thrower = PoseKey(Action(slot), parts.wind + min(parts.strike - 1, Int(p * Double(parts.strike))))
        // Seized, hoisted, swung over and brought down in front.
        let path: [(at: Double, ahead: Double, up: Double, frame: Int)] = [
            (0.00, 26, 0, 0), (0.25, 23, 4, 0), (0.50, 6, 44, 2), (0.70, 10, 54, 3), (0.88, 28, 30, 4), (1.00, 34, 6, 5),
        ]
        let next = path.firstIndex { $0.at >= p && $0.at > 0 } ?? path.count - 1
        let a = path[next - 1], b = path[next]
        let share = (p - a.at) / (b.at - a.at)
        return (thrower, p < 0.25 ? PoseKey(.hurt, 0) : PoseKey(.launched, a.frame),
                a.ahead + (b.ahead - a.ahead) * share, a.up + (b.up - a.up) * share)
    }
}
