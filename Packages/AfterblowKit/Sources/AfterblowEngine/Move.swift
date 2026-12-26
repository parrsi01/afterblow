/// How a hit has to be blocked.
public enum Guard: Sendable, Equatable {
    /// Standing or crouching.
    case mid
    /// Only standing: attacks from above.
    case high
    /// Only crouching: sweeps and things that travel along the floor.
    case low
    /// Throws.
    case unblockable
}

/// What to draw for a projectile, a trap or a burst.
public enum Visual: String, Sendable, CaseIterable {
    case none
    case parcel, dough, flask, gas, gear, wire, card, spark, meteor, thorns, leaf, soundRing
    case piston, chain, water, kite, coin, lantern, clockHand, hook, net, wave, vines, cat
    case flame, blast, lightBeam, goldBeam, cyanBeam
}

/// One attack: its timing, its reach and what it does. The behaviour is chosen by `kind`.
public struct Move: Sendable, Equatable {
    public enum Kind: Sendable, Equatable {
        /// A punch or kick.
        case strike
        case shot, lob, boomerang, trap, wave, rain, pull
        case dash, rising, dive, warp, grab, flurry, spin, beam, counter, burst, buff
        /// Only from the air: straight down with a jolt all round, or something thrown at the floor.
        case slam, airShot
    }

    public var name: String
    public var kind: Kind
    public var startup: Int
    public var active: Int
    public var recovery: Int
    public var damage: Double
    /// How far past the body the hit goes, or where a trap is placed.
    public var reach: Double
    /// Bottom and top of the hit, measured from the attacker's feet.
    public var low: Double
    public var high: Double
    public var guardType: Guard
    public var push: Double
    /// Upward speed given to the target, or to the attacker for rising and diving moves.
    public var launch: Double
    public var hitstun: Int
    public var blockstun: Int
    public var knockdown: Bool
    /// Speed of the attacker while dashing, or of what is thrown.
    public var speed: Double
    /// Number of hits, or of things thrown.
    public var count: Int
    public var invulnerable: Int
    public var visual: Visual
    /// Drags whoever it hits up to the attacker.
    public var pulls = false
    /// Leaves them reeling on their feet, once in a combo.
    public var staggers = false

    public init(
        _ name: String, _ kind: Kind,
        startup: Int, active: Int, recovery: Int, damage: Double,
        reach: Double = 20, low: Double = 30, high: Double = 70,
        guardType: Guard = .mid, push: Double = 2, launch: Double = 0,
        hitstun: Int = 16, blockstun: Int = 11, knockdown: Bool = false,
        speed: Double = 0, count: Int = 1, invulnerable: Int = 0, visual: Visual = .none
    ) {
        self.name = name
        self.kind = kind
        self.startup = startup
        self.active = active
        self.recovery = recovery
        self.damage = damage
        self.reach = reach
        self.low = low
        self.high = high
        self.guardType = guardType
        self.push = push
        self.launch = launch
        self.hitstun = hitstun
        self.blockstun = blockstun
        self.knockdown = knockdown
        self.speed = speed
        self.count = count
        self.invulnerable = invulnerable
        self.visual = visual
    }

    public var total: Int { startup + active + recovery }

    public func isActive(at time: Int) -> Bool {
        time >= startup && time < startup + active
    }
}

// MARK: Punches, kicks and the throw everyone has

