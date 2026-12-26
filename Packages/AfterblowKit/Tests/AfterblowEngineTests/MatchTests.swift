import Foundation
import Testing
@testable import AfterblowEngine

/// A match that has finished its introduction, with the two fighters `gap` pixels apart.
func ready(
    _ first: FighterID = .juno, _ second: FighterID = .rook, gap: Double = 20, powerUps: Bool = false,
    roundSeconds: Int = 60
) -> Match {
    var match = Match(setup: MatchSetup(first: first, second: second, roundSeconds: roundSeconds, powerUps: powerUps))
    for _ in 0..<Match.introTicks { match.step([[], []]) }
    place(&match, gap: gap)
    return match
}

/// Puts the fighters `gap` pixels of clear floor apart, around the middle.
func place(_ match: inout Match, gap: Double) {
    let apart = gap + (match.fighters[0].spec.width + match.fighters[1].spec.width) / 2
    match.fighters[0].x = -apart / 2
    match.fighters[1].x = apart / 2
    match.fighters[0].facing = 1
    match.fighters[1].facing = -1
}

@discardableResult
func run(_ match: inout Match, _ ticks: Int, _ first: Buttons = [], _ second: Buttons = []) -> [FightEvent] {
    var events: [FightEvent] = []
    for _ in 0..<ticks {
        match.step([first, second])
        events += match.events
    }
    return events
}

/// Press once, then let go.
@discardableResult
func tap(_ match: inout Match, _ first: Buttons, _ second: Buttons = [], then wait: Int = 40) -> [FightEvent] {
    run(&match, 1, first, second) + run(&match, wait, [], second.intersection([.block, .down]))
}

func damage(in events: [FightEvent], to side: Int) -> Double {
    events.reduce(0) { total, event in
        if case .hit(let victim, _, _, let amount, _, _, _) = event, victim == side { return total + amount }
        return total
    }
}

/// What one blow of theirs costs, later in a combo only a share of it.
func damage(of slot: MoveSlot, by fighter: FighterID = .juno, share: Double = 1) -> Double {
    (fighter.spec.move(for: slot).damage * share).rounded()
}

func blocked(_ events: [FightEvent]) -> Bool {
    events.contains { if case .blocked = $0 { true } else { false } }
}

@Suite struct Setup {
    @Test func rosterIsComplete() {
        #expect(FighterID.allCases.count == 20)
        #expect(Roster.all.map(\.id) == FighterID.allCases)
        #expect(Set(Roster.all.map(\.name)).count == 20)
        for spec in Roster.all {
            #expect(spec.health > 800 && spec.health < 1200, "\(spec.id)")
            #expect(spec.walk > 1 && spec.jump > 6, "\(spec.id)")
            #expect(!spec.bio.isEmpty && !spec.regret.isEmpty, "\(spec.id)")
            for move in [spec.special, spec.downSpecial, spec.superMove] {
                #expect(move.startup > 0 && move.active > 0 && move.recovery > 0, "\(spec.id) \(move.name)")
            }
            #expect(spec.superMove.invulnerable > 0, "\(spec.id) super can be interrupted at once")
        }
        let names = Roster.all.flatMap { [$0.special.name, $0.downSpecial.name, $0.superMove.name] }
        #expect(Set(names).count == 60)
    }

    @Test func boxesThatOnlyTouchDoNotOverlap() {
        let a = Box(minX: 0, minY: 0, maxX: 10, maxY: 10)
        #expect(!a.overlaps(Box(minX: 10, minY: 0, maxX: 20, maxY: 10)))
        #expect(!a.overlaps(Box(minX: 0, minY: 10, maxX: 10, maxY: 20)))
        #expect(a.overlaps(Box(minX: 9.99, minY: 9.99, maxX: 20, maxY: 20)))
    }

