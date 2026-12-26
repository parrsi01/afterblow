import AfterblowEngine

/// What a surge looks like once it has got through: a picture across the screen, four quick
/// blows, and the big one. The engine says how far it is and when the damage falls; where the two
/// of them are meanwhile, and what they are doing, is worked out here from the drawings that
/// they have anyway.
struct Cutscene {
    /// Somebody in the scene: units like in the engine, in front of their drawing's feet.
    struct Body {
        var key: PoseKey
        var x: Double, y: Double
        var facing: Double
        var isShown = true
    }

    let scene: Cinema
    private let me: Fighter, foe: Fighter
    /// Which side of the other one whoever surges comes from.
    private let way: Double
    private let kind: Move.Kind
    private let turns: [(slot: MoveSlot, behind: Bool)]

    init(_ match: Match, _ scene: Cinema) {
        self.scene = scene
        me = match.fighters[scene.side]
        foe = match.fighters[1 - scene.side]
        way = foe.x >= me.x ? 1 : -1
        kind = me.spec.superMove.kind
        turns = Self.turns(me.spec.id)
    }

    var time: Int { scene.time }
    /// Ticks from the big blow: before it, less than nothing.
    var late: Int { scene.time - scene.climax }
    private var isFull: Bool { scene.length == .full }

    /// The picture is on the screen.
    var showsPicture: Bool { isFull && scene.time < Self.curtain }
    /// How far the picture has come in, from 0 to 1, and gone out again.
    var arriving: Double { min(1, Double(scene.time) / 7) }
    var leaving: Double { max(0, Double(scene.time - Self.curtain + 7) / 7) }

    /// The band is all the way across. Whoever stands behind it would only stick out at the top.
    var coversThem: Bool { isFull && scene.time >= 7 && scene.time <= Self.curtain - 4 }

    private static let curtain = 54

    // MARK: Who does what

    /// The four blows before the big one, and whether they come from the other side.
    private static func turns(_ id: FighterID) -> [(slot: MoveSlot, behind: Bool)] {
        switch id {
        case .juno: [(.light1, false), (.light2, true), (.heavy, false), (.signature, false)]
        case .bram: [(.light2, false), (.light1, false), (.light3, false), (.signature, false)]
        case .sable: [(.light2, false), (.light3, true), (.light1, false), (.signature, false)]
        case .rook: [(.light1, false), (.light3, false), (.heavy, false), (.signature, false)]
        case .mika: [(.light2, false), (.heavy, true), (.light3, false), (.signature, true)]
        case .ines: [(.light1, false), (.light2, false), (.heavy, true), (.signature, false)]
        case .tobias: [(.light2, false), (.light1, false), (.light3, false), (.signature, false)]
        case .vesper: [(.light3, true), (.light1, false), (.heavy, true), (.signature, false)]
        case .kato: [(.light2, false), (.light3, false), (.light1, false), (.signature, false)]
        case .nova: [(.light1, false), (.light3, true), (.heavy, false), (.signature, false)]
        case .wen: [(.light1, false), (.light2, true), (.light3, false), (.signature, false)]
        case .dex: [(.light1, false), (.light2, false), (.heavy, false), (.signature, false)]
        case .ysolde: [(.light1, false), (.light2, true), (.light3, false), (.signature, false)]
        case .bolt: [(.light1, false), (.light2, false), (.heavy, false), (.signature, false)]
        case .odile: [(.light3, false), (.light1, false), (.heavy, false), (.signature, false)]
        case .pim: [(.light2, false), (.heavy, true), (.light1, true), (.signature, false)]
        case .ash: [(.light1, false), (.light3, false), (.heavy, false), (.signature, false)]
        case .silas: [(.light1, false), (.light3, false), (.light2, false), (.signature, false)]
        case .lumen: [(.light2, true), (.light1, false), (.heavy, true), (.signature, false)]
        case .warden: [(.light2, false), (.light1, false), (.light3, false), (.signature, false)]
        }
    }

    /// Where whoever surges stands for one of the four, with the tip of the blow well in.
    private func spot(_ index: Int) -> (x: Double, facing: Double) {
        let turn = turns[index], reach = me.spec.move(for: turn.slot).reach + me.spec.width / 2
        let apart = max(reach - 2, (me.spec.width + foe.spec.width) / 2 + 2)
        let far = foe.x + way * apart
        // Not through the wall.
        let behind = turn.behind && abs(far) < Arena.halfWidth + 6
        return behind ? (far, -way) : (foe.x - way * apart, way)
    }

    private func drawing(_ action: PoseKey.Action, _ frame: Int) -> PoseKey { PoseKey(action, frame) }

    /// One of the four at `u` ticks from the moment it lands.
    private func blow(_ slot: MoveSlot, _ u: Int) -> PoseKey {
        let parts = PoseKey.parts(slot, me.spec.move(for: slot).kind), action = PoseKey.Action(slot)
        if u < -2 { return PoseKey(action, max(0, min(parts.wind - 1, parts.wind + (u + 2) / 2))) }
        if u < 0 { return PoseKey(action, parts.wind + max(0, parts.strike - 1 + u)) }
        return PoseKey(action, parts.wind + parts.strike - 1 + (u < 5 ? 0 : min(parts.settle, (u - 3) / 2)))
    }

