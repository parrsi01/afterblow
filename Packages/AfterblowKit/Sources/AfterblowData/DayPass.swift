import AfterblowEngine

/// Something from the shop to wear until the day is over, for having watched an ad.
public struct DayPass: Codable, Sendable, Equatable {
    /// The day it is good for, as in `2026-12-24`.
    public let day: String
    /// By name, so that a save from a newer version with things this one does not know still loads.
    private let colors: [String]
    private let echoes: [String]

    public init(_ costumes: Costumes, on day: String) {
        self.day = day
        colors = costumes.colors.map(\.rawValue).sorted()
        echoes = costumes.echoes.map(\.rawValue).sorted()
    }

    public var costumes: Costumes {
        Costumes(
            colors: Set(colors.compactMap { ColorSet(rawValue: $0) }),
            echoes: Set(echoes.compactMap { EchoStyle(rawValue: $0) }))
    }
}
