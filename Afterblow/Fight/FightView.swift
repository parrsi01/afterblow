import AfterblowData
import AfterblowEngine
import SpriteKit
import SwiftUI
import UIKit

/// The SpriteKit view inside SwiftUI. It also reads a hardware keyboard, which is how
/// the game is played on a Mac.
struct FightView: UIViewRepresentable {
    let controller: FightController
    let textures: Textures
    let settings: GameSettings
    var seat = Seat.whole
    /// Without the buttons, for somebody with a game controller.
    let isBare: Bool
    let onTouch: () -> Void

    func makeUIView(context: Context) -> FightFrame {
        let view = FightSKView(controller: controller, textures: textures, settings: settings, seat: seat)
        view.fightScene.onTouch = onTouch
        return FightFrame(view)
    }

    func updateUIView(_ frame: FightFrame, context: Context) {
        let view = frame.fight
        view.fightScene.apply(settings, isBare: isBare)
        frame.describeControls()
        // A menu may have taken the keyboard away. A fight that is over leaves it alone,
        // so that a view on its way out cannot take it from the rematch.
        if seat != .end(1), !controller.isPaused, controller.outcome == nil, view.window != nil, !view.isFirstResponder {
            view.becomeFirstResponder()
        }
    }

    static func dismantleUIView(_ frame: FightFrame, coordinator: ()) {
        frame.fight.presentScene(nil)
    }
}

/// Holds the SpriteKit view and tells VoiceOver and the automated tests what is on it.
///
/// The controls are drawn by SpriteKit, and `SKView` answers questions about accessibility
/// itself, without knowing about them. Its parent gets asked first. It also turns the picture
/// towards whoever sits at one end of the screen.
final class FightFrame: UIView {
    let fight: FightSKView
    /// What is really turned. `SKView` goes by its own frame, and draws everything too wide
    /// and too high if that lies on its side.
    private let turntable = UIView()

    init(_ fight: FightSKView) {
        self.fight = fight
        super.init(frame: .zero)
        addSubview(turntable)
        turntable.addSubview(fight)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard.") }

    override func layoutSubviews() {
        super.layoutSubviews()
        let seat = fight.fightScene.seat
        if seat.isShared {
            fight.edges = seat.edges(safeAreaInsets)
            turntable.bounds = CGRect(x: 0, y: 0, width: bounds.height, height: bounds.width)
            turntable.center = CGPoint(x: bounds.midX, y: bounds.midY)
            turntable.transform = CGAffineTransform(rotationAngle: seat.turn)
        } else {
            turntable.frame = bounds
        }
        fight.frame = turntable.bounds
        fight.layoutIfNeeded()
        describeControls()
        trylog("frame \(bounds.size) safe \(safeAreaInsets) fight \(fight.bounds.size) " + (accessibilityElements ?? []).compactMap { ($0 as? UIAccessibilityElement).map { "\($0.accessibilityLabel ?? "") \($0.accessibilityFrameInContainerSpace.midX.rounded())" } }.joined(separator: ","))
    }

    override func safeAreaInsetsDidChange() {
        super.safeAreaInsetsDidChange()
        setNeedsLayout()
    }

    func describeControls() {
        guard bounds.width > 1 else { return }
        isAccessibilityElement = false
        accessibilityElements = fight.fightScene.targets(in: fight.bounds.size).map { target in
            let element = UIAccessibilityElement(accessibilityContainer: self)
            element.accessibilityLabel = target.name
            element.accessibilityIdentifier = target.name
            element.accessibilityTraits = .button
            element.accessibilityFrameInContainerSpace = fight.convert(target.frame, to: self)
            return element
        }
    }
}

final class FightSKView: SKView {
    let fightScene: FightScene
    private let input: FightInput
    private let onPause: () -> Void
    /// The edges that are taken, if the view is turned: then the system does not know them.
    var edges: UIEdgeInsets? {
        didSet { if edges != oldValue { setNeedsLayout() } }
    }

    init(controller: FightController, textures: Textures, settings: GameSettings, seat: Seat) {
        fightScene = FightScene(controller: controller, textures: textures, settings: settings, seat: seat)
        input = controller.input
        onPause = { [weak controller] in controller?.pause() }
        super.init(frame: .zero)
        isMultipleTouchEnabled = true
        ignoresSiblingOrder = true
        presentScene(fightScene)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard.") }

    override var canBecomeFirstResponder: Bool { true }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil {
            if fightScene.seat != .end(1) { becomeFirstResponder() }
            setNeedsLayout()
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.width > 1, bounds.height > 1 else { return }
        fightScene.arrange(in: bounds.size, scale: contentScaleFactor, insets: edges ?? safeAreaInsets)
    }

    override func safeAreaInsetsDidChange() {
        super.safeAreaInsetsDidChange()
        setNeedsLayout()
    }

    // MARK: Keyboard

    private func button(for key: UIKey) -> Buttons? {
        switch key.keyCode {
        case .keyboardLeftArrow, .keyboardA: .left
        case .keyboardRightArrow, .keyboardD: .right
        case .keyboardUpArrow, .keyboardW: .up
        case .keyboardDownArrow, .keyboardS: .down
        case .keyboardJ: .light
        case .keyboardK: .heavy
        case .keyboardL: .special
        case .keyboardU: .echo
        case .keyboardI: .surge
        case .keyboardH, .keyboardSpacebar: .block
        default: nil
        }
    }

    private func handle(_ presses: Set<UIPress>, isDown: Bool) -> Bool {
        var used = false
        for press in presses {
            guard let key = press.key else { continue }
            if let button = button(for: key) {
                input.key(button, isDown: isDown)
                used = true
            } else if key.keyCode == .keyboardEscape || key.keyCode == .keyboardP {
                if isDown { onPause() }
                used = true
            }
        }
        return used
    }

    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        if !handle(presses, isDown: true) { super.pressesBegan(presses, with: event) }
    }

    override func pressesEnded(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        if !handle(presses, isDown: false) { super.pressesEnded(presses, with: event) }
    }

    override func pressesCancelled(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        if !handle(presses, isDown: false) { super.pressesCancelled(presses, with: event) }
    }
}
