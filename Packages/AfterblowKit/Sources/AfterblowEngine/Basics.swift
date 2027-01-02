/// Size of the arena and the constants the simulation and the renderer share.
/// Distances are pixels of the game's low-resolution screen, time is 1/60 s ticks.
public enum Arena {
    public static let halfWidth: Double = 232
    /// Fighters cannot drift further apart than the narrowest screen can show.
    public static let maxSeparation: Double = 320
    /// The least room between two bodies on the ground.
    static let elbowRoom: Double = 6
    public static let gravity: Double = 0.36
    public static let ticksPerSecond = 60
    public static let startOffset: Double = 62
    /// How much of the past an echo replays: three seconds.
    public static let echoTicks = 180
    public static let echoDamage: Double = 0.6
}

/// A rectangle in the arena. x grows to the right, y grows upwards from the floor.
public struct Box: Sendable, Equatable {
    public var minX: Double
    public var minY: Double
    public var maxX: Double
    public var maxY: Double

    public init(minX: Double, minY: Double, maxX: Double, maxY: Double) {
        self.minX = minX
        self.minY = minY
        self.maxX = maxX
        self.maxY = maxY
    }

    /// Centred on `x`, standing on `bottom`.
    public static func centred(x: Double, bottom: Double, width: Double, height: Double) -> Box {
        Box(minX: x - width / 2, minY: bottom, maxX: x + width / 2, maxY: bottom + height)
    }

    /// From `near` to `far` pixels in front of `x`, for someone facing `facing`.
    public static func ahead(
        x: Double, facing: Double, near: Double, far: Double, bottom: Double, top: Double
    ) -> Box {
        facing >= 0
            ? Box(minX: x + near, minY: bottom, maxX: x + far, maxY: top)
            : Box(minX: x - far, minY: bottom, maxX: x - near, maxY: top)
    }

    public var midX: Double { (minX + maxX) / 2 }
    public var midY: Double { (minY + maxY) / 2 }
    public var width: Double { maxX - minX }
    public var height: Double { maxY - minY }

    /// Edges that only touch do not count.
    public func overlaps(_ other: Box) -> Bool {
        minX < other.maxX && other.minX < maxX && minY < other.maxY && other.minY < maxY
    }

    /// The middle of the area two boxes share, where an effect belongs.
    public func contact(with other: Box) -> (x: Double, y: Double) {
        ((Swift.max(minX, other.minX) + Swift.min(maxX, other.maxX)) / 2,
         (Swift.max(minY, other.minY) + Swift.min(maxY, other.maxY)) / 2)
    }
}

/// SplitMix64: tiny, fast and the same on every platform.
public struct Dice: Sendable, Equatable {
    private var state: UInt64

    public init(seed: UInt64) {
        state = seed
    }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    /// 0 up to but not including 1.
    public mutating func unit() -> Double {
        Double(next() >> 11) * (1.0 / 9_007_199_254_740_992.0)
    }

    public mutating func range(_ bounds: ClosedRange<Double>) -> Double {
        bounds.lowerBound + unit() * (bounds.upperBound - bounds.lowerBound)
    }

    public mutating func int(_ bounds: ClosedRange<Int>) -> Int {
        let count = UInt64(bounds.upperBound - bounds.lowerBound + 1)
        return bounds.lowerBound + Int(next() % count)
    }

    public mutating func chance(_ probability: Double) -> Bool {
        unit() < probability
    }

    public mutating func pick<Element>(_ items: [Element]) -> Element {
        items[int(0...items.count - 1)]
    }
}

/// What a player is holding down during one tick.
public struct Buttons: OptionSet, Sendable, Hashable {
    public let rawValue: UInt16

    public init(rawValue: UInt16) {
        self.rawValue = rawValue
    }

    public static let left = Buttons(rawValue: 1 << 0)
    public static let right = Buttons(rawValue: 1 << 1)
    public static let up = Buttons(rawValue: 1 << 2)
    public static let down = Buttons(rawValue: 1 << 3)
    public static let light = Buttons(rawValue: 1 << 4)
    public static let heavy = Buttons(rawValue: 1 << 5)
    public static let special = Buttons(rawValue: 1 << 6)
    public static let surge = Buttons(rawValue: 1 << 7)
    public static let block = Buttons(rawValue: 1 << 8)
    public static let echo = Buttons(rawValue: 1 << 9)

    /// What a stick pushed this far asks for: `x` to the right and `y` upwards, 1 all the way.
    /// The same rules for a thumb on the glass and for a game controller.
    public init(stick x: Double, _ y: Double) {
        self = []
        // A resting thumb is never quite in the middle.
        guard x * x + y * y > 0.29 * 0.29 else { return }
        let sideways = Swift.abs(x), up = y
        if sideways > Swift.abs(up) * 0.5 { insert(x < 0 ? .left : .right) }
        // Jumping takes a clear push upwards, so that walking does not turn into it.
        if up > sideways * 0.85 { insert(.up) }
        if up < -sideways * 0.65 { insert(.down) }
    }

    /// Buttons that act once per press.
    static let taps: [Buttons] = [.light, .heavy, .special, .surge, .echo, .up]
    /// Twice in a row, quickly, is a step to that side.
    static let ways: [Buttons] = [.left, .right]
}

/// Where a fight is set. The simulation treats every stage the same.
public enum StageID: String, Sendable, CaseIterable, Codable {
    case mill, cove, fair, garden, frost, clock

    public var title: String {
        switch self {
        case .mill: "Miller's Hill"
        case .cove: "Lantern Cove"
        case .fair: "Moonrise Fair"
        case .garden: "Maple Garden"
        case .frost: "Comet Peak"
        case .clock: "Heart of the Clock"
        }
    }

    /// Also reads the names stages had in the first version, so that old settings still load.
    public init(from decoder: any Decoder) throws {
        let name = try decoder.singleValueContainer().decode(String.self)
        let old: [String: StageID] = [
            "market": .fair, "rooftop": .fair, "harbor": .cove, "bridge": .garden, "station": .frost, "clockworks": .clock,
        ]
        guard let found = StageID(rawValue: name) ?? old[name] else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "No stage called \(name)."))
        }
        self = found
    }
}