    @Test func bothSidesStartWithTheSame() {
        let match = Match(setup: MatchSetup(first: .juno, second: .juno))
        #expect(match.fighters.map(\.charge) == [50, 50] && match.fighters.map(\.surge) == [0, 0])
        #expect(match.fighters.map(\.health) == match.fighters.map(\.maxHealth))
    }

    @Test func nothingMovesDuringTheIntroduction() {
        var match = Match(setup: MatchSetup(first: .juno, second: .rook))
        #expect(match.phase == .intro)
        run(&match, Match.introTicks - 1, .right, .left)
        #expect(match.fighters[0].x == -Arena.startOffset)
        run(&match, 1)
        #expect(match.phase == .fighting)
    }
}

@Suite struct Movement {
    @Test func walksForwardFasterThanBack() {
        var match = ready(gap: 120)
        let start = match.fighters[0].x
        run(&match, 20, .right)
        let forward = match.fighters[0].x - start
        run(&match, 20, .left)
        let back = start + forward - match.fighters[0].x
        #expect(forward > back && back > 0)
    }

    @Test func jumpsAndLands() {
        var match = ready(gap: 120)
        let events = run(&match, 1, .up) + run(&match, 60)
        #expect(events.contains(.jump(side: 0)))
        #expect(events.contains(.land(side: 0)))
        #expect(match.fighters[0].y == 0 && match.fighters[0].stance == .idle)
    }

    @Test func staysInsideTheArena() {
        var match = ready(gap: 120)
        run(&match, 600, .left, .right)
        for fighter in match.fighters {
            #expect(abs(fighter.x) <= Arena.halfWidth - fighter.spec.width / 2 + 0.001)
        }
        #expect(abs(match.fighters[0].x - match.fighters[1].x) <= Arena.maxSeparation + 0.001)
    }

    @Test func bodiesDoNotPassThroughEachOther() {
        var match = ready(gap: 40)
        run(&match, 120, .right, .left)
        #expect(match.fighters[0].x < match.fighters[1].x)
    }
}

@Suite struct Guarding {
    /// Juno attacks while Rook holds the given buttons. Returns whether it was stopped.
    func stops(_ attack: Buttons, holding guardButtons: Buttons, gap: Double = 6) -> Bool {
        var match = ready(gap: gap)
        run(&match, 4, [], guardButtons)
        let events = run(&match, 1, attack, guardButtons) + run(&match, 40, attack.intersection(.down), guardButtons)
        return blocked(events) && damage(in: events, to: 1) == 0
    }

    @Test func midAttacksAreBlockedStandingOrCrouching() {
        #expect(stops(.light, holding: .block))
        #expect(stops(.light, holding: [.block, .down]))
        #expect(stops(.heavy, holding: .block))
    }

    @Test func holdingBackAlsoBlocks() {
        #expect(stops(.heavy, holding: .right))
    }

    @Test func lowAttacksNeedACrouch() {
        #expect(!stops([.down, .light], holding: .block))
        #expect(stops([.down, .light], holding: [.block, .down]))
        #expect(!stops([.down, .heavy], holding: .block))
        #expect(stops([.down, .heavy], holding: [.block, .down]))
    }

    @Test func throwsGoThroughAGuard() {
        var match = ready(gap: 4)
        run(&match, 4, [], .block)
        let events = run(&match, 1, [.block, .light], .block) + run(&match, 40, [], .block)
        #expect(damage(in: events, to: 1) > 0)
    }

    @Test func nothingIsBlockedWithoutHoldingAnything() {
        var match = ready(gap: 6)
        let events = tap(&match, .light)
        #expect(damage(in: events, to: 1) == damage(of: .light1))
    }
}

@Suite struct Combos {
    @Test func threeLightAttacksChain() {
        var match = ready(gap: 6)
        var events = run(&match, 1, .light) + run(&match, 7)
        events += run(&match, 1, .light) + run(&match, 9)
        events += run(&match, 1, .light) + run(&match, 40)
        let slots = events.compactMap { if case .attack(0, let slot) = $0 { slot } else { nil } }
        #expect(slots == [.light1, .light2, .light3])
        // Each further hit in a combo does a little less.
        #expect(damage(in: events, to: 1) == damage(of: .light1) + damage(of: .light2, share: 0.9) + damage(of: .light3, share: 0.8))
    }

