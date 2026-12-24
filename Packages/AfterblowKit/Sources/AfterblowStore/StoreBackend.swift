/// A product on sale, with the price as the App Store writes it for this player.
public struct StoreProduct: Sendable, Equatable, Identifiable {
    public let id: ProductID
    public let price: String

    public init(id: ProductID, price: String) {
        self.id = id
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
    /// The player closed Apple's sign-in or sheet. Nothing went wrong, and nothing is said.
    case cancelled
    case unknown
}

/// Something the store reports by itself.
public enum StoreEvent: Sendable, Equatable {
    /// Ownership may have changed without a purchase call: an approval, a refund, a code, or
    /// a purchase on another device.
    case ownershipChanged
    /// Somebody tapped this product on the game's App Store page and wants to buy it here.
    case purchaseRequested(ProductID)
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
    func events() async -> AsyncStream<StoreEvent>
    /// Whether this system can take an offer code inside the app.
    var takesCodes: Bool { get }
    /// Shows Apple's sheet for typing in a code. What it buys arrives as an event.
    func redeemCode() async throws(StoreError)
}
