import AfterblowEngine

/// Everything that can be bought. Each is bought once and kept for good, and each costs the same.
/// The first three help in fights against the computer; the Daily Bout and fights between two
/// people are the same for everybody. The others are for looks.
///
/// The raw values are the product IDs. They must match the products in App Store Connect and
/// in `Config/Afterblow.storekit`; a test compares the file with this list. An ID cannot be
/// changed or used again once it exists in App Store Connect.
public enum ProductID: String, Sendable, Hashable, CaseIterable {
    case gymBag = "afterblow.upgrade.gymbag"
    case lunchBox = "afterblow.upgrade.lunchbox"
    case nightKit = "afterblow.upgrade.nightkit"
    case supporter = "afterblow.supporter"
    case emberPrism = "afterblow.styles.emberprism"
    case staticVoid = "afterblow.styles.staticvoid"
    case midnight = "afterblow.colors.midnight"
    case ink = "afterblow.colors.ink"
    case candy = "afterblow.colors.candy"
    case phosphor = "afterblow.colors.phosphor"

    /// What the player has once they own it. Nothing is in two of them.
    public var contents: Goods {
        switch self {
        case .gymBag: Goods(extras: [.gymBag])
        case .lunchBox: Goods(extras: [.lunchBox])
        case .nightKit: Goods(extras: [.nightKit])
        // Every fighter's second colours, without winning them first.
        case .supporter: Goods(colors: [.second], echoes: [.aurora], extras: [.star])
        case .emberPrism: Goods(echoes: [.ember, .prism])
        case .staticVoid: Goods(echoes: [.static, .void])
        case .midnight: Goods(colors: [.midnight])
        case .ink: Goods(colors: [.ink])
        case .candy: Goods(colors: [.candy])
        case .phosphor: Goods(colors: [.phosphor])
        }
    }

    /// Makes a difference in a fight, and not only to the eye.
    public var isUpgrade: Bool { self == .gymBag || self == .lunchBox || self == .nightKit }

    /// The product that has this in it, if one is sold for it. The second colours are earned.
    public init?(selling colors: ColorSet) {
        guard colors != .second, let product = Self.allCases.first(where: { $0.contents.colors.contains(colors) }) else { return nil }
        self = product
    }

    public init?(selling echo: EchoStyle) {
        guard let product = Self.allCases.first(where: { $0.contents.echoes.contains(echo) }) else { return nil }
        self = product
    }

    // MARK: Words

    /// App Store Connect takes names of 2 to 30 characters.
    public var name: String {
        switch self {
        case .gymBag: "Gym Bag"
        case .lunchBox: "Lunch Box"
        case .nightKit: "Night Kit"
        case .supporter: "Supporter Pack"
        case .emberPrism: "Ember and Prism"
        case .staticVoid: "Static and Void"
        case .midnight: "Midnight Colors"
        case .ink: "Ink Colors"
        case .candy: "Candy Colors"
        case .phosphor: "Phosphor Colors"
        }
    }

    /// App Store Connect takes descriptions of up to 45 characters.
    public var summary: String {
        switch self {
        case .gymBag: "All six perks, and two of them in a fight."
        case .lunchBox: "Bring one power-up of your choice along."
        case .nightKit: "A better start into every Long Night."
        case .supporter: "Aurora afterblow, second colors and a star."
        case .emberPrism: "Two afterblow styles: fire and rainbow."
        case .staticVoid: "Two afterblow styles: TV noise and space."
        case .midnight: "Navy and gold for all 20, and star sparks."
        case .ink: "Black, white and red for all 20, and blots."
        case .candy: "Pink and mint for all 20, and sprinkles."
        case .phosphor: "A green screen for all 20, and pixels."
        }
    }

    /// For the shop itself, where there is room to say more.
    public var pitch: String {
        switch self {
        case .gymBag: "All six perks right away, and room for two of them in every fight."
        case .lunchBox: "Pick a power-up to bring along. It opens by itself when your health gets low."
        case .nightKit: "For the Long Night: start with a gift, pick from four instead of three, and get one more try every night."
        case .supporter: "The Aurora afterblow, second colors for all 20 fighters right away, and a star next to your name."
        case .emberPrism: "Two looks for your afterblow. Ember burns, and Prism has every color there is."
        case .staticVoid: "Two looks for your afterblow. Static is a broken TV, and Void is full of stars."
        case .midnight: "Navy clothes with brass trim for all 20 fighters. Your hits throw stars."
        case .ink: "Black and white with a bit of red, for all 20 fighters. Your hits splash ink."
        case .candy: "Pink and mint for all 20 fighters. Your hits throw sprinkles."
        case .phosphor: "Green on black like an old monitor, for all 20 fighters. Your hits break into pixels."
        }
    }
}

/// What the player owns, worked out from the products they bought.
public struct Entitlements: Sendable, Equatable {
    public let products: Set<ProductID>

    public init(products: Set<ProductID> = []) {
        self.products = products
    }

    /// Everything the shop has given them.
    public var goods: Goods { products.map(\.contents).reduce(Goods()) { $0.union($1) } }

    public func has(_ product: ProductID) -> Bool { products.contains(product) }

    /// Nobody pays twice for the same thing.
    public func canBuy(_ product: ProductID) -> Bool { !has(product) }
}