    @Test func specialsOnlyCancelAnAttackThatConnected() {
        var miss = ready(gap: 120)
        let events = run(&miss, 1, .light) + run(&miss, 7) + run(&miss, 1, .special) + run(&miss, 1)
        #expect(!events.contains { if case .special = $0 { true } else { false } })

        var hit = ready(gap: 6)
        let landed = run(&hit, 1, .light) + run(&hit, 12) + run(&hit, 1, .special) + run(&hit, 2)
        #expect(landed.contains(.special(side: 0, name: "Parcel Toss")))
    }

    @Test func theSuperNeedsAFullBarAndSpendsIt() {
        var match = ready(gap: 20)
        tap(&match, .surge, then: 20)
        #expect(match.fighters[0].slot != .superMove)
        match.fighters[0].surge = 100
        run(&match, 20)
        let events = run(&match, 1, .surge)
        #expect(events.contains(.surge(side: 0, name: "Last Delivery")))
        #expect(match.fighters[0].surge < 30)
        #expect(match.freeze > 0)
    }
}

@Suite struct Echoes {
    @Test func needsMeterAndAPast() {
        var match = ready(gap: 120)
        #expect(!match.canEcho(0))
        run(&match, 100)
        match.fighters[0].charge = 99
        #expect(!match.canEcho(0))
        match.fighters[0].charge = 100
        #expect(match.canEcho(0))
        #expect(tap(&match, .echo, then: 1).contains(.echo(side: 0)))
        #expect(match.echoes.count == 1 && match.fighters[0].charge < 5)
    }

    /// The idea of the game: attack a spot, leave, then send the opponent into it.
    @Test func replaysAnAttackWhereItWasMade() {
        var match = ready(gap: 120)
        run(&match, 100)
        // Juno kicks the air at the left of the arena.
        match.fighters[0].x = -60
        let spot = match.fighters[0].x
        tap(&match, .heavy, then: 40)
        // Then walks far away, and Rook steps into the spot she kicked.
        run(&match, 60, .left)
        #expect(match.fighters[0].x < spot - 60)
        match.fighters[1].x = spot + 40
        match.fighters[0].charge = 100
        #expect(match.echoWouldConnect(0) != nil)
        let events = run(&match, 1, .echo) + run(&match, Arena.echoTicks + 20)
        #expect(damage(in: events, to: 1) == damage(of: .heavy, share: Arena.echoDamage))
        #expect(events.contains(.echoEnded(side: 0)))
        #expect(match.echoes.isEmpty)
    }

    @Test func replaysWhatWasThrown() {
        var match = ready(.kato, gap: 200)
        run(&match, 100)
        tap(&match, .special, then: 100)
        match.fighters[0].charge = 100
        let events = run(&match, 1, .echo) + run(&match, Arena.echoTicks + 60)
        #expect(events.filter { $0 == .launch(visual: .spark, side: 0) }.count == 1)
        #expect(damage(in: events, to: 1) == (74 * Arena.echoDamage).rounded())
    }

    @Test func aDoubleEchoPlaysTwice() {
        var match = ready(gap: 200)
        run(&match, 200)
        match.collect(.doubleEcho, by: 0)
        let events = run(&match, 1, .echo) + run(&match, Arena.echoTicks * 2 - 20)
        #expect(!events.contains(.echoEnded(side: 0)))
        #expect(run(&match, 40).contains(.echoEnded(side: 0)))
    }

    @Test func theEchoCannotBeHit() {
        var match = ready(gap: 6)
        run(&match, 200)
        match.fighters[0].charge = 100
        run(&match, 1, .echo)
        match.fighters[0].x = -200
        // Rook swings at the ghost.
        let events = tap(&match, [], .heavy)
        #expect(damage(in: events, to: 0) == 0 && !match.echoes.isEmpty)
    }
}

