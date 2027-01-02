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
///
/// Two people on one phone get a scene each, both of the same fight. The first one moves it on
/// and tells the second.
final class FightScene: SKScene {
    let controller: FightController
    let textures: Textures
    let seat: Seat
    private(set) var settings: GameSettings
    private var director: Director
    private let stage: Textures.Stage

    /// Everything that shakes: the stage and what is on it.
    private let world = SKNode()
    private let scenery: StageNode
    private let hud: FightHUD
    private let controls: TouchControls
    /// Under the stick and the buttons of somebody who has half a screen: their thumbs would
    /// cover too much of such a small picture.
    private let deck = SKSpriteNode(color: Theme.night.uiColor, size: .zero)
    private let deckEdge = SKSpriteNode(color: Theme.edge.uiColor, size: .zero)

    /// Where the floor is, in pixels above the bottom edge.
    private var floorY: CGFloat = 67
    /// The same while the view follows somebody up into the air.
    private var ground: CGFloat { floorY - CGFloat(director.lift.rounded()) }
    /// How far to the right of the fight the camera stays, in pixels: the buttons take up more
    /// room than the stick, and the fight belongs between the two.
    private var lean = 0

    /// Nodes for the director's props, used again every frame.
    private var pool: [SKSpriteNode] = []
    private let dusk = SKSpriteNode(color: UIColor(red: 0.04, green: 0.01, blue: 0.10, alpha: 1), size: .zero)
    private let rays = SKSpriteNode()
    private let glare = SKSpriteNode(color: .white, size: .zero)

    private var lastTime: TimeInterval?
    private var accumulator: TimeInterval = 0
    private var shownOpening = false
    /// Told about every touch, wherever it is.
    var onTouch: (() -> Void)?

