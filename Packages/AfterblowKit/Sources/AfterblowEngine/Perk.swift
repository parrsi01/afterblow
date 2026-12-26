/// Something to carry in the gym bag. It helps in fights against the computer, a little; the Daily
/// Bout and fights between two people are the same for everybody, so nobody carries anything there.
public enum Perk: String, Codable, Sendable, Hashable, CaseIterable {
    case mouthguard, tape, laces, stopwatch, sauce, pockets

    public var title: String {
        switch self {
        case .mouthguard: "Mouthguard"
        case .tape: "Knuckle Tape"
        case .laces: "New Laces"
        case .stopwatch: "Stopwatch"
        case .sauce: "Hot Sauce"
        case .pockets: "Big Pockets"
        }
    }

    public var note: String {
        switch self {
        case .mouthguard: "12% more health."
        case .tape: "Your blows do 8% more damage."
        case .laces: "You walk and step 12% faster."
        case .stopwatch: "Your afterblow is ready a third sooner."
        case .sauce: "Your surge fills a third faster."
        case .pockets: "Power-ups last half as long again."
        }
    }
}

extension Set<Perk> {
    /// `amount` if this is in the bag, and nothing extra if not.
    func factor(_ perk: Perk, _ amount: Double) -> Double { contains(perk) ? amount : 1 }
}
