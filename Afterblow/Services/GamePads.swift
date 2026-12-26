import AfterblowEngine
import Combine
import Foundation
import GameController
import SwiftUI

/// Game controllers. In a fight they press the same buttons as the thumbs on the glass. On
/// every other screen A does what the golden button does, and B goes back.
@MainActor
final class GamePads: ObservableObject {
    /// The player holds a controller. The buttons on the glass make way until they are touched.
    @Published private(set) var isInUse = false
    /// Which button does what, in the words that are printed on this controller.
    @Published private(set) var legend = ""

    enum Role { case confirm, back }

    /// Something on the screen that a button of the controller can do.
    @MainActor
    final class Place {
        var action: (() -> Void)?
    }

    private var places: [Role: [Place]] = [:]
    private weak var fight: FightController?
    private var subscriptions: Set<AnyCancellable> = []
    private var before = Pressed()
    /// Went down on another screen, and count only after they have been let go.
    private var stale: Buttons = []
    private var quietUntil = Date.distantPast
    /// Something is on top of every screen.
    var isBlocked: () -> Bool = { false }

    private struct Pressed {
        var confirm = false, back = false, menu = false
    }

    init() {
        let center = NotificationCenter.default
        for name in [Notification.Name.GCControllerDidConnect, .GCControllerDidDisconnect] {
            center.publisher(for: name)
                .receive(on: DispatchQueue.main)
                .sink { [weak self] _ in self?.listen() }
                .store(in: &subscriptions)
        }
        listen()
    }

    private func listen() {
        let pads = GCController.controllers().compactMap(\.extendedGamepad)
        for pad in pads {
            pad.valueChangedHandler = { [weak self] _, _ in
                MainActor.assumeIsolated { self?.read() }
            }
        }
        guard pads.isEmpty, isInUse else { return }
        // Out of battery in the middle of a fight.
        isInUse = false
        fight?.input.setPad([])
        fight?.pause()
    }

    // MARK: Who gets the buttons

    /// From now on the buttons belong to this fight, whenever it is running.
    func play(_ controller: FightController) { fight = controller }

    func leave(_ controller: FightController) {
        if fight === controller { fight = nil }
    }

    func add(_ place: Place, for role: Role) { places[role, default: []].append(place) }

    func remove(_ place: Place, for role: Role) { places[role]?.removeAll { $0 === place } }

    /// Whoever was still hammering the buttons when the fight ended wants to see the result.
    func wait(_ seconds: TimeInterval) { quietUntil = Date().addingTimeInterval(seconds) }

    /// The screen was touched, so the player is back on the glass.
    func putDown() {
        guard isInUse else { return }
        isInUse = false
        fight?.input.setPad([])
    }

    // MARK: Reading

    private func read() {
        let all = GCController.controllers().compactMap(\.extendedGamepad)
        guard let pad = GCController.current?.extendedGamepad ?? all.first else { return }
        let now = Pressed(confirm: pad.buttonA.isPressed, back: pad.buttonB.isPressed, menu: pad.buttonMenu.isPressed)
        defer { before = now }
        var buttons = Buttons(stick: Double(pad.leftThumbstick.xAxis.value), Double(pad.leftThumbstick.yAxis.value))
        buttons.formUnion(Buttons(stick: Double(pad.dpad.xAxis.value), Double(pad.dpad.yAxis.value)))
        for (button, meaning) in layout(pad) where button.isPressed { buttons.formUnion(meaning) }

        // A stick that hangs a little to one side is nobody playing.
        guard isInUse || !buttons.isEmpty || now.menu else { return }
        if !isInUse {
            isInUse = true
            legend = words(for: pad)
        }
        stale.formIntersection(buttons)

        if let fight, fight.isRunning {
            if now.menu, !before.menu {
                stale = buttons
                return fight.pause()
            }
            fight.input.setPad(buttons.subtracting(stale))
            return
        }
        if now.menu, !before.menu, let fight, fight.isPaused {
            stale = buttons
            return fight.resume()
        }
        guard Date() >= quietUntil, !isBlocked() else { return }
        if now.confirm, !before.confirm {
            stale = buttons
            run(.confirm)
        } else if now.back, !before.back {
            stale = buttons
            run(.back)
        }
    }

    /// The screen that came last is the one the player sees.
    private func run(_ role: Role) {
        places[role]?.last { $0.action != nil }?.action?()
    }

    private func layout(_ pad: GCExtendedGamepad) -> [(GCControllerButtonInput, Buttons)] {
        [(pad.buttonX, .light), (pad.buttonY, .heavy), (pad.buttonA, .special), (pad.buttonB, .echo), (pad.rightShoulder, .surge),
         (pad.rightTrigger, .surge), (pad.leftShoulder, .block), (pad.leftTrigger, .block)]
    }

    /// As in "X light · Y heavy". The system knows what is printed on which controller.
    private func words(for pad: GCExtendedGamepad) -> String {
        func name(_ button: GCControllerButtonInput, _ plain: String) -> String {
            let name = (button.localizedName ?? plain).replacingOccurrences(of: " Button", with: "")
            return name.count <= 8 ? name : plain
        }
        return [
            "\(name(pad.buttonX, "X")) light", "\(name(pad.buttonY, "Y")) heavy", "\(name(pad.buttonA, "A")) special",
            "\(name(pad.buttonB, "B")) again", "Right shoulder surge", "Left shoulder guard",
        ].joined(separator: " · ")
    }

    #if DEBUG && !targetEnvironment(macCatalyst)
    private var onGlass: GCVirtualController?

    /// Apple's controller drawn on the screen, to try all of this without a real one.
    func showVirtualPad() {
        let configuration = GCVirtualController.Configuration()
        configuration.elements = [
            GCInputLeftThumbstick, GCInputButtonA, GCInputButtonB, GCInputButtonX, GCInputButtonY, GCInputRightShoulder,
        ]
        let pad = GCVirtualController(configuration: configuration)
        pad.connect()
        onGlass = pad
    }
    #endif
}

private struct PadAction: ViewModifier {
    let role: GamePads.Role
    let isOn: Bool
    let action: () -> Void
    @EnvironmentObject private var model: AppModel
    @Environment(\.isEnabled) private var isEnabled
    @State private var place = GamePads.Place()

    func body(content: Content) -> some View {
        // Always what the button on the screen would do right now.
        place.action = isOn && isEnabled ? action : nil
        return content
            .onAppear { model.pads.add(place, for: role) }
            .onDisappear { model.pads.remove(place, for: role) }
    }
}

extension View {
    /// A button of a game controller does the same: A for `.confirm`, B for `.back`.
    func onPad(_ role: GamePads.Role, if isOn: Bool = true, _ action: @escaping () -> Void) -> some View {
        modifier(PadAction(role: role, isOn: isOn, action: action))
    }
}
