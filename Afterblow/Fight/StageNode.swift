import AfterblowArt
import SpriteKit

/// The scenery of a stage: layers that slide at different speeds, the floor row by row,
/// everybody and everything that moves on it, and its lights.
///
/// Measured in the pixels of the art. Scenery lies between 0 and 8 in depth, and what
/// stands in front of the fighters at 35.
final class StageNode: SKNode {
    private struct Scenery {
        let node: SKSpriteNode
        /// Left edge and top edge in the stage's own pixels.
        let left: CGFloat
        let top: CGFloat
        let depth: CGFloat
    }

    private struct Moving {
        let node: SKSpriteNode
        let actor: StageArt.Plan.Actor
    }

    private struct Glow {
        let node: SKSpriteNode
        let light: StageArt.Plan.Light
    }

    private let stage: Textures.Stage
    private var scenery: [Scenery] = []
    private var actors: [Moving] = []
    private var lights: [Glow] = []

    init(_ stage: Textures.Stage, textures: Textures) {
        self.stage = stage
        super.init()
        let plan = stage.scene.plan
        let orders = (plan.layers.map(\.order) + plan.actors.map(\.order)).sorted()
        func place(_ order: Double) -> CGFloat {
            CGFloat(orders.firstIndex(of: order) ?? 0) / CGFloat(max(1, orders.count)) * 7
        }

        for layer in plan.layers {
            guard let cel = stage.cels[layer.picture] else { continue }
            let picture = stage.scene.file.pictures[layer.picture]
            let z = layer.over ? 35 : place(layer.order)
            if layer.floor {
                buildFloor(cel, picture, z: z)
            } else {
                add(cel.texture, size: cel.size, left: picture.x, top: picture.y, depth: layer.depth, z: z)
            }
        }
        for actor in plan.actors {
            let node = SKSpriteNode()
            node.anchorPoint = CGPoint(x: 0, y: 1)
            node.zPosition = place(actor.order) + 0.002
            addChild(node)
            actors.append(Moving(node: node, actor: actor))
        }
        for light in plan.lights {
            let node = SKSpriteNode(texture: textures[.glow(radius: ArtScale.pixels(Double(light.radius)), color: Tint(light.color))])
            node.blendMode = .add
            node.zPosition = 7.5
            addChild(node)
            lights.append(Glow(node: node, light: light))
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard.") }

    /// The colour of the sky's top left corner, for views taller than the stage.
    var sky: UIColor {
        guard let first = stage.scene.plan.layers.first else { return .black }
        return stage.scene.file.image(first.picture)[0, 0].uiColor
    }

    private func add(_ texture: SKTexture, size: CGSize, left: Int, top: Int, depth: Double, z: CGFloat) {
        let node = SKSpriteNode(texture: texture, size: size)
        node.anchorPoint = CGPoint(x: 0, y: 1)
        node.zPosition = z
        addChild(node)
        scenery.append(Scenery(node: node, left: CGFloat(left), top: CGFloat(top), depth: CGFloat(depth)))
    }

    /// The floor is seen in perspective, so each of its rows slides at a speed of its own.
    private func buildFloor(_ cel: Textures.Cel, _ picture: ArtFile.Picture, z: CGFloat) {
        for row in stride(from: 0, to: picture.height, by: StageArt.strip) {
            let tall = min(StageArt.strip, picture.height - row)
            let part = SKTexture(
                rect: CGRect(x: 0, y: 1 - CGFloat(row + tall) / CGFloat(picture.height), width: 1,
                             height: CGFloat(tall) / CGFloat(picture.height)), in: cel.texture)
            part.filteringMode = .nearest
            add(part, size: CGSize(width: picture.width, height: tall), left: picture.x, top: picture.y + row,
                depth: StageArt.depth(row: picture.y + row), z: z)
        }
    }

    /// Lamps burn steadily, or flicker.
    func flicker(_ isOn: Bool) {
        for (index, glow) in lights.enumerated() {
            if !isOn {
                glow.node.removeAction(forKey: "flicker")
                glow.node.alpha = 1
            } else if glow.node.action(forKey: "flicker") == nil {
                let flicker = SKAction.sequence([
                    .fadeAlpha(to: 0.55, duration: 0.5 + Double(index % 5) * 0.13),
                    .fadeAlpha(to: 1, duration: 0.35 + Double(index % 7) * 0.09),
                ])
                glow.node.run(.repeatForever(flicker), withKey: "flicker")
            }
        }
    }

    /// `camera` is how many units the view has moved from the middle, `floor` the height of
    /// the fighters' feet above the bottom edge, `tick` sixtieths of a second.
    func arrange(camera units: Double, tick: Int, cheering: Bool, width: CGFloat, floor: CGFloat) {
        // A stage row in scene pixels, and the column of the stage's left edge at depth 0.
        let top = floor + CGFloat(StageArt.floorRow), left = ((width - CGFloat(StageArt.width)) / 2).rounded()
        let camera = CGFloat(units * ArtScale.density)
        for piece in scenery {
            piece.node.position = CGPoint(x: left + piece.left - (camera * piece.depth).rounded(), y: top - piece.top)
        }
        for moving in actors {
            let index = moving.actor.picture(tick: tick, cheering: cheering)
            guard let cel = stage.cels[index] else { continue }
            let picture = stage.scene.file.pictures[index]
            if moving.node.texture !== cel.texture {
                moving.node.texture = cel.texture
                moving.node.size = cel.size
            }
            let offset = moving.actor.offset(tick: tick, left: picture.x, width: picture.width)
            moving.node.position = CGPoint(
                x: left + CGFloat(picture.x) + (CGFloat(offset.x) - camera * CGFloat(moving.actor.depth)).rounded(),
                y: top - CGFloat(picture.y) + CGFloat(offset.y).rounded())
        }
        for glow in lights {
            glow.node.position = CGPoint(
                x: left + CGFloat(glow.light.x) * CGFloat(ArtScale.density) - camera * CGFloat(glow.light.depth),
                y: top - CGFloat(glow.light.y) * CGFloat(ArtScale.density))
        }
    }
}
