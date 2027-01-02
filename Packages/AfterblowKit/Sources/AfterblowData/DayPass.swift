import AfterblowEngine

/// Something from the shop to use until the day is over, for having watched an ad.
public struct DayPass: Codable, Sendable, Equatable {
    /// The day it is good for, as in `2026-12-24`.
    public let day: String
    /// By name, so that a save from a newer version with things this one does not know still loads.
    private let colors: [String]
    private let echoes: [String]
    private let extras: [String]

    public init(_ goods: Goods, on day: String) {
        self.day = day
        colors = goods.colors.map(\.rawValue).sorted()
        echoes = goods.echoes.map(\.rawValue).sorted()
        extras = goods.extras.map(\.rawValue).sorted()
    }

    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        day = try values.decode(String.self, forKey: .day)
        colors = values.value(.colors, or: [])
        echoes = values.value(.echoes, or: [])
        extras = values.value(.extras, or: [])
    }

    public var goods: Goods {
        Goods(
            colors: Set(colors.compactMap { ColorSet(rawValue: $0) }), echoes: Set(echoes.compactMap { EchoStyle(rawValue: $0) }),
            extras: Set(extras.compactMap { Extra(rawValue: $0) }))
    }
}
