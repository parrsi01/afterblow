import GameKit
import UIKit

/// The optional daily leaderboard.
///
/// Three things have to be true before anything talks to Game Center: the feature is
/// switched on in the build, the player turned it on in the settings, and Apple accepts
/// the sign-in. If any of them is missing the game plays as usual.
@MainActor
final class GameCenter {
    static let dailyLeaderboard = "afterblow.daily"

    /// Whether this build has Game Center at all.
    let isAvailable: Bool
    var isWanted = false

    init(isAvailable: Bool) {
        self.isAvailable = isAvailable
    }

    var isSignedIn: Bool { isAvailable && isWanted && GKLocalPlayer.local.isAuthenticated }

    func authenticate() {
        guard isAvailable, isWanted else { return }
        GKLocalPlayer.local.authenticateHandler = { controller, _ in
            // GameKit calls this on the main thread. A refusal or no network simply
            // leaves the player signed out.
            MainActor.assumeIsolated {
                guard let controller, let presenter = UIApplication.shared.topViewController else { return }
                presenter.present(controller, animated: true)
            }
        }
    }

    func submit(daily score: Int) {
        guard isSignedIn, score > 0 else { return }
        Task {
            // Offline or not configured: the local best is what counts.
            try? await GKLeaderboard.submitScore(
                score, context: 0, player: GKLocalPlayer.local, leaderboardIDs: [Self.dailyLeaderboard])
        }
    }

    func showLeaderboards() {
        guard isSignedIn else { return }
        GKAccessPoint.shared.trigger(state: .leaderboards) {}
    }
}

extension UIApplication {
    var topViewController: UIViewController? {
        var top = connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first(where: \.isKeyWindow)?
            .rootViewController
        while let presented = top?.presentedViewController { top = presented }
        return top
    }
}
