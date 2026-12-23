import AfterblowArt
import AfterblowData
import AfterblowEngine
import SpriteKit
import UIKit

/// Shows a fight and keeps it running.
///
/// The scene is measured in the pixels of the art, each a whole number of screen pixels, so
/// everything stays sharp. What goes where is worked out by the `Director`; this class puts
/// it on SpriteKit nodes. The game advances in fixed sixtieths of a second however often
/// the screen refreshes.
final class FightScene: SKScene {
    let controller: FightController
    let textures: Textures
    private(set) var settings: GameSettings
    private var director: Director
    private let stage: Textures.Stage

    /// Everything that shakes: the stage and what is on it.
    private let world = SKNode()
    private let hud: FightHUD
    private let controls: TouchControls

    /// Where the floor is, in pixels above the bottom edge.
    private var floorY: CGFloat = 67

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

    private var scenery: [Scenery] = []
    private var actors: [Moving] = []
    private var lights: [Glow] = []
    /// Nodes for the director's props, used again every frame.
    private var pool: [SKSpriteNode] = []
    private let dusk = SKSpriteNode(color: UIColor(red: 0.04, green: 0.01, blue: 0.10, alpha: 1), size: .zero)
    private let rays = SKSpriteNode()
    private let glare = SKSpriteNode(color: .white, size: .zero)

    private var lastTime: TimeInterval?
    private var accumulator: TimeInterval = 0
    private var shownOpening = false

    init(controller: FightController, textures: Textures, settings: GameSettings) {
        self.controller = controller
        self.textures = textures
        self.settings = settings
        stage = textures.stage(controller.plan.stage)
        director = Director(setup: controller.plan.setup, weather: stage.scene.plan.weather)
        hud = FightHUD(textures: textures, controller: controller)
        controls = TouchControls(textures: textures, controller: controller)
        super.init(size: CGSize(width: 852, height: 393))
        scaleMode = .aspectFill
        anchorPoint = .zero
        backgroundColor = Theme.night.uiColor

        addChild(world)
        buildStage()
        dusk.zPosition = 8
        rays.zPosition = 9
        glare.zPosition = 38
        for node in [dusk, rays, glare] {
            node.alpha = 0
            addChild(node)
        }
        // The bars and buttons are laid out in units of two pixels.
        hud.setScale(2)
        hud.zPosition = 100
        addChild(hud)
        controls.setScale(2)
        controls.zPosition = 110
        controls.isHidden = controller.isWatching
        addChild(controls)
        apply(settings)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard.") }

    func apply(_ settings: GameSettings) {
        self.settings = settings
        director.reducedMotion = settings.reducedMotion
        hud.reducedMotion = settings.reducedMotion
        flickerLights()
        controls.configure(scale: CGFloat(settings.controlSize.scale), opacity: CGFloat(settings.controlOpacity))
        layout()
    }

    // MARK: Layout

    struct Insets: Equatable {
        var left: CGFloat = 0, right: CGFloat = 0, bottom: CGFloat = 0, top: CGFloat = 0
    }

    private var insets = Insets()

    /// Picks how many screen pixels each pixel of the art gets.
    func arrange(in view: CGSize, scale: CGFloat, insets safeArea: UIEdgeInsets) {
        let pixels = CGSize(width: view.width * scale, height: view.height * scale)
        // Wide enough for both fighters at their furthest apart, tall enough for a jump.
        let fitting = min(pixels.width / 636, pixels.height / 352)
        // Whole numbers keep every pixel the same size. Only the smallest phones need less.
        let k = fitting >= 2 ? fitting.rounded(.down) : max(0.5, fitting)
        size = CGSize(width: pixels.width / k, height: pixels.height / k)
        let perUnit = scale / k / 2
        insets = Insets(
            left: (safeArea.left * perUnit).rounded(), right: (safeArea.right * perUnit).rounded(),
            bottom: (safeArea.bottom * perUnit).rounded(), top: (safeArea.top * perUnit).rounded())
        layout()
    }

    /// What can be touched, in points of the view and from its top left corner.
    func targets(in view: CGSize) -> [(name: String, frame: CGRect)] {
        let k = view.width / size.width * 2
        let all = [("Pause", hud.pauseTarget)] + (controls.isHidden ? [] : controls.targets)
        return all.map { name, frame in
            (name, CGRect(x: frame.minX * k, y: view.height - frame.maxY * k, width: frame.width * k, height: frame.height * k))
        }
    }

    private func layout() {
        // Never higher than the floor painted on the stage reaches, or a gap shows under it.
        floorY = min((size.height * 0.17).rounded(), CGFloat(StageArt.bottomRow - StageArt.floorRow))
        let units = CGSize(width: size.width / 2, height: size.height / 2)
        hud.layout(size: units, insets: insets)
        controls.layout(size: units, insets: insets)
        for cover in [dusk, glare] {
            cover.size = CGSize(width: size.width + 64, height: size.height + 64)
            cover.position = CGPoint(x: size.width / 2, y: size.height / 2)
        }
        render()
    }

    // MARK: The stage

    private func buildStage() {
        let plan = stage.scene.plan
        // Shows where the view is taller than the stage.
        backgroundColor = stage.scene.file.image(plan.layers[0].picture)[0, 0].uiColor
        // Scenery lies between 0 and 7, well under everything that fights.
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
            world.addChild(node)
            actors.append(Moving(node: node, actor: actor))
        }
        for light in plan.lights {
            let node = SKSpriteNode(texture: textures[.glow(radius: ArtScale.pixels(Double(light.radius)), color: Tint(light.color))])
            node.blendMode = .add
            node.zPosition = 7.5
            world.addChild(node)
            lights.append(Glow(node: node, light: light))
        }
    }

