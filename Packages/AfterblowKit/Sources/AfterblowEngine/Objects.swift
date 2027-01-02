/// One moment at which something can connect.
public struct Hit: Sendable, Equatable {
    public internal(set) var box: Box
    /// The same key never hits the same fighter twice.
    var key: Int
    public internal(set) var damage: Double
    var guardType: Guard
    var push: Double
    var launch: Double
    var hitstun: Int
    var blockstun: Int
    var knockdown: Bool
    /// Specials take a little health through a guard.
    var chips: Bool
    /// +1 if the attack travels right.
    var direction: Double
    var heavy: Bool
    var isThrow = false
    /// Drags the victim to the attacker instead of away.
    var pulls = false
    /// Strikes on both sides, and pushes away from its middle whichever way the attacker faces.
    var isAround = false
    /// Leaves them dizzy on their feet, once in a combo.
    var staggers = false
    /// Which move this came from.
    public internal(set) var slot = MoveSlot.light1
}

/// How a launched thing moves.
public enum Flight: Sendable, Equatable {
    case straight, arc, returning, trap, wave, drop, pull
    /// Along the floor on legs of its own, and on after it has run into somebody.
    case run
    /// Slanting down from somebody in the air.
    case slant
}

public struct Projectile: Sendable, Equatable, Identifiable {
    public internal(set) var id: Int
    public internal(set) var flight: Flight
    public internal(set) var visual: Visual
    public internal(set) var owner: Int
    public internal(set) var x: Double
    public internal(set) var y: Double
    public internal(set) var vx: Double
    public internal(set) var vy: Double
    public internal(set) var width: Double
    public internal(set) var height: Double
    public internal(set) var age = 0
    var life: Int
    var delay = 0
    var hit: Hit
    var hitsLeft = 1
    /// Where a falling thing lands relative to the opponent, picked when it is let go.
    var aim = 0.0
    /// Fired by an echo: drawn as a ghost.
    public internal(set) var fromEcho = false

    public var box: Box { .centred(x: x, bottom: y, width: width, height: height) }
    /// Waiting to fall, or a trap that has not armed yet.
    public var isArmed: Bool { delay == 0 && (flight != .trap || age > 18) }
}

/// Where a fighter was and what they did during one tick.
public struct Snapshot: Sendable, Equatable {
    public internal(set) var x: Double
    public internal(set) var y: Double
    /// Upward speed, to tell rising from falling.
    public internal(set) var vy: Double
    public internal(set) var facing: Double
    public internal(set) var stance: Stance
    public internal(set) var slot: MoveSlot?
    public internal(set) var time: Int
    public internal(set) var crouched: Bool
    public internal(set) var walking: Double
    /// Ticks until a hurt or guarding body recovers.
    public internal(set) var stun: Int
    /// The last blow taken was a heavy one.
    public internal(set) var jolted: Bool
    /// The attack has touched somebody.
    public internal(set) var landed: Bool
    /// Striking back after a counter stance was hit.
    public internal(set) var riposte: Bool
    /// Out of health.
    public internal(set) var beaten: Bool
    var hit: Hit?
    var spawns: [Projectile]
}

/// The last three seconds of one fighter, oldest first.
struct History: Sendable {
    private var items: [Snapshot] = []
    private var head = 0

    var count: Int { items.count }

    mutating func push(_ snapshot: Snapshot) {
        if items.count < Arena.echoTicks {
            items.append(snapshot)
        } else {
            items[head] = snapshot
            head = (head + 1) % items.count
        }
    }

    /// 0 is the oldest.
    subscript(index: Int) -> Snapshot { items[(head + index) % items.count] }

    var ordered: [Snapshot] { (0..<count).map { self[$0] } }

    mutating func clear() {
        items.removeAll(keepingCapacity: true)
        head = 0
    }
}

/// A fighter's past, walking through the arena once more.
public struct Echo: Sendable, Equatable {
    /// Whom it fights for.
    public let owner: Int
    /// Whose past it is. Not the owner's after a Borrowed Echo.
    public let body: Int
    let frames: [Snapshot]
    public internal(set) var index = -1
    var repeatsLeft: Int
    var generation = 0

    public var pose: Snapshot { frames[max(0, min(index, frames.count - 1))] }
    public var ticksLeft: Int { (frames.count - index) + repeatsLeft * frames.count }
}

public enum PickupKind: String, Sendable, CaseIterable {
    case mend, overdrive, quicksilver, bulwark, doubleEcho, surgeSpark
    case warmBun, springHeels, thistleCoat, slowHour, borrowedEcho, millCat

    public var title: String {
        switch self {
        case .mend: "Mend"
        case .overdrive: "Overdrive"
        case .quicksilver: "Quicksilver"
        case .bulwark: "Bulwark"
        case .doubleEcho: "Double Take"
        case .surgeSpark: "Surge Spark"
        case .warmBun: "Warm Bun"
        case .springHeels: "Spring Heels"
        case .thistleCoat: "Thistle Coat"
        case .slowHour: "Slow Hour"
        case .borrowedEcho: "Borrowed Time"
        case .millCat: "Mill Cat"
        }
    }

    /// What it does for whoever has taken it. Shown the moment they do.
    public var summary: String {
        switch self {
        case .mend: "Some of your health back"
        case .overdrive: "You hit harder"
        case .quicksilver: "You move faster"
        case .bulwark: "You take less damage"
        case .doubleEcho: "Your afterblow plays twice"
        case .surgeSpark: "Most of a surge"
        case .warmBun: "Heals you until you get hit"
        case .springHeels: "Jump again in the air"
        case .thistleCoat: "Hitting you hurts"
        case .slowHour: "Your rival is slow"
        case .borrowedEcho: "Your afterblow is your rival's"
        case .millCat: "Here comes the cat"
        }
    }
}

public struct Pickup: Sendable, Equatable {
    public let kind: PickupKind
    public internal(set) var x: Double
    public internal(set) var y: Double
    public internal(set) var age = 0

    public var box: Box { .centred(x: x, bottom: y, width: 18, height: 20) }
}

/// What happened during a tick, for sound, effects and statistics.
public enum FightEvent: Sendable, Equatable {
    case roundStart(Int)
    case fight
    case attack(side: Int, slot: MoveSlot)
    case special(side: Int, name: String)
    case surge(side: Int, name: String)
    /// A surge has landed, and is over.
    case cinema(side: Int)
    case cinemaEnded(side: Int)
    /// A quick step closer, or back.
    case step(side: Int, forward: Bool)
    case jump(side: Int)
    case land(side: Int)
    case hit(victim: Int, x: Double, y: Double, damage: Double, heavy: Bool, fromEcho: Bool, slot: MoveSlot)
    case blocked(victim: Int, x: Double, y: Double)
    case countered(side: Int)
    case knockdown(side: Int)
    case launch(visual: Visual, side: Int)
    case clash(x: Double, y: Double)
    case warp(side: Int, x: Double, y: Double)
    case heal(side: Int)
    case echo(side: Int)
    case echoEnded(side: Int)
    case denied(side: Int)
    case pickupAppeared(PickupKind)
    case pickup(side: Int, kind: PickupKind)
    /// What was brought along comes out when it is needed most. The pickup itself follows.
    case lunchBox(side: Int, kind: PickupKind)
    /// Hurt by the thistles of whoever they have just hit.
    case stung(side: Int, x: Double, y: Double, damage: Double)
    case knockedOut(side: Int)
    case timeUp
    case roundEnd(winner: Int?)
    case matchEnd(winner: Int)
}
