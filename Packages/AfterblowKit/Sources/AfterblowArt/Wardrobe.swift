import AfterblowEngine

// Pieces of clothing and gear that several fighters share.

extension Figure {
    /// Where the hand is holding something: the grip and the direction it points.
    func grip(front: Bool = true) -> (at: V, along: V) {
        let hand = front ? body.handF : body.handB
        let elbow = front ? body.elbowF : body.elbowB
        let along = (hand - elbow).unit
        return (hand + along * 2.0, along)
    }

    mutating func belt(_ color: UInt32, buckle: UInt32? = nil) {
        let m = art.paint(color)
        let w = 6.6 * look.bulk + 3 * look.belly
        art.capsule(trunk(5.0, -5.4), trunk(5.0, w - 0.4), 1.5, 1.5, m, Z.torsoTrim)
        if let buckle {
            let b = art.paint(buckle)
            art.ellipse(trunk(5.0, w - 1.6), 1.5, 1.7, b, Z.torsoTrim, tone: 1)
        }
    }

    /// Cloth that hangs from the waist: coats, aprons, skirts and robes.
    func hem(front: Double, back: Double, length: Double) -> [V] {
        let low = max(3.5, body.hip.y - length)
        let frontKnee = body.kneeF.x, backKnee = min(body.kneeB.x, body.ankleB.x + 3)
        let t = trail
        return [
            trunk(8, -back),
            trunk(8, front),
            V(max(frontKnee + 3.5, body.hip.x + front * look.bulk), low + 1),
            V(body.hip.x + 1, low),
            V(min(backKnee - 3.5, body.hip.x - back - 2) + t.x * 1.2, low + t.y * 1.4),
        ]
    }

    mutating func coatSkirt(_ color: UInt32, length: Double, open: Bool = true) {
        let m = art.paint(color)
        let b = 6.8 * look.bulk
        if open {
            // Back half behind the legs, a narrow front panel over them.
            let back = hem(front: 2, back: b, length: length)
            art.polygon(back, m, Z.cape, round: 0.7, tone: -1)
            let low = max(4, body.hip.y - length * 0.8)
            art.polygon([trunk(7, -b), trunk(7, -1), V(body.hip.x - 3, low), V(body.hip.x - b - 3 + trail.x, low + trail.y)], m, Z.skirt)
        } else {
            art.polygon(hem(front: b + 0.5, back: b, length: length), m, Z.skirt, round: 0.8)
        }
    }

    mutating func apron(_ color: UInt32, length: Double) {
        let m = art.paint(color)
        let b = 6.4 * look.bulk + 3.4 * look.belly
        let low = max(5, body.hip.y - length)
        art.polygon(
            [trunk(14, b * 0.1), trunk(15, b - 0.6), trunk(6, b + 1.2), V(max(body.kneeF.x + 3.5, body.hip.x + b), low),
             V(body.hip.x - 1, low), trunk(6, -1)],
            m, Z.skirt, facing: V(0.25, 0), round: 0.5)
        let strap = art.paint(color)
        art.capsule(trunk(14, b * 0.3), trunk(22.5, 1), 0.9, 0.9, strap, Z.torsoTrim, tone: -1)
    }

    mutating func cape(_ outer: UInt32, lining: UInt32, length: Double, wide: Double = 1) {
        let m = art.paint(outer), inner = art.paint(lining)
        let t = trail
        let low = max(4, body.hip.y - length)
        let points = [
            body.shoulderF + V(-1, 2.5), body.shoulderB + V(-1, 2.0),
            V(body.hip.x - 13 * wide + t.x * 2.6, low + t.y * 3.2),
            V(body.hip.x - 5 * wide + t.x * 1.6, low - 1 + t.y),
            V(body.hip.x + 3, low + 3),
        ]
        art.polygon(points, m, Z.cape, round: 0.75, tone: -1)
        art.polygon(
            [body.shoulderB + V(1, 0), V(body.hip.x - 6 * wide + t.x * 1.8, low + 3 + t.y * 2), V(body.hip.x + 1, low + 5)],
            inner, Z.cape, round: 0.3)
        // Collar across the shoulders.
        art.capsule(body.shoulderB + V(0, 1.6), body.shoulderF + V(0.6, 1.4), 2.6, 2.2, m, Z.torsoTrim)
    }

