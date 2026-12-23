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
        #expect(bodies.count == 2)
        for body in bodies {
            let column = Double(view.width) / 2 + Double(body.x) - director.camera * ArtScale.density
            #expect(column > 0 && column < Double(view.width))
        }
        #expect(abs(director.camera) <= 84.1)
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
