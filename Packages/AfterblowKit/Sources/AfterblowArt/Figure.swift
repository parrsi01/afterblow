import AfterblowEngine

/// Layers from the back of a figure to its front. Parts two or more apart get a line
/// drawn between them.
enum Z {
    static let cape = 0
    static let backItem = 1
    static let backArm = 2
    static let backLeg = 4
    static let torso = 6
    static let torsoTrim = 7
    static let frontLeg = 8
    static let skirt = 10
    static let neck = 10
    static let head = 12
    static let face = 13
    static let hair = 14
    static let hat = 16
    static let frontArm = 18
    static let frontItem = 20
}

/// One figure being put together on the drawing buffer.
struct Figure {
    var art: Sculpt
    let look: Look
    let pose: Pose
    let body: Skeleton
    let skin: Int
    let top: Int
    let sleeve: Int
    let pants: Int
    let shoe: Int
    let hand: Int
    let hair: Int
    let eye: Int
    let white: Int
    let dark: Int

    init(look: Look, pose: Pose, art: Sculpt) {
        var art = art
        self.look = look
        self.pose = pose
        body = Skeleton(pose: pose, look: look)
        skin = art.paint(look.skin)
        top = art.paint(look.top)
        sleeve = art.paint(look.sleeveColor ?? look.top)
        pants = art.paint(look.legColor)
        shoe = art.paint(look.shoes)
        hand = look.gloves.map { art.paint($0) } ?? skin
        hair = art.paint(look.hairColor)
        eye = art.paint(look.eyes, flat: true)
        white = art.paint(0xF4F1FF, flat: true)
        dark = art.paint(0x241A2C, flat: true)
        self.art = art
    }

    var scale: Double { look.height * pose.stretch }
    /// Things worn on the head, or growing from it, are sized with it.
    var hs: Double { look.headSize * look.height }
    var isDetailed: Bool { art.scale >= 2 }

    /// A point near the head, in the head's own axes.
    func head(_ forward: Double, _ up: Double) -> V {
        body.head + (body.headForward * forward + body.headUp * up) * (look.headSize * look.height)
    }

    /// A point on the upper body: `up` from the hips, `forward` from the spine.
    func trunk(_ up: Double, _ forward: Double = 0) -> V {
        body.hip + body.up * (up * scale) + body.forward * (forward * look.bulk)
    }

    /// Loose cloth and hair trail behind a moving body.
    var trail: V { V(-pose.flow * 6, pose.flow * 2.5) }

    // MARK: The body

    mutating func drawBody() {
        arm(front: false)
        leg(front: false)
        torso()
        leg(front: true)
        neck()
        face()
        hairstyle()
        arm(front: true)
    }

    mutating func leg(front: Bool) {
        let z = front ? Z.frontLeg : Z.backLeg
        let tone = front ? 0 : -1
        let hip = front ? body.hipF : body.hipB
        let knee = front ? body.kneeF : body.kneeB
        let ankle = front ? body.ankleF : body.ankleB
        let toe = front ? body.toeF : body.toeB
        let b = look.bulk
        switch look.legs {
        case .baggy:
            art.capsule(hip, knee, 5.8 * b, 4.9 * b, pants, z, tone: tone)
            art.capsule(knee, ankle, 4.8 * b, 3.9 * b, pants, z, tone: tone)
            art.capsule(ankle + (knee - ankle).unit * 3.4, ankle + (knee - ankle).unit * 1.2, 3.6 * b, 3.3 * b, pants, z, tone: tone - 1)
        case .shorts:
            let cut = hip.mixed(knee, 0.78)
            art.capsule(hip, knee, 4.6 * b, 3.5 * b, skin, z, tone: tone)
            art.capsule(hip, cut, 5.6 * b, 4.6 * b, pants, z, tone: tone)
            art.capsule(knee, ankle, 3.5 * b, 2.4 * b, skin, z, tone: tone)
        default:
            art.capsule(hip, knee, 5.0 * b, 3.8 * b, pants, z, tone: tone)
            art.capsule(knee, ankle, 3.8 * b, 2.7 * b, pants, z, tone: tone)
        }
        if look.boots {
            art.capsule(knee.mixed(ankle, 0.42), ankle, 3.9 * b, 3.3 * b, shoe, z, tone: tone)
            art.capsule(knee.mixed(ankle, 0.40), knee.mixed(ankle, 0.50), 4.3 * b, 4.2 * b, shoe, z, tone: tone + 1)
        }
        let f = look.feet
        art.capsule(ankle + V(0, -0.2), toe, 3.1 * f, 2.3 * f, shoe, z, tone: tone)
        // The sole.
        let under = V(0, -2.2 * f)
        art.seam(ankle + under, toe + V(0, -1.5 * f), dark, z)
    }

