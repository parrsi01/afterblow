/// How one fighter is built and dressed.
public struct Look: Sendable {
    public enum Hair: Sendable {
        case none, crop, bob, long, ponytail, bun, mohawk, curls, braid, spikes
    }

    public enum Sleeves: Sendable {
        case long, rolled, short, bare
    }

    public enum Legs: Sendable {
        case trousers, baggy, shorts, skirt, robe
    }

    // Body.
    var height = 1.0
    var bulk = 1.0
    var shoulders = 1.0
    var headSize = 1.0
    var reach = 1.0
    var belly = 0.0
    var hands = 1.0
    var feet = 1.0

    // Colours.
    var skin: UInt32 = 0xE8B48C
    var eyes: UInt32 = 0x1B1424
    var hair = Hair.crop
    var hairColor: UInt32 = 0x3A2A28
    var top: UInt32 = 0x3C6E8F
    var sleeves = Sleeves.long
    var sleeveColor: UInt32?
    var legs = Legs.trousers
    var legColor: UInt32 = 0x34344A
    var shoes: UInt32 = 0x2A2430
    var boots = false
    var gloves: UInt32?

    /// Colours that show up in the portrait frame and the name plate.
    public var accent: UInt32 = 0xF2B35A
}
