import Testing
@testable import AfterblowEngine

/// What is seen to land has to land. These compare the rules with how far the drawings go.
@Suite struct CloseRange {
    /// The blows on the ground, the buttons for them and which tip in `Reach` belongs to them.
    private static let blows: [(slot: MoveSlot, buttons: Buttons, tip: Int)] = [
        (.light1, .light, 0), (.heavy, .heavy, 3), (.crouchLight, [.down, .light], 4), (.sweep, [.down, .heavy], 5),
        (.signature, [.right, .heavy], 8),
    ]

    /// Everybody's blows against everybody, from touching each other to where the tip only just
    /// gets to the body, whether they stand or crouch.
    @Test(arguments: FighterID.allCases)
    func whatTouchesHits(_ id: FighterID) {
        for foe in FighterID.allCases where foe != id {
            for blow in Self.blows {
                let touching = Reach.tips[id]![blow.tip].ahead - id.spec.width / 2
                for gap in stride(from: Arena.elbowRoom, through: max(28, touching), by: 5.5) {
                    for ducking in [false, true] {
                        var match = ready(id, foe, gap: gap)
                        if ducking { run(&match, 6, [], .down) }
                        place(&match, gap: gap)
                        var events = run(&match, 2, blow.buttons, ducking ? .down : [])
                        events += run(&match, 34, [], ducking ? .down : [])
                        // A sweep that is guarded low is not a miss.
                        #expect(damage(in: events, to: 1) > 0, "\(id) \(blow.slot) from \(gap) against \(foe)\(ducking ? " ducking" : "")")
                    }
                }
            }
        }
    }

    /// The row everybody can do: three quick ones and the signature, from as far away as the first
    /// one lands. Nobody drops out of it because the third has pushed them too far.
    @Test(arguments: FighterID.allCases)
    func theWholeRowLands(_ id: FighterID) {
        for foe in FighterID.allCases where foe != id {
            for gap in [Arena.elbowRoom, 24, id.spec.move(for: .light1).reach] {
                var match = ready(id, foe, gap: gap)
                var landed: [MoveSlot] = [], pressed = 0
                let row: [Buttons] = [.light, .light, .light, .heavy]
                for tick in 0..<130 {
                    // A new press every few ticks, the way thumbs do it.
                    let buttons: Buttons = tick % 10 == 0 && pressed < row.count ? row[pressed] : []
                    if tick % 10 == 0 { pressed += 1 }
                    match.step([buttons, []])
                    for case .hit(1, _, _, _, _, _, let slot) in match.events { landed.append(slot) }
                }
                #expect(landed == [.light1, .light2, .light3, .signature], "\(id) against \(foe) from \(gap): \(landed)")
            }
        }
    }

    /// Specials that hit with the body reach as far as they are drawn.
    @Test func rushesReachAsFarAsTheyAreDrawn() {
        for (id, slots) in Reach.rushes {
            for (slot, ahead) in slots {
                let move = id.spec.move(for: slot)
                #expect(move.reach + id.spec.width / 2 >= min(ahead, 69), "\(id) \(slot)")
            }
        }
    }

    /// Nobody gets hit from further away than a step and the drawn blow explain.
    @Test(arguments: FighterID.allCases)
    func thinAirDoesNotHit(_ id: FighterID) {
        for blow in Self.blows {
            let reach = id.spec.move(for: blow.slot).reach
            var match = ready(id, .bram, gap: reach + 30)
            let events = run(&match, 2, blow.buttons) + run(&match, 34)
            #expect(damage(in: events, to: 1) == 0, "\(id) \(blow.slot)")
        }
    }

    /// Somebody who has slipped past before the blow is thrown is still hit.
    @Test func aBlowTurnsRound() {
        var match = ready(.juno, .rook, gap: 20)
        run(&match, 3, .heavy)
        match.fighters[1].x = match.fighters[0].x - 44
        #expect(damage(in: run(&match, 20), to: 1) > 0)
    }
}