    mutating func scarf(_ color: UInt32) {
        let m = art.paint(color)
        let t = trail
        art.capsule(head(-3.5, -7.6), head(4.0, -7.2), 2.6 * hs, 2.4 * hs, m, Z.torsoTrim, tone: 0)
        art.ellipse(head(0.4, -7.6), 4.4 * hs, 2.5 * hs, m, Z.neck + 1)
        // The loose end hangs down at rest and streams out behind when moving.
        let start = head(-4.0, -7.0)
        let mid = start + V(-4.2, -3.2) + t * 0.7
        let end = mid + V(-2.6, -5.0) + t * 1.1
        art.capsule(start, mid, 2.2, 2.6, m, Z.cape)
        art.capsule(mid, end, 2.6, 1.9, m, Z.cape, tone: -1)
        art.seam(end + V(-1.2, -1.2), end + V(1.4, -0.6), dark, Z.cape)
    }

    mutating func buttons(_ color: UInt32, count: Int, forward: Double) {
        let m = art.paint(color, flat: true)
        for i in 0..<count {
            let p = art.project(trunk(8.5 + Double(i) * 4.2, forward + 0.3 * Double(i)))
            art.dot(Int(p.x), Int(p.y), m, Z.torsoTrim, tone: 1)
            if art.scale >= 2 { art.ellipse(trunk(8.5 + Double(i) * 4.2, forward), 1.1, 1.1, m, Z.torsoTrim, tone: 1) }
        }
    }

    mutating func lapels(_ color: UInt32) {
        let m = art.paint(color)
        art.polygon([trunk(23.0, -1), trunk(22.0, 6.6), trunk(13.0, 4.6)], m, Z.torsoTrim, facing: V(0.2, 0.2))
    }

    mutating func stripe(_ color: UInt32, up: Double) {
        let m = art.paint(color)
        art.seam(trunk(up, -9), trunk(up, 11), m, Z.torsoTrim, tone: 0)
        art.seam(trunk(up + 1.1, -9), trunk(up + 1.1, 11), m, Z.torsoTrim, tone: 0)
    }

    // MARK: Hats

    mutating func peakedCap(_ crown: UInt32, band: UInt32, badge: UInt32, flat: Bool = false) {
        let m = art.paint(crown), b = art.paint(band), g = art.paint(badge)
        art.capsule(head(-5.0, 6.4), head(5.4, 6.8), 2.2 * hs, 2.0 * hs, b, Z.hat)
        art.ellipse(head(flat ? 0.2 : -0.4, flat ? 9.6 : 9.0), (flat ? 8.8 : 7.4) * hs, (flat ? 3.0 : 3.6) * hs, m, Z.hat)
        art.capsule(head(5.0, 5.4), head(11.0, 4.6), 1.2 * hs, 0.9 * hs, dark, Z.hat)
        art.ellipse(head(4.4, 7.2), 1.6 * hs, 1.8 * hs, g, Z.hat, tone: 1)
    }

    mutating func topHat(_ color: UInt32, band: UInt32) {
        let m = art.paint(color), b = art.paint(band)
        art.capsule(head(-8.4, 6.8), head(8.0, 7.4), 1.4 * hs, 1.3 * hs, m, Z.hat)
        art.polygon([head(-5.6, 7.4), head(5.4, 7.8), head(6.2, 18.6), head(-6.0, 18.2)], m, Z.hat, round: 0.85)
        art.polygon([head(-5.6, 8.4), head(5.5, 8.8), head(5.7, 11.6), head(-5.7, 11.2)], b, Z.hat, round: 0.7)
    }

    mutating func hardHat(_ color: UInt32, lamp: UInt32? = nil) {
        let m = art.paint(color)
        art.ellipse(head(-0.6, 7.4), 8.0 * hs, 5.4 * hs, m, Z.hat)
        art.capsule(head(-8.0, 5.4), head(8.8, 6.0), 1.3 * hs, 1.1 * hs, m, Z.hat)

        art.seam(head(-1.0, 7.0), head(-0.4, 12.4), dark, Z.hat)
        if let lamp {
            let l = art.paint(lamp, glows: true)
            art.ellipse(head(6.2, 8.0), 1.9 * hs, 1.9 * hs, l, Z.hat)
        }
    }

    mutating func bowler(_ color: UInt32) {
        let m = art.paint(color)
        art.ellipse(head(-0.4, 8.2), 6.6 * hs, 5.4 * hs, m, Z.hat)
        art.capsule(head(-8.2, 6.2), head(8.6, 6.6), 1.4 * hs, 1.2 * hs, m, Z.hat)
        art.seam(head(-6.0, 7.8), head(5.6, 8.0), dark, Z.hat)
    }

