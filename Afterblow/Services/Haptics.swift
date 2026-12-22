import UIKit

/// Taps from the haptic engine, prepared ahead of time so they land with the hit.
@MainActor
final class Haptics {
    enum Pattern {
        /// A button on a menu or on the pad.
        case tap
        /// The player's blow landing.
        case landed
        /// The player being hit.
        case hurt
        /// A knockdown, an echo, a surge.
        case heavy
        case success
    }

    var isEnabled = true

    private let light = UIImpactFeedbackGenerator(style: .light)
    private let rigid = UIImpactFeedbackGenerator(style: .rigid)
    private let heavy = UIImpactFeedbackGenerator(style: .heavy)
    private let notification = UINotificationFeedbackGenerator()

    func prepare() {
        guard isEnabled else { return }
        light.prepare()
        heavy.prepare()
    }

    func play(_ pattern: Pattern) {
        guard isEnabled else { return }
        switch pattern {
        case .tap: light.impactOccurred(intensity: 0.45)
        case .landed: rigid.impactOccurred(intensity: 0.6)
        case .hurt: heavy.impactOccurred(intensity: 0.75)
        case .heavy: heavy.impactOccurred(intensity: 1)
        case .success: notification.notificationOccurred(.success)
        }
    }
}
