// What somebody can wear. These are only names: nothing in the fight depends on them.
// `AfterblowArt` knows what they look like, `AfterblowData` how they are earned and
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

/// Things to wear, whoever they belong to.
public struct Costumes: Sendable, Equatable {
    public var colors: Set<ColorSet>
    public var echoes: Set<EchoStyle>

    public init(colors: Set<ColorSet> = [], echoes: Set<EchoStyle> = []) {
        self.colors = colors
        self.echoes = echoes
    }

    public var isEmpty: Bool { colors.isEmpty && echoes.isEmpty }

    public func union(_ other: Costumes) -> Costumes {
        Costumes(colors: colors.union(other.colors), echoes: echoes.union(other.echoes))
    }

    /// Whether all of `other` is in here.
    public func contains(_ other: Costumes) -> Bool {
        other.colors.isSubset(of: colors) && other.echoes.isSubset(of: echoes)
    }
}

/// The word with a capital letter.
private func named(_ word: String) -> String { word.prefix(1).uppercased() + word.dropFirst() }
