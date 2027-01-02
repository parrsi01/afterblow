// What somebody can wear, and what the shop has besides. These are only names: `AfterblowArt`
// knows what they look like, `AfterblowData` how they are earned and what they are good for, and
// `AfterblowStore` which of them are sold.

/// Clothes for all twenty fighters. New ones go at the end.
public enum ColorSet: String, Sendable, Hashable, CaseIterable {
    case first, second
    /// Blue as ice, from the hat to the boots.
    case frozen
    case gold
    case midnight, ink, candy, phosphor

    public var title: String { named(rawValue) }
}

/// What an echo is made of.
public enum EchoStyle: String, Sendable, Hashable, CaseIterable {
    case tide, clockwork, meadow
    case ember, prism, `static`, void
    case aurora
    /// Only ever the rival's, so that nobody mistakes one side's echo for the other's.
    case rose

    public var title: String { named(rawValue) }

    /// Those a player can pick from.
    public static let wearable = allCases.filter { $0 != .rose }
}

/// How one side of a fight is dressed.
public struct Look: Sendable, Hashable {
    public var colors: ColorSet
    public var echo: EchoStyle

    public init(colors: ColorSet = .first, echo: EchoStyle = .tide) {
        self.colors = colors
        self.echo = echo
    }

    /// Somebody from the other side of the screen, told apart from whoever wears `other`
    /// even if they are the same person.
    public static func rival(of other: Look, isTwin: Bool) -> Look {
        Look(colors: isTwin && other.colors == .first ? .second : .first, echo: .rose)
    }
}

/// Things that are not for wearing. All of them are for fights against the computer.
public enum Extra: String, Sendable, Hashable, CaseIterable {
    /// Every perk without earning it first, and room for two of them.
    case gymBag
    /// A power-up of one's own for every fight.
    case lunchBox
    /// More gifts and one more try in the Long Night.
    case nightKit
    /// Next to the name. The only one that is good for nothing but looks.
    case star
}

/// Things from the shop, whoever they belong to.
public struct Goods: Sendable, Equatable {
    public var colors: Set<ColorSet>
    public var echoes: Set<EchoStyle>
    public var extras: Set<Extra>

    public init(colors: Set<ColorSet> = [], echoes: Set<EchoStyle> = [], extras: Set<Extra> = []) {
        self.colors = colors
        self.echoes = echoes
        self.extras = extras
    }

    public var isEmpty: Bool { colors.isEmpty && echoes.isEmpty && extras.isEmpty }

    public func union(_ other: Goods) -> Goods {
        Goods(colors: colors.union(other.colors), echoes: echoes.union(other.echoes), extras: extras.union(other.extras))
    }

    public func isDisjoint(with other: Goods) -> Bool {
        colors.isDisjoint(with: other.colors) && echoes.isDisjoint(with: other.echoes) && extras.isDisjoint(with: other.extras)
    }
}

/// The word with a capital letter.
private func named(_ word: String) -> String { word.prefix(1).uppercased() + word.dropFirst() }
