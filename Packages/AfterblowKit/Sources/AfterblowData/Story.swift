import AfterblowEngine

/// One thing somebody says. No speaker means the narrator.
public struct Line: Sendable, Equatable {
    public let speaker: FighterID?
    public let text: String
    public let mood: Mood

    public enum Mood: Sendable, Equatable {
        case plain, fierce, hurt, glad, quiet
    }

    public init(_ speaker: FighterID?, _ text: String, _ mood: Mood = .plain) {
        self.speaker = speaker
        self.text = text
        self.mood = mood
    }
}

public struct Chapter: Sendable, Equatable, Identifiable {
    /// 1-based.
    public let id: Int
    public let title: String
    public let player: FighterID
    public let opponent: FighterID
    public let stage: StageID
    public let skill: Skill
    /// How much of their usual health and strength the rival has on Standard. It drops whenever
    /// they get cleverer, so that the story climbs without a wall in the way.
    public let vigor: Double
    public let roundsToWin: Int
    public let before: [Line]
    public let after: [Line]
    public var isTutorial: Bool { id == 1 }
}

/// How hard the story fights back, chosen by the player.
public enum StoryDifficulty: String, Sendable, Codable, CaseIterable {
    case relaxed, standard, tough

    public var title: String {
        switch self {
        case .relaxed: "Relaxed"
        case .standard: "Standard"
        case .tough: "Tough"
        }
    }

    /// The opponent's skill for a chapter written at `skill`.
    public func adjusted(_ skill: Skill) -> Skill {
        let all = Skill.allCases
        let index = all.firstIndex(of: skill)!
        let shift = switch self {
        case .relaxed: -1
        case .standard: 0
        case .tough: 1
        }
        return all[min(all.count - 1, max(0, index + shift))]
    }

    /// Defeats in a row that still tire a rival.
    static let patience = 6

    /// How much of their usual self a rival is who has beaten the player `losses` times in a row.
    /// They tire a little each time, so nobody is stuck in the story for good. Tough is tough.
    public func vigor(_ usual: Double, losses: Int) -> Double {
        let tired = 0.05 * Double(min(Self.patience, max(0, losses)))
        return switch self {
        case .relaxed: max(0.35, usual * 0.75 - tired)
        case .standard: max(0.35, usual - tired)
        case .tough: 1
        }
    }

    /// Whether one more defeat has made the rival weaker, so that the player can be told.
    public func tires(_ usual: Double, losses: Int) -> Bool {
        losses > 0 && vigor(usual, losses: losses) < vigor(usual, losses: losses - 1)
    }
}

public enum Story {
    public static let prologue: [Line] = [
        Line(nil, "Tollhaven. A harbor city with one very tall clock."),
        Line(nil, "One night, three seconds before midnight, it stopped."),
        Line(nil, "The hours came loose. Morning caught on the mill, noon on the harbor, and the fair never stopped being night."),
        Line(nil, "Only one thing kept moving: everyone's last three seconds, replaying beside them like a second shadow."),
        Line(nil, "People call it the afterblow."),
        Line(nil, "And they say whoever reaches the top of the tower can take their three seconds back."),
    ]

    public static let epilogue: [Line] = [
        Line(nil, "The Warden read the letter twice."),
        Line(.warden, "She says to let the bell ring. She says she won't mind.", .quiet),
        Line(.juno, "I should have handed it to you the first time.", .quiet),
        Line(.warden, "Then I would not have had to read it beside somebody.", .quiet),
        Line(nil, "He reached up and let go of the minute hand."),
        Line(nil, "One. Two. Three."),
        Line(nil, "Midnight rang over Tollhaven, long and low, and nobody took anything back."),
        Line(.bram, "Morning's coming. Somebody had better start the bread.", .glad),
        Line(.juno, "Save me the first one. I've got deliveries.", .glad),
    ]

