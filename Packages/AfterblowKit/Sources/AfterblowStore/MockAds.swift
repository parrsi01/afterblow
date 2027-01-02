/// An ad network that behaves as told, and shows nothing. Used by tests and by debug builds
/// started with `-mockAds`.
public actor MockAds: AdBackend {
    public enum Scenario: String, Sendable, CaseIterable {
        /// The player watches to the end.
        case watched
        /// The player closes the ad early.
        case closed
        case nothingToShow, offline
        /// It loads, but then cannot be shown.
        case broken
    }

    private var scenario: Scenario
    public private(set) var loads = 0
    public private(set) var shows = 0

    public init(scenario: Scenario = .watched) {
        self.scenario = scenario
    }

    public func setScenario(_ scenario: Scenario) {
        self.scenario = scenario
    }

    public func load() async throws(AdError) {
        loads += 1
        switch scenario {
        case .nothingToShow: throw .nothingToShow
        case .offline: throw .offline
        case .watched, .closed, .broken: break
        }
    }

    public func show() async throws(AdError) -> Bool {
        shows += 1
        switch scenario {
        case .watched: return true
        case .closed: return false
        case .nothingToShow, .offline, .broken: throw .unknown
        }
    }
}