@Suite struct Specials {
    /// Every fighter's specials and super must be able to reach a standing opponent.
    @Test(arguments: FighterID.allCases)
    func everyAttackCanConnect(_ id: FighterID) {
        for slot in [MoveSlot.special, .downSpecial, .superMove] {
            let move = id.spec.move(for: slot)
            if move.kind == .buff || move.kind == .counter { continue }
            let connects = [4.0, 30, 56, 90, 130].contains { gap in
                var match = ready(id, .juno, gap: gap)
                if slot == .superMove { match.fighters[0].surge = 100 }
                let buttons: Buttons = slot == .superMove ? .surge : (slot == .special ? .special : [.down, .special])
                let events = run(&match, 1, buttons) + run(&match, 260)
                return damage(in: events, to: 1) > 0
            }
            #expect(connects, "\(id) \(slot) \(move.name)")
        }
    }

    @Test(arguments: [FighterID.rook, .ysolde])
    func countersTurnAnAttackAround(_ id: FighterID) {
        var match = ready(id, .juno, gap: 6)
        let events = run(&match, 1, [.down, .special]) + run(&match, 1, [], .light) + run(&match, 60)
        #expect(events.contains(.countered(side: 0)))
        #expect(damage(in: events, to: 0) == 0)
        #expect(damage(in: events, to: 1) > 100)
    }

    /// Dex sets off his blast while Juno stands on either side of him.
    @Test(arguments: [-1.0, 1])
    func aBlastThrowsAndIsBlockedAwayFromItsMiddle(_ side: Double) {
        for guarding in [false, true] {
            var match = ready(.dex, .juno, gap: 20)
            match.fighters[0].surge = 100
            run(&match, 1, .surge)
            match.fighters[1].x = match.fighters[0].x + side * 50
            let away: Buttons = side < 0 ? .left : .right
            var events: [FightEvent] = []
            while !blocked(events), !events.contains(.cinemaEnded(side: 0)), match.tick < 600 {
                match.step([[], guarding ? away : []])
                events += match.events
            }
            #expect(blocked(events) == guarding && (damage(in: events, to: 1) > 200) == !guarding)
            #expect(match.fighters[1].vx * side > 0)
        }
    }

    @Test func aStompTooLowOverTheFloorIsOverAtOnce() {
        var match = ready(.bolt, gap: 200)
        run(&match, 1, .up)
        while match.fighters[0].vy > 0 || match.fighters[0].y > 20 { match.step([[], []]) }
        #expect(run(&match, 1, [.down, .special]).contains(.special(side: 0, name: "Stomp")))
        run(&match, 20)
        #expect(match.fighters[0].isFree)
    }

    @Test func theGardenerHeals() {
        var match = ready(.wen, gap: 120)
        match.fighters[0].health = 500
        tap(&match, [.down, .special])
        #expect(match.fighters[0].health == 570)
    }

    @Test func thrownThingsDestroyEachOther() {
        var match = ready(.kato, .dex, gap: 200)
        let events = run(&match, 1, .special, .special) + run(&match, 60)
        #expect(events.contains { if case .clash = $0 { true } else { false } })
        #expect(damage(in: events, to: 0) == 0 && damage(in: events, to: 1) == 0)
    }
}

@Suite struct Rounds {
    @Test func aKnockOutEndsTheRoundAndTwoRoundsEndTheMatch() {
        var match = ready(gap: 6)
        for round in 1...2 {
            #expect(match.round == round)
            match.fighters[1].health = 1
            let events = tap(&match, .light)
            #expect(events.contains(.knockedOut(side: 1)))
            #expect(events.contains(.roundEnd(winner: 0)))
            #expect(match.wins[0] == round)
            run(&match, Match.roundOverTicks + Match.introTicks + 5)
            if round == 1 { place(&match, gap: 6) }
        }
        #expect(match.phase == .matchOver && match.winner == 0)
    }

