import AfterblowArt
import SpriteKit

/// Sparks, weather, screen shake and flashes.
final class EffectLayer: SKNode {
    var reducedMotion = false {
        didSet { if reducedMotion != oldValue { buildWeather() } }
    }
    var weather = StageArt.Weather.clear {
        didSet { buildWeather() }
    }
    private(set) var shakeOffset = CGPoint.zero

    private let textures: Textures
    private var sparks: [(node: SKSpriteNode, kind: EffectArt.Spark, age: Int)] = []
    private var drifters: [(node: SKSpriteNode, velocity: CGVector, sway: Double)] = []
    private let flashNode = SKSpriteNode(color: .white, size: .zero)
    private var flashStrength: CGFloat = 0
    private var shakeStrength: CGFloat = 0
    private var ticks = 0
    private var area = CGSize(width: 480, height: 234)
    private var floorY: CGFloat = 40

    init(textures: Textures) {
        self.textures = textures
        super.init()
        flashNode.anchorPoint = .zero
        flashNode.zPosition = 8
        flashNode.alpha = 0
        addChild(flashNode)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard.") }

    func layout(size: CGSize, floorY: CGFloat) {
        let changed = size != area
        area = size
        self.floorY = floorY
        flashNode.size = CGSize(width: size.width + 32, height: size.height + 32)
        flashNode.position = CGPoint(x: -16, y: -16)
        if changed { buildWeather() }
    }

    // MARK: Events

    func spark(_ kind: EffectArt.Spark, at point: CGPoint) {
        let node = SKSpriteNode(texture: textures[.spark(kind, frame: 0)])
        node.position = point
        node.zPosition = 2
        node.xScale = Bool.random() ? 1 : -1
        addChild(node)
        sparks.append((node, kind, 0))
    }

    func shake(_ strength: CGFloat) {
        guard !reducedMotion else { return }
        shakeStrength = max(shakeStrength, strength)
    }

    func flashScreen(_ tint: Tint, strength: CGFloat) {
        guard !reducedMotion else { return }
        flashNode.color = tint.uiColor
        flashStrength = strength
    }

    // MARK: Time

    func tick() {
        ticks += 1
        for index in sparks.indices.reversed() {
            sparks[index].age += 1
            let frame = sparks[index].age / 3
            if frame >= sparks[index].kind.frames {
                sparks[index].node.removeFromParent()
                sparks.remove(at: index)
            } else {
                sparks[index].node.texture = textures[.spark(sparks[index].kind, frame: frame)]
            }
        }

        if shakeStrength > 0.5 {
            let reach = shakeStrength.rounded()
            shakeOffset = CGPoint(x: ticks % 4 < 2 ? reach : -reach, y: ticks % 3 == 0 ? (reach / 2).rounded() : 0)
            shakeStrength *= 0.82
        } else {
            shakeStrength = 0
            shakeOffset = .zero
        }

        flashStrength *= 0.86
        flashNode.alpha = flashStrength > 0.02 ? flashStrength : 0

        drift()
    }

    // MARK: Weather

    private func buildWeather() {
        drifters.forEach { $0.node.removeFromParent() }
        drifters = []
        guard !reducedMotion, weather != .clear else { return }
        let count = weather == .rain ? 56 : weather == .motes ? 22 : 36
        for _ in 0..<count {
            let node: SKSpriteNode
            let velocity: CGVector
            switch weather {
            case .snow:
                let size = CGFloat(Int.random(in: 1...2))
                node = SKSpriteNode(color: Tint(0xDCE6FF, alpha: 200).uiColor, size: CGSize(width: size, height: size))
                velocity = CGVector(dx: .random(in: -0.1...0.1), dy: -.random(in: 0.25...0.6) * size)
            case .embers:
                node = SKSpriteNode(color: Tint(0xFF9A4A, alpha: 210).uiColor, size: CGSize(width: 1, height: 1))
                velocity = CGVector(dx: .random(in: -0.15...0.35), dy: .random(in: 0.2...0.7))
            case .motes:
                node = SKSpriteNode(color: Tint(0xF2D78A, alpha: 110).uiColor, size: CGSize(width: 1, height: 1))
                velocity = CGVector(dx: .random(in: -0.08...0.08), dy: .random(in: -0.05...0.1))
            case .rain:
                node = SKSpriteNode(color: Tint(0x8FB4E8, alpha: 90).uiColor, size: CGSize(width: 1, height: 5))
                velocity = CGVector(dx: -0.8, dy: -.random(in: 4.5...6))
            case .clear:
                return
            }
            node.position = CGPoint(x: .random(in: 0...area.width), y: .random(in: 0...area.height))
            node.zPosition = 6
            addChild(node)
            drifters.append((node, velocity, .random(in: 0...6.28)))
        }
    }

    private func drift() {
        for drifter in drifters {
            var p = drifter.node.position
            p.x += drifter.velocity.dx
            p.y += drifter.velocity.dy
            if weather == .snow || weather == .motes {
                p.x += CGFloat(sin(Double(ticks) / 40 + drifter.sway)) * 0.15
            }
            // Leaving one edge brings it back on the other.
            if p.y < 0 { p.y += area.height; p.x = .random(in: 0...area.width) }
            if p.y > area.height { p.y -= area.height; p.x = .random(in: 0...area.width) }
            if p.x < 0 { p.x += area.width }
            if p.x > area.width { p.x -= area.width }
            drifter.node.position = p
        }
    }
}