    /// Whoever surges.
    var attacker: Body {
        let t = scene.time, home = me.x
        var body = Body(key: PoseKey.of(me.spec, me.snapshot), x: home, y: me.y, facing: way)
        guard isFull else { return finale(body, from: home) }
        if t < Self.curtain - 2 { return body }
        let beats = scene.beats.dropLast().map(\.at)
        if t >= beats.last! + 6 { return finale(body, from: spot(beats.count - 1).x) }
        body.y = 0
        let index = beats.firstIndex { t < $0 + 6 } ?? beats.count - 1, u = t - beats[index]
        let to = spot(index), from = index == 0 ? home : spot(index - 1).x
        // There in a flash, then the blow.
        let start = index == 0 ? Self.curtain - 2 : beats[index - 1] + 6, run = 4.0
        let share = min(1, Double(t - start) / run)
        body.x = from + (to.x - from) * share
        body.facing = to.facing
        if share < 1 {
            let isFar = abs(to.x - from) > 40
            body.y = isFar ? 26 * 4 * share * (1 - share) : 0
            body.key = isFar ? drawing(.airKick, 0) : drawing(.step, 1)
        } else {
            body.key = blow(turns[index].slot, u)
        }
        return body
    }

    /// Up to the big blow and through it.
    private func finale(_ start: Body, from: Double) -> Body {
        var body = start
        let u = late, parts = PoseKey.parts(.superMove, kind), home = me.x
        func wind(_ from: Int, _ until: Int) -> PoseKey {
            PoseKey(.superMove, max(0, min(parts.wind - 1, (u - from) * parts.wind / max(1, until - from))))
        }
        func strike(_ index: Int) -> PoseKey { PoseKey(.superMove, parts.wind + max(0, min(parts.strike - 1, index))) }
        body.y = 0
        body.facing = way
        /// Back to where it began, in four ticks.
        let back = min(1, Double(u + 22) / 4)
        body.x = isFull ? from + (home - from) * back : home
        let isBack = !isFull || back >= 1
        if !isBack { body.key = drawing(.hop, 1) }
        switch kind {
        case .dash, .rising, .dive:
            // A run-up from far behind.
            let far = home - way * 124
            if u < -10 {
                let share = max(0, min(1, Double(u + 22) / 8))
                body.x = (isFull ? from : home) + (far - (isFull ? from : home)) * share
                body.key = share < 1 ? drawing(.hop, 1) : wind(-14, -10)
            } else if u < 0 {
                let share = Double(u + 10) / 10
                body.x = far + (home - far) * share * share
                body.key = strike((u + 10) / 4)
            } else {
                body.x = home
                body.key = strike(parts.strike - 1)
            }
        case .flurry:
            if isBack { body.key = u < -16 ? wind(-19, -16) : u < 0 ? strike((u + 16) / 2 % (parts.strike - 1)) : strike(parts.strike - 1) }
        case .beam:
            if isBack { body.key = u < -4 ? wind(-18, -4) : strike((u + 4) / 3 % parts.strike) }
        case .burst:
            if isBack { body.key = u < 0 ? wind(-18, 0) : strike(u < 4 ? 0 : 1 + u / 4 % 2) }
        case .rain:
            if isBack { body.key = u < -15 ? wind(-18, -15) : strike(u < -12 ? 0 : 1 + max(0, u) / 6 % 2) }
        case .warp:
            // Gone, and then there after all.
            body.isShown = u < -20 || u >= -3
            if u >= -3 { body.key = strike(u < 0 ? 1 : parts.strike - 1) }
        case .grab:
            let seized = -21
            guard isFull ? u >= seized : u >= -19 else { break }
            let held = PoseKey.holding(me.spec, .superMove, progress: Double(u - seized) / Double(-seized))
            body.x = holdPlace
            body.key = held.thrower
        default:
            // Waves: thrown early, since they have some way to go.
            if isBack { body.key = u < -14 ? wind(-18, -14) : strike(parts.strike - 1) }
        }
        return body
    }

    /// Close enough to take hold of them.
    private var holdPlace: Double { foe.x - way * 34 }

