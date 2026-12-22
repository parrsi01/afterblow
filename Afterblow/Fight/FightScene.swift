import AfterblowArt
import AfterblowData
import AfterblowEngine
import SpriteKit
import UIKit

/// Draws a fight and keeps it running.
///
/// The scene is measured in game pixels, each a whole number of screen pixels, so the art
/// stays sharp on every phone. The game advances in fixed sixtieths of a second however
/// often the screen refreshes.
final class FightScene: SKScene {
    let controller: FightController
    let textures: Textures
    private(set) var settings: GameSettings

    /// Everything that shakes: the stage and what is on it.
    let world = SKNode()
    private let hud: FightHUD
    private let controls: TouchControls
    let effects: EffectLayer

    /// Where the floor is, in game pixels above the bottom edge.
    private(set) var floorY: CGFloat = 40
    /// How far the view has moved along the arena.
    private var cameraX: CGFloat = 0

    /// `lift` is how far the picture's bottom edge sits above the bottom of the stage.
    private var stageLayers: [(node: SKSpriteNode, depth: CGFloat, lift: CGFloat)] = []
    private var lights: [(node: SKSpriteNode, light: StageArt.Light, depth: CGFloat)] = []
    private var actors: [(node: SKSpriteNode, actor: StageArt.Actor, frames: [SKTexture], cheers: [SKTexture])] = []
    /// Sixtieths of a second the stage has been moving, and how much longer its crowd cheers.
    private var stageTick = 0
    private var cheering = 0
    private var fighterNodes: [SKSpriteNode] = []
    private var shadows: [SKSpriteNode] = []
    private var projectileNodes: [Int: SKSpriteNode] = [:]
    private var echoNodes: [SKSpriteNode] = []
    private var pickupNodes: [SKSpriteNode] = []
    /// A faint outline where the player's echo would begin.
    private let echoMarker = SKSpriteNode()
    private var lasting: [SKSpriteNode] = []
    private var lastingUsed = 0

    private var lastTime: TimeInterval?
    private var accumulator: TimeInterval = 0
    /// Ticks of white flash left per fighter.
    private var flash = [0, 0]
    /// The echo's height one tick ago, to tell rising from falling.
    private var echoHeights: [Int: Double] = [:]
    private var shownOpening = false