    mutating func torso() {
        let z = Z.torso
        let b = look.bulk, s = look.shoulders
        art.ellipse(trunk(2.4), 6.7 * b, 5.8, pants, z, angle: -pose.lean * .pi / 180)
        art.capsule(trunk(5), trunk(13), 5.9 * b, 6.3 * b, top, z)
        art.ellipse(trunk(16.6 , 0.7), 7.5 * s * (0.6 + 0.4 * b), 8.8 * scale, top, z, angle: -pose.lean * .pi / 180)
        if look.belly > 0 {
            art.ellipse(trunk(9.5, 3.2 * look.belly), 6.4 * b + 3.4 * look.belly, 7 * scale + 2 * look.belly, top, z)
        }
        // Belt line.
        art.seam(trunk(5.4, -7), trunk(5.4, 8 + 4 * look.belly), dark, z)
    }

    mutating func neck() {
        art.capsule(body.neck + body.up * -1.5, head(0, -4.5), (3.1 * look.bulk) * hs, 3.0 * hs, skin, Z.neck, tone: -1)
    }

    mutating func arm(front: Bool) {
        let z = front ? Z.frontArm : Z.backArm
        let tone = front ? 0 : -1
        let shoulder = front ? body.shoulderF : body.shoulderB
        let elbow = front ? body.elbowF : body.elbowB
        let hand = front ? body.handF : body.handB
        let open = front ? pose.openF : pose.openB
        let b = look.bulk
        switch look.sleeves {
        case .long:
            art.ellipse(shoulder + V(0, -0.6), 4.4 * b, 4.2 * b, sleeve, z, tone: tone)
            art.capsule(shoulder, elbow, 4.0 * b, 3.2 * b, sleeve, z, tone: tone)
            art.capsule(elbow, hand, 3.2 * b, 2.6 * b, sleeve, z, tone: tone)
            art.capsule(elbow.mixed(hand, 0.80), elbow.mixed(hand, 0.90), 3.0 * b, 3.0 * b, sleeve, z, tone: tone - 1)
        case .rolled:
            art.ellipse(shoulder + V(0, -0.6), 4.4 * b, 4.2 * b, sleeve, z, tone: tone)
            art.capsule(shoulder, elbow, 4.0 * b, 3.4 * b, sleeve, z, tone: tone)
            art.capsule(elbow, hand, 3.1 * b, 2.3 * b, skin, z, tone: tone)
            art.capsule(elbow, elbow.mixed(hand, 0.18), 3.7 * b, 3.6 * b, sleeve, z, tone: tone + 1)
        case .short:
            art.capsule(shoulder, elbow, 3.6 * b, 2.9 * b, skin, z, tone: tone)
            art.capsule(shoulder, shoulder.mixed(elbow, 0.55), 4.5 * b, 4.0 * b, sleeve, z, tone: tone)
            art.capsule(elbow, hand, 3.0 * b, 2.2 * b, skin, z, tone: tone)
        case .bare:
            art.ellipse(shoulder + V(0, -0.4), 4.3 * b, 4.1 * b, skin, z, tone: tone)
            art.capsule(shoulder, elbow, 3.7 * b, 2.9 * b, skin, z, tone: tone)
            art.capsule(elbow, hand, 3.1 * b, 2.2 * b, skin, z, tone: tone)
        }
        fist(at: hand, from: elbow, open: open, z: z, tone: tone)
        if look.gloves != nil {
            // A turned-back cuff, so a glove reads as a glove.
            let size = 2.9 * b * look.hands.squareRoot()
            art.capsule(elbow.mixed(hand, 0.70), elbow.mixed(hand, 0.86), size, size, self.hand, z, tone: tone + 1)
        }
    }

