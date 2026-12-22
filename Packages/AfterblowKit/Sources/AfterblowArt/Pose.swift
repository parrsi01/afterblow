public enum FaceExpression: Sendable, Equatable {
    case neutral, fierce, hurt, happy, closed
}

/// Where the body is. Everything is measured for a figure about eighty units tall,
/// facing right, with (0, 0) on the floor between the feet.
public struct Pose: Sendable, Equatable {
    /// Middle of the hips.
    public var hip = V(0, 37)
    /// Tilt of the upper body in degrees, forwards positive.
    public var lean = 7.0
    /// Extra movement of the head.
    public var head = V(0, 0)
    /// Front hand, from the front shoulder.
    public var handF = V(13, -7)
    /// Back hand, from the back shoulder.
    public var handB = V(9, -3)
    public var footF = V(12, 3)
    public var footB = V(-11, 3)
    /// Elbows point down unless this is set, then they point up and out.
    public var elbowFUp = false
    public var elbowBUp = false
    public var openF = false
    public var openB = false
    public var face = FaceExpression.neutral
    /// Turned away from the viewer, as in the middle of a spin.
    public var turned = false
    /// How far loose things such as scarves and coat tails trail behind.
    public var flow = 0.3
    /// Drawn a little squashed (below 1) or stretched (above 1).
    public var stretch = 1.0
    /// Motion streak behind a fast hand or foot.
    public var smear: Smear = .none

    public enum Smear: Sendable, Equatable {
        case none, frontHand, backHand, frontFoot
    }

    public init() {}

    /// Halfway poses for walking and recovering.
    func mixed(_ other: Pose, _ t: Double) -> Pose {
        var pose = t < 0.5 ? self : other
        pose.hip = hip.mixed(other.hip, t)
        pose.lean = lean + (other.lean - lean) * t
        pose.head = head.mixed(other.head, t)
        pose.handF = handF.mixed(other.handF, t)
        pose.handB = handB.mixed(other.handB, t)
        pose.footF = footF.mixed(other.footF, t)
        pose.footB = footB.mixed(other.footB, t)
        pose.flow = flow + (other.flow - flow) * t
        pose.stretch = stretch + (other.stretch - stretch) * t
        return pose
    }

    func with(_ change: (inout Pose) -> Void) -> Pose {
        var pose = self
        change(&pose)
        return pose
    }
}

/// The joints that follow from a pose for one particular body.
struct Skeleton {
    var hip = V(0, 0), chest = V(0, 0), neck = V(0, 0), head = V(0, 0)
    var up = V(0, 1), forward = V(1, 0)
    var headUp = V(0, 1), headForward = V(1, 0)
    var shoulderF = V(0, 0), shoulderB = V(0, 0), elbowF = V(0, 0), elbowB = V(0, 0), handF = V(0, 0), handB = V(0, 0)
    var hipF = V(0, 0), hipB = V(0, 0), kneeF = V(0, 0), kneeB = V(0, 0), ankleF = V(0, 0), ankleB = V(0, 0)
    var toeF = V(0, 0), toeB = V(0, 0)

    init(pose: Pose, look: Look) {
        let tall = look.height * pose.stretch
        let wide = 1 / max(0.8, pose.stretch).squareRoot()
        let lean = pose.lean * Double.pi / 180
        up = V(sine(lean), cosine(lean))
        forward = up.right
        hip = V(pose.hip.x * tall, pose.hip.y * tall)
        chest = hip + up * (15 * tall)
        neck = hip + up * (23.5 * tall)
        let headLean = lean * 0.35
        headUp = V(sine(headLean), cosine(headLean))
        headForward = headUp.right
        head = neck + headUp * (6.8 * tall * look.headSize) + V(pose.head.x, pose.head.y) * tall
        let shoulder = 5.2 * look.shoulders * wide
        shoulderF = hip + up * (19.6 * tall) + forward * (shoulder * 0.62)
        shoulderB = hip + up * (20.8 * tall) - forward * (shoulder * 1.02)
        hipF = hip + forward * (3.0 * look.bulk)
        hipB = hip - forward * (3.4 * look.bulk)

        let upper = 13.5 * tall * look.reach, fore = 13.0 * tall * look.reach
        let thigh = 20.0 * tall, shin = 19.0 * tall
        (elbowF, handF) = Skeleton.bend(
            from: shoulderF, to: shoulderF + pose.handF * tall, upper, fore,
            toward: pose.elbowFUp ? V(-0.4, 1) : V(-0.5, -1))
        (elbowB, handB) = Skeleton.bend(
            from: shoulderB, to: shoulderB + pose.handB * tall, upper, fore,
            toward: pose.elbowBUp ? V(-0.4, 1) : V(-0.7, -1))
        (kneeF, ankleF) = Skeleton.bend(from: hipF, to: V(pose.footF.x * tall, pose.footF.y * tall), thigh, shin, toward: V(1, 0.35))
        (kneeB, ankleB) = Skeleton.bend(from: hipB, to: V(pose.footB.x * tall, pose.footB.y * tall), thigh, shin, toward: V(1, 0.35))
        toeF = Skeleton.toe(ankle: ankleF, knee: kneeF, size: look.feet)
        toeB = Skeleton.toe(ankle: ankleB, knee: kneeB, size: look.feet)
    }

    /// Where the knee or elbow goes so that a two part limb reaches its target.
    static func bend(from root: V, to target: V, _ a: Double, _ b: Double, toward: V) -> (V, V) {
        let delta = target - root
        let length = max(abs(a - b) + 0.5, min(a + b - 0.01, delta.length))
        let direction = delta.unit
        let end = root + direction * length
        let along = (a * a + length * length - b * b) / (2 * length)
        let out = max(0, a * a - along * along).squareRoot()
        var side = direction.right
        if side.dot(toward) < 0 { side = side * -1 }
        return (root + direction * along + side * out, end)
    }

    /// Feet lie flat on the floor and point with the shin in the air.
    static func toe(ankle: V, knee: V, size: Double) -> V {
        if ankle.y < 6 { return ankle + V(7.6 * size, -1.2) }
        let shin = (ankle - knee).unit
        var pointing = shin.right * -1
        if pointing.x < 0, shin.y < 0 { pointing = shin.right }
        return ankle + (pointing * 0.8 + shin * 0.6).unit * (7.6 * size)
    }
}