extension Move {
    // How far and how high each of them really goes is in `Reach`: these are the least.
    static let light1 = Move(
        "Jab", .strike, startup: 4, active: 4, recovery: 7, damage: 34,
        reach: 18, low: 48, high: 70, push: 1.2, hitstun: 15, blockstun: 10)
    static let light2 = Move(
        "Cross", .strike, startup: 5, active: 4, recovery: 8, damage: 36,
        reach: 20, low: 46, high: 70, push: 1.4, hitstun: 16, blockstun: 10)
    static let light3 = Move(
        "Finisher", .strike, startup: 7, active: 4, recovery: 16, damage: 54,
        reach: 24, low: 28, high: 72, push: 3.6, hitstun: 22, blockstun: 12)
    static let heavy = Move(
        "Heavy kick", .strike, startup: 11, active: 5, recovery: 17, damage: 96,
        reach: 30, low: 34, high: 76, push: 4, hitstun: 22, blockstun: 15)
    static let crouchLight = Move(
        "Low poke", .strike, startup: 4, active: 4, recovery: 8, damage: 28,
        reach: 20, low: 2, high: 30, guardType: .low, push: 1, hitstun: 14, blockstun: 9)
    static let sweep = Move(
        "Sweep", .strike, startup: 11, active: 5, recovery: 21, damage: 70,
        reach: 32, low: 0, high: 18, guardType: .low, push: 2, launch: 3.2,
        hitstun: 20, blockstun: 14, knockdown: true)
    static let airLight = Move(
        "Air knee", .strike, startup: 4, active: 14, recovery: 6, damage: 40,
        reach: 16, low: 8, high: 48, guardType: .high, push: 1.6, hitstun: 17, blockstun: 11)
    static let airHeavy = Move(
        "Flying kick", .strike, startup: 8, active: 12, recovery: 10, damage: 82,
        reach: 24, low: 0, high: 48, guardType: .high, push: 3, hitstun: 22, blockstun: 14)
    static let toss = Move(
        "Throw", .grab, startup: 5, active: 4, recovery: 21, damage: 112,
        reach: 24, low: 10, high: 70, guardType: .unblockable, push: 3.4, launch: 4.6,
        hitstun: 30, knockdown: true)
}

// MARK: Signature blows

/// What a signature blow does to whoever it lands on.
public enum Signature: Sendable, Equatable {
    /// Up into the air, where more can follow.
    case up
    /// Down to the floor. Guarding low does not help.
    case down
    /// Across half the stage.
    case away
    /// Left standing and dizzy, for as long as it takes to hit them again.
    case dizzy
}

extension Move {
    /// The blow with the tool of the trade. It costs nothing and goes into specials like any other.
    static func signature(_ name: String, _ effect: Signature, damage: Double? = nil, pulls: Bool = false) -> Move {
        var move = Move(name, .strike, startup: 13, active: 5, recovery: 20, damage: 96, reach: 36, low: 20, high: 80, blockstun: 16)
        switch effect {
        case .up: (move.launch, move.push, move.hitstun) = (7.2, 1.2, 28)
        case .down: (move.launch, move.push, move.hitstun, move.knockdown, move.guardType, move.damage) = (2.8, 1.6, 26, true, .high, 112)
        case .away: (move.launch, move.push, move.hitstun, move.knockdown, move.damage) = (3.6, 6.4, 24, true, 104)
        case .dizzy: (move.push, move.hitstun, move.staggers, move.damage) = (0.9, 36, true, 88)
        }
        move.pulls = pulls
        if let damage { move.damage = damage }
        return move
    }

    // SPECIAL in the air. Everybody has one of these.

    /// Feet first and slanting down.
    static func plunge(_ name: String, damage: Double = 74, speed: Double = 3.4) -> Move {
        Move(name, .dive, startup: 7, active: 44, recovery: 11, damage: damage, reach: 26, low: -4, high: 46, guardType: .high,
             push: 2.6, launch: 4.6, hitstun: 22, blockstun: 14, knockdown: true, speed: speed)
    }

    /// Hangs for a moment, then comes straight down so that the floor shakes.
    static func slam(_ name: String, damage: Double = 88) -> Move {
        Move(name, .slam, startup: 10, active: 44, recovery: 16, damage: damage, reach: 16, low: -4, high: 50, guardType: .high,
             push: 3, launch: 4.8, hitstun: 24, blockstun: 16, knockdown: true, speed: 8.6)
    }