    public static let chapters: [Chapter] = [
        Chapter(
            id: 1, title: "Three Seconds", player: .juno, opponent: .bram, stage: .mill, skill: .easy, vigor: 0.65, roundsToWin: 1,
            before: [
                Line(.bram, "Juno! You've been running since the clock stopped. Eat something.", .glad),
                Line(.juno, "No time, Bram."),
                Line(.bram, "That's the one thing we've got plenty of."),
                Line(.juno, "I've got a letter for the top of the tower. It's late."),
                Line(.bram, "Everything's late. You won't get far if you can't hold your own."),
                Line(.bram, "Show me. And mind your shadow.", .fierce),
            ],
            after: [
                Line(.bram, "Good. Now take the roll. Still warm. Has been for days.", .glad),
                Line(.juno, "You're not coming?"),
                Line(.bram, "I slept through my alarm that night. Don't know what I'd say up there.", .quiet),
            ]),
        Chapter(
            id: 2, title: "Harbor Steps", player: .juno, opponent: .mika, stage: .cove, skill: .easy, vigor: 0.75, roundsToWin: 2,
            before: [
                Line(.mika, "Courier girl! Race you to the tower.", .glad),
                Line(.juno, "It isn't a race."),
                Line(.mika, "Only one person gets to take their three seconds back. That's a race.", .fierce),
                Line(.juno, "Who says only one?"),
                Line(.mika, "Everyone says. Move or get moved.", .fierce),
            ],
            after: [
                Line(.mika, "My kid brother copied my trick. I landed it. He didn't.", .quiet),
                Line(.juno, "Is he all right?"),
                Line(.mika, "Arm in a sling. Still wants to learn it. That's the worst part.", .quiet),
            ]),
        Chapter(
            id: 3, title: "Return to Sender", player: .juno, opponent: .bolt, stage: .mill, skill: .easy, vigor: 0.85, roundsToWin: 2,
            before: [
                Line(.bolt, "UNIT 77. Halt, please. Are you an address?"),
                Line(.juno, "I'm a courier."),
                Line(.bolt, "I carry one parcel. It has no address. You carry one letter."),
                Line(.juno, "Mine's taken."),
                Line(.bolt, "Then I will inspect it. Apologies in advance.", .fierce),
            ],
            after: [
                Line(.bolt, "Letter reads: To the Keeper. At midnight."),
                Line(.juno, "Don't read other people's post."),
                Line(.bolt, "Noted. Also noted: it is not midnight yet. You are not late.", .quiet),
                Line(.juno, "...Thanks, Seventy-seven.", .quiet),
            ]),
        Chapter(
            id: 4, title: "Counting in Fours", player: .juno, opponent: .dex, stage: .fair, skill: .easy, vigor: 0.9, roundsToWin: 2,
            before: [
                Line(.dex, "One, two, three, four. One, two, three... see? Always three.", .fierce),
                Line(.juno, "You've been playing this fair all along?"),
                Line(.dex, "Waiting for the four. I dropped one on stage once. Now the whole city has."),
                Line(.dex, "You walk like you know where the beat is. Give it here.", .fierce),
            ],
            after: [
                Line(.dex, "You don't have it either.", .hurt),
                Line(.juno, "Maybe nobody has it. Maybe it's upstairs."),
                Line(.dex, "Then bring it down, yeah? I'll keep time till then.", .glad),
            ]),
        Chapter(
            id: 5, title: "Last Crossing", player: .juno, opponent: .odile, stage: .cove, skill: .normal, vigor: 0.8, roundsToWin: 2,
            before: [
                Line(.odile, "No crossing without a fare, and no fare without manners.", .fierce),
                Line(.juno, "The tower's on this side, Captain."),
                Line(.odile, "The long way round is. You want the short way, you want my boat."),
                Line(.juno, "And the price?"),
                Line(.odile, "Prove you won't drown if I cast off early. I did that once.", .fierce),
            ],
            after: [
                Line(.odile, "There was a man running for the ferry. I saw him. I left.", .quiet),
                Line(.odile, "He was a doctor. He was due at the tower.", .quiet),
                Line(.juno, "At the tower? That night?"),
                Line(.odile, "Get in the boat.", .quiet),
            ]),
        Chapter(
            id: 6, title: "The Night Shift", player: .rook, opponent: .silas, stage: .frost, skill: .normal, vigor: 0.9, roundsToWin: 2,
            before: [
                Line(.silas, "Mr. Halloran. Twenty-two years on the tower door.", .glad),
                Line(.rook, "I don't owe you a thing."),
                Line(.silas, "Everyone owes something. You owe a girl a warning."),
                Line(.rook, "I was on the last chapter. I didn't see the stairs.", .hurt),
                Line(.silas, "I knocked on a door that night and kept a man talking about money."),
                Line(.silas, "I intend to strike that line from the book. You are in my way.", .fierce),
            ],
            after: [
                Line(.rook, "That door. It was the doctor's, wasn't it?", .fierce),
                Line(.silas, "...Page forty. He missed his ferry.", .quiet),
                Line(.rook, "Then neither of us carries it alone. Go home, Silas.", .quiet),
            ]),
        Chapter(
            id: 7, title: "Fixed Stars", player: .juno, opponent: .nova, stage: .frost, skill: .normal, vigor: 0.8, roundsToWin: 2,
            before: [
                Line(.nova, "Careful. You're standing under a comet that's been waiting all week."),
                Line(.juno, "You noticed it first, didn't you? The stars."),
                Line(.nova, "I blinked. When I opened my eyes it had stopped halfway."),
                Line(.nova, "If someone takes the clock down, I see the rest of it. So I'm going up.", .fierce),
                Line(.juno, "Get in line.", .fierce),
            ],
            after: [
                Line(.nova, "From the hill you can see the tower window. A lamp. Two people.", .quiet),
                Line(.nova, "One of them was holding the other's hand.", .quiet),
                Line(.juno, "The Keeper."),
                Line(.nova, "I didn't look away for hours. Then there weren't any hours.", .quiet),
            ]),
        Chapter(
            id: 8, title: "Nine Districts", player: .juno, opponent: .kato, stage: .fair, skill: .normal, vigor: 0.9, roundsToWin: 2,
            before: [
                Line(.kato, "Easy there. Half these wires still think it's a Tuesday.", .glad),
                Line(.juno, "You're the one who keeps the lamps on."),
                Line(.kato, "Mostly. I threw a switch that night before I counted heads.", .quiet),
                Line(.juno, "What went dark?"),
                Line(.kato, "The tower stairs. Don't make me say it twice.", .fierce),
            ],
            after: [
                Line(.kato, "A doctor was on his way up. In the dark, late, with no lift.", .hurt),
                Line(.juno, "It wasn't one switch. It was a ferry, a door, a book..."),
                Line(.kato, "That meant to make me feel better?"),
                Line(.juno, "I don't know yet. I've got one too.", .quiet),
            ]),
        Chapter(
            id: 9, title: "Lamps on the Stairs", player: .lumen, opponent: .ash, stage: .garden, skill: .normal, vigor: 0.85, roundsToWin: 2,
            before: [
                Line(.ash, "Stop right there. You were meant to light those stairs.", .fierce),
                Line(.lumen, "And you were meant to search the fourth floor."),
                Line(.ash, "There was smoke from a stove. I left once I found it.", .hurt),
                Line(.lumen, "Spare wicks were on four. I never fetched them. Nor did you."),
                Line(.ash, "So we go up, and one of us gets it back.", .fierce),
                Line(.lumen, "One of us gets to try.", .quiet),
            ],
            after: [
                Line(.lumen, "A lamp is for whoever comes next, not for whoever left.", .quiet),
                Line(.ash, "That some kind of riddle?"),
                Line(.lumen, "An apology. To him. I have been practicing it."),
            ]),
        Chapter(
            id: 10, title: "Small Print", player: .juno, opponent: .ines, stage: .mill, skill: .hard, vigor: 0.7, roundsToWin: 2,
            before: [
                Line(.ines, "Don't touch that! Or that. Actually, don't stand near me.", .glad),
                Line(.juno, "You made medicine for someone in the tower."),
                Line(.ines, "Elin. His wife. I wrote the label in such a rush.", .quiet),
                Line(.ines, "If I had one more look at it... No. I'm not discussing it. Catch!", .fierce),
            ],
            after: [
                Line(.juno, "The medicine wasn't wrong, Ines. She was very ill."),
                Line(.ines, "You can't know that.", .hurt),
                Line(.juno, "She wrote to him three weeks before. She knew.", .quiet),
                Line(.ines, "...Then what is in that letter?", .quiet),
            ]),
        Chapter(
            id: 11, title: "Slack Line", player: .pim, opponent: .tobias, stage: .cove, skill: .hard, vigor: 0.75, roundsToWin: 2,
            before: [
                Line(.tobias, "Sit a while, Pim. Tide's not going anywhere."),
                Line(.pim, "That's the problem! No wind either. I'm going up there.", .fierce),
                Line(.tobias, "For the kite?"),
                Line(.pim, "It was Elin's. She asked me to fix it. We argued. I cut the string.", .hurt),
                Line(.tobias, "I let go of a rope once. Didn't get it back by shouting."),
                Line(.pim, "Watch me shout.", .fierce),
            ],
            after: [
                Line(.pim, "She wasn't even cross. That's what I can't stand.", .quiet),
                Line(.tobias, "Then fly it where she can see. No need to go up for that."),
                Line(.pim, "With what wind?"),
                Line(.tobias, "Somebody's working on it.", .glad),
            ]),
        Chapter(
            id: 12, title: "The Prestige", player: .juno, opponent: .vesper, stage: .fair, skill: .hard, vigor: 0.75, roundsToWin: 2,
            before: [
                Line(.vesper, "Ladies and gentlemen! A courier who believes she is nearly there.", .glad),
                Line(.juno, "I can see the clock from here."),
                Line(.vesper, "So could my assistant, when she stepped into the cabinet."),
                Line(.vesper, "She did not come out. Ten years I have sold that as a trick.", .quiet),
                Line(.vesper, "Three seconds. The door stays shut. Nobody else goes up first.", .fierce),
            ],
            after: [
                Line(.vesper, "She left by the back. I was too proud to go and look.", .quiet),
                Line(.juno, "So she didn't vanish."),
                Line(.vesper, "She resigned. It is very much worse for the posters."),
                Line(.juno, "You could write to her. I deliver.", .glad),
            ]),
        Chapter(
            id: 13, title: "En Garde", player: .juno, opponent: .ysolde, stage: .garden, skill: .hard, vigor: 0.7, roundsToWin: 2,
            before: [
                Line(.ysolde, "Halt. I have been asked to let nobody pass."),
                Line(.juno, "Asked by whom?"),
                Line(.ysolde, "A man who once let me win nothing. I threw a bout to flatter him."),
                Line(.ysolde, "He never fenced me again. This time I will not give an inch.", .fierce),
                Line(.juno, "Good. I wouldn't want you to.", .fierce),
            ],
            after: [
                Line(.ysolde, "A clean touch.", .glad),
                Line(.juno, "Who asked you to guard the bridge?"),
                Line(.ysolde, "The Keeper. He is afraid of somebody. An old woman with shears."),
            ]),
        Chapter(
            id: 14, title: "What the Garden Kept", player: .juno, opponent: .wen, stage: .garden, skill: .hard, vigor: 0.8,
            roundsToWin: 2,
            before: [
                Line(.wen, "You're treading on my thyme."),
                Line(.juno, "Sorry. Grandmother Wen, I need to get past."),
                Line(.wen, "So do I. That man has my daughter stopped on a landing of time.", .fierce),
                Line(.juno, "Elin was your daughter.", .quiet),
                Line(.wen, "We had words. Then we had none. I mean to unsay mine."),
                Line(.wen, "If you take that letter up, he reads it, and it's over.", .fierce),
                Line(.juno, "If nobody does, it never is."),
            ],
            after: [
                Line(.wen, "Did she write anything about me?", .hurt),
                Line(.juno, "I haven't opened it. It's his.", .quiet),
                Line(.wen, "Hm. Good. Somebody in this city keeps her hands to herself.", .quiet),
                Line(.wen, "Go up. I'll come when the bell does.", .quiet),
            ]),
        Chapter(
            id: 15, title: "One Loose Gear", player: .juno, opponent: .sable, stage: .clock, skill: .hard, vigor: 0.8, roundsToWin: 2,
            before: [
                Line(.sable, "Stop. Nothing in this room is to be breathed on."),
                Line(.juno, "You're the only one allowed to touch it. You stopped it."),
                Line(.sable, "I left one gear loose. He asked, and I did not check it twice."),
                Line(.sable, "One pull and it held. I have been sorry and relieved ever since.", .quiet),
                Line(.juno, "Which gear?"),
                Line(.sable, "You will have to go through me to learn that.", .fierce),
            ],
            after: [
                Line(.sable, "Third wheel. Left of the pendulum. It only needs a push.", .quiet),
                Line(.juno, "Why tell me?"),
                Line(.sable, "Because he will not, and I cannot. Be kind to him.", .quiet),
            ]),
        Chapter(
            id: 16, title: "11:59:57", player: .juno, opponent: .warden, stage: .clock, skill: .hard, vigor: 0.75, roundsToWin: 2,
            before: [
                Line(.warden, "Courier. You have come a long way to end something."),
                Line(.juno, "I came to deliver something. I was here that night."),
                Line(.juno, "I saw you holding her hand. I waited. Three seconds too long.", .quiet),
                Line(.warden, "And in those three seconds I still had her.", .quiet),
                Line(.juno, "She wrote to you. To be read at midnight."),
                Line(.warden, "Then midnight will not come.", .fierce),
                Line(.juno, "It will. I always deliver.", .fierce),
            ],
            after: [
                Line(.warden, "I am so tired of the same three seconds.", .hurt),
                Line(.juno, "Have the next three, then. Here.", .quiet),
            ]),
    ]

    public static func chapter(_ id: Int) -> Chapter? {
        chapters.first { $0.id == id }
    }

    /// Where the story meets them, for pictures of them on their own.
    public static func home(of fighter: FighterID) -> StageID {
        (chapters.first { $0.opponent == fighter } ?? chapters.first { $0.player == fighter })?.stage ?? .fair
    }
}
