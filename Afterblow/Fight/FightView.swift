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

    func makeUIView(context: Context) -> FightSKView {
        FightSKView(controller: controller, textures: textures, settings: settings)
    }

    func updateUIView(_ view: FightSKView, context: Context) {
        view.fightScene.apply(settings)
        view.describeControls()
        // A menu may have taken the keyboard away. A fight that is over leaves it alone,
        // so that a view on its way out cannot take it from the rematch.
        if !controller.isPaused, controller.outcome == nil, view.window != nil, !view.isFirstResponder {
            view.becomeFirstResponder()
        }
    }

    static func dismantleUIView(_ view: FightSKView, coordinator: ()) {
        view.presentScene(nil)
    }
}

final class FightSKView: SKView {
    let fightScene: FightScene
    private let input: FightInput
    private let onPause: () -> Void

    init(controller: FightController, textures: Textures, settings: GameSettings) {
        fightScene = FightScene(controller: controller, textures: textures, settings: settings)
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
            becomeFirstResponder()
            setNeedsLayout()
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.width > 1, bounds.height > 1 else { return }
        fightScene.arrange(in: bounds.size, scale: contentScaleFactor, insets: safeAreaInsets)
        describeControls()
    }

    /// The controls are drawn by SpriteKit, so VoiceOver and the automated tests have to be
    /// told where they are.
    func describeControls() {
        guard bounds.width > 1 else { return }
        isAccessibilityElement = false
        accessibilityElements = fightScene.targets(in: bounds.size).map { target in
            let element = UIAccessibilityElement(accessibilityContainer: self)
            element.accessibilityLabel = target.name
            element.accessibilityTraits = .button
            element.accessibilityFrameInContainerSpace = target.frame
            return element
        }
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
