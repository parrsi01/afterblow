import Testing
import AfterblowEngine
@testable import AfterblowArt

private let view = (width: 852, height: 393)

/// Runs a fight between two computers and hands every tick to `check`.
private func play(
    _ first: FighterID, _ second: FighterID, seed: UInt64, ticks: Int, reducedMotion: Bool = false,
    _ check: (Director, Match) -> Void
) {
    var match = Match(setup: MatchSetup(first: first, second: second, seed: seed))
    var director = Director(looks: [Look(), Look(echo: .rose)], weather: .snow)
    director.reducedMotion = reducedMotion
    var pilots = [Pilot(skill: .hard, seed: seed), Pilot(skill: .hard, seed: seed &+ 5)]
    for _ in 0..<ticks {
        match.step([pilots[0].input(side: 0, match: match), pilots[1].input(side: 1, match: match)])
        director.advance(match, view: view)
        check(director, match)
    }
}

@Test func bothFightersAreAlwaysOnScreen() {
    play(.juno, .bram, seed: 4, ticks: 4000) { director, match in
        let bodies = director.props(match).filter {
            switch $0.picture {
            case .sprite, .flash: true
            default: false
            }
        }
        // Nobody stands behind the picture of a cutscene.
        let isCovered = match.cinema.map { Cutscene(match, $0).coversThem } ?? false
        #expect(bodies.count == (isCovered ? 0 : 2))
        for body in bodies {
            let column = Double(view.width) / 2 + Double(body.x) - director.camera * ArtScale.density
            #expect(column > 0 && column < Double(view.width))
        }
        #expect(abs(director.camera) <= 84.1)
    }
}

/// The view goes up after two who fight in the air, so that nobody has to guess what happens
/// behind the bars, and it never shows more than there is painted.
@Test(arguments: FighterID.allCases.filter { $0.spec.signature.isLauncher })
func whatHappensInTheAirIsSeen(_ id: FighterID) {
    var setup = MatchSetup(first: id, second: .rook, powerUps: false, training: true, seed: 4)
    setup.roundSeconds = 0
    var match = Match(setup: setup), director = Director(looks: [Look(), Look()], weather: .clear)
    var high = 0, hidden = 0
    let sky = Double(StageArt.floorRow - (view.height - 67))
    for tick in 0..<900 {
        let me = match.fighters[0], foe = match.fighters[1]
        // Up to them, the launcher, and after them with everything there is.
        var buttons: Buttons = []
        if foe.stance == .launched {
            buttons = me.y == 0 ? (tick % 4 < 2 ? [.up, .right] : []) : tick % 8 < 3 ? (tick % 24 < 8 ? .light : tick % 24 < 16 ? .heavy : .special) : []
        } else if foe.isFree {
            buttons = foe.x - me.x > 52 ? .right : tick % 40 < 3 ? [.right, .heavy] : []
        }
        match.step([buttons, []])
        director.advance(match, view: view)
        #expect(director.lift >= 0 && director.lift <= sky)
        guard min(match.fighters[0].y, match.fighters[1].y) > 24 else { continue }
        high += 1
        let top = match.fighters.map { ($0.y + $0.spec.height) * ArtScale.density }.max()! - director.lift
        if top > Double(view.height - 67) { hidden += 1 }
    }
    #expect(high > 20 && hidden * 12 < high, "\(hidden) of \(high) ticks out of sight")
}