    mutating func fist(at point: V, from elbow: V, open: Bool, z: Int, tone: Int) {
        let along = (point - elbow).unit
        let size = look.hands
        let center = point + along * 1.6
        if open {
            art.capsule(point, point + along * 5.0, 2.6 * size, 1.7 * size, hand, z, tone: tone)
            art.capsule(point + along * 1.0, point + along * 2.4 + along.right * -3.0, 1.3 * size, 1.0 * size, hand, z, tone: tone)
            art.seam(point + along * 2.6, point + along * 5.6, dark, z, tone: 0)
        } else {
            art.ellipse(center, 3.3 * size, 3.1 * size, hand, z, tone: tone)
            // Knuckles.
            art.seam(center + along * 1.2 + along.right * 1.6, center + along * 1.2 - along.right * 1.4, dark, z)
        }
    }

    mutating func face() {
        let hs = look.headSize * look.height
        let angle = -pose.lean * 0.35 * .pi / 180
        art.ellipse(head(-0.4, 0.4), 7.2 * hs, 7.9 * hs, skin, Z.head, angle: angle)
        art.capsule(head(0.6, -3.0), head(3.8, -5.2), 4.5 * hs, 2.3 * hs, skin, Z.head)
        art.ellipse(head(6.3, -1.7), 1.1 * hs, 1.5 * hs, skin, Z.head)
        // Ear.
        art.ellipse(head(-2.4, -1.0), 1.7 * hs, 2.3 * hs, skin, Z.head, tone: -1)
        art.seam(head(-2.4, -0.2), head(-2.0, -1.8), dark, Z.head)
        if isDetailed { detailedFace() } else { smallFace() }
    }

    /// Tall cartoon eyes, a heavy brow and a mouth that reads from across the room.
    private mutating func smallFace() {
        let z = Z.face
        let near = art.project(head(2.0, 0.0)), far = art.project(head(5.4, 0.0))
        let nx = Int(near.x.rounded()), ny = Int(near.y.rounded())
        let fx = max(nx + 3, Int(far.x.rounded()))
        switch pose.face {
        case .hurt:
            for (x, y) in [(-1, -1), (0, 0), (-1, 1)] { art.dot(nx + x, ny + y, eye, z) }
            for (x, y) in [(1, -1), (0, 0), (1, 1)] { art.dot(fx + x, ny + y, eye, z) }
        case .closed:
            for x in [nx - 1, nx, fx] { art.dot(x, ny + 1, dark, z) }
        case .happy:
            for (x, y) in [(nx - 1, 1), (nx, 0), (nx + 1, 1), (fx, 0), (fx + 1, 1)] { art.dot(x, ny + y, dark, z) }
        case .neutral, .fierce:
            for y in -1...1 {
                art.dot(nx - 1, ny + y, white, z)
                art.dot(nx, ny + y, eye, z)
                art.dot(fx, ny + y, eye, z)
            }
            art.dot(nx, ny - 1, white, z)
            let brow = pose.face == .fierce ? [(-2, -4), (-1, -3), (0, -3), (1, -2)] : [(-2, -3), (-1, -3), (0, -3), (1, -3)]
            for (x, y) in brow { art.dot(nx + x, ny + y, hair, z, tone: -2) }
            art.dot(fx, ny - (pose.face == .fierce ? 2 : 3), hair, z, tone: -2)
            art.dot(fx + 1, ny - 3, hair, z, tone: -2)
        }
        let mouth = art.project(head(3.6, -4.6))
        let mx = Int(mouth.x.rounded()), my = Int(mouth.y.rounded())
        switch pose.face {
        case .hurt:
            for (x, y) in [(0, 0), (1, 0), (0, 1), (1, 1)] { art.dot(mx + x, my + y, dark, z) }
        case .happy:
            for x in -1...1 { art.dot(mx + x, my, white, z) }
            for x in 0...1 { art.dot(mx + x, my + 1, dark, z) }
            art.dot(mx - 2, my - 1, dark, z)
            art.dot(mx + 2, my - 1, dark, z)
        case .fierce:
            for x in -1...1 {
                art.dot(mx + x, my, white, z)
                art.dot(mx + x, my + 1, dark, z)
            }
        default:
            for x in -1...1 { art.dot(mx + x, my, dark, z) }
        }
    }

