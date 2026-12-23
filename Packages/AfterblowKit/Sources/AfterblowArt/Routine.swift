import AfterblowEngine

/// A fighter going through some moves on the spot, at the speed of a real fight, for the
/// menus.
public struct Routine: Sendable, Hashable {
    public enum Act: Sendable, Hashable {
        /// Breathing for this many ticks.
        case stand(Int)
        case move(MoveSlot)
        case win

        func length(_ spec: FighterSpec) -> Int {
            switch self {
            case .stand(let ticks): ticks
            case .move(let slot): spec.move(for: slot).total
            case .win: 130
            }
        }
    }

    public let fighter: FighterID
    public let acts: [Act]

    public init(_ fighter: FighterID, _ acts: [Act] = [.stand(56)]) {
        self.fighter = fighter
        self.acts = acts.isEmpty ? [.stand(56)] : acts
    }

    /// Every punch, kick and special one after the other.
    public static func everything(_ fighter: FighterID) -> Routine {
        Routine(fighter, [
            .stand(112), .move(.light1), .move(.light2), .move(.light3), .stand(56), .move(.heavy), .stand(56),
            .move(.special), .stand(84), .move(.sweep), .stand(56), .move(.downSpecial), .stand(84), .win,
        ])
    }

    /// Two of them showing what they can do, one after the other, again and again. The second
    /// has to start this many ticks after the first.
    public static func turns(_ first: FighterID, _ second: FighterID) -> (first: Routine, second: Routine, delay: Int) {
        let show: [Act] = [
            .move(.light1), .move(.light2), .move(.light3), .stand(56), .move(.heavy), .stand(56), .move(.special), .stand(56),
        ]
        let a = Routine(first, show).length, b = Routine(second, show).length
        return (Routine(first, show + [.stand(b)]), Routine(second, show + [.stand(a)]), a)
    }

    /// Ticks until it starts again.
    public var length: Int { acts.reduce(0) { $0 + $1.length(fighter.spec) } }

    public func pose(at tick: Int) -> PoseKey {
        let spec = fighter.spec
        var left = max(0, tick) % max(1, length)
        for act in acts {
            let length = act.length(spec)
            guard left >= length else {
                switch act {
                case .stand: return PoseKey(.idle, left / 7 % 8)
                case .move(let slot): return PoseKey.attack(spec, slot, time: left, landed: false, riposte: false)
                case .win: return PoseKey.victory(left)
                }
            }
            left -= length
        }
        return PoseKey(.idle)
    }
}
