import AfterblowData
import AfterblowEngine
import AfterblowStore
import Foundation

/// What this build is allowed to do, and debug switches.
///
/// The two feature flags come from `Config/Shared.xcconfig` through the Info.plist, so
/// turning a service on is a one-line change that shows up in review.
struct AppConfiguration {
    /// Purchases through StoreKit. On in debug builds, where Xcode's own test store answers;
    /// off in release builds until the products exist in App Store Connect.
    var arePurchasesEnabled = false
    /// Game Center. Off until the capability and leaderboards exist.
    var isGameCenterEnabled = false
    /// Pages in the browser. Without an address their buttons are left out.
    var privacyPolicy: URL?
    var support: URL?

    #if DEBUG
    /// Replaces the store with one that behaves as told.
    var mockStore: MockBackend.Scenario?
    /// What that store has sold already, as in `-owned gymBag,ink` or `-owned all`.
    var owned: Set<ProductID> = []
    /// What everybody starts in, as in `-wear ink,ember`. It still has to be theirs.
    var outfit: Look?
    /// Perks in the bag and a power-up in the lunch box, as in `-gear tape,laces,millCat`. They still
    /// have to be theirs.
    var gear: [String] = []
    /// Offers ads from a network that behaves as told, and shows none.
    var mockAds: MockAds.Scenario?
    /// A Long Night that has been going on for a while, as in `-night juno,4`.
    var night: LongNight?
    /// On how many days the Daily Bout was played before today, as in `-days 6`.
    var days = 0
    /// Lays the game out for a screen of this size, as in `-canvas 667x375`. With a second one, as in
    /// `-canvas 616x445,890x620`, there is a button that opens and closes the phone.
    var canvases: [CGSize] = []
    /// Shows Apple's controller on the screen, to play with it as if it were a real one.
    var showsVirtualPad = false
    /// Starts from an empty profile that is never written to disk.
    var usesTemporaryProfile = false
    /// Everything open, for looking around.
    var unlocksEverything = false
    /// Opens straight into a fight between two computer players.
    var startsWatching = false
    /// Makes the fight given with `-bout` one for two players.
    var startsDuel = false
    /// Makes it one against somebody who only stands there, with bars that fill by themselves.
    var startsTraining = false
    /// Opens straight into this fight, given as in `-bout juno,bram,mill`, or `-bout juno,bram,mill,99`
    /// for a round of 99 seconds instead of 30.
    var bout: Freestyle?
    #endif

    static func current(
        bundle: Bundle = .main,
        arguments: [String] = ProcessInfo.processInfo.arguments
    ) -> AppConfiguration {
        var configuration = AppConfiguration()
        configuration.arePurchasesEnabled = bundle.flag("AfterblowPurchasesEnabled")
        configuration.isGameCenterEnabled = bundle.flag("AfterblowGameCenterEnabled")
        configuration.privacyPolicy = bundle.address("AfterblowPrivacyURL")
        configuration.support = bundle.address("AfterblowSupportURL")

        #if DEBUG
        func value(after name: String) -> String? {
            guard let index = arguments.firstIndex(of: name), index + 1 < arguments.count else { return nil }
            return arguments[index + 1]
        }
        configuration.mockStore = value(after: "-mockStore").flatMap(MockBackend.Scenario.init)
        let owned = (value(after: "-owned") ?? "").split(separator: ",")
        configuration.owned = Set(ProductID.allCases.filter { id in owned == ["all"] || owned.contains { $0 == "\(id)" } })
        configuration.outfit = value(after: "-wear").flatMap { text in
            let parts = text.split(separator: ",").map(String.init)
            guard let colors = parts.first.flatMap(ColorSet.init) else { return nil }
            return Look(colors: colors, echo: parts.dropFirst().first.flatMap(EchoStyle.init) ?? .tide)
        }
        configuration.gear = (value(after: "-gear") ?? "").split(separator: ",").map(String.init)
        configuration.mockAds = value(after: "-mockAds").flatMap(MockAds.Scenario.init)
        configuration.night = value(after: "-night").flatMap(night)
        configuration.days = value(after: "-days").flatMap(Int.init) ?? 0
        configuration.canvases = (value(after: "-canvas") ?? "").split(separator: ",").compactMap { text in
            let sides = text.split(separator: "x").compactMap { Double($0) }
            return sides.count == 2 ? CGSize(width: sides[0], height: sides[1]) : nil
        }
        configuration.showsVirtualPad = arguments.contains("-virtualPad")
        configuration.usesTemporaryProfile = arguments.contains("-temporaryProfile")
        configuration.unlocksEverything = arguments.contains("-unlockAll")
        configuration.startsWatching = arguments.contains("-watch")
        configuration.startsDuel = arguments.contains("-duel")
        configuration.startsTraining = arguments.contains("-training")
        configuration.bout = value(after: "-bout").flatMap(bout)
        #endif
        return configuration
    }

    #if DEBUG
    /// The last win has just happened, so there is a gift to choose.
    private static func night(_ text: String) -> LongNight? {
        let parts = text.split(separator: ",").map(String.init)
        guard parts.count == 2, let player = FighterID(rawValue: parts[0]), let wins = Int(parts[1]) else { return nil }
        var night = LongNight(player: player, seed: 7)
        for _ in 0..<wins {
            if let gift = night.offer.first { night.take(gift) }
            night.win(healthLeft: 0.4)
        }
        return night
    }

    /// One short round, so that a test sees how it ends.
    private static func bout(_ text: String) -> Freestyle? {
        let parts = text.split(separator: ",").map(String.init)
        guard parts.count >= 3, let player = FighterID(rawValue: parts[0]), let opponent = FighterID(rawValue: parts[1]),
              let stage = StageID(rawValue: parts[2]) else { return nil }
        var choice = Freestyle()
        choice.player = player
        choice.opponent = opponent
        choice.stage = stage
        choice.roundsToWin = 1
        choice.seconds = parts.count > 3 ? Int(parts[3]) ?? 30 : 30
        return choice
    }
    #endif

    /// `nil` keeps the store switched off completely.
    @MainActor
    func makeStore() -> StoreModel {
        #if DEBUG
        if let mockStore { return StoreModel(backend: MockBackend(scenario: mockStore, owned: owned)) }
        #endif
        return StoreModel(backend: arePurchasesEnabled ? StoreKitBackend() : nil)
    }

    /// There is no ad network in the project, so nothing offers an ad: see `docs/ADS.md`.
    @MainActor
    func makeAds() -> AdModel {
        #if DEBUG
        if let mockAds { return AdModel(backend: MockAds(scenario: mockAds)) }
        #endif
        return AdModel(backend: nil)
    }
}

private extension Bundle {
    /// Build settings arrive as the text `YES` or `NO`.
    func flag(_ key: String) -> Bool {
        (object(forInfoDictionaryKey: key) as? String)?.uppercased() == "YES"
    }

    func address(_ key: String) -> URL? {
        guard let text = object(forInfoDictionaryKey: key) as? String, text.hasPrefix("https://") else { return nil }
        return URL(string: text)
    }
}