    /// Throws something at the floor in front.
    static func airShot(_ name: String, _ visual: Visual, damage: Double = 62, speed: Double = 4) -> Move {
        Move(name, .airShot, startup: 8, active: 2, recovery: 16, damage: damage, low: 14, high: 32, push: 2, launch: 3.2,
             hitstun: 20, blockstun: 12, speed: speed, visual: visual)
    }

    /// What a surge does once it has really hit somebody, all of it together.
    public var impact: Double {
        switch kind {
        case .flurry, .beam, .warp, .spin: damage * Double(count)
        // Not everything that falls would have hit.
        case .rain, .shot: damage * Double(count) * 0.85
        default: damage
        }
    }
}

// MARK: Building special moves

extension Move {
    static func shot(
        _ name: String, _ visual: Visual, damage: Double = 70, speed: Double = 3.6,
        count: Int = 1, startup: Int = 13, recovery: Int = 22
    ) -> Move {
        Move(name, .shot, startup: startup, active: 2, recovery: recovery, damage: damage,
             low: 40, high: 58, push: 2.2, hitstun: 19, blockstun: 13,
             speed: speed, count: count, visual: visual)
    }

    static func lob(_ name: String, _ visual: Visual, damage: Double = 84, speed: Double = 2.4) -> Move {
        Move(name, .lob, startup: 15, active: 2, recovery: 20, damage: damage,
             low: 40, high: 70, push: 2.5, launch: 4.2, hitstun: 22, blockstun: 14,
             knockdown: true, speed: speed, visual: visual)
    }

    static func boomerang(_ name: String, _ visual: Visual, damage: Double = 50, speed: Double = 4.4) -> Move {
        Move(name, .boomerang, startup: 14, active: 2, recovery: 20, damage: damage,
             low: 36, high: 56, push: 2, hitstun: 20, blockstun: 13, speed: speed, visual: visual)
    }

    static func trap(_ name: String, _ visual: Visual, damage: Double = 92, offset: Double = 44) -> Move {
        Move(name, .trap, startup: 14, active: 2, recovery: 18, damage: damage,
             reach: offset, low: 0, high: 16, guardType: .low, push: 1.5, launch: 4.5,
             hitstun: 24, blockstun: 14, knockdown: true, visual: visual)
    }

    static func wave(
        _ name: String, _ visual: Visual, damage: Double = 74, speed: Double = 3,
        both: Bool = false, height: Double = 20, startup: Int = 16, invulnerable: Int = 0
    ) -> Move {
        Move(name, .wave, startup: startup, active: 2, recovery: 24, damage: damage,
             low: 0, high: height, guardType: .low, push: 2.5, launch: 4,
             hitstun: 22, blockstun: 14, knockdown: true, speed: speed, count: both ? 2 : 1,
             invulnerable: invulnerable, visual: visual)
    }

    static func rain(
        _ name: String, _ visual: Visual, damage: Double = 46, count: Int = 3,
        startup: Int = 16, invulnerable: Int = 0
    ) -> Move {
        Move(name, .rain, startup: startup, active: 4, recovery: 20, damage: damage,
             low: 0, high: 90, push: 1.2, hitstun: 20, blockstun: 12,
             speed: 5.2, count: count, invulnerable: invulnerable, visual: visual)
    }

    static func pull(_ name: String, _ visual: Visual, damage: Double = 46, speed: Double = 5) -> Move {
        Move(name, .pull, startup: 12, active: 2, recovery: 24, damage: damage,
             low: 36, high: 58, push: 0, hitstun: 34, blockstun: 14, speed: speed, visual: visual)
    }

    static func dash(_ name: String, damage: Double = 90, speed: Double = 5, low: Double = 24, high: Double = 66) -> Move {
        Move(name, .dash, startup: 9, active: 14, recovery: 18, damage: damage,
             reach: 24, low: low, high: high, push: 4.2, hitstun: 21, blockstun: 13, speed: speed)
    }