    @Test func theClockDecidesByShareOfHealth() {
        var match = ready(gap: 200, roundSeconds: 1)
        match.fighters[0].health = match.fighters[0].maxHealth * 0.5
        match.fighters[1].health = match.fighters[1].maxHealth * 0.6
        let events = run(&match, 70)
        #expect(events.contains(.timeUp) && events.contains(.roundEnd(winner: 1)))
    }

    /// Also when the last blow was a hook, which holds its victim on the ground.
    @Test(arguments: [FighterID.juno, .tobias, .silas, .odile, .vesper])
    func whoeverIsKnockedOutFalls(_ id: FighterID) {
        for buttons in [Buttons.special, [.down, .special], .surge] {
            var match = ready(id, .juno, gap: 40)
            match.fighters[0].surge = 100
            match.fighters[1].health = 1
            run(&match, 1, buttons)
            while match.phase == .fighting, match.tick < 400 { match.step([[], []]) }
            guard match.phase == .roundOver else { continue }
            #expect(run(&match, 150).contains(.knockdown(side: 1)), "\(buttons)")
            #expect(match.fighters[1].stance == .defeat && match.fighters[1].y == 0)
        }
    }

    /// The clock goes by the share that is left, so the winner can have less in numbers.
    @Test func theWinnerCheersAndTheLoserSinksDown() {
        var match = ready(.juno, .silas, gap: 200, roundSeconds: 1)
        match.fighters[0].health = match.fighters[0].maxHealth * 0.6
        match.fighters[1].health = match.fighters[0].health - 20
        #expect(match.fighters[1].health / match.fighters[1].maxHealth > 0.6)
        #expect(run(&match, 60).contains(.roundEnd(winner: 1)))
        run(&match, 80)
        #expect(match.fighters.map(\.stance) == [.defeat, .victory])
        // Neither freezes in the first drawing.
        #expect(match.fighters.allSatisfy { $0.time > 30 })
    }

    /// In the Long Night one bar of health has to last: a draw must not fill it up.
    @Test func aDrawnFirstRoundIsFoughtAgainFromTheSameStart() {
        var setup = MatchSetup(first: .juno, second: .rook, roundsToWin: 1, powerUps: false)
        setup.firstStart = .init(health: 0.3, surge: 50, charge: 100)
        var match = Match(setup: setup)
        let start = match.fighters
        run(&match, Match.introTicks)
        place(&match, gap: 6)
        for side in 0..<2 { match.fighters[side].health = 1 }
        #expect(run(&match, 8, .light, .light).contains(.roundEnd(winner: nil)))
        while match.phase != .intro, match.tick < 500 { match.step([[], []]) }
        #expect(match.round == 2 && match.wins == [0, 0])
        #expect(match.fighters.map(\.health) == start.map(\.health))
        #expect(match.fighters.map(\.charge) == [100, 50] && match.fighters[0].surge >= 50)
    }

    @Test func aDrawNeverDecidesAMatch() {
        var match = ready(gap: 6)
        for wins in [[1, 1], [1, 1]] {
            place(&match, gap: 6)
            for side in 0..<2 { match.fighters[side].health = 1 }
            #expect(run(&match, 8, .light, .light).contains(.roundEnd(winner: nil)))
            #expect(match.wins == wins)
            run(&match, Match.roundOverTicks + Match.introTicks + 24)
            #expect(match.phase == .fighting && match.fighters[0].health == match.fighters[0].maxHealth)
        }
    }

    /// The first blow must not carry its owner out of reach of the second.
    @Test(arguments: [0, 1])
    func blowsOnTheSameTickTradeInACornerToo(_ cornered: Int) {
        var match = ready(.ysolde, .ysolde)
        let wall = Arena.halfWidth - 11, out = cornered == 0 ? -1.0 : 1
        match.fighters[cornered].x = out * wall
        match.fighters[1 - cornered].x = out * (wall - 38)
        let events = run(&match, 8, .light, .light)
        let blow = damage(of: .light1, by: .ysolde)
        #expect(damage(in: events, to: 0) == blow && damage(in: events, to: 1) == blow)
    }