    /// Whoever takes it.
    var victim: Body {
        let t = scene.time, u = late
        var body = Body(key: drawing(.jolt, 0), x: foe.x, y: foe.y, facing: -way)
        // Whoever was caught in the air comes down while the picture is up.
        let ground = isFull ? max(0, 1 - Double(t) / 30) : max(0, 1 - Double(t) / 14)
        body.y = foe.y * ground
        if u >= 0 {
            body.y = 5
            body.key = drawing(.launched, 0)
            return body
        }
        if kind == .grab, u >= -21 || !isFull && u >= -19 {
            let held = PoseKey.holding(me.spec, .superMove, progress: Double(u + 21) / 21)
            body.key = held.victim
            body.x = holdPlace + way * held.ahead
            body.y = held.up
            return body
        }
        guard isFull else {
            body.key = drawing(.jolt, t < 3 ? 0 : 1)
            return body
        }
        let beats = scene.beats.dropLast().map(\.at)
        guard let index = beats.lastIndex(where: { $0 <= t }) else {
            body.key = drawing(.jolt, t < 4 ? 0 : 1)
            return body
        }
        let since = t - beats[index], push = spot(index).facing
        if index == beats.count - 1 {
            // The fourth one lifts them, and they come down just in time.
            let long = Double(scene.climax - beats[index]), s = Double(since)
            body.y = 38 * 4 * (s / long) * (1 - s / long) + 5 * s / long
            body.key = drawing(.launched, min(4, since * 5 / Int(long)))
            body.facing = -push
        } else {
            body.x += push * 7 * max(0, 1 - abs(Double(since) - 4) / 5)
            body.facing = -push
            body.key = index % 2 == 0 ? drawing(.jolt, since < 3 ? 0 : since < 8 ? 1 : 2) : drawing(.hurt, since < 3 ? 0 : 1)
        }
        return body
    }

    // MARK: What else there is to see

    /// Beams, waves and whatever falls from the sky, for the big blow.
    var extras: [Prop] {
        var props: [Prop] = []
        let u = late, move = me.spec.superMove, tick = scene.time, at = foe.x
        func add(_ picture: Prop.Picture, _ x: Double, _ y: Double, mirrored: Bool = false, alpha: Double = 1, z: Double = 26) {
            props.append(Prop(picture: picture, x: ArtScale.pixels(x), y: ArtScale.pixels(y), mirrored: mirrored, alpha: alpha, z: z))
        }
        func thing(_ x: Double, _ y: Double, _ shift: Int = 0) {
            add(.projectile(move.visual, frame: (tick / 3 + shift) % EffectArt.projectileFrames, echo: nil), x, y, mirrored: way < 0)
        }
        switch kind {
        case .beam:
            if u >= -4, u < 18 {
                let from = me.x + way * (me.spec.width / 2 + 6), long = max(120, abs(at - from) + 60)
                add(.beam(move.visual, length: ArtScale.pixels(long), frame: tick / 2 % EffectArt.beamFrames, echo: nil), from, 50, mirrored: way < 0)
            }
        case .burst:
            if u >= 0 {
                add(.burst(move.visual, radius: ArtScale.pixels(move.reach), frame: min(EffectArt.burstFrames - 1, u / 3), echo: nil), me.x, 46)
            }
        case .wave:
            // Three of them, one behind the other; then they pile up over whoever stands there.
            for k in 0..<3 {
                let share = Double(u + 14 - k * 3) / 14
                guard share >= 0 else { continue }
                if share < 1 {
                    let from = me.x + way * 26
                    thing(from + (at - from) * share, move.high * 0.5, k * 2)
                } else if u < 20 {
                    let high = Double(max(0, u)) * 3.4, side = Double(k - 1) * 24
                    thing(at + side, move.high * 0.5 + high * (k == 1 ? 1 : 0.6), k * 2)
                    if u > 4 { thing(at + side * 0.7, move.high * 0.5 + max(0, high - 26) * (k == 1 ? 1 : 0.6), k * 2 + 1) }
                }
            }
        case .rain:
            for k in 0..<13 {
                // The last five come down together.
                let lands = k < 8 ? -14 + k * 2 : 0, fall = 12, aim = [-34.0, 22, -12, 40, -44, 6, 30, -24, 0, -22, 22, -44, 44][k]
                let share = Double(u - lands + fall) / Double(fall)
                guard share >= 0, share < 1.2 else { continue }
                thing(at + aim, 190 * max(0, 1 - share) + 14, k)
            }
        case .warp:
            // Here, there and everywhere, until all of them turn out to be one.
            if u >= -20, u < -2 {
                for (k, side) in [-1.0, 1, -2.1, 2.1].enumerated() where u >= -20 + k * 3 {
                    let count = PoseKey.parts(.superMove, kind)
                    let key = PoseKey(.superMove, u > -6 ? count.wind + 1 : count.wind + k % 2)
                    add(.trace(me.spec.id, key, .first), at + side * 40, abs(side) > 2 ? 10 : 0, mirrored: side > 0, alpha: 0.75, z: 19)
                }
            }
        default: break
        }
        return props
    }

    /// Small touches between the big moments: `true` when a spark belongs on the victim right now.
    var isTapping: Bool { kind == .flurry && late > -16 && late < -1 && late % 3 == 0 }
    /// Somebody vanishes, or turns up again.
    var isVanishing: Bool { kind == .warp && (late == -20 || late == -3) }
    /// Whoever surges draws breath for the last one.
    var isGathering: Bool { late >= -18 && late < -2 }
}
