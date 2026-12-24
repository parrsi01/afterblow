/// A store that behaves as told. Used by tests and by debug builds started with `-mockStore`.
public actor MockBackend: StoreBackend {
    public enum Scenario: String, Sendable, CaseIterable {
        case succeeds, pending, cancelled, offline, notAllowed, unverified
    }

    private var scenario: Scenario
    private var owned: Set<ProductID>
    private var awaitingApproval: Set<ProductID> = []
    private var continuations: [AsyncStream<StoreEvent>.Continuation] = []
    public private(set) var purchaseCalls = 0

    public init(scenario: Scenario = .succeeds, owned: Set<ProductID> = []) {
        self.scenario = scenario
        self.owned = owned
    }

    /// The price from `docs/IN_APP_PURCHASES.md`, as an American would see it.
    public static let catalog = ProductID.allCases.map { StoreProduct(id: $0, price: "$0.99") }

    public func setScenario(_ scenario: Scenario) {
        self.scenario = scenario
    }

    public func products() async throws(StoreError) -> [StoreProduct] {
        if scenario == .offline { throw .offline }
        return Self.catalog
    }

    public func ownedProducts() async -> Set<ProductID> { owned }

    public func purchase(_ id: ProductID) async throws(StoreError) -> PurchaseResult {
        purchaseCalls += 1
        switch scenario {
        case .succeeds:
            owned.insert(id)
            return .purchased
        case .pending:
            awaitingApproval.insert(id)
            return .pending
        case .cancelled: return .cancelled
        case .offline: throw .offline
        case .notAllowed: throw .notAllowed
        case .unverified: throw .unverified
        }
    }

    public func restore() async throws(StoreError) {
        if scenario == .offline { throw .offline }
        if scenario == .cancelled { throw .cancelled }
    }

    public func events() async -> AsyncStream<StoreEvent> {
        let (stream, continuation) = AsyncStream.makeStream(of: StoreEvent.self)
        continuations.append(continuation)
        return stream
    }

    public nonisolated var takesCodes: Bool { true }

    /// Every code is good for the ink colours.
    public func redeemCode() async throws(StoreError) {
        if scenario == .offline { throw .offline }
        owned.insert(.ink)
        announce(.ownershipChanged)
    }

    /// Someone approved the waiting purchases.
    public func approvePending() {
        owned.formUnion(awaitingApproval)
        awaitingApproval = []
        announce(.ownershipChanged)
    }

    /// The App Store refunded a purchase.
    public func refund(_ id: ProductID) {
        owned.remove(id)
        announce(.ownershipChanged)
    }

    /// Somebody tapped a product on the App Store page.
    public func request(_ id: ProductID) {
        announce(.purchaseRequested(id))
    }

    private func announce(_ event: StoreEvent) {
        for continuation in continuations { continuation.yield(event) }
    }
}