    @Test func eachRoundStartsFreshButKeepsTheSurge() {
        var match = ready(gap: 6)
        match.fighters[0].surge = 55
        match.fighters[0].health = 10
        match.fighters[1].health = 1
        tap(&match, .light)
        run(&match, Match.roundOverTicks)
        #expect(match.phase == .intro && match.round == 2)
        #expect(match.fighters[0].health == match.fighters[0].maxHealth)
        #expect(match.fighters[0].surge >= 55)
        #expect(match.echoStart(0) == nil)
    }

    @Test func nobodyIsKnockedOutInTraining() {
        var setup = MatchSetup(first: .bram, second: .pim, training: true)
        setup.secondHealth = 0.1
        var match = Match(setup: setup)
        for _ in 0..<Match.introTicks { match.step([[], []]) }
        place(&match, gap: 6)
        for _ in 0..<12 { tap(&match, .heavy) ; place(&match, gap: 6) }
        #expect(match.phase == .fighting && match.fighters[1].health > 0)
    }
}

@Suite struct PowerUps {
    @Test func theyFallAndAreCollectedByTouch() {
        var match = ready(gap: 200, powerUps: true)
        var appeared = false
        for _ in 0..<800 where !appeared {
            match.step([[], []])
            appeared = !match.pickups.isEmpty
        }
        #expect(appeared)
        match.fighters[0].x = match.pickups[0].x
        match.fighters[1].x = match.pickups[0].x > 0 ? -150 : 150
        let events = run(&match, 240)
        #expect(events.contains { if case .pickup(0, _) = $0 { true } else { false } })
        #expect(match.pickups.isEmpty)
    }

    @Test func eachDoesWhatItSays() {
        var match = ready(gap: 200)
        match.fighters[0].health = 100
        match.collect(.mend, by: 0)
        #expect(match.fighters[0].health > 250)
        match.collect(.overdrive, by: 0)
        match.collect(.quicksilver, by: 0)
        match.collect(.bulwark, by: 0)
        match.collect(.surgeSpark, by: 0)
        match.collect(.doubleEcho, by: 0)
        let me = match.fighters[0]
        #expect(me.boosts.overdrive > 0 && me.boosts.quicksilver > 0 && me.boosts.bulwark > 0)
        #expect(me.boosts.doubleEcho && me.charge == 100 && me.surge >= 65)
    }

    @Test func aWarmBunHealsUntilABlowLands() {
        var match = ready(.juno, .rook, gap: 6)
        match.fighters[0].health = 300
        match.collect(.warmBun, by: 0)
        run(&match, 100)
        let better = match.fighters[0].health
        #expect(better > 350)
        tap(&match, [], .light)
        #expect(match.fighters[0].health < better && match.fighters[0].boosts.warmth == 0)
        // Undisturbed, it gives back almost a third and stops.
        match = ready(gap: 200)
        match.fighters[0].health = 300
        match.collect(.warmBun, by: 0)
        run(&match, 600)
        #expect(abs(match.fighters[0].health - 300 - match.fighters[0].maxHealth * 0.3) < 1)
    }

    @Test func springHeelsAllowOneMoreJump() {
        func height(_ springs: Bool, jumps: Int) -> Double {
            var match = ready(gap: 200), top = 0.0
            if springs { match.collect(.springHeels, by: 0) }
            for _ in 0..<jumps {
                run(&match, 2, .up)
                for _ in 0..<14 { run(&match, 1); top = max(top, match.fighters[0].y) }
            }
            for _ in 0..<60 { run(&match, 1); top = max(top, match.fighters[0].y) }
            #expect(match.fighters[0].y == 0 && match.fighters[0].isFree)
            return top
        }
        let once = height(false, jumps: 1)
        #expect(height(false, jumps: 2) == once)
        #expect(height(true, jumps: 2) > once + 40)
        #expect(height(true, jumps: 3) == height(true, jumps: 2))
    }