    private mutating func detailedFace() {
        let z = Z.face
        for (index, x) in [1.2, 5.2].enumerated() {
            let narrow = index == 1 ? 0.8 : 1.0
            switch pose.face {
            case .hurt, .closed, .happy:
                art.capsule(head(x - 1.4, 0.0), head(x, 0.7), 0.5 * hs, 0.5 * hs, eye, z)
                art.capsule(head(x, 0.7), head(x + 1.4 * narrow, 0.0), 0.5 * hs, 0.5 * hs, eye, z)
            case .neutral, .fierce:
                art.ellipse(head(x, -0.3), (1.7 * narrow) * hs, 1.45 * hs, white, z)
                art.ellipse(head(x + 0.45, -0.45), (1.0 * narrow) * hs, 1.35 * hs, eye, z)
                art.ellipse(head(x + 0.75, 0.05), 0.38 * hs, 0.38 * hs, white, z)
                art.capsule(head(x - 1.7, 1.15), head(x + 1.6 * narrow, 1.05), 0.42 * hs, 0.36 * hs, dark, z)
            }
            let inner = pose.face == .fierce ? 1.8 : 3.1
            let outer = pose.face == .fierce ? 3.6 : 3.0
            art.capsule(head(x - 1.8, outer), head(x + 1.5 * narrow, inner), 0.55 * hs, 0.4 * hs, hair, z, tone: -1)
        }
        art.capsule(head(5.8, -1.0), head(6.4, -2.4), 0.3 * hs, 0.3 * hs, skin, z, tone: -1)
        switch pose.face {
        case .hurt:
            art.ellipse(head(3.6, -4.6), 1.6 * hs, 1.4 * hs, dark, z)
        case .happy:
            art.ellipse(head(3.4, -4.3), 2.2 * hs, 1.1 * hs, dark, z)
            art.ellipse(head(3.4, -3.9), 1.8 * hs, 0.45 * hs, white, z)
        case .fierce:
            art.capsule(head(2.0, -4.7), head(4.8, -4.2), 0.45 * hs, 0.45 * hs, dark, z)
        default:
            art.capsule(head(2.2, -4.4), head(4.8, -4.4), 0.4 * hs, 0.4 * hs, dark, z)
        }
    }

    // MARK: Hair

    private mutating func crown(_ z: Int, lift: Double = 0) {
        let hs = look.headSize * look.height
        art.ellipse(head(-1.8, 5.2 + lift), 7.4 * hs, 4.2 * hs, hair, z)

        art.capsule(head(-5.2, 3.2), head(-6.0, -1.6), 3.2 * hs, 2.0 * hs, hair, z)
    }

    private mutating func fringe(_ z: Int) {
        let hs = look.headSize * look.height
        art.capsule(head(-1.0, 7.4), head(5.6, 4.6), 2.7 * hs, 1.3 * hs, hair, z)
        art.capsule(head(2.0, 6.6), head(6.8, 3.2), 1.5 * hs, 0.6 * hs, hair, z)
    }

