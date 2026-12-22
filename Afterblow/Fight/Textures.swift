import AfterblowArt
import AfterblowData
import AfterblowEngine
import SpriteKit


/// Every picture one fight needs, drawn the first time it is asked for and then kept.
@MainActor
final class Textures {
    enum Key: Hashable {
        case sprite(FighterID, PoseKey, variant: Int)
        case ghost(FighterID, PoseKey, variant: Int, side: Int, phase: Int)
        case flash(FighterID, PoseKey, variant: Int)
        case projectile(Visual, frame: Int, width: Int, height: Int, ghost: Int?)
        case beam(Visual, length: Int, frame: Int, ghost: Int?)
        case burst(Visual, radius: Int, frame: Int, ghost: Int?)
        case spark(EffectArt.Spark, frame: Int)
        case pickup(PickupKind)
        case portrait(FighterID, variant: Int, size: Int, fierce: Bool)
        case text(String, color: Tint, outline: Bool)
        case disc(radius: Int, fill: Tint, edge: Tint, level: Int)
        case glow(radius: Int, color: Tint)
        case shadow
    }

    private var cache: [Key: SKTexture] = [:]

    subscript(key: Key) -> SKTexture {
        if let found = cache[key] { return found }
        let texture = Self.draw(key).texture
        cache[key] = texture
        return texture
    }

    /// Draws the two fighters' poses before the fight starts, away from the main thread,
    /// and lets go of the fighters who are no longer on screen.
    func prepare(_ plan: FightPlan) async {
        let first = plan.setup.first, second = plan.setup.second
        let fighters = [(first, 0), (second, first == second ? 1 : 0)]
        cache = cache.filter { key, _ in
            switch key {
            case .sprite(let id, _, _), .ghost(let id, _, _, _, _), .flash(let id, _, _): id == first || id == second
            default: true
            }
        }
        let keys = fighters.flatMap { fighter, variant in
            PoseKey.all.map { Key.sprite(fighter, $0, variant: variant) }
        }
        let missing = keys.filter { cache[$0] == nil }

        let drawn = await Task.detached(priority: .userInitiated) {
            missing.map { key -> (Key, PixelImage) in (key, Self.draw(key)) }
        }.value
        for (key, image) in drawn where cache[key] == nil { cache[key] = image.texture }
    }

    private nonisolated static func draw(_ key: Key) -> PixelImage {
        switch key {
        case .sprite(let id, let pose, let variant):
            return FighterArt.sprite(id, pose, variant: variant)
        case .ghost(let id, let pose, let variant, let side, let phase):
            return EffectArt.ghost(of: FighterArt.sprite(id, pose, variant: variant), tint: Theme.echo(side: side), phase: phase)
        case .flash(let id, let pose, let variant):
            return FighterArt.sprite(id, pose, variant: variant).silhouette(Tint(0xFFF8E8))
        case .projectile(let visual, let frame, let width, let height, let ghost):
            return haunted(EffectArt.projectile(visual, frame: frame, width: width, height: height), ghost)
        case .beam(let visual, let length, let frame, let ghost):
            return haunted(EffectArt.beam(visual, length: length, frame: frame), ghost)
        case .burst(let visual, let radius, let frame, let ghost):
            return haunted(EffectArt.burst(visual, radius: radius, frame: frame), ghost)
        case .spark(let kind, let frame):
            return EffectArt.spark(kind, frame: frame)
        case .pickup(let kind):
            return EffectArt.pickup(kind)
        case .portrait(let id, let variant, let size, let fierce):
            return FighterArt.portrait(
                id, width: size, height: size, expression: fierce ? .fierce : .neutral, variant: variant)
        case .text(let string, let color, let outline):
            return PixelFont.render(string, color: color, shadow: Theme.shadow, outline: outline ? Theme.night : nil)
        case .disc(let radius, let fill, let edge, let level):
            return disc(radius: radius, fill: fill, edge: edge, level: level)
        case .glow(let radius, let color):
            return glow(radius: radius, color: color)
        case .shadow:
            var image = PixelImage(width: 36, height: 7)
            for y in 0..<7 {
                for x in 0..<36 {
                    let dx = (Double(x) - 17.5) / 18, dy = (Double(y) - 3) / 3.5
                    if dx * dx + dy * dy <= 1 { image[x, y] = Tint(0x0A0614, alpha: 110) }
                }
            }
            return image
        }
    }

    private nonisolated static func haunted(_ image: PixelImage, _ side: Int?) -> PixelImage {
        guard let side else { return image }
        return EffectArt.ghost(of: image, tint: Theme.echo(side: side))
    }

    /// A round button: a ring, a see-through middle and a fill that rises with `level` of 16.
    private nonisolated static func disc(radius: Int, fill: Tint, edge: Tint, level: Int) -> PixelImage {
        let size = radius * 2 + 1
        var image = PixelImage(width: size, height: size)
        let surface = size - size * level / 16
        for y in 0..<size {
            for x in 0..<size {
                let dx = Double(x - radius), dy = Double(y - radius)
                let distance = (dx * dx + dy * dy).squareRoot()
                guard distance <= Double(radius) + 0.3 else { continue }
                if distance > Double(radius) - 1.7 {
                    image[x, y] = edge
                } else if level > 0, y >= surface {
                    image[x, y] = Tint(edge.r, edge.g, edge.b, 150)
                } else {
                    image[x, y] = fill
                }
            }
        }
        return image
    }

    private nonisolated static func glow(radius: Int, color: Tint) -> PixelImage {
        let size = radius * 2 + 1
        var image = PixelImage(width: size, height: size)
        for y in 0..<size {
            for x in 0..<size {
                let dx = Double(x - radius), dy = Double(y - radius)
                let near = 1 - (dx * dx + dy * dy).squareRoot() / Double(max(1, radius))
                guard near > 0 else { continue }
                // Stepped, so the light keeps the look of the rest.
                let step = (near * 5).rounded(.up) / 5
                image[x, y] = Tint(color.r, color.g, color.b, UInt8(step * step * 120))
            }
        }
        return image
    }
}