    @Test func thistlesStingWhoeverPunchesThem() {
        var match = ready(.juno, .rook, gap: 6)
        match.collect(.thistleCoat, by: 1)
        let before = match.fighters[0].health
        let events = tap(&match, .light)
        let blow = damage(in: events, to: 1)
        #expect(blow > 0 && before - match.fighters[0].health == (blow * 0.3).rounded())
        #expect(events.contains { if case .stung(0, _, _, _) = $0 { true } else { false } })
        // Not from afar, and never to the last point.
        match = ready(.kato, .rook, gap: 120)
        match.collect(.thistleCoat, by: 1)
        #expect(damage(in: tap(&match, .special, then: 100), to: 1) > 0)
        #expect(match.fighters[0].health == match.fighters[0].maxHealth)
        match = ready(.juno, .rook, gap: 6)
        match.collect(.thistleCoat, by: 1)
        match.fighters[0].health = 1
        tap(&match, .light)
        #expect(match.fighters[0].health == 1 && match.phase == .fighting)
    }

    @Test func aSlowHourHalvesTheRival() {
        func walked(slow: Bool, ticks: Int) -> Double {
            var match = ready(gap: 260)
            if slow { match.collect(.slowHour, by: 0) }
            let from = match.fighters[1].x
            run(&match, ticks, [], .left)
            return from - match.fighters[1].x
        }
        #expect(abs(walked(slow: true, ticks: 100) / walked(slow: false, ticks: 100) - 0.5) < 0.03)
        // It ends after three seconds.
        #expect(walked(slow: true, ticks: 200) > walked(slow: false, ticks: 200) - walked(slow: false, ticks: 100))
    }

    @Test func nobodyIsStunnedForLongerBecauseTheyAreSlow() {
        func stunned(slow: Bool) -> Int {
            var match = ready(.juno, .rook, gap: 6)
            if slow { match.collect(.slowHour, by: 0) }
            tap(&match, .light, then: 0)
            var ticks = 0
            while !match.fighters[1].isFree || match.fighters[1].comboHits > 0, ticks < 200 { run(&match, 1); ticks += 1 }
            return ticks
        }
        #expect(abs(stunned(slow: true) - stunned(slow: false)) <= 2)
    }

    /// The rival's own punch, called back by the one it was meant for.
    @Test func aBorrowedEchoIsTheRivalsPast() {
        var match = ready(.juno, .rook, gap: 6)
        run(&match, 100)
        tap(&match, [], .heavy, then: 30)
        // They change places: Rook stands where Juno was when he hit her.
        let spot = match.fighters[0].x
        run(&match, 40, .left, .left)
        match.fighters[1].x = spot
        match.fighters[0].x = spot - 90
        match.collect(.borrowedEcho, by: 0)
        #expect(match.echoBody(0) == 1 && match.canEcho(0) && match.echoWouldConnect(0) != nil)
        let events = run(&match, 1, .echo) + run(&match, Arena.echoTicks + 20)
        #expect(damage(in: events, to: 1) > 0 && damage(in: events, to: 0) == 0)
        #expect(!match.fighters[0].boosts.borrowedEcho && match.echoBody(0) == 0)
    }

