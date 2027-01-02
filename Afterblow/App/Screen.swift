import AfterblowData
import AfterblowEngine
import AfterblowStore
import Foundation

/// Where the player is.
indirect enum Screen: Equatable {
    case title
    case story
    case conversation(Conversation)
    case freestyle
    case daily
    case night
    case fighters
    case locker
    /// With this product on show, and the way back to where the player came from.
    case shop(ProductID?, back: Screen)
    case settings
    case versus(FightPlan)
    /// The identifier makes a rematch a new screen with a new fight in it.
    case fight(FightPlan, UUID)
}

/// People talking before or after a fight.
struct Conversation: Equatable {
    enum Next: Equatable {
        case fight(FightPlan)
        /// On to the words before this chapter.
        case chapter(Int)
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
    /// The best Daily Bout or the longest night so far.
    var isNewBest = false
    /// What was just earned.
    var unlocked: [Arrival] = []
    /// After a defeat: the one thing that would have helped most.
    var advice: String?
    /// The rival is easier to beat next time, and why.
    var relief: String?
}

extension Screen {
    /// A place that can be left at any moment without losing anything.
    var isMenu: Bool {
        switch self {
        case .title, .story, .freestyle, .daily, .night, .fighters, .locker, .settings: true
        case .conversation, .shop, .versus, .fight: false
        }
    }
}
