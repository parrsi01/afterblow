/// A product as it is shown to the player. Prices always come from the store.
public struct StoreProduct: Sendable, Equatable, Identifiable {
    public let id: ProductID
    public let name: String
    public let summary: String
    public let price: String

    public init(id: ProductID, name: String, summary: String, price: String) {
        self.id = id
        self.name = name
        self.summary = summary
        self.price = price
    }
}

public enum PurchaseResult: Sendable, Equatable {
    case purchased
    /// Waiting for approval, for example by a parent. It may complete days later.
    case pending
    case cancelled
}

public enum StoreError: Error, Sendable, Equatable {
    /// No connection, or the App Store is not answering.
    case offline
    /// Purchases are restricted on this device.
    case notAllowed
    /// The receipt did not pass Apple's signature check.
    case unverified
    case productMissing
    case unknown
}

/// What the game needs from a store. `StoreKitBackend` talks to Apple, `MockBackend`
/// plays any situation on demand.
public protocol StoreBackend: Sendable {
    func products() async throws(StoreError) -> [StoreProduct]
    /// Products owned right now. Works offline.
    func ownedProducts() async -> Set<ProductID>
    func purchase(_ id: ProductID) async throws(StoreError) -> PurchaseResult
    /// Asks the store to sync purchases from other devices.
    func restore() async throws(StoreError)
    /// Emits whenever ownership may have changed without a purchase call: an approval, a
    /// refund, or a purchase on another device.
    func changes() async -> AsyncStream<Void>
}
