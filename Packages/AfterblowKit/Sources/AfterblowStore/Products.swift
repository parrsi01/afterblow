import AfterblowEngine

/// Everything that can be bought. Each is bought once and kept for good, and each is only
/// something to wear: nothing sold here makes a fighter stronger.
///
/// The raw values are the product IDs. They must match the products in App Store Connect and
/// in `Config/Afterblow.storekit`; a test compares the file with this list. An ID cannot be
/// changed or used again once it exists in App Store Connect.
public enum ProductID: String, Sendable, Hashable, CaseIterable {
    case premium = "afterblow.premium"
    case midnight = "afterblow.colors.midnight"
    case ink = "afterblow.colors.ink"
    case candy = "afterblow.colors.candy"
    case phosphor = "afterblow.colors.phosphor"
    case echoes = "afterblow.echoes"

    /// What the player can wear once they own it.
    public var contents: Costumes {
        switch self {
        case .premium:
            // Everything sold on its own, and every fighter's second colours without winning
            // them first. A product added to this list later is in it as well.
            Self.allCases.filter { $0 != .premium }.map(\.contents).reduce(Costumes(colors: [.second])) { $0.union($1) }
        case .midnight: Costumes(colors: [.midnight])
        case .ink: Costumes(colors: [.ink])
        case .candy: Costumes(colors: [.candy])
        case .phosphor: Costumes(colors: [.phosphor])
        case .echoes: Costumes(echoes: [.ember, .prism, .static, .void])
        }
    }

    /// The product that is sold for this set, if one is.
    public init?(selling colors: ColorSet) {
        guard let product = Self.allCases.first(where: { $0 != .premium && $0.contents.colors.contains(colors) }) else { return nil }
        self = product
    }

    public init?(selling echo: EchoStyle) {
        guard let product = Self.allCases.first(where: { $0 != .premium && $0.contents.echoes.contains(echo) }) else { return nil }
        self = product
    }

    // MARK: Words

    /// App Store Connect takes names of 2 to 30 characters.
    public var name: String {
        switch self {
        case .premium: "Afterblow Premium"
        case .midnight: "Midnight Colors"
        case .ink: "Ink Colors"
        case .candy: "Candy Colors"
        case .phosphor: "Phosphor Colors"
        case .echoes: "Echo Styles"
        }
    }

    /// App Store Connect takes descriptions of up to 45 characters.
    public var summary: String {
        switch self {
        case .premium: "Every color set and echo in the shop."
        case .midnight: "Navy and gold for all 20 fighters."
        case .ink: "Black, white and red for all 20 fighters."
        case .candy: "Pink and mint for all 20 fighters."
        case .phosphor: "An old green screen, for all 20 fighters."
        case .echoes: "Ember, Prism, Static and Void echoes."
        }
    }

    /// For the shop itself, where there is room to say more.
    public var pitch: String {
        switch self {
        case .premium: "Every color set and every echo in the shop, and second colors for all 20 fighters at once."
        case .midnight: "Dressed for three seconds to twelve: navy cloth, brass trim. All 20 fighters."
        case .ink: "Straight off the page: black, white and one red. All 20 fighters."
        case .candy: "Pink, mint and no mercy. All 20 fighters."
        case .phosphor: "As if the arcade had only green to spare. All 20 fighters."
        case .echoes: "Four more things your last three seconds can be made of: Ember, Prism, Static and Void."
        }
    }
}

/// What the player owns, worked out from the products they bought.
public struct Entitlements: Sendable, Equatable {
    public let products: Set<ProductID>

    public init(products: Set<ProductID> = []) {
        self.products = products
    }

    /// Everything the shop has given them to wear.
    public var costumes: Costumes { products.map(\.contents).reduce(Costumes()) { $0.union($1) } }

    /// Whether they have everything that is in it, bought on its own or as part of Premium.
    public func has(_ product: ProductID) -> Bool {
        products.contains(product) || (product != .premium && products.contains(.premium))
    }

    /// Nobody pays for what they already have. Premium has a little more in it than all the
    /// others together, but not enough to sell it to somebody who owns them.
    public func canBuy(_ product: ProductID) -> Bool {
        if has(product) { return false }
        return product != .premium || !ProductID.allCases.allSatisfy { $0 == .premium || has($0) }
    }
}
