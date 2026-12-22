import AfterblowStore
import Foundation

/// What this build is allowed to do, and debug switches.
///
/// The two feature flags come from `Config/Shared.xcconfig` through the Info.plist, so
/// turning a service on is a one-line change that shows up in review.
struct AppConfiguration {
    /// Real purchases through StoreKit. Off until products exist in App Store Connect.
    var arePurchasesEnabled = false
    /// Game Center. Off until the capability and leaderboards exist.
    var isGameCenterEnabled = false

    #if DEBUG
    /// Replaces the store with one that behaves as told.
    var mockStore: MockBackend.Scenario?
    /// Starts from an empty profile that is never written to disk.
    var usesTemporaryProfile = false
    /// Everything open, for looking around.
    var unlocksEverything = false
    /// Opens straight into a fight between two computer players.
    var startsWatching = false
    #endif

    static func current(
        bundle: Bundle = .main,
        arguments: [String] = ProcessInfo.processInfo.arguments
    ) -> AppConfiguration {
        var configuration = AppConfiguration()
        configuration.arePurchasesEnabled = bundle.flag("AfterblowPurchasesEnabled")
        configuration.isGameCenterEnabled = bundle.flag("AfterblowGameCenterEnabled")

        #if DEBUG
        func value(after name: String) -> String? {
            guard let index = arguments.firstIndex(of: name), index + 1 < arguments.count else { return nil }
            return arguments[index + 1]
        }
        configuration.mockStore = value(after: "-mockStore").flatMap(MockBackend.Scenario.init)
        configuration.usesTemporaryProfile = arguments.contains("-temporaryProfile")
        configuration.unlocksEverything = arguments.contains("-unlockAll")
        configuration.startsWatching = arguments.contains("-watch")
        #endif
        return configuration
    }

    /// `nil` keeps the store switched off completely.
    @MainActor
    func makeStore() -> StoreModel {
        #if DEBUG
        if let mockStore { return StoreModel(backend: MockBackend(scenario: mockStore)) }
        #endif
        return StoreModel(backend: arePurchasesEnabled ? StoreKitBackend() : nil)
    }
}

private extension Bundle {
    /// Build settings arrive as the text `YES` or `NO`.
    func flag(_ key: String) -> Bool {
        (object(forInfoDictionaryKey: key) as? String)?.uppercased() == "YES"
    }
}