    static func rising(_ name: String, damage: Double = 106, launch: Double = 6.8) -> Move {
        Move(name, .rising, startup: 5, active: 16, recovery: 14, damage: damage,
             reach: 24, low: 28, high: 102, push: 1.6, launch: launch, hitstun: 24,
             blockstun: 14, knockdown: true, speed: 1.3, invulnerable: 10)
    }

    static func dive(_ name: String, damage: Double = 92, speed: Double = 3.2) -> Move {
        Move(name, .dive, startup: 12, active: 44, recovery: 10, damage: damage,
             reach: 22, low: -4, high: 44, guardType: .high, push: 3, launch: 6,
             hitstun: 24, blockstun: 15, knockdown: true, speed: speed)
    }

    static func warp(
        _ name: String, damage: Double = 86, count: Int = 1, startup: Int = 18,
        invulnerable: Int = 0
    ) -> Move {
        Move(name, .warp, startup: startup, active: count > 1 ? count * 6 : 4, recovery: 18,
             damage: damage, reach: 26, low: 28, high: 74, push: count > 1 ? 1 : 3,
             hitstun: 22, blockstun: 13, count: count, invulnerable: invulnerable)
    }

    static func grab(_ name: String, damage: Double = 156) -> Move {
        Move(name, .grab, startup: 6, active: 4, recovery: 26, damage: damage,
             reach: 22, low: 10, high: 76, guardType: .unblockable, push: 3, launch: 5.4,
             hitstun: 34, knockdown: true)
    }

    static func flurry(
        _ name: String, damage: Double = 24, count: Int = 5, reach: Double = 26,
        speed: Double = 1, startup: Int = 8, invulnerable: Int = 0
    ) -> Move {
        Move(name, .flurry, startup: startup, active: count * 6, recovery: 18, damage: damage,
             reach: reach, low: 30, high: 74, push: 0.8, hitstun: 15, blockstun: 10,
             speed: speed, count: count, invulnerable: invulnerable)
    }

    static func spin(
        _ name: String, damage: Double = 38, count: Int = 3, speed: Double = 2.2,
        startup: Int = 10, invulnerable: Int = 0
    ) -> Move {
        Move(name, .spin, startup: startup, active: count * 10, recovery: 16, damage: damage,
             reach: 32, low: 8, high: 72, push: 1, hitstun: 18, blockstun: 11,
             speed: speed, count: count, invulnerable: invulnerable)
    }

    static func beam(
        _ name: String, _ visual: Visual, damage: Double = 40, count: Int = 3,
        length: Double = 200, startup: Int = 20, invulnerable: Int = 0
    ) -> Move {
        Move(name, .beam, startup: startup, active: count * 6, recovery: 24, damage: damage,
             reach: length, low: 40, high: 62, push: 1.6, hitstun: 18, blockstun: 11,
             count: count, invulnerable: invulnerable, visual: visual)
    }

    static func counter(_ name: String, damage: Double = 132) -> Move {
        Move(name, .counter, startup: 2, active: 28, recovery: 14, damage: damage,
             reach: 30, low: 20, high: 80, push: 4, launch: 5, hitstun: 26, knockdown: true)
    }

    static func burst(
        _ name: String, _ visual: Visual, damage: Double = 112, radius: Double = 44,
        startup: Int = 12, invulnerable: Int = 0
    ) -> Move {
        Move(name, .burst, startup: startup, active: 8, recovery: 24, damage: damage,
             reach: radius, low: 0, high: 92, push: 4, launch: 5, hitstun: 26,
             blockstun: 16, knockdown: true, invulnerable: invulnerable, visual: visual)
    }

    static func buff(_ name: String, heal: Double, _ visual: Visual) -> Move {
        Move(name, .buff, startup: 14, active: 2, recovery: 14, damage: heal, visual: visual)
    }
}
