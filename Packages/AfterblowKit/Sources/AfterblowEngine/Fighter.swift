public enum MoveSlot: String, Sendable, CaseIterable {
    case light1, light2, light3, heavy, crouchLight, sweep, airLight, airHeavy, toss
    case special, downSpecial, superMove
    /// The blow with the tool of the trade, and SPECIAL in the air.
    case signature, airSpecial

    /// Punches and kicks can be cancelled into specials once they connect.
    public var isNormal: Bool {
        switch self {
        case .light1, .light2, .light3, .heavy, .crouchLight, .sweep, .signature: true
        case .airLight, .airHeavy, .toss, .special, .downSpecial, .superMove, .airSpecial: false
        }
    }

    var isSpecial: Bool { self == .special || self == .downSpecial || self == .airSpecial }
}

public enum Stance: Sendable, Equatable {
    case idle, walking, crouching, airborne
    /// A quick step closer or away: `walking` says which.
    case stepping
    case attacking, guarding, hurt, blockstun, launched, down, rising
    case victory, defeat
}

/// What power-ups have done to a fighter. Numbers are ticks left.
public struct Boosts: Sendable, Equatable {
    public var overdrive = 0
    public var quicksilver = 0
    public var bulwark = 0
    public var doubleEcho = false
    /// Healing, for as long as nobody lands a blow.
    public var warmth = 0
    /// One more jump in the air.
    public var springs = 0
    /// Whoever hits this fighter with their own body gets some of it back.
    public var thistles = 0
    /// At half speed, because the rival has taken a Slow Hour.
    public var slowed = 0
    /// The next echo is the rival's.
    public var borrowedEcho = false

    public static let duration = 480
    /// How long a Slow Hour lasts, which is as long as an echo.
    public static let slowness = 180
    /// What a Warm Bun gives back if nobody disturbs the meal, as a share of the full health.
    static let meal = 0.3
    /// How much of a blow the thistles give back.
    static let sting = 0.3
}

public struct Fighter: Sendable, Equatable {
    public let spec: FighterSpec
    public internal(set) var x = 0.0
    public internal(set) var y = 0.0
    public internal(set) var vx = 0.0
    public internal(set) var vy = 0.0
    /// +1 looking right, -1 looking left.
    public internal(set) var facing = 1.0
    public internal(set) var health: Double
    public let maxHealth: Double
    /// Multiplies the damage this fighter deals. Story mode uses it for harder rivals.
    public let power: Double
    /// What is in their gym bag.
    public let perks: Set<Perk>
    /// 0 to 100. A full bar pays for the super.
    public internal(set) var surge = 0.0
    /// 0 to 100. A full bar pays for an echo.
    public internal(set) var charge = 50.0
    public internal(set) var stance = Stance.idle
    /// Ticks spent in the current stance.
    public internal(set) var time = 0
    public internal(set) var slot: MoveSlot?
    public internal(set) var move: Move?
    public internal(set) var crouched = false
    /// +1 walking forwards, -1 walking backwards.
    public internal(set) var walking = 0.0
    public internal(set) var boosts = Boosts()
    /// Hits taken without recovering in between.
    public internal(set) var comboHits = 0
    public internal(set) var comboDamage = 0.0

    var attackSerial = 0
    var comboSerial = 0
    var connected = false
    var stun = 0
    var knockdown = false
    var juggle = 0
    /// Has been dizzy in this combo already.
    var staggered = false
    /// How far each tick of the wind-up carries the attacker, to get within reach.
    var stride = 0.0
    /// Has used up the jump in the air that Spring Heels allow.
    var sprung = false
    /// Set by heavy blows, for the way the body reacts.
    var jolted = false
    var hitKeys: [Int] = []
    var held: Buttons = []
    var pressedAt = [Int](repeating: -1000, count: 10)
    /// When left and right were last pushed, and whether that was the second time in a row.
    var pushedAt = [-1000, -1000]
    var wantsStep: Buttons = []
    var stepWish = -1000
    var activeHit: Hit?
    var spawned: [Projectile] = []

    public init(spec: FighterSpec, healthScale: Double = 1, power: Double = 1, perks: Set<Perk> = []) {
        self.spec = spec
        self.power = power
        self.perks = perks
        maxHealth = spec.health * healthScale
        health = maxHealth
    }

    /// How fast they walk, with everything that makes a difference.
    var pace: Double { spec.walk * perks.factor(.laces, 1.12) * (boosts.quicksilver > 0 ? 1.45 : 1) }

    /// How long a power-up lasts them.
    var lasting: Int { Int(Double(Boosts.duration) * perks.factor(.pockets, 1.5)) }