    init(controller: FightController, textures: Textures, settings: GameSettings, seat: Seat) {
        self.controller = controller
        self.textures = textures
        self.settings = settings
        self.seat = seat
        stage = textures.stage(controller.plan.stage)
        scenery = StageNode(stage, textures: textures)
        director = Director(looks: controller.plan.looks, weather: stage.scene.plan.weather, sun: stage.scene.sun)
        hud = FightHUD(textures: textures, controller: controller, seat: seat)
        controls = TouchControls(textures: textures, controller: controller, side: seat.side)
        super.init(size: CGSize(width: 852, height: 393))
        scaleMode = .aspectFill
        anchorPoint = .zero
        // Shows where the view is taller than the stage.
        backgroundColor = scenery.sky
        addChild(world)
        world.addChild(scenery)
        dusk.zPosition = 8
        rays.zPosition = 9
        glare.zPosition = 38
        for node in [dusk, rays, glare] {
            node.alpha = 0
            addChild(node)
        }
        if seat.isShared {
            for (piece, z) in [(deck, 90), (deckEdge, 91)] as [(SKSpriteNode, CGFloat)] {
                piece.anchorPoint = .zero
                piece.zPosition = z
                addChild(piece)
            }
        }
        if seat == .end(1) { controller.follower = self }
        // The bars and buttons are laid out in units of two pixels.
        hud.setScale(2)
        hud.zPosition = 100
        addChild(hud)
        controls.setScale(2)
        controls.zPosition = 110
        addChild(controls)
        apply(settings, isBare: false)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard.") }

    /// `isBare` leaves out the stick and the buttons.
    func apply(_ settings: GameSettings, isBare: Bool) {
        self.settings = settings
        controls.isHidden = isBare || controller.isWatching
        director.reducedMotion = settings.reducedMotion
        hud.reducedMotion = settings.reducedMotion
        scenery.flicker(!settings.reducedMotion)
        if !seat.isShared {
            controls.configure(scale: CGFloat(settings.controlSize.scale), opacity: CGFloat(settings.controlOpacity), stick: settings.stick)
        }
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
        // Wide enough for both fighters at their furthest apart, tall enough for a jump, and in
        // half a screen for the buttons below it as well.
        let fitting = seat.isShared ? min(pixels.width / 560, pixels.height / 540) : min(pixels.width / 636, pixels.height / 352)
        // Whole numbers keep every pixel the same size. Below two of them the picture would get
        // too small, so small phones do without.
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
        let buttons = (controls.isHidden ? [] : controls.targets).map { name, frame in
            (seat.isShared ? "Player \(seat.side + 1) \(name)" : name, frame)
        }
        return ((hud.pauseTarget.map { [("Pause", $0)] } ?? []) + buttons).map { name, frame in
            (name, CGRect(x: frame.minX * k, y: view.height - frame.maxY * k, width: frame.width * k, height: frame.height * k))
        }
    }

    private func layout() {
        let units = CGSize(width: size.width / 2, height: size.height / 2)
        // As much of the ground as there is painted on the stage, or a gap shows under it.
        let ground = CGFloat(StageArt.bottomRow - StageArt.floorRow)
        var base: CGFloat = 0
        if seat.isShared {
            // The picture comes first. The buttons take what it leaves, up to a comfortable size.
            let wide = (units.width - insets.left - insets.right - 38) / 189
            let share = min(1.3, max(0.75, min(wide, (units.height - insets.bottom - 173) / 108)))
            controls.configure(scale: share, opacity: 0.95, stick: settings.stick)
            base = (108 * share).rounded() + max(insets.bottom, 4)
            deck.size = CGSize(width: size.width, height: base * 2)
            deckEdge.size = CGSize(width: size.width, height: 4)
            deckEdge.position = CGPoint(x: 0, y: base * 2)
            floorY = base * 2 + min(44, ground)
        } else {
            floorY = min((size.height * 0.17).rounded(), ground)
        }
        hud.layout(size: units, insets: insets, base: base)
        controls.layout(size: units, insets: insets)
        // A unit is two pixels, so the sum of both edges is the middle between them.
        lean = controls.isHidden || seat.isShared ? 0 : Int((size.width / 2 - controls.clear.left - controls.clear.right).rounded())
        for cover in [dusk, glare] {
            cover.size = CGSize(width: size.width + 64, height: size.height + 64)
            cover.position = CGPoint(x: size.width / 2, y: size.height / 2)
        }
        render()
    }

    // MARK: Time

    override func update(_ currentTime: TimeInterval) {
        guard seat != .end(1) else {
            if !controller.isPaused { render() }
            return
        }
        let elapsed = min(currentTime - (lastTime ?? currentTime), 0.1)
        lastTime = currentTime
        if !shownOpening {
            shownOpening = true
            let events = controller.open()
            hear(events)
            controller.follower?.hear(events)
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
            follow(events)
            controller.follower?.follow(events)
        }
        // A long stall is skipped, not replayed.
        if steps == 4 { accumulator = 0 }
        render()
    }

    /// One tick of the fight has passed.
    private func follow(_ events: [FightEvent]) {
        director.advance(controller.session.match, view: (Int(size.width), Int(size.height)), lean: lean, floor: Int(floorY))
        hear(events)
        hud.tick()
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
            x: size.width / 2 + CGFloat(director.focus.x - director.camera * ArtScale.density), y: ground + CGFloat(director.focus.y))
        world.setScale(zoom)
        world.position = CGPoint(
            x: (CGFloat(director.shake.x) + spot.x * (1 - zoom)).rounded(), y: (CGFloat(director.shake.y) + spot.y * (1 - zoom)).rounded())
        placeStage()
        placeProps(match)
        placeCovers(match)
        hud.update(match)
        // Nothing can be pressed during a cutscene or after the last blow, so the buttons step aside.
        // Two players have theirs below the picture, where they cover nothing.
        let isDecided = controller.session.isDecided, isScene = match.cinema != nil && !seat.isShared
        hud.alpha += ((director.isCurtainUp ? 0 : 1) - hud.alpha) * 0.35
        controls.alpha += ((isDecided || isScene ? 0 : 1) - controls.alpha) * (isDecided ? 0.12 : 0.35)
        controls.update(match, bodies: controls.isHidden || seat.isShared ? [] : bodies(match))
    }

    /// Where the two fighters are on the screen, in the units of the buttons.
    private func bodies(_ match: Match) -> [CGRect] {
        match.fighters.map { fighter in
            let x = size.width / 2 + CGFloat((fighter.x - director.camera) * ArtScale.density)
            let y = ground + CGFloat(fighter.y * ArtScale.density)
            return CGRect(x: x / 2 - 13, y: y / 2, width: 26, height: 78)
        }
    }

    private func placeStage() {
        // With motion reduced, the stage holds still.
        scenery.arrange(
            camera: director.camera, tick: settings.reducedMotion ? 0 : director.stageTick, cheering: director.isCheering,
            width: size.width, floor: ground)
    }

    private func placeProps(_ match: Match) {
        let props = director.props(match, marker: controller.isWatching ? nil : seat.side)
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
                ? CGPoint(x: prop.x, y: prop.y) : CGPoint(x: middle + CGFloat(prop.x), y: ground + CGFloat(prop.y))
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
        let texture = textures[.rays(Tint(FighterArt.accent(fighter.spec.id, colors: director.looks[shown.side].colors)), frame: shown.frame)]
        rays.texture = texture
        // Large enough to reach the far corner wherever the fighter stands.
        rays.size = CGSize(width: size.width * 2, height: size.height * 2.2)
        let camera = CGFloat(director.camera * ArtScale.density)
        rays.position = CGPoint(
            x: size.width / 2 - camera + CGFloat(ArtScale.pixels(fighter.x)), y: ground + CGFloat(ArtScale.pixels(fighter.y + 48)))
        rays.alpha = 0.8
    }

    // MARK: Touches

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        onTouch?()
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