    init(controller: FightController, textures: Textures, settings: GameSettings) {
        self.controller = controller
        self.textures = textures
        self.settings = settings
        hud = FightHUD(textures: textures, controller: controller)
        controls = TouchControls(textures: textures, controller: controller)
        effects = EffectLayer(textures: textures)
        super.init(size: CGSize(width: 480, height: 234))
        scaleMode = .aspectFill
        anchorPoint = .zero
        backgroundColor = Theme.night.uiColor

        addChild(world)
        buildStage()
        buildFighters()
        effects.zPosition = 40
        world.addChild(effects)
        hud.zPosition = 100
        addChild(hud)
        controls.zPosition = 110
        controls.isHidden = controller.isWatching
        addChild(controls)
        apply(settings)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard.") }

    func apply(_ settings: GameSettings) {
        self.settings = settings
        effects.reducedMotion = settings.reducedMotion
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

    /// Picks the game pixel size for a view of this many points.
    func arrange(in view: CGSize, scale: CGFloat, insets safeArea: UIEdgeInsets) {
        let pixels = CGSize(width: view.width * scale, height: view.height * scale)
        var k = max(1, Int((pixels.height / 230).rounded()))
        // Wide enough for both fighters at their furthest apart, tall enough for a jump.
        while k > 1, pixels.width / CGFloat(k) < 380 || pixels.height / CGFloat(k) < 190 { k -= 1 }
        // Not rounded: the scene then fills the view at exactly k screen pixels per game pixel.
        size = CGSize(width: pixels.width / CGFloat(k), height: pixels.height / CGFloat(k))
        let perPoint = scale / CGFloat(k)
        insets = Insets(
            left: (safeArea.left * perPoint).rounded(), right: (safeArea.right * perPoint).rounded(),
            bottom: (safeArea.bottom * perPoint).rounded(), top: (safeArea.top * perPoint).rounded())
        layout()
    }

    private func layout() {
        // Never higher than the floor painted on the stage reaches, or a gap shows under it.
        floorY = min((size.height * 0.17).rounded(), CGFloat(StageArt.height - StageArt.floorRow))
        hud.layout(size: size, insets: insets)
        controls.layout(size: size, insets: insets)
        effects.layout(size: size, floorY: floorY)
        render()
    }

    // MARK: Building

    private func buildStage() {
        let scene = textures.stage(controller.plan.stage)
        // Shows where the view is taller than the stage.
        backgroundColor = scene.layers[0].image[0, 0].uiColor
        for (index, layer) in scene.layers.enumerated() {
            let node = SKSpriteNode(texture: layer.image.texture)
            node.anchorPoint = CGPoint(x: 0.5, y: 0)
            node.zPosition = Self.stageOrder(layer: index)
            world.addChild(node)
            let lift = StageArt.height - layer.top - layer.image.height
            stageLayers.append((node, CGFloat(layer.depth), CGFloat(lift)))
        }
        for light in scene.lights {
            let node = SKSpriteNode(texture: textures[.glow(radius: light.radius, color: light.color)])
            node.zPosition = Self.stageOrder(layer: light.layer) + 0.04
            node.blendMode = .add
            world.addChild(node)
            let depth = stageLayers.indices.contains(light.layer) ? stageLayers[light.layer].depth : 1
            lights.append((node, light, depth))
        }
        for (index, actor) in scene.actors.enumerated() {
            let frames = actor.frames.map(\.texture)
            let node = SKSpriteNode(texture: frames.first)
            node.anchorPoint = .zero
            // Later ones stand in front of earlier ones.
            node.zPosition = Self.stageOrder(layer: actor.after) + 0.05 + CGFloat(index) * 0.0005
            world.addChild(node)
            actors.append((node, actor, frames, actor.cheers.map(\.texture)))
        }
        effects.weather = scene.weather
    }

    /// The stage's layers come first, a tenth apart, well under everything that fights.
    private static func stageOrder(layer: Int) -> CGFloat { CGFloat(layer) * 0.1 }

    private func flickerLights() {
        for (node, light, _) in lights {
            if settings.reducedMotion {
                node.removeAction(forKey: "flicker")
                node.alpha = 1
            } else if node.action(forKey: "flicker") == nil {
                let flicker = SKAction.sequence([
                    .fadeAlpha(to: 0.55, duration: 0.5 + Double(light.x % 5) * 0.13),
                    .fadeAlpha(to: 1, duration: 0.35 + Double(light.y % 7) * 0.09),
                ])
                node.run(.repeatForever(flicker), withKey: "flicker")
            }
        }
    }

    private func buildFighters() {
        for side in 0..<2 {
            let node = SKSpriteNode()
            node.anchorPoint = Self.anchor
            node.size = CGSize(width: FighterArt.width, height: FighterArt.height)
            node.zPosition = 20 + CGFloat(side) * 0.1
            world.addChild(node)
            fighterNodes.append(node)

            let shadow = SKSpriteNode(texture: textures[.shadow])
            shadow.zPosition = 11
            world.addChild(shadow)
            shadows.append(shadow)
        }
        echoMarker.anchorPoint = Self.anchor
        echoMarker.size = CGSize(width: FighterArt.width, height: FighterArt.height)
        echoMarker.zPosition = 10
        echoMarker.alpha = 0.28
        echoMarker.isHidden = true
        world.addChild(echoMarker)
    }

    /// The point of a fighter drawing that stands on the floor.
    static let anchor = CGPoint(
        x: CGFloat(FighterArt.anchorX) / CGFloat(FighterArt.width),
        y: CGFloat(FighterArt.height - FighterArt.anchorY) / CGFloat(FighterArt.height))

    /// Arena position to scene position.
    func point(x: Double, y: Double) -> CGPoint {
        CGPoint(x: (size.width / 2 + CGFloat(x) - cameraX).rounded(), y: (floorY + CGFloat(y)).rounded())
    }

    // MARK: Time

    override func update(_ currentTime: TimeInterval) {
        let elapsed = min(currentTime - (lastTime ?? currentTime), 0.1)
        lastTime = currentTime
        if !shownOpening {
            shownOpening = true
            handle(controller.open())
        }
        guard !controller.isPaused else {
            accumulator = 0
            return
        }
        accumulator += elapsed
        var steps = 0
        while accumulator >= 1.0 / 60, steps < 4 {
            accumulator -= 1.0 / 60
            steps += 1
            // Older flashes fade before newer hits arrive.
            flash = flash.map { max(0, $0 - 1) }
            stageTick &+= 1
            cheering = max(0, cheering - 1)
            let events = controller.tick()
            handle(events)
            effects.tick()
            hud.tick()
        }
        // A long stall is skipped, not replayed.
        if steps == 4 { accumulator = 0 }
        render()
    }

    private func handle(_ events: [FightEvent]) {
        guard !events.isEmpty else { return }
        let match = controller.session.match
        for event in events {
            switch event {
            case .hit(let victim, let x, let y, _, let heavy, _, _):
                flash[victim] = heavy ? 5 : 3
                effects.spark(heavy ? .heavy : .hit, at: point(x: x, y: y))
                if heavy {
                    effects.shake(4)
                    cheer(60)
                }
            case .blocked(_, let x, let y):
                effects.spark(.block, at: point(x: x, y: y))
            case .clash(let x, let y):
                effects.spark(.clash, at: point(x: x, y: y))
            case .countered(let side):
                effects.spark(.counter, at: chest(of: side))
                effects.shake(3)
                cheer(60)
            case .warp(_, let x, let y):
                effects.spark(.warp, at: point(x: x, y: y + 40))
            case .heal(let side):
                effects.spark(.heal, at: chest(of: side))
            case .echo(let side):
                effects.spark(.echo, at: chest(of: side))
                effects.flashScreen(Theme.echo(side: side), strength: 0.22)
            case .jump(let side), .land(let side):
                effects.spark(.dust, at: point(x: match.fighters[side].x, y: 4))
            case .knockdown(let side):
                effects.spark(.dust, at: point(x: match.fighters[side].x, y: 6))
                effects.shake(5)
                cheer(90)
            case .pickup(let side, _):
                effects.spark(.pickup, at: chest(of: side))
            case .knockedOut:
                effects.shake(7)
                effects.flashScreen(Tint(0xFFFFFF), strength: 0.55)
                cheer(240)
            case .fight:
                cheer(45)
            case .roundEnd, .matchEnd:
                cheer(240)
            default:
                break
            }
        }
        hud.handle(events)
        if !controller.isWatching { controls.handle(events) }
    }

    /// The crowd, where there is one, throws its arms up for a while.
    private func cheer(_ ticks: Int) {
        cheering = max(cheering, ticks)
    }

    private func chest(of side: Int) -> CGPoint {
        let fighter = controller.session.match.fighters[side]
        return point(x: fighter.x, y: fighter.y + 46)
    }

    // MARK: Drawing

    private func render() {
        let match = controller.session.match
        guard fighterNodes.count == 2 else { return }
        let limit = max(0, CGFloat(StageArt.width) / 2 - size.width / 2)
        let middle = CGFloat(match.fighters[0].x + match.fighters[1].x) / 2
        cameraX = min(max(middle.rounded(), -limit), limit)

        world.position = effects.shakeOffset
        placeStage()
        placeFighters(match)
        placeEchoes(match)
        placeProjectiles(match)
        placePickups(match)
        placeBeamsAndBursts(match)
        hud.update(match)
        controls.update(match)
    }

    private func placeStage() {
        let bottom = floorY - CGFloat(StageArt.height - StageArt.floorRow)
        for (node, depth, lift) in stageLayers {
            node.position = CGPoint(x: (size.width / 2 - cameraX * depth).rounded(), y: bottom + lift)
        }
        let half = CGFloat(StageArt.width) / 2
        for (node, light, depth) in lights {
            let left = (size.width / 2 - cameraX * depth).rounded() - half
            node.position = CGPoint(x: left + CGFloat(light.x), y: bottom + CGFloat(StageArt.height - light.y))
        }
        // With motion reduced, the stage holds still.
        let tick = settings.reducedMotion ? 0 : stageTick
        for (node, actor, frames, cheers) in actors {
            let shown = actor.picture(tick: tick, cheering: cheering > 0 && !settings.reducedMotion)
            let texture = (shown.cheering ? cheers : frames)[shown.index]
            if node.texture !== texture || node.size != texture.size() { node.show(texture) }
            let left = (size.width / 2 - cameraX * actor.depth).rounded() - half
            node.position = CGPoint(
                x: left + CGFloat(actor.left(tick: tick).rounded()),
                y: bottom + CGFloat(StageArt.height - actor.y) - texture.size().height)
        }
    }

    private func variant(_ side: Int) -> Int {
        side == 1 && controller.plan.setup.first == controller.plan.setup.second ? 1 : 0
    }

    private func placeFighters(_ match: Match) {
        for side in 0..<2 {
            let fighter = match.fighters[side]
            let pose = PoseKey.of(
                spec: fighter.spec, stance: fighter.stance, time: fighter.time, slot: fighter.slot,
                crouched: fighter.crouched, walking: fighter.walking, rising: fighter.vy > 0)
            let node = fighterNodes[side]
            node.texture = flash[side] > 2
                ? textures[.flash(fighter.spec.id, pose, variant: variant(side))]
                : textures[.sprite(fighter.spec.id, pose, variant: variant(side))]
            node.position = point(x: fighter.x, y: fighter.y)
            node.xScale = CGFloat(fighter.facing)
            // Whoever is attacking is drawn in front.
            node.zPosition = fighter.stance == .attacking ? 21 : 20 + CGFloat(side) * 0.1

            let shadow = shadows[side]
            shadow.position = CGPoint(x: node.position.x, y: floorY - 1)
            let shrink = max(0.45, 1 - CGFloat(fighter.y) / 160)
            shadow.xScale = shrink * CGFloat(fighter.spec.width / 24)
        }

        let showMarker = !controller.isWatching && match.phase == .fighting && match.canEcho(0)
        echoMarker.isHidden = !showMarker
        if showMarker, let start = match.echoStart(0) {
            let spec = match.fighters[0].spec
            let pose = PoseKey.of(
                spec: spec, stance: start.stance, time: start.time, slot: start.slot, crouched: start.crouched,
                walking: start.walking, rising: false)
            echoMarker.texture = textures[.ghost(spec.id, pose, variant: variant(0), side: 0, phase: match.tick / 8 % 3)]
            echoMarker.position = point(x: start.x, y: start.y)
            echoMarker.xScale = CGFloat(start.facing)
        }
    }

    private func placeEchoes(_ match: Match) {
        while echoNodes.count < match.echoes.count {
            let node = SKSpriteNode()
            node.anchorPoint = Self.anchor
            node.size = CGSize(width: FighterArt.width, height: FighterArt.height)
            node.zPosition = 12
            world.addChild(node)
            echoNodes.append(node)
        }
        for (index, node) in echoNodes.enumerated() {
            guard index < match.echoes.count else {
                node.isHidden = true
                continue
            }
            let echo = match.echoes[index]
            let spec = match.fighters[echo.owner].spec
            let snapshot = echo.pose
            let before = echoHeights[echo.owner] ?? snapshot.y
            echoHeights[echo.owner] = snapshot.y
            let pose = PoseKey.of(
                spec: spec, stance: snapshot.stance, time: snapshot.time, slot: snapshot.slot,
                crouched: snapshot.crouched, walking: snapshot.walking, rising: snapshot.y > before)
            node.isHidden = false
            node.texture = textures[.ghost(spec.id, pose, variant: variant(echo.owner), side: echo.owner,
                                           phase: match.tick / 4 % 3)]
            node.position = point(x: snapshot.x, y: snapshot.y)
            node.xScale = CGFloat(snapshot.facing)
        }
    }

    private func placeProjectiles(_ match: Match) {
        var seen: Set<Int> = []
        for shot in match.projectiles {
            seen.insert(shot.id)
            let node = projectileNodes[shot.id] ?? {
                let node = SKSpriteNode()
                node.zPosition = 30
                world.addChild(node)
                projectileNodes[shot.id] = node
                return node
            }()
            // Things still waiting to fall are not there yet.
            node.isHidden = shot.flight == .drop && shot.age == 0 && shot.y > 150
            let key = Textures.Key.projectile(
                shot.visual, frame: shot.age / 5 % EffectArt.projectileFrames, width: Int(shot.width),
                height: Int(shot.height), ghost: shot.fromEcho ? shot.owner : nil)
            node.show(textures[key])
            let base: CGFloat? = switch shot.visual {
            case .thorns: -2
            case .vines: -4
            case .gas: -3
            case .wire, .wave, .blast: 0
            default: nil
            }
            if let base {
                node.anchorPoint = CGPoint(x: 0.5, y: 0)
                let at = point(x: shot.x, y: shot.y)
                node.position = CGPoint(x: at.x, y: at.y + base)
            } else {
                node.anchorPoint = CGPoint(x: 0.5, y: 0.5)
                node.position = point(x: shot.x, y: shot.y + shot.height / 2)
            }
            node.xScale = shot.vx < 0 ? -1 : 1
            node.alpha = shot.isArmed || shot.flight != .trap ? 1 : 0.55
        }
        for (id, node) in projectileNodes where !seen.contains(id) {
            node.removeFromParent()
            projectileNodes[id] = nil
        }
    }

    private func placePickups(_ match: Match) {
        while pickupNodes.count < match.pickups.count {
            let node = SKSpriteNode()
            node.zPosition = 15
            world.addChild(node)
            pickupNodes.append(node)
        }
        for (index, node) in pickupNodes.enumerated() {
            guard index < match.pickups.count else {
                node.isHidden = true
                continue
            }
            let pickup = match.pickups[index]
            node.isHidden = false
            node.show(textures[.pickup(pickup.kind)])
            let bob = (sin(Double(pickup.age) / 10) * 2).rounded()
            node.position = point(x: pickup.x, y: pickup.y + 12 + (settings.reducedMotion ? 0 : bob))
        }
    }

    /// Beams and shockwaves last as long as the move that makes them, live or echoed.
    private func placeBeamsAndBursts(_ match: Match) {
        lastingUsed = 0
        for (side, fighter) in match.fighters.enumerated() where fighter.stance == .attacking {
            guard let slot = fighter.slot else { continue }
            addLasting(fighter.spec.move(for: slot), time: fighter.time, x: fighter.x, y: fighter.y,
                       facing: fighter.facing, width: fighter.spec.width, ghost: nil, side: side)
        }
        for echo in match.echoes {
            let snapshot = echo.pose
            guard snapshot.stance == .attacking, let slot = snapshot.slot else { continue }
            let spec = match.fighters[echo.owner].spec
            addLasting(spec.move(for: slot), time: snapshot.time, x: snapshot.x, y: snapshot.y,
                       facing: snapshot.facing, width: spec.width, ghost: echo.owner, side: echo.owner)
        }
        for index in lastingUsed..<lasting.count { lasting[index].isHidden = true }
    }

    private func addLasting(
        _ move: Move, time: Int, x: Double, y: Double, facing: Double, width: Double, ghost: Int?, side: Int
    ) {
        guard move.kind == .beam || move.kind == .burst, move.isActive(at: time) else { return }
        if lastingUsed == lasting.count {
            let node = SKSpriteNode()
            node.zPosition = 31
            world.addChild(node)
            lasting.append(node)
        }
        let node = lasting[lastingUsed]
        lastingUsed += 1
        node.isHidden = false
        if move.kind == .beam {
            node.show(textures[.beam(move.visual, length: Int(move.reach), frame: time / 3 % 4, ghost: ghost)])
            node.anchorPoint = CGPoint(x: 0, y: 0.5)
            node.position = point(x: x + facing * width / 2, y: y + 51)
            node.xScale = CGFloat(facing)
        } else {
            let frame = min(EffectArt.burstFrames - 1, max(0, (time - move.startup) * EffectArt.burstFrames / max(1, move.active)))
            node.show(textures[.burst(move.visual, radius: Int(move.reach), frame: frame, ghost: ghost)])
            node.anchorPoint = CGPoint(x: 0.5, y: 0.5)
            node.position = point(x: x, y: y + 46)
            node.xScale = 1
        }
    }

    // MARK: Touches

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            let location = touch.location(in: self)
            if hud.isPauseButton(location) {
                controller.pause()
            } else if !controls.isHidden {
                controls.begin(ObjectIdentifier(touch), at: location)
            }
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches where !controls.isHidden {
            controls.move(ObjectIdentifier(touch), to: touch.location(in: self))
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches { controls.end(ObjectIdentifier(touch)) }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches { controls.end(ObjectIdentifier(touch)) }
    }
}