    private func add(_ texture: SKTexture, size: CGSize, left: Int, top: Int, depth: Double, z: CGFloat) {
        let node = SKSpriteNode(texture: texture, size: size)
        node.anchorPoint = CGPoint(x: 0, y: 1)
        node.zPosition = z
        world.addChild(node)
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

    private func flickerLights() {
        for (index, glow) in lights.enumerated() {
            if settings.reducedMotion {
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

    // MARK: Time

    override func update(_ currentTime: TimeInterval) {
        let elapsed = min(currentTime - (lastTime ?? currentTime), 0.1)
        lastTime = currentTime
        if !shownOpening {
            shownOpening = true
            hear(controller.open())
        }
        guard !controller.isPaused else {
            accumulator = 0
            return
        }
        accumulator += elapsed * director.pace
        var steps = 0
        while accumulator >= 1.0 / 60, steps < 4 {
            accumulator -= 1.0 / 60
            steps += 1
            let events = controller.tick()
            director.advance(controller.session.match, view: (Int(size.width), Int(size.height)))
            hear(events)
            hud.tick()
        }
        // A long stall is skipped, not replayed.
        if steps == 4 { accumulator = 0 }
        render()
    }

    private func hear(_ events: [FightEvent]) {
        guard !events.isEmpty else { return }
        hud.handle(events)
        if !controller.isWatching { controls.handle(events) }
    }

    // MARK: Drawing

    private func render() {
        let match = controller.session.match
        // Closer for the big moments, with the spot that matters staying where it is.
        let zoom = CGFloat(director.zoom)
        let spot = CGPoint(
            x: size.width / 2 + CGFloat(director.focus.x - director.camera * ArtScale.density), y: floorY + CGFloat(director.focus.y))
        world.setScale(zoom)
        world.position = CGPoint(
            x: (CGFloat(director.shake.x) + spot.x * (1 - zoom)).rounded(), y: (CGFloat(director.shake.y) + spot.y * (1 - zoom)).rounded())
        placeStage()
        placeProps(match)
        placeCovers(match)
        hud.update(match)
        controls.update(match)
    }

    private func placeStage() {
        // A stage row in scene pixels, and the column of the stage's left edge at depth 0.
        let top = floorY + CGFloat(StageArt.floorRow), left = ((size.width - CGFloat(StageArt.width)) / 2).rounded()
        let camera = CGFloat(director.camera * ArtScale.density)
        for piece in scenery {
            piece.node.position = CGPoint(x: left + piece.left - (camera * piece.depth).rounded(), y: top - piece.top)
        }
        // With motion reduced, the stage holds still.
        let tick = settings.reducedMotion ? 0 : director.stageTick
        for moving in actors {
            let index = moving.actor.picture(tick: tick, cheering: director.isCheering)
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

    private func placeProps(_ match: Match) {
        let props = director.props(match, marker: !controller.isWatching)
        let middle = (size.width / 2 - CGFloat(director.camera * ArtScale.density)).rounded()
        let light = Tint(stage.scene.plan.tint).uiColor, share = CGFloat(stage.scene.plan.tintAmount)
        while pool.count < props.count {
            let node = SKSpriteNode()
            world.addChild(node)
            pool.append(node)
        }
        for (index, node) in pool.enumerated() {
            guard index < props.count else {
                node.isHidden = true
                continue
            }
            let prop = props[index], cel = textures[prop.picture]
            node.isHidden = false
            node.xScale = 1
            if node.texture !== cel.texture {
                node.texture = cel.texture
                node.size = cel.size
            }
            node.anchorPoint = cel.anchor
            node.position = prop.onScreen
                ? CGPoint(x: prop.x, y: prop.y) : CGPoint(x: middle + CGFloat(prop.x), y: floorY + CGFloat(prop.y))
            node.xScale = prop.mirrored ? -1 : 1
            node.alpha = CGFloat(prop.alpha)
            node.zPosition = 10 + CGFloat(prop.z) * 0.7
            // The stage's light falls on the fighters, not on what glows by itself.
            if case .sprite = prop.picture {
                node.color = light
                node.colorBlendFactor = share
            } else {
                node.colorBlendFactor = 0
            }
        }
    }

    private func placeCovers(_ match: Match) {
        dusk.alpha = CGFloat(director.dusk) * 0.72
        glare.color = director.glare.tint.uiColor
        glare.alpha = CGFloat(director.glare.alpha)
        guard let shown = director.rays else {
            rays.alpha = 0
            return
        }
        let fighter = match.fighters[shown.side]
        let texture = textures[.rays(Tint(FighterArt.accent(fighter.spec.id, variant: director.variant(shown.side))), frame: shown.frame)]
        rays.texture = texture
        // Large enough to reach the far corner wherever the fighter stands.
        rays.size = CGSize(width: size.width * 2, height: size.height * 2.2)
        let camera = CGFloat(director.camera * ArtScale.density)
        rays.position = CGPoint(
            x: size.width / 2 - camera + CGFloat(ArtScale.pixels(fighter.x)), y: floorY + CGFloat(ArtScale.pixels(fighter.y + 48)))
        rays.alpha = 0.8
    }

    // MARK: Touches

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            if hud.isPauseButton(touch.location(in: hud)) {
                controller.pause()
            } else if !controls.isHidden {
                controls.begin(ObjectIdentifier(touch), at: touch.location(in: controls))
            }
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches where !controls.isHidden {
            controls.move(ObjectIdentifier(touch), to: touch.location(in: controls))
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches { controls.end(ObjectIdentifier(touch)) }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches { controls.end(ObjectIdentifier(touch)) }
    }
}
