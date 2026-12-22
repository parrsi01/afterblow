/// A store that behaves as told. Used by tests, previews and the developer menu.
public actor MockBackend: StoreBackend {
    public enum Scenario: String, Sendable, CaseIterable {
        case succeeds, pending, cancelled, offline, notAllowed, unverified
    }

    private var scenario: Scenario
    private var owned: Set<ProductID>
    private var awaitingApproval: Set<ProductID> = []
    private var continuations: [AsyncStream<Void>.Continuation] = []
    public private(set) var purchaseCalls = 0

    public init(scenario: Scenario = .succeeds, owned: Set<ProductID> = []) {
        self.scenario = scenario
        self.owned = owned
    }

    public static let catalog = [
        StoreProduct(
            id: .premium,
            name: "Afterblow Premium",
            summary: "Every fighter's second colours, now.",
            price: "$4.99"
        )
    ]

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
    }

    public func changes() async -> AsyncStream<Void> {
        let (stream, continuation) = AsyncStream.makeStream(of: Void.self)
        continuations.append(continuation)
        return stream
    }

    /// Someone approved the waiting purchases.
    public func approvePending() {
        owned.formUnion(awaitingApproval)
        awaitingApproval = []
        announce()
    }

    /// The App Store refunded a purchase.
    public func refund(_ id: ProductID) {
        owned.remove(id)
        announce()
    }

    private func announce() {
        for continuation in continuations { continuation.yield() }
    }
}
