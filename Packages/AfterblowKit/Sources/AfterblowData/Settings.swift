import AfterblowEngine

extension KeyedDecodingContainer {
    /// A missing or unreadable value falls back to the default, so old saves keep loading.
    func value<T: Decodable>(_ key: Key, or fallback: T) -> T {
        ((try? decodeIfPresent(T.self, forKey: key)) ?? nil) ?? fallback
    }
}

public enum ControlSize: String, Codable, Sendable, CaseIterable {
    case small, medium, large

    public var title: String { rawValue.capitalized }

    public var scale: Double {
        switch self {
        case .small: 0.85
        case .medium: 1
        case .large: 1.18
        }
    }
}

/// What is under the left thumb.
public enum StickStyle: String, Codable, Sendable, CaseIterable {
    /// Stays in its corner, with an arrow for every way.
    case fixed
    /// Turns up wherever the thumb lands, and follows it.
    case floating

    public var title: String { rawValue.capitalized }
}

public struct GameSettings: Codable, Sendable, Equatable {
    public var sound = true
    public var music = true
    public var haptics = true
    /// On top of the system setting: less shake, flash and drifting weather.
    public var reducedMotion = false
    public var stick = StickStyle.fixed
    public var controlSize = ControlSize.medium
    public var controlOpacity = 0.65
    /// The whole scene when a surge gets through, or only its last blow.
    public var showsCutscenes = true
    public var storyDifficulty = StoryDifficulty.standard
    /// Only matters in builds where Game Center is switched on.
    public var gameCenter = false

    public init() {}

    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        sound = values.value(.sound, or: true)
        music = values.value(.music, or: true)
        haptics = values.value(.haptics, or: true)
        reducedMotion = values.value(.reducedMotion, or: false)
        stick = values.value(.stick, or: .fixed)
        controlSize = values.value(.controlSize, or: .medium)
        controlOpacity = min(1, max(0.25, values.value(.controlOpacity, or: 0.65)))
        showsCutscenes = values.value(.showsCutscenes, or: true)
        storyDifficulty = values.value(.storyDifficulty, or: .standard)
        gameCenter = values.value(.gameCenter, or: false)
    }
}

/// What was last picked for an exhibition match.
public struct Freestyle: Codable, Sendable, Equatable {
    public enum Mode: String, Codable, Sendable, CaseIterable {
        case fight, duel, watch, training

        public var title: String {
            switch self {
            case .fight: "Fight"
            case .duel: "2 players"
            case .watch: "Watch"
            case .training: "Training"
            }
        }
    }

    public var mode = Mode.fight
    public var player = FighterID.juno
    /// Nil picks someone at random.
    public var opponent: FighterID?
    public var stage: StageID?
    /// Whoever comes here first has not held a stick yet. The result offers a harder rival.
    public var skill = Skill.easy
    public var roundsToWin = 2
    public var seconds = 60
    public var powerUps = true

    public init() {}

    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        mode = values.value(.mode, or: .fight)
        player = values.value(.player, or: .juno)
        opponent = values.value(.opponent, or: nil)
        stage = values.value(.stage, or: nil)
        skill = values.value(.skill, or: .easy)
        roundsToWin = min(3, max(1, values.value(.roundsToWin, or: 2)))
        seconds = values.value(.seconds, or: 60)
        powerUps = values.value(.powerUps, or: true)
    }
}
