import AfterblowArt
import AfterblowData
import AfterblowEngine
import SpriteKit

/// The pad under the left thumb and the buttons under the right.
///
/// The pad stays where it is, wherever the thumb lands. Whoever likes it better can have a stick
/// that turns up under the thumb and follows it. Buttons can be slid between without lifting. All
/// of it turns to glass while somebody fights behind it.
final class TouchControls: SKNode {
    private let textures: Textures
    private let controller: FightController
    private let side: Int
    private var input: FightInput { controller.inputs[side] }
    private var area = CGSize(width: 480, height: 234)
    private var scale: CGFloat = 1
    private var opacity: CGFloat = 0.65
    private var style = StickStyle.fixed

    @MainActor
    private struct Pad {
        let button: Buttons
        let title: String
        let icon: ControlArt.Icon
        var color: Tint
        let radius: CGFloat
        /// From the bottom right corner.
        let offset: CGPoint
        let node = SKSpriteNode()
        let picture = SKSpriteNode()
        let label = SKSpriteNode()
        var center = CGPoint.zero
        var size: CGFloat = 0
        var level = 0
        /// 1 while somebody is right behind it.
        var glass: CGFloat = 0

        func covers(_ body: CGRect) -> Bool { TouchControls.covers(body, center: center, radius: size) }
    }

    private static func covers(_ body: CGRect, center: CGPoint, radius: CGFloat) -> Bool {
        let x = min(max(center.x, body.minX), body.maxX), y = min(max(center.y, body.minY), body.maxY)
        return hypot(x - center.x, y - center.y) < radius
    }

    private var pads: [Pad] = [
        Pad(button: .block, title: "GUARD", icon: .block, color: Theme.muted, radius: 17, offset: CGPoint(x: -112, y: 24)),
        Pad(button: .light, title: "LIGHT", icon: .light, color: Theme.ink, radius: 20, offset: CGPoint(x: -69, y: 28)),
        Pad(button: .heavy, title: "HEAVY", icon: .heavy, color: Theme.ember, radius: 20, offset: CGPoint(x: -25, y: 44)),
        Pad(button: .special, title: "SPECIAL", icon: .special, color: Theme.gold, radius: 21, offset: CGPoint(x: -64, y: 74)),
        Pad(button: .echo, title: "AGAIN", icon: .echo, color: Theme.cyan, radius: 16, offset: CGPoint(x: -111, y: 65)),
        Pad(button: .surge, title: "SURGE", icon: .surge, color: Theme.rose, radius: 16, offset: CGPoint(x: -22, y: 90)),
    ]

    private let stickBase = SKSpriteNode()
    private let stickKnob = SKSpriteNode()
    private var stickHome = CGPoint.zero
    private var stickOrigin = CGPoint.zero
    private var stickTouch: ObjectIdentifier?
    /// 1 while somebody is right behind the pad or the stick.
    private var stickGlass: CGFloat = 0
    private var buttonTouches: [ObjectIdentifier: Buttons] = [:]
    private var ticks = 0
    private var deniedEcho = 0

