import AfterblowEngine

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
