import StoreKit
import SwiftUI

/// Everything that needs a newer system than iOS 15, in one place.
///
/// Views call these helpers and never check versions themselves. In debug builds the
/// launch argument `-olderSystem` takes every fallback.
enum Compatibility {
    #if DEBUG
    static let usesFallbacks = ProcessInfo.processInfo.arguments.contains("-olderSystem")
    #else
    static let usesFallbacks = false
    #endif

    /// Apple's own question whether the player likes the game.
    @MainActor
    static func askForReview() {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard let scene = scenes.first(where: { $0.activationState == .foregroundActive }) else { return }
        if #available(iOS 16, *), !usesFallbacks {
            AppStore.requestReview(in: scene)
        } else {
            SKStoreReviewController.requestReview(in: scene)
        }
    }
}

extension View {
    /// Clears the screen for the game: no status bar, a dimmed home indicator, and no
    /// accidental trip to the home screen from a thumb near the bottom edge.
    @ViewBuilder
    func immersive() -> some View {
        if #available(iOS 16, *), !Compatibility.usesFallbacks {
            statusBarHidden(true)
                .persistentSystemOverlays(.hidden)
                .defersSystemGestures(on: .all)
        } else {
            statusBarHidden(true)
        }
    }
}

extension Task where Success == Never, Failure == Never {
    /// Waits, and returns early without an error if the task is cancelled.
    static func pause(_ seconds: Double) async {
        try? await Task.sleep(nanoseconds: UInt64(max(seconds, 0) * 1_000_000_000))
    }
}