    mutating func beanie(_ color: UInt32, fold: UInt32) {
        let m = art.paint(color), f = art.paint(fold)
        art.ellipse(head(-1.2, 7.2), 7.8 * hs, 5.4 * hs, m, Z.hat)
        art.capsule(head(-6.8, 3.6), head(6.0, 6.6), 1.9 * hs, 1.9 * hs, f, Z.hat)
        art.ellipse(head(-4.6, 12.0) + trail * 0.2, 2.4 * hs, 2.4 * hs, f, Z.hat)
    }

    mutating func goggles(_ frame: UInt32, glass: UInt32, lifted: Bool) {
        let f = art.paint(frame), g = art.paint(glass, glows: true)
        let up = lifted ? 6.4 : 0.4
        art.capsule(head(-6.4, up + 0.6), head(6.0, up + 0.2), 1.0 * hs, 1.0 * hs, f, Z.hat)
        for x in [1.6, 5.8] {
            art.ellipse(head(x, up), 2.5 * hs, 2.4 * hs, f, Z.hat)
            art.ellipse(head(x + 0.2, up), 1.4 * hs, 1.3 * hs, g, Z.hat + 1)
        }
    }

    mutating func spectacles(_ frame: UInt32) {
        let f = art.paint(frame, flat: true)
        if art.scale >= 2 {
            for x in [1.2, 5.2] {
                let steps = 14
                for i in 0..<steps {
                    let a = Double(i) / Double(steps) * 2 * .pi, b = Double(i + 1) / Double(steps) * 2 * .pi
                    art.capsule(head(x + 2.3 * cosine(a), 0.1 + 2.1 * sine(a)), head(x + 2.3 * cosine(b), 0.1 + 2.1 * sine(b)),
                                0.32 * hs, 0.32 * hs, f, Z.hair)
                }
            }
            art.capsule(head(3.2, 0.6), head(3.4, 0.6), 0.32 * hs, 0.32 * hs, f, Z.hair)
            art.capsule(head(-1.2, 0.4), head(-3.4, 0.0), 0.32 * hs, 0.32 * hs, f, Z.hair)
        } else {
            let near = art.project(head(1.6, 0.2)), far = art.project(head(5.2, 0.2))
            for spot in [near, far] {
                let x = Int(spot.x), y = Int(spot.y)
                for (dx, dy) in [(-1, -1), (0, -1), (1, -1), (-1, 2), (0, 2), (1, 2), (-2, 0), (-2, 1), (1, 0), (1, 1)] {
                    art.dot(x + dx, y + dy, f, Z.hair)
                }
            }
        }
    }

    mutating func beard(_ color: UInt32, length: Double = 1) {
        let m = art.paint(color)
        art.capsule(head(-3.0, -2.6), head(2.2, -6.8), 2.6 * hs, 3.4 * hs, m, Z.hair)
        art.capsule(head(2.2, -6.8), head(5.6, -5.6), 3.4 * hs, 2.0 * hs, m, Z.hair)
        if length > 1 {
            art.capsule(head(2.0, -7.0), head(2.6, -6.8 - 5 * length), 3.6 * hs, 1.2 * hs, m, Z.hair)
        }
    }

    mutating func mustache(_ color: UInt32) {
        let m = art.paint(color)
        art.capsule(head(2.0, -3.2), head(6.8, -3.0), 1.4 * hs, 1.2 * hs, m, Z.hair)
        art.capsule(head(2.0, -3.2), head(0.6, -4.8), 1.2 * hs, 0.6 * hs, m, Z.hair)
    }

    // MARK: Gear

    mutating func satchel(_ color: UInt32, strap: UInt32) {
        let m = art.paint(color), s = art.paint(strap)
        art.capsule(body.shoulderB + V(2, 0.5), trunk(5.5, 5.4), 1.2, 1.2, s, Z.torsoTrim)
        let bag = body.hip + V(-6.6, 3.5) + trail * 0.25
        art.ellipse(bag, 5.4, 4.6, m, Z.torsoTrim)
        art.seam(bag + V(-5, 1.0), bag + V(5, 1.0), dark, Z.torsoTrim)
    }

    mutating func rod(_ color: UInt32, length: Double, tip: UInt32? = nil) {
        let m = art.paint(color)
        let (at, along) = grip()
        let direction = (along * 0.45 + V(0.45, 0.8)).unit
        art.capsule(at - direction * 4, at + direction * length, 0.9, 0.6, m, Z.frontItem)
        if let tip {
            let t = art.paint(tip)
            art.ellipse(at + direction * length, 1.6, 1.6, t, Z.frontItem, tone: 1)
        }
    }
}