/// Leaning puts the fight left of the middle, but never shows what lies beyond the stage.
@Test func theCameraMakesRoomForTheButtons() {
    var match = Match(setup: MatchSetup(first: .juno, second: .bram, seed: 4))
    var plain = Director(looks: [Look(), Look()], weather: .clear), leaning = plain
    let limit = Double(StageArt.width - view.width) / 2 / ArtScale.density
    for tick in 0..<900 {
        // To the right wall and back to the left one.
        let buttons: Buttons = tick < 450 ? .right : .left
        match.step([buttons, buttons])
        plain.advance(match, view: view)
        leaning.advance(match, view: view, lean: 57)
        #expect(abs(leaning.camera) <= limit + 0.001 && leaning.camera >= plain.camera - 0.001)
        if tick == 60 { #expect(abs((leaning.camera - plain.camera) * ArtScale.density - 57) < 1) }
    }
}

/// People with photosensitive epilepsy can be hurt by more than three flashes in a second over a
/// large part of the screen. A flash is there and back again, by a tenth of the full brightness.
/// https://www.w3.org/WAI/WCAG22/Understanding/three-flashes-or-below-threshold.html
@Test func theScreenNeverFlashesMoreThanThreeTimesASecond() {
    for (index, first) in FighterID.allCases.enumerated() {
        for seed in 1...3 as ClosedRange<UInt64> {
            var changes: [Int] = [], low = 1.0, high = 0.0, direction = 0, tick = 0, worst = 0
            play(first, FighterID.allCases[(index + 7) % 20], seed: seed, ticks: 6000) { director, _ in
                // A bright stage, and what lies over all of it.
                let tint = director.glare.tint
                let glare = [(tint.r, 0.2126), (tint.g, 0.7152), (tint.b, 0.0722)].reduce(0.0) { sum, part in
                    let value = Double(part.0) / 255
                    return sum + value * value * part.1
                }
                let light = 0.62 * (1 - director.dusk * 0.72) * (1 - director.glare.alpha) + glare * director.glare.alpha
                low = min(low, light)
                high = max(high, light)
                if direction >= 0, high - light >= 0.1 { changes.append(tick); direction = -1; low = light }
                if direction <= 0, light - low >= 0.1 { changes.append(tick); direction = 1; high = light }
                changes.removeAll { $0 <= tick - 60 }
                worst = max(worst, changes.count)
                tick += 1
            }
            #expect(worst <= 6, "\(first), seed \(seed): \(worst) changes in a second")
        }
    }
}

@Test func reducedMotionKeepsThePictureStill() {
    var sawTrace = false
    play(.vesper, .mika, seed: 9, ticks: 3000, reducedMotion: true) { director, match in
        #expect(director.shake == (0, 0) && director.glare.alpha == 0 && director.rays == nil && director.pace == 1 && director.zoom == 1)
        for prop in director.props(match) {
            if case .trace = prop.picture { sawTrace = true }
            if case .mote = prop.picture { sawTrace = true }
        }
    }
    #expect(!sawTrace)
}

/// Heavy hits, throws, after-images and surges all turn up in a long enough fight.
@Test func fightsUseTheWholeRangeOfDrawings() {
    var seen: Set<PoseKey.Action> = [], traces = 0, held = 0, dark = 0, slow = 0, close = 0
    for seed in 1...6 as ClosedRange<UInt64> {
        play(.juno, .rook, seed: seed, ticks: 5000) { director, match in
            if match.hold != nil { held += 1 }
            if director.dusk > 0.5 { dark += 1 }
            if director.pace < 1 { slow += 1 }
            if director.zoom > 1.1 { close += 1 }
            for prop in director.props(match) {
                switch prop.picture {
                case .sprite(_, let key, _), .flash(_, let key, _): seen.insert(key.action)
                case .trace: traces += 1
                default: break
                }
            }
        }
    }
    // Being hit while crouching and losing on the clock are too rare to count on.
    for action in PoseKey.Action.allCases where action != .hurtLow && action != .defeat {
        #expect(seen.contains(action), "\(action)")
    }
    #expect(traces > 0 && held > 0 && dark > 0 && slow > 0 && close > 0)
}

/// Both sides are drawn in what they wear, their echoes too.
@Test func fightersWearTheirLooks() {
    let looks = [Look(colors: .ink, echo: .ember), Look(colors: .second, echo: .rose)]
    var match = Match(setup: MatchSetup(first: .juno, second: .juno, seed: 8))
    var director = Director(looks: looks, weather: .clear)
    var pilots = [Pilot(skill: .hard, seed: 8), Pilot(skill: .hard, seed: 9)]
    var worn: Set<ColorSet> = [], echoes: Set<EchoStyle> = []
    for _ in 0..<6000 {
        match.step([pilots[0].input(side: 0, match: match), pilots[1].input(side: 1, match: match)])
        director.advance(match, view: view)
        for prop in director.props(match) {
            switch prop.picture {
            case .sprite(_, _, let colors): worn.insert(colors)
            case .ghost(_, _, let colors, let style, let phase):
                echoes.insert(style)
                #expect(Look(colors: colors, echo: style) == looks[style == .rose ? 1 : 0])
                #expect(phase >= 0 && phase < style.phases)
            default: break
            }
        }
    }
    #expect(worn == [.ink, .second] && echoes == [.ember, .rose])
}

@Test func everybodyShowsOffAndIsBackOnGuardForTheBell() {
    var posed = false
    play(.dex, .wen, seed: 2, ticks: 130) { director, match in
        for prop in director.props(match) {
            guard case .sprite(_, let key, _) = prop.picture else { continue }
            if match.phase == .intro, key.action == .victory { posed = true }
            if match.phase != .intro { #expect(key.action != .victory) }
        }
    }
    #expect(posed)
}