    mutating func hairstyle() {
        let z = Z.hair
        let hs = look.headSize * look.height
        let t = trail
        switch look.hair {
        case .none:
            break
        case .crop:
            crown(z)
            art.capsule(head(-1.0, 7.0), head(5.0, 5.4), 2.3 * hs, 1.1 * hs, hair, z)
        case .bob:
            crown(z)
            fringe(z)
            art.ellipse(head(-4.6, -1.8), 4.6 * hs, 6.4 * hs, hair, z)
            art.capsule(head(-4.0, -5.0), head(-6.4, -7.6) + t * 0.4, 3.4 * hs, 1.2 * hs, hair, z)
        case .long:
            crown(z)
            fringe(z)
            art.capsule(head(-4.4, 1.0), head(-7.0, -11.0) + t * 0.8, 4.8 * hs, 3.4 * hs, hair, Z.cape)
            art.capsule(head(-7.0, -11.0) + t * 0.8, head(-8.0, -19.0) + t * 1.5, 3.4 * hs, 1.0 * hs, hair, Z.cape)
            art.capsule(head(-3.4, 0.0), head(-4.6, -8.0) + t * 0.3, 2.8 * hs, 1.4 * hs, hair, z)
        case .ponytail:
            crown(z)
            fringe(z)
            art.ellipse(head(-6.8, 4.2), 2.4 * hs, 2.6 * hs, top, z, tone: 1)
            art.capsule(head(-7.8, 3.8), head(-12.4, -1.0) + t, 3.3 * hs, 3.0 * hs, hair, Z.cape)
            art.capsule(head(-12.4, -1.0) + t, head(-12.6, -10.0) + t * 1.7, 3.0 * hs, 0.8 * hs, hair, Z.cape)
        case .bun:
            crown(z)
            art.capsule(head(-1.0, 7.2), head(5.2, 5.0), 2.2 * hs, 1.0 * hs, hair, z)
            art.ellipse(head(-5.2, 7.8), 3.9 * hs, 3.6 * hs, hair, z, tone: 0)
            art.seam(head(-7.0, 8.0), head(-3.6, 7.2), dark, z)
        case .mohawk:
            art.capsule(head(-5.0, 3.0), head(3.0, 7.0), 2.2 * hs, 2.0 * hs, hair, z, tone: -2)
            for (i, x) in [-5.5, -2.0, 1.5, 4.6].enumerated() {
                art.capsule(head(x, 5.4), head(x - 1.8 - Double(3 - i) * 0.5, 13.0 - abs(x) * 0.35), 2.5 * hs, 0.6 * hs, hair, z)
            }
        case .curls:
            let spots: [(Double, Double, Double)] = [
                (-5.4, 4.8, 3.6), (-2.2, 7.6, 3.6), (1.8, 7.8, 3.3), (4.8, 5.8, 2.6), (-7.0, 0.8, 3.4),
                (-6.4, -3.4, 3.0), (-4.0, 1.6, 3.2),
            ]
            for (x, y, r) in spots {
                art.ellipse(head(x, y) + t * (x < -5 ? 0.3 : 0), r * hs, r * hs, hair, z)
            }
        case .braid:
            crown(z)
            fringe(z)
            var at = head(-6.2, -0.5)
            for i in 0..<6 {
                let radius = 2.9 - Double(i) * 0.3
                art.ellipse(at, radius * hs, radius * 1.1 * hs, hair, i < 2 ? z : Z.cape, tone: i % 2 == 0 ? 0 : -1)
                at = at + V(-1.6, -3.4) + t * 0.22
            }
        case .spikes:
            crown(z)
            for (x, y, tx, ty) in [(-5.0, 5.0, -10.0, 8.0), (-2.0, 7.0, -5.0, 12.0), (1.5, 7.0, 1.0, 12.6), (4.4, 6.0, 7.0, 9.0)] {
                art.capsule(head(x, y), head(tx, ty) + t * 0.2, 2.8 * hs, 0.5 * hs, hair, z)
            }
        }
    }
}
