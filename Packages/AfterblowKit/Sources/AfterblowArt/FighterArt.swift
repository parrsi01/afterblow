import AfterblowEngine

/// Draws fighters. The same request always gives the same pixels, so results can be cached.
public enum FighterArt {
    public static let width = 176
    public static let height = 156
    /// The pixel in the picture that sits on the fighter's position on the floor.
    public static let anchorX = 76
    public static let anchorY = 147
    /// Nothing is drawn further than this below the floor.
    static let underfoot = 4

    /// A sprite facing right.
    public static func sprite(_ id: FighterID, _ key: PoseKey, variant: Int = 0) -> PixelImage {
        var image = render(id, key.pose(for: id), action: key.action, scale: 1, width: width, height: height,
                           origin: V(Double(anchorX), Double(anchorY)), variant: variant)
        // Cloth and hair rest on the floor rather than hanging through it.
        image.clear(rowsFrom: anchorY + underfoot)
        return image
    }


    static func render(
        _ id: FighterID, _ pose: Pose, action: PoseKey.Action, scale: Double, width: Int, height: Int, origin: V,
        variant: Int = 0
    ) -> PixelImage {
        var look = Cast.look(id)
        var sheet = Sculpt(width: width, height: height, scale: scale, origin: origin)
        sheet.variant = variant
        sheet.kept = [look.skin, look.hairColor, look.eyes, 0xF4F1FF, 0x241A2C]
        // A fencer's whites stay white under the usual rule, so hers turn black.
        if id == .ysolde { sheet.swaps = [0xE9E7F2: 0x34304F, 0xD6D3E4: 0x28253E, 0x35304A: 0xC9364F] }

        look.accent = accent(id, variant: variant)
        var figure = Figure(look: look, pose: pose, art: sheet)
        if id == .bolt {
            figure.arm(front: false)
            figure.leg(front: false)
            figure.torso()
            figure.leg(front: true)
            figure.arm(front: true)
        } else {
            figure.drawBody()
        }
        figure.dress(id, held: holdsItem(action))
        var image = figure.art.render()
        smear(&image, pose: pose, body: figure.body, look: look, scale: scale, origin: origin)
        if pose.turned { image = turnAround(image, around: Int(origin.x + figure.body.hip.x * scale)) }
        return image
    }

    /// The colour a fighter's name plate and effects use.
    public static func accent(_ id: FighterID, variant: Int = 0) -> UInt32 {
        let own = Cast.look(id).accent
        return variant == 0 ? own : Ramp.alternate(own)
    }

    /// Held things would get in the way while both hands are busy punching.
    static func holdsItem(_ action: PoseKey.Action) -> Bool {
        switch action {
        case .down, .launched, .toss, .grab, .airKick, .sweep: false
        default: true
        }
    }

    /// Mirrors around the body's own centre, for the back half of a spin.
    private static func turnAround(_ image: PixelImage, around x: Int) -> PixelImage {
        var result = PixelImage(width: image.width, height: image.height)
        for row in 0..<image.height {
            for column in 0..<image.width {
                let source = 2 * x - column
                if source >= 0, source < image.width { result[column, row] = image[source, row] }
            }
        }
        return result
    }

    /// A few trailing streaks behind a fast fist or foot, the old animator's trick.
    private static func smear(
        _ image: inout PixelImage, pose: Pose, body: Skeleton, look: Look, scale: Double, origin: V
    ) {
        let tip: V, from: V, radius: Double
        switch pose.smear {
        case .none: return
        case .frontHand: tip = body.handF; from = body.shoulderF; radius = 4.0 * look.hands
        case .backHand: tip = body.handB; from = body.shoulderB; radius = 4.0 * look.hands
        case .frontFoot: tip = body.ankleF; from = body.hipF; radius = 4.6 * look.feet
        }
        let back = (from - tip).unit
        let side = back.right
        let color = Tint(look.accent).mixed(with: Tint(0xFFFFFF), 0.65)
        for (offset, length) in [(-0.9, 15.0), (0.0, 23.0), (0.9, 13.0)] {
            let start = tip + side * (radius * offset)
            var step = 3.0
            while step < length {
                let p = start + back * step
                let x = Int((origin.x + p.x * scale).rounded(.down)), y = Int((origin.y - p.y * scale).rounded(.down))
                if !image.isOpaque(x, y) {
                    image.blend(x, y, color.opacity(0.95 - step / length * 0.75))
                }
                step += 1.0 / max(1, scale)
            }
        }
    }

    /// Head and shoulders at three times the size, for menus and dialogue.
    public static func portrait(
        _ id: FighterID, width: Int = 64, height: Int = 64, expression: FaceExpression = .neutral, variant: Int = 0
    ) -> PixelImage {

        var pose = PoseKey.stance(PoseKey.style(id))
        pose.face = expression
        pose.hip = V(0, 37)
        pose.lean = min(pose.lean, 6)
        // Fists tucked behind the body, out of the picture.
        pose.handF = V(-12, -23)
        pose.handB = V(-12, -23)
        let look = Cast.look(id)
        let body = Skeleton(pose: pose, look: look)
        let scale = 2.3 * Double(height) / 64 / max(1, look.headSize * look.height * 0.92)
        let origin = V(Double(width) * 0.48 - (body.head.x + 0.6) * scale, Double(height) * 0.67 + (body.head.y - 0.4) * scale)
        // `.down` leaves held things out of the frame.
        return render(id, pose, action: .down, scale: scale, width: width, height: height, origin: origin,
                      variant: variant)

    }
}
