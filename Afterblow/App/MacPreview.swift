#if DEBUG && targetEnvironment(macCatalyst)
import UIKit

/// iPhone-shaped windows for trying the game on a Mac, without a simulator.
///
/// See `AFTERBLOW_MAC_PREVIEW` in `Config/Shared.xcconfig`. The size can be changed in
/// the developer part of the settings, or at launch with `-window 667x375`.
enum MacPreview: String, CaseIterable {
    case small = "667x375"
    case regular = "844x390"
    case large = "956x440"

    var next: MacPreview {
        let all = Self.allCases
        return all[(all.firstIndex(of: self)! + 1) % all.count]
    }

    static var requested: MacPreview {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-window"), index + 1 < arguments.count else { return .regular }
        return MacPreview(rawValue: arguments[index + 1]) ?? .regular
    }

    @MainActor
    func apply() {
        let parts = rawValue.split(separator: "x").compactMap { Double($0) }
        let size = CGSize(width: parts[0], height: parts[1])
        for scene in UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }) {
            scene.sizeRestrictions?.minimumSize = size
            scene.sizeRestrictions?.maximumSize = size
        }
    }
}
#endif
