/// Everything that can be bought. It is cosmetic, bought once and kept: nothing sold
/// here makes a fighter stronger.
///
/// The raw values must match the products in App Store Connect and in
/// `Config/Afterblow.storekit`.
public enum ProductID: String, Sendable, Hashable, CaseIterable {
    /// Every fighter's second colours, without earning them.
    case premium = "afterblow.premium"
}

/// What the player owns, worked out from the products they bought.
public struct Entitlements: Sendable, Equatable {
    public let products: Set<ProductID>

    public init(products: Set<ProductID> = []) {
        self.products = products
    }

    public var isPremium: Bool { products.contains(.premium) }

    public func canBuy(_ product: ProductID) -> Bool {
        !products.contains(product)
    }
}
