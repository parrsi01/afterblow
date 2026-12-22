import AfterblowData
import AfterblowEngine
import Foundation

/// Where the player is.
enum Screen: Equatable {
    case title
    case story
    case conversation(Conversation)
    case freestyle
    case daily
    case fighters
    case settings
    case versus(FightPlan)
    /// The identifier makes a rematch a new screen with a new fight in it.
    case fight(FightPlan, UUID)
}

/// People talking before or after a fight.
struct Conversation: Equatable {
    enum Next: Equatable {
        case fight(FightPlan)
        case story
        case epilogue
        case title
    }

    var lines: [Line]
    var stage: StageID
    var left: FighterID?
    var right: FighterID?
    var next: Next
    var title: String?
}

/// How a fight ended, ready to be shown.
struct Outcome: Equatable {
    var plan: FightPlan
    var winner: FighterID
    var loser: FighterID
    var winnerSide: Int
    var won: Bool
    var record: MatchRecord
    /// Daily bout only.
    var score: Int?
    var isNewBest = false
    /// Something that was just earned.
    var unlocked: String?
}