    @Test func whatABorrowedEchoThrowsBelongsToItsOwner() {
        var match = ready(.juno, .kato, gap: 200)
        run(&match, 100)
        tap(&match, [], .special, then: 60)
        match.collect(.borrowedEcho, by: 0)
        run(&match, 1, .echo)
        var ghosts = 0
        for _ in 0..<Arena.echoTicks {
            run(&match, 1)
            for shot in match.projectiles where shot.fromEcho { ghosts += 1; #expect(shot.owner == 0) }
        }
        #expect(ghosts > 0)
    }

    @Test func theCatTripsWhoeverDoesNotJump() {
        func caught(_ buttons: Buttons) -> Double {
            var match = ready(gap: 120)
            match.collect(.millCat, by: 0)
            return damage(in: run(&match, 200, [], buttons), to: 1)
        }
        #expect(caught([]) == 55)
        #expect(caught(.block) == 55)
        #expect(caught([.block, .down]) == 0)
        var match = ready(gap: 120)
        match.collect(.millCat, by: 0)
        var events: [FightEvent] = []
        while let cat = match.projectiles.first {
            // Up as soon as it is close, and it is gone from the stage after that.
            events += run(&match, 1, [], abs(cat.x - match.fighters[1].x) < 50 ? .up : [])
        }
        #expect(damage(in: events, to: 1) == 0 && damage(in: events, to: 0) == 0)
    }

    @Test func theCatIsCalledFromEitherSide() {
        var match = ready(gap: 120)
        match.collect(.millCat, by: 1)
        #expect(damage(in: run(&match, 200), to: 0) == 55)
    }
}

@Suite struct Determinism {
    @Test func theSameButtonsGiveTheSameFight() {
        func play() -> [UInt64] {
            var match = Match(setup: MatchSetup(first: .vesper, second: .bolt, seed: 99))
            var a = Pilot(skill: .hard, seed: 3), b = Pilot(skill: .normal, seed: 4)
            return (0..<3000).map { _ in
                let inputs = [a.input(side: 0, match: match), b.input(side: 1, match: match)]
                match.step(inputs)
                return match.digest
            }
        }
        #expect(play() == play())
    }

    @Test func theDiceAreStable() {
        var dice = Dice(seed: 1)
        #expect(dice.next() == 0x910a_2dec_8902_5cc1)
    }

    @Test(arguments: Skill.allCases)
    func theComputerFinishesItsMatches(_ skill: Skill) {
        var tally = Tally()
        for (index, first) in FighterID.allCases.enumerated() where index % 4 == 0 {
            let setup = MatchSetup(first: first, second: .warden, seed: UInt64(index + 1))
            #expect(autoplay(setup, skill, skill, tally: &tally).winner != nil, "\(first)")
        }
        #expect(tally.hits > 100 && tally.echoes > 0 && tally.supers > 0)
    }

    @Test func aBetterPilotWinsMoreOften() {
        var tally = Tally()
        var strong = 0
        for seed in 0..<12 {
            let setup = MatchSetup(first: .juno, second: .juno, seed: UInt64(seed + 1))
            if autoplay(setup, .master, .easy, tally: &tally).winner == 0 { strong += 1 }
        }
        #expect(strong >= 10)
    }
}

@Suite("Stick")
struct StickTests {
    @Test func aStickSaysWhatTheThumbMeans() {
        #expect(Buttons(stick: 0.2, 0.1).isEmpty, "resting")
        #expect(Buttons(stick: 1, 0) == .right && Buttons(stick: -0.4, 0.05) == .left)
        #expect(Buttons(stick: 0, 1) == .up && Buttons(stick: 0.1, -1) == .down)
        // A little upwards while walking is no jump, but halfway is one, forwards.
        #expect(Buttons(stick: 0.9, 0.5) == .right && Buttons(stick: 0.7, 0.7) == [.right, .up])
        #expect(Buttons(stick: -0.7, -0.7) == [.left, .down])
    }

    @Test func leftAndRightAreMirrorImages() {
        for step in 0..<48 {
            let angle = Double(step) / 48 * 2 * Double.pi
            let one = Buttons(stick: cos(angle), sin(angle)), two = Buttons(stick: -cos(angle), sin(angle))
            #expect(one.contains(.left) == two.contains(.right) && one.contains(.right) == two.contains(.left))
            #expect(one.contains(.up) == two.contains(.up) && one.contains(.down) == two.contains(.down))
            #expect(!one.isEmpty)
        }
    }
}
