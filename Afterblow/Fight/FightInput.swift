import AfterblowEngine
import UIKit

/// Who looks at a picture of the fight, and from where.
enum Seat: Equatable {
    /// One player with the whole screen, or somebody who only watches.
    case whole
    /// One of two players at the short ends of a phone that lies flat between them: the first
    /// at the left end, the second at the right. Each half of the screen is turned towards one.
    case end(Int)

    var side: Int { if case .end(let side) = self { side } else { 0 } }
    var isShared: Bool { self != .whole }

    /// How far clockwise the picture is turned to stand upright in front of them.
    var turn: CGFloat {
        switch self {
        case .whole: 0
        case .end(let side): side == 0 ? .pi / 2 : -.pi / 2
        }
    }

    /// The edges of the screen that are taken, as they see them.
    func edges(_ screen: UIEdgeInsets) -> UIEdgeInsets {
        switch self {
        case .whole: screen
        case .end(0): UIEdgeInsets(top: screen.right, left: screen.top, bottom: screen.left, right: screen.bottom)
        case .end: UIEdgeInsets(top: screen.left, left: screen.bottom, bottom: screen.right, right: screen.top)
        }
    }
}

/// What the player is pressing, on the glass, on a keyboard and on a game controller.
@MainActor
final class FightInput {
    private var touches: [ObjectIdentifier: Buttons] = [:]
    private var stick: Buttons = []
    private var keys: Buttons = []
    private var pad: Buttons = []
    /// Presses since the last tick, so that a tap shorter than a tick still counts.
    private var latched: Buttons = []

    func set(touch: ObjectIdentifier, to buttons: Buttons) {
        latched.formUnion(buttons.subtracting(held))
        touches[touch] = buttons
    }

    func release(touch: ObjectIdentifier) {
        touches[touch] = nil
    }

    func setStick(_ buttons: Buttons) {
        latched.formUnion(buttons.subtracting(held))
        stick = buttons
    }

    func key(_ button: Buttons, isDown: Bool) {
        if isDown {
            latched.formUnion(button.subtracting(held))
            keys.formUnion(button)
        } else {
            keys.subtract(button)
        }
    }

    /// Everything that is down on the controller.
    func setPad(_ buttons: Buttons) {
        latched.formUnion(buttons.subtracting(held))
        pad = buttons
    }

    /// What is down now, without using up any taps.
    var held: Buttons {
        touches.values.reduce(stick.union(keys).union(pad)) { $0.union($1) }
    }

    /// The buttons for one tick.
    func take() -> Buttons {
        let all = held.union(latched)
        latched = []
        return all
    }

    func reset() {
        touches = [:]
        stick = []
        keys = []
        pad = []
        latched = []
    }
}