    public func move(for slot: MoveSlot) -> Move { spec.move(for: slot) }

    /// What this fighter is doing right now, in the form echoes and drawings use.
    public var snapshot: Snapshot {
        Snapshot(
            x: x, y: y, vy: vy, facing: facing, stance: stance, slot: slot, time: time, crouched: crouched,
            walking: walking, stun: stun, jolted: jolted, landed: connected,
            riposte: slot.map { spec.move(for: $0).kind == .counter && move?.kind == .strike } ?? false,
            beaten: health <= 0, hit: activeHit, spawns: spawned)
    }

    public var isFree: Bool {
        switch stance {
        case .idle, .walking, .crouching, .guarding: true
        default: false
        }
    }

    /// Seeing stars, and wide open.
    public var isDizzy: Bool { staggered && stance == .hurt && y == 0 }

    /// In the air, with one more jump to go.
    public var canLeapAgain: Bool { stance == .airborne && slot == nil && boosts.springs > 0 && !sprung }

    /// Every second tick is lost to somebody who has been slowed down. Never while they
    /// are being hit: a stun of twice the length would be a combo without an end.
    func isWaiting(at tick: Int) -> Bool {
        guard boosts.slowed > 0, tick % 2 == 0 else { return false }
        return isFree || stance == .airborne || stance == .attacking || stance == .stepping
    }

    /// One tick less of everything that wears off.
    mutating func wearOff() {
        func less(_ ticks: inout Int) { if ticks > 0 { ticks -= 1 } }
        less(&boosts.overdrive)
        less(&boosts.quicksilver)
        less(&boosts.bulwark)
        less(&boosts.springs)
        less(&boosts.thistles)
        less(&boosts.slowed)
        if boosts.warmth > 0 {
            boosts.warmth -= 1
            health = min(maxHealth, health + maxHealth * Boosts.meal / Double(Boosts.duration))
        }
    }

    /// The part of the body that can be hit.
    public var hurtbox: Box {
        let width = spec.width
        switch stance {
        case .down:
            return .centred(x: x, bottom: y, width: spec.height * 0.8, height: 16)
        case .airborne, .launched:
            return .centred(x: x, bottom: y + 6, width: width, height: spec.height * 0.82)
        default:
            let low = crouched || stance == .crouching
            return .centred(x: x, bottom: y, width: width, height: spec.height * (low ? 0.64 : 1))
        }
    }

    public var isInvulnerable: Bool {
        switch stance {
        case .down, .rising, .victory, .defeat: true
        case .launched: juggle >= 4
        case .attacking: time < (move?.invulnerable ?? 0)
        default: health <= 0
        }
    }

    public var isCountering: Bool {
        guard stance == .attacking, let move, move.kind == .counter else { return false }
        return move.isActive(at: time)
    }

    // MARK: Input

    static func index(of button: Buttons) -> Int { button.rawValue.trailingZeroBitCount }

    mutating func note(_ buttons: Buttons, at tick: Int) {
        let fresh = buttons.subtracting(held)
        for button in Buttons.taps where fresh.contains(button) {
            pressedAt[Self.index(of: button)] = tick
        }
        for (index, way) in Buttons.ways.enumerated() where fresh.contains(way) && !buttons.contains(Buttons.ways[1 - index]) {
            // Twice within a fifth of a second. Pushing up or down in between is something else.
            if tick - pushedAt[index] <= Self.doubleTap, !buttons.contains(.up), !buttons.contains(.down) {
                (wantsStep, stepWish) = (way, tick)
                pushedAt[index] = -1000
            } else {
                pushedAt[index] = tick
            }
            pushedAt[1 - index] = -1000
        }
        held = buttons
    }

    private static let doubleTap = 13
    static let stepTicks = 15

    /// Was the button pressed recently enough to still count?
    func wants(_ button: Buttons, at tick: Int, within: Int = 9) -> Bool {
        tick - pressedAt[Self.index(of: button)] < within
    }

    mutating func consume(_ button: Buttons) {
        pressedAt[Self.index(of: button)] = -1000
    }
}

extension FighterSpec {
    public func move(for slot: MoveSlot) -> Move {
        switch slot {
        case .light1: blows[0]
        case .light2: blows[1]
        case .light3: blows[2]
        case .heavy: blows[3]
        case .crouchLight: blows[4]
        case .sweep: blows[5]
        case .airLight: blows[6]
        case .airHeavy: blows[7]
        case .toss: blows[8]
        case .special: special
        case .downSpecial: downSpecial
        case .superMove: superMove
        case .signature: signature
        case .airSpecial: airSpecial
        }
    }
}
