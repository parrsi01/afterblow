import AfterblowEngine

/// One named drawing of a fighter. The same key always gives the same picture.
public struct PoseKey: Sendable, Hashable {
    public enum Action: Sendable, Hashable {
        case idle, walk, crouch, rise, fall, guardHigh, guardLow, hurt, hurtLow, launched, down, getUp
        case victory, defeat
        case jab, cross, finisher, heavy, lowPoke, sweep, airKnee, airKick, toss
        /// Specials, drawn after the kind of move.
        case cast, overarm, lunge, uppercut, dive, spin, rush, aim, parry, burst, cheer, vanish, plant, grab
    }

    public var action: Action
    public var frame: Int

    public init(_ action: Action, _ frame: Int = 0) {
        self.action = action
        self.frame = frame
    }

    public static func count(_ action: Action) -> Int {
        switch action {
        case .idle: 6
        case .walk: 8
        case .crouch, .guardHigh, .guardLow, .hurtLow, .down: 1
        case .rise, .fall, .hurt, .launched, .getUp: 2
        case .victory: 3
        case .defeat: 1
        case .jab, .cross, .finisher, .lowPoke, .airKnee: 3
        case .airKick, .dive: 3
        case .heavy, .sweep, .toss, .cast, .overarm, .lunge, .uppercut, .aim, .burst, .grab, .plant: 4
        case .spin, .rush: 4
        case .parry, .cheer, .vanish: 2
        }
    }

    /// Every drawing a fighter has.
    public static var all: [PoseKey] {
        let actions: [Action] = [
            .idle, .walk, .crouch, .rise, .fall, .guardHigh, .guardLow, .hurt, .hurtLow, .launched, .down, .getUp,
            .victory, .defeat, .jab, .cross, .finisher, .heavy, .lowPoke, .sweep, .airKnee, .airKick, .toss,
            .cast, .overarm, .lunge, .uppercut, .dive, .spin, .rush, .aim, .parry, .burst, .cheer, .vanish,
            .plant, .grab,
        ]
        return actions.flatMap { action in (0..<count(action)).map { PoseKey(action, $0) } }
    }

    // MARK: Which drawing for which moment

    /// The drawing for a fighter's state, from a live fighter or from an echo's record.
    public static func of(
        spec: FighterSpec, stance: Stance, time: Int, slot: MoveSlot?, crouched: Bool, walking: Double,
        rising: Bool
    ) -> PoseKey {
        switch stance {
        case .idle: return PoseKey(.idle, (time / 9) % count(.idle))
        case .walking:
            let step = (time / 6) % count(.walk)
            return PoseKey(.walk, walking < 0 ? (count(.walk) - 1 - step) : step)
        case .crouching: return PoseKey(.crouch)
        case .airborne: return rising ? PoseKey(.rise, time < 6 ? 0 : 1) : PoseKey(.fall, time < 30 ? 0 : 1)
        case .guarding: return PoseKey(crouched ? .guardLow : .guardHigh)
        case .blockstun: return PoseKey(crouched ? .guardLow : .guardHigh)
        case .hurt: return crouched ? PoseKey(.hurtLow) : PoseKey(.hurt, time < 6 ? 0 : 1)
        case .launched: return PoseKey(.launched, time < 14 ? 0 : 1)
        case .down: return PoseKey(.down)
        case .rising: return PoseKey(.getUp, time < 8 ? 0 : 1)
        case .victory: return PoseKey(.victory, time < 10 ? 0 : 1 + (time / 14) % 2)
        case .defeat: return PoseKey(.defeat)
        case .attacking:
            guard let slot else { return PoseKey(.idle) }
            return attack(spec.move(for: slot), slot: slot, time: time)
        }
    }

    /// Splits a move into wind-up, strike and recovery, and picks the drawing for `time`.
    static func attack(_ move: Move, slot: MoveSlot, time: Int) -> PoseKey {
        let action = self.action(for: move, slot: slot)
        let t = time
        let frames = count(action)
        func wind(_ options: [Int]) -> Int {
            options[min(options.count - 1, t * options.count / max(1, move.startup))]
        }
        switch action {
        case .jab, .cross, .finisher, .lowPoke, .airKnee:
            if t < move.startup { return PoseKey(action, 0) }
            if t < move.startup + move.active + 2 { return PoseKey(action, 1) }
            return PoseKey(action, 2)
        case .airKick:
            if t < move.startup { return PoseKey(action, t < move.startup / 2 ? 0 : 1) }
            return PoseKey(action, t < move.startup + move.active ? 2 : 1)
        case .spin:
            if t < move.startup { return PoseKey(action, 3) }
            if t < move.startup + move.active { return PoseKey(action, ((t - move.startup) / 3) % 4) }
            return PoseKey(action, 3)
        case .rush:
            if t < move.startup { return PoseKey(action, 3) }
            if t < move.startup + move.active { return PoseKey(action, ((t - move.startup) / 3) % 3) }
            return PoseKey(action, 3)
        case .dive:
            if t < move.startup { return PoseKey(action, t < move.startup / 2 ? 0 : 1) }
            return PoseKey(action, 2)
        case .parry:
            return PoseKey(action, t < move.startup + move.active ? 0 : 1)
        case .vanish:
            // Fold away, then strike.
            if t < move.startup - 4 { return PoseKey(action, 0) }
            if move.count > 1, t >= move.startup, t < move.startup + move.active {
                return PoseKey(.rush, ((t - move.startup) / 3) % 3)
            }
            return t < move.startup + move.active + 4 ? PoseKey(.cross, 1) : PoseKey(.cross, 2)
        case .cheer:
            return PoseKey(action, t < move.startup ? 0 : 1)
        default:
            // Four drawings: wind up, coil, strike, recover.
            if t < move.startup { return PoseKey(action, wind([0, 1])) }
            if t < move.startup + move.active + (frames > 3 ? 4 : 2) { return PoseKey(action, 2) }
            return PoseKey(action, 3)
        }
    }

    static func action(for move: Move, slot: MoveSlot) -> Action {
        switch slot {
        case .light1: return .jab
        case .light2: return .cross
        case .light3: return .finisher
        case .heavy: return .heavy
        case .crouchLight: return .lowPoke
        case .sweep: return .sweep
        case .airLight: return .airKnee
        case .airHeavy: return .airKick
        case .toss: return .toss
        case .special, .downSpecial, .superMove:
            switch move.kind {
            case .shot, .boomerang, .pull: return .cast
            case .lob: return .overarm
            case .trap: return .plant
            case .wave: return .plant
            case .rain: return .burst
            case .dash: return .lunge
            case .rising: return .uppercut
            case .dive: return .dive
            case .spin: return .spin
            case .flurry: return .rush
            case .grab: return .grab
            case .beam: return .aim
            case .counter: return .parry
            case .burst: return .burst
            case .warp: return .vanish
            case .buff: return .cheer
            case .strike: return .heavy
            }
        }
    }
}