    init(textures: Textures, controller: FightController, side: Int) {
        self.textures = textures
        self.controller = controller
        self.side = side
        super.init()
        addChild(stickBase)
        stickKnob.zPosition = 0.1
        addChild(stickKnob)
        for index in pads.indices {
            // The button looks like what it calls.
            if pads[index].button == .echo { pads[index].color = controller.plan.looks[side].echo.tint }
            addChild(pads[index].node)
            pads[index].picture.zPosition = 0.1
            addChild(pads[index].picture)
            pads[index].label.zPosition = 0.2
            addChild(pads[index].label)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard.") }

    func configure(scale: CGFloat, opacity: CGFloat, stick: StickStyle) {
        self.scale = scale
        self.opacity = opacity
        guard style != stick else { return }
        style = stick
        // Whatever is under the thumb right now has to be pushed again.
        stickTouch = nil
        input.setStick([])
    }

    /// Half the size of the pad or of the stick's plate.
    private var reach: CGFloat { ((style == .fixed ? 36 : 30) * scale).rounded() }

    func layout(size: CGSize, insets: FightScene.Insets) {
        area = size
        let corner = CGPoint(x: size.width - max(insets.right, 6), y: max(insets.bottom, 4))
        for index in pads.indices {
            var pad = pads[index]
            pad.size = (pad.radius * scale).rounded()
            pad.center = CGPoint(
                x: (corner.x + pad.offset.x * scale).rounded(), y: (corner.y + pad.offset.y * scale).rounded())
            let radius = Int(pad.size * 2)
            // What is full of its own color gets a white picture.
            let color = pad.button == .echo || pad.button == .surge ? Theme.ink : pad.color
            pad.picture.show(textures[.icon(pad.icon, color: color, dot: ControlArt.dot(for: pad.icon, radius: radius))])
            pad.label.show(textures[.text(pad.title, size: 2, color: Theme.ink, outline: true)])
            pads[index] = pad
            place(index, at: pad.center)
            paint(index, pressed: false)
        }
        let radius = reach
        stickHome = CGPoint(x: (max(insets.left, 6) + radius + (style == .fixed ? 8 : 12)).rounded(), y: (corner.y + radius + (style == .fixed ? 6 : 8)).rounded())
        shownWays = nil
        if style == .floating {
            stickBase.show(textures[.disc(radius: Int(radius * 2), fill: Tint(0x1D1833, alpha: 110), edge: Theme.edge, level: 0)])
        }
        stickKnob.isHidden = style == .fixed
        stickKnob.show(textures[.disc(radius: Int((26 * scale).rounded()), fill: Tint(0x6C619C, alpha: 220), edge: Theme.ink, level: 0)])
        if stickTouch == nil { restStick() }
    }

    /// The picture a little above the middle, and the word across the lower edge.
    private func place(_ index: Int, at point: CGPoint) {
        pads[index].node.position = point
        pads[index].picture.position = CGPoint(x: point.x, y: point.y + 3)
        pads[index].label.position = CGPoint(x: point.x, y: point.y - pads[index].size + 6)
    }

    /// What neither thumb needs, from the stick to the first button.
    var clear: (left: CGFloat, right: CGFloat) {
        (stickHome.x + reach, pads.map { $0.center.x - $0.size }.min() ?? area.width)
    }

    private func paint(_ index: Int, pressed: Bool) {
        let pad = pads[index]
        let fill = pressed ? Tint(pad.color.r, pad.color.g, pad.color.b, 190) : Tint(0x1D1833, alpha: 170)
        pad.node.show(textures[.disc(radius: Int(pad.size * 2), fill: fill, edge: pad.color, level: pad.level)])
    }

    private func restStick() {
        stickBase.position = stickHome
        stickKnob.position = stickHome
    }

    /// The buttons and the stick by name and place, for VoiceOver and the automated tests.
    var targets: [(name: String, frame: CGRect)] {
        func square(_ center: CGPoint, _ half: CGFloat) -> CGRect {
            CGRect(x: center.x - half, y: center.y - half, width: half * 2, height: half * 2)
        }
        return [("Stick", square(stickHome, reach))] + pads.map { ($0.title.capitalized, square($0.center, $0.size)) }
    }

    // MARK: Touches

    private func pad(at point: CGPoint, slack: CGFloat) -> Buttons? {
        var best: (distance: CGFloat, button: Buttons)?
        for pad in pads {
            let distance = hypot(point.x - pad.center.x, point.y - pad.center.y) - pad.size
            if distance <= slack, distance < best?.distance ?? .infinity { best = (distance, pad.button) }
        }
        return best?.button
    }

    func begin(_ touch: ObjectIdentifier, at point: CGPoint) {
        if let button = pad(at: point, slack: 9) {
            buttonTouches[touch] = button
            input.set(touch: touch, to: button)
        } else if stickTouch == nil, point.x < area.width * 0.45, point.y < area.height * 0.72 {
            stickTouch = touch
            if style == .floating {
                stickOrigin = CGPoint(x: max(point.x, reach + 2), y: max(point.y, reach + 2))
                stickBase.position = stickOrigin
            } else {
                stickOrigin = stickHome
            }
            steer(to: point)
        }
    }

    func move(_ touch: ObjectIdentifier, to point: CGPoint) {
        if touch == stickTouch {
            steer(to: point)
        } else if let current = buttonTouches[touch] {
            let next = pad(at: point, slack: 9) ?? []
            if next != current {
                buttonTouches[touch] = next
                input.set(touch: touch, to: next)
            }
        }
    }

    func end(_ touch: ObjectIdentifier) {
        if touch == stickTouch {
            stickTouch = nil
            input.setStick([])
            restStick()
        }
        buttonTouches[touch] = nil
        input.release(touch: touch)
    }

    private func steer(to point: CGPoint) {
        var dx = point.x - stickOrigin.x, dy = point.y - stickOrigin.y
        let distance = hypot(dx, dy)
        let reach = 24 * scale
        // The floating one is dragged along when the thumb goes past its edge. The pad stays.
        if style == .floating, distance > reach * 1.5 {
            let pull = (distance - reach * 1.5) / distance
            stickOrigin.x += dx * pull
            stickOrigin.y += dy * pull
            stickBase.position = stickOrigin
            dx = point.x - stickOrigin.x
            dy = point.y - stickOrigin.y
        }
        input.setStick(Buttons(stick: dx / reach, dy / reach))
        let limited = min(1, reach / max(0.001, hypot(dx, dy)))
        stickKnob.position = CGPoint(
            x: (stickOrigin.x + dx * limited).rounded(), y: (stickOrigin.y + dy * limited).rounded())
    }

    // MARK: State

    func handle(_ events: [FightEvent]) {
        for case .denied(let who) in events where who == side { deniedEcho = 18 }
    }

    /// `bodies` is where the fighters are, in units of the layout.
    func update(_ match: Match, bodies: [CGRect]) {
        guard !isHidden else { return }
        ticks = match.tick
        deniedEcho = max(0, deniedEcho - 1)
        let held = input.held
        let me = match.fighters[side]
        let ready = match.canEcho(side)
        // A nudge when the echo would land.
        let connects = ready && ticks % 4 == 0 ? match.echoWouldConnect(side) != nil : nil
        if let connects { echoConnects = connects }
        if !ready { echoConnects = false }

        for index in pads.indices {
            let button = pads[index].button
            var alpha = opacity
            var level = 0
            var shift = CGPoint.zero
            if button == .echo {
                level = ready ? 16 : Int(min(1, me.charge / 100) * 15)
                if ready { alpha = min(1, opacity + 0.25) }
                if echoConnects, ticks / 5 % 2 == 0 { level = 0; alpha = 1 }
                if deniedEcho > 0 { shift.x = deniedEcho % 4 < 2 ? 2 : -2 }
            } else if button == .surge {
                level = Int(me.surge / 100 * 16)
                if level >= 16 { alpha = ticks / 6 % 2 == 0 ? 1 : opacity }
            }
            // Whoever wants the buttons to cover everything has said so in the settings.
            let isBehind = opacity < 1 && bodies.contains { pads[index].covers($0) }
            pads[index].glass += ((isBehind ? 1 : 0) - pads[index].glass) * 0.14
            alpha *= 1 - 0.6 * pads[index].glass
            pads[index].level = level
            let isPressed = held.contains(button)
            paint(index, pressed: isPressed)
            place(index, at: CGPoint(x: pads[index].center.x + shift.x, y: pads[index].center.y - (isPressed ? 1 : 0)))
            pads[index].node.alpha = isPressed ? 1 : alpha
            pads[index].picture.alpha = isPressed ? 1 : min(1, alpha + 0.25)
            pads[index].label.alpha = min(1, alpha + 0.2)
        }
        let isBehindStick = opacity < 1 && bodies.contains { Self.covers($0, center: stickBase.position, radius: reach) }
        stickGlass += ((isBehindStick ? 1 : 0) - stickGlass) * 0.14
        let glass = 1 - 0.6 * stickGlass
        stickBase.alpha = (style == .fixed ? min(1, opacity + 0.15) : opacity) * glass
        stickKnob.alpha = min(1, opacity + 0.2) * glass
        if style == .fixed {
            let ways = held.intersection([.left, .right, .up, .down])
            if ways != shownWays {
                shownWays = ways
                stickBase.show(textures[.pad(radius: Int(reach * 2), held: ways, light: Theme.cyan)])
            }
            return
        }
        // A keyboard or nothing: the knob leans where the fighter is being sent.
        if stickTouch == nil {
            let x: CGFloat = held.contains(.left) ? -14 : held.contains(.right) ? 14 : 0
            let y: CGFloat = held.contains(.up) ? 14 : held.contains(.down) ? -14 : 0
            stickKnob.position = CGPoint(x: stickHome.x + x, y: stickHome.y + y)
        }
    }

    private var echoConnects = false
    /// Which arrows of the pad are lit.
    private var shownWays: Buttons?
}
