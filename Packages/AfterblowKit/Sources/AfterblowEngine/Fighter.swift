public enum MoveSlot: String, Sendable, CaseIterable {
    case light1, light2, light3, heavy, crouchLight, sweep, airLight, airHeavy, toss
    case special, downSpecial, superMove

    /// Punches and kicks can be cancelled into specials once they connect.
    public var isNormal: Bool {
        switch self {
        case .light1, .light2, .light3, .heavy, .crouchLight, .sweep: true
        case .airLight, .airHeavy, .toss, .special, .downSpecial, .superMove: false
        }
    }
}

public enum Stance: Sendable, Equatable {
    case idle, walking, crouching, airborne
    case attacking, guarding, hurt, blockstun, launched, down, rising
    case victory, defeat
}

/// What power-ups have done to a fighter. Numbers are ticks left.
public struct Boosts: Sendable, Equatable {
    public var overdrive = 0
    public var quicksilver = 0
    public var bulwark = 0
    public var doubleEcho = false

    public static let duration = 480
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
    /// Set by heavy blows, for the way the body reacts.
    var jolted = false
    var hitKeys: [Int] = []
    var held: Buttons = []
    var pressedAt = [Int](repeating: -1000, count: 10)
    var activeHit: Hit?
    var spawned: [Projectile] = []

    public init(spec: FighterSpec, healthScale: Double = 1, power: Double = 1) {
        self.spec = spec
        self.power = power
        maxHealth = spec.health * healthScale
        health = maxHealth
    }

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
        held = buttons
    }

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
        case .light1: .light1
        case .light2: .light2
        case .light3: .light3
        case .heavy: .heavy
        case .crouchLight: .crouchLight
        case .sweep: .sweep
        case .airLight: .airLight
        case .airHeavy: .airHeavy
        case .toss: .toss
        case .special: special
        case .downSpecial: downSpecial
        case .superMove: superMove
        }
    }
}
