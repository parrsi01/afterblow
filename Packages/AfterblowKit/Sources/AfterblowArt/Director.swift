import AfterblowEngine

/// One picture and where it goes.
public struct Prop: Sendable, Equatable {
    public enum Picture: Sendable, Hashable {
        case sprite(FighterID, PoseKey, ColorSet)
        /// White, for the instant a blow lands.
        case flash(FighterID, PoseKey, ColorSet)
        /// One flat colour, left behind by something fast.
        case trace(FighterID, PoseKey, ColorSet)
        case ghost(FighterID, PoseKey, ColorSet, EchoStyle, phase: Int)
        /// `echo` is set if an echo let it go.
        case projectile(Visual, frame: Int, echo: EchoStyle?)
        case beam(Visual, length: Int, frame: Int, echo: EchoStyle?)
        case burst(Visual, radius: Int, frame: Int, echo: EchoStyle?)
        case spark(EffectArt.Spark, frame: Int)
        case pickup(PickupKind, frame: Int)
        case shadow(width: Int)
        case mote(StageArt.Weather, shape: Int)
    }

    public var picture: Picture
    /// Pixels right of the arena's middle and above the floor, of the point the picture is
    /// measured from: a fighter's feet, the start of a beam, the middle of anything else.
    public var x: Int
    public var y: Int
    public var mirrored = false
    public var alpha = 1.0
    /// Higher ones are drawn over lower ones.
    public var z: Double
    /// Stays in its place on the screen: `x` is then right of the left edge, `y` above the bottom.
    public var onScreen = false
}

/// Decides everything a fight puts on the screen, tick by tick: which drawing each fighter
/// shows, what flies about, what shakes and flashes and where the camera is. The app turns
/// it into SpriteKit nodes; tests and previews paint it straight into a picture.
public struct Director: Sendable {
    /// Leaves out shaking, flashing, after-images and drifting weather.
    public var reducedMotion = false {
        didSet { if reducedMotion != oldValue { motes = [] } }
    }
    public let weather: StageArt.Weather

    /// Units the view has moved along the arena.
    public private(set) var camera = 0.0
    /// Ticks the stage has been moving. It goes on through freezes and pauses for nobody.
    public private(set) var stageTick = 0
    public private(set) var isCheering = false
    /// Pixels the whole picture is off its place.
    public private(set) var shake = (x: 0, y: 0)
    /// A colour over the whole screen.
    public private(set) var glare: (tint: Tint, alpha: Double) = (Tint(0xFFFFFF), 0)
    /// How dark the stage behind the fighters is, for the start of a surge.
    public private(set) var dusk = 0.0
    /// Lines rushing in on whoever starts a surge.
    public private(set) var rays: (side: Int, frame: Int)?
    /// How fast time should run: slower for a moment after a knockout.
    public private(set) var pace = 1.0
    /// How much closer the camera goes for the big moments, and the spot it closes in on:
    /// pixels right of the arena's middle and above the floor.
    public private(set) var zoom = 1.0
    public private(set) var focus = (x: 0.0, y: 0.0)

    private struct Burst: Sendable {
        var kind: EffectArt.Spark
        var x: Double, y: Double
        var mirrored: Bool
        var age = 0
    }

    private struct Trace: Sendable {
        var key: PoseKey
        var x: Double, y: Double
        var facing: Double
        /// Whether to show it at all, or only keep count.
        var shown: Bool
    }

    private struct Mote: Sendable {
        var x: Double, y: Double
        var dx: Double, dy: Double
        var sway: Double
        var shape: Int
    }

    /// What each side wears.
    public let looks: [Look]
    private var sparks: [Burst] = []
    /// Ticks of white left per side, ticks since a blow landed on it, ticks of landing squash.
    private var flash = [0, 0], landing = [0, 0]
    private var struck = [false, false]
    private var traces: [[Trace]] = [[], []]
    private var cheering = 0, slow = 0, surging = 0, surgeSide = 0
    /// How dark it gets behind a hard blow, and for how many ticks it stays that way.
    private var gloom = (depth: 0.0, ticks: 0)
    private var shakeStrength = 0.0
    private var arcs: Set<Int> = []
    private var motes: [Mote] = []
    private var dice: Dice
    private var hasCamera = false

    public init(looks: [Look], weather: StageArt.Weather) {
        precondition(looks.count == 2)
        self.weather = weather
        self.looks = looks
        dice = Dice(seed: 77)
    }

    // MARK: Time

    /// Call once after every step of the match. `view` is the size of the screen in pixels.
    /// `lean` is how many pixels right of the fight the camera stays, so that the fight is seen
    /// left of the middle: on a phone the buttons take up more room than the stick.
    public mutating func advance(_ match: Match, view: (width: Int, height: Int), lean: Int = 0) {
        stageTick &+= 1
        cheering = max(0, cheering - 1)
        slow = max(0, slow - 1)
        surging = max(0, surging - 1)
        for side in 0..<2 {
            flash[side] = max(0, flash[side] - 1)
            landing[side] = max(0, landing[side] - 1)
        }
        if match.freeze == 0 { struck = [false, false] }
        for index in sparks.indices { sparks[index].age += 1 }
        sparks.removeAll { $0.age >= $0.kind.frames * $0.kind.pace }
        shakeStrength *= 0.84

        for event in match.events { react(to: event, match) }
        watchArcs(match)
        if match.phase == .fighting, match.freeze == 0 { showBoosts(match) }

        isCheering = cheering > 0 && !reducedMotion
        pace = slow > 0 && !reducedMotion ? 0.4 : 1
        if match.freeze == 0 || surging > 0 { follow(match) }
        aim(match, view, lean)

        let reach = reducedMotion || shakeStrength < 0.7 ? 0 : Int(shakeStrength.rounded())
        shake = reach == 0 ? (0, 0) : (stageTick % 4 < 2 ? reach : -reach, stageTick % 3 == 0 ? reach / 2 : -(reach / 3))
        glare.alpha = glare.alpha * 0.84 < 0.02 ? 0 : glare.alpha * 0.84
        // Stays dark between the blows of a quick row, which would flicker otherwise.
        gloom.ticks = max(0, gloom.ticks - 1)
        let dark = surging > 0 ? 1.0 : gloom.ticks > 0 ? gloom.depth : 0
        dusk += (dark - dusk) * (dark > dusk ? 0.35 : 0.12)
        if dusk < 0.02 { dusk = 0 }
        close(match)
        rays = surging > 4 && !reducedMotion ? (surgeSide, stageTick / 3 % EffectArt.rayFrames) : nil
        drift(view)
    }

    private mutating func react(to event: FightEvent, _ match: Match) {
        func chest(_ side: Int) -> (Double, Double) { (match.fighters[side].x, match.fighters[side].y + 46) }
        switch event {
        case .hit(let victim, let x, let y, _, let heavy, _, let slot):
            flash[victim] = heavy ? 4 : 2
            struck[victim] = true
            let away = match.fighters[victim].x >= match.fighters[1 - victim].x
            spark(heavy ? .heavy : .hit, x, y, mirrored: !away)
            if heavy {
                jolt(slot == .superMove ? 9 : 6)
                cheer(60)
                // The world goes dark for a blink behind the hardest blows.
                if !slot.isNormal, !reducedMotion {
                    let depth = slot == .superMove ? 0.62 : 0.4
                    dusk = max(dusk, depth)
                    gloom = (gloom.ticks > 0 ? max(gloom.depth, depth) : depth, 16)
                }
            } else {
                jolt(1.5)
            }
        case .blocked(let victim, let x, let y):
            spark(.block, x, y, mirrored: match.fighters[victim].x < match.fighters[1 - victim].x)
        case .clash(let x, let y): spark(.clash, x, y)
        case .countered(let side):
            let at = chest(side)
            spark(.counter, at.0, at.1)
            jolt(5)
            cheer(60)
        case .warp(_, let x, let y): spark(.warp, x, y + 42)
        case .heal(let side):
            let at = chest(side)
            spark(.heal, at.0, at.1)
        case .echo(let side):
            let at = chest(side)
            spark(.echo, at.0, at.1)
            glow(looks[side].echo.tint, 0.24)
        case .jump(let side): spark(.dust, match.fighters[side].x, match.fighters[side].y + 12)
        case .stung(_, let x, let y, _): spark(.sting, x, y)
        case .land(let side):
            landing[side] = 5
            spark(.dust, match.fighters[side].x, 12)
        case .knockdown(let side):
            spark(.dust, match.fighters[side].x, 12)
            jolt(7)
            cheer(90)
        case .pickup(let side, _):
            let at = chest(side)
            spark(.pickup, at.0, at.1)
        case .surge(let side, _):
            surging = 40
            surgeSide = side
        case .special(let side, _):
            // Feet dig in before a rush.
            if let kind = match.fighters[side].move?.kind, kind == .dash || kind == .rising || kind == .spin {
                spark(.dust, match.fighters[side].x, 12)
            }
        case .knockedOut:
            jolt(12)
            glow(Tint(0xFFFFFF), 0.6)
            slow = 48
            cheer(240)
        case .fight: cheer(45)
        case .roundEnd, .matchEnd: cheer(240)
        case .roundStart:
            sparks = []
            traces = [[], []]
            hasCamera = false
        default: break
        }
    }

    /// A meal, and a clock that runs slow, can be seen on whoever has them.
    private mutating func showBoosts(_ match: Match) {
        for fighter in match.fighters {
            if fighter.boosts.warmth > 0, fighter.boosts.warmth % 48 == 0 { spark(.heal, fighter.x, fighter.y + 46) }
            if fighter.boosts.slowed > 0, fighter.boosts.slowed % (EffectArt.Spark.slow.frames * EffectArt.Spark.slow.pace) == 0 {
                spark(.slow, fighter.x, fighter.y + 44)
            }
        }
    }

    /// Moves in on whoever surges, and on both of them when somebody goes down for good.
    private mutating func close(_ match: Match) {
        let wanted = reducedMotion ? 1 : surging > 10 ? 1.16 : slow > 8 ? 1.22 : 1
        zoom += (wanted - zoom) * (wanted > zoom ? 0.24 : 0.11)
        if abs(zoom - 1) < 0.004 { zoom = 1 }
        let a = match.fighters[surging > 0 ? surgeSide : 0], b = match.fighters[surging > 0 ? surgeSide : 1]
        let spot = (x: (a.x + b.x) / 2 * ArtScale.density, y: ((a.y + b.y) / 2 + 42) * ArtScale.density)
        focus = zoom == 1 ? spot : (focus.x + (spot.x - focus.x) * 0.3, focus.y + (spot.y - focus.y) * 0.3)
    }

    /// Everybody shows off before the first bell, and is back on guard in time for it.
    private static func entrance(_ time: Int) -> PoseKey? {
        switch time {
        case 10..<66: PoseKey.victory(time - 10)
        case 66..<84: PoseKey(.victory, 5 - (time - 66) / 3)
        default: nil
        }
    }

    private mutating func spark(_ kind: EffectArt.Spark, _ x: Double, _ y: Double, mirrored: Bool = false) {
        sparks.append(Burst(kind: kind, x: x, y: y, mirrored: mirrored))
    }

    private mutating func jolt(_ strength: Double) { shakeStrength = max(shakeStrength, strength) }
    private mutating func cheer(_ ticks: Int) { cheering = max(cheering, ticks) }
    private mutating func glow(_ tint: Tint, _ strength: Double) {
        guard !reducedMotion else { return }
        glare = (tint, strength / 0.84)
    }

    /// Thrown things burst where they land.
    private mutating func watchArcs(_ match: Match) {
        var flying: Set<Int> = []
        for shot in match.projectiles {
            if shot.flight == .arc { flying.insert(shot.id) } else if arcs.contains(shot.id) {
                spark(.hit, shot.x, 10)
                spark(.dust, shot.x, 12)
            }
        }
        arcs = flying
    }

    private mutating func aim(_ match: Match, _ view: (width: Int, height: Int), _ lean: Int) {
        let limit = max(0, (Double(StageArt.width) - Double(view.width)) / 2 / ArtScale.density)
        let middle = min(max((match.fighters[0].x + match.fighters[1].x) / 2 + Double(lean) / ArtScale.density, -limit), limit)
        // Quick to follow a run, smooth when somebody vanishes and turns up elsewhere.
        camera = hasCamera ? camera + (middle - camera) * 0.22 : middle
        hasCamera = true
    }

    // MARK: After-images

    /// Moves so fast that the eye keeps the last few drawings.
    private func isRushing(_ fighter: Fighter) -> Bool {
        if fighter.boosts.quicksilver > 0, fighter.stance == .walking || fighter.stance == .airborne { return true }
        guard fighter.stance == .attacking, let slot = fighter.slot, !slot.isNormal else { return false }
        if slot == .superMove { return true }
        switch fighter.spec.move(for: slot).kind {
        case .dash, .rising, .dive, .spin, .flurry, .warp, .counter: return fighter.time >= 3
        default: return false
        }
    }

    private mutating func follow(_ match: Match) {
        for side in 0..<2 {
            let fighter = match.fighters[side]
            traces[side].append(Trace(
                key: PoseKey.of(fighter.spec, fighter.snapshot), x: fighter.x, y: fighter.y, facing: fighter.facing,
                shown: isRushing(fighter)))
            if traces[side].count > 12 { traces[side].removeFirst() }
        }
    }

    // MARK: Weather

    private mutating func drift(_ view: (width: Int, height: Int)) {
        guard weather != .clear, !reducedMotion else { return }
        let width = Double(view.width) + 40, height = Double(view.height) + 40
        if motes.isEmpty {
            let count = switch weather {
            case .snow: 70
            case .leaves: 26
            case .petals: 24
            case .sparks: 44
            case .clear: 0
            }
            for _ in 0..<count {
                let near = dice.unit()
                var mote = Mote(x: dice.unit() * width, y: dice.unit() * height, dx: 0, dy: 0, sway: dice.unit() * 6.28, shape: 0)
                switch weather {
                case .snow:
                    mote.shape = near < 0.55 ? 0 : near < 0.85 ? 1 : 2
                    mote.dy = -(0.45 + 0.9 * near)
                    mote.dx = -0.2 - 0.3 * near
                case .leaves:
                    mote.shape = dice.int(0...2) * 4
                    mote.dy = -(0.55 + 0.5 * near)
                    mote.dx = -0.55 - 0.4 * near
                case .petals:
                    mote.shape = dice.int(0...1) * 4
                    mote.dy = -(0.35 + 0.35 * near)
                    mote.dx = 0.7 + 0.5 * near
                case .sparks:
                    mote.shape = near < 0.6 ? 0 : 1
                    mote.dy = 0.5 + 0.9 * near
                    mote.dx = 0.1
                case .clear: break
                }
                motes.append(mote)
            }
        }
        for index in motes.indices {
            var mote = motes[index]
            mote.x += mote.dx + sine(Double(stageTick) / 38 + mote.sway) * (weather == .snow ? 0.25 : 0.55)
            mote.y += mote.dy + (weather == .leaves || weather == .petals ? sine(Double(stageTick) / 26 + mote.sway) * 0.35 : 0)
            // Leaving one edge brings it back on the other.
            if mote.x < 0 { mote.x += width } else if mote.x > width { mote.x -= width }
            if mote.y < 0 { mote.y += height; mote.x = dice.unit() * width } else if mote.y > height { mote.y -= height; mote.x = dice.unit() * width }
            motes[index] = mote
        }
    }

    // MARK: The picture

    /// Everything that is not scenery, in no particular order. `marker` is the side that sees
    /// where its echo would begin.
    public func props(_ match: Match, marker: Int? = nil) -> [Prop] {
        var props: [Prop] = []
        func pixels(_ units: Double) -> Int { ArtScale.pixels(units) }
        let hold = match.hold

        for (side, fighter) in match.fighters.enumerated() {
            let spec = fighter.spec, now = fighter.snapshot
            var key = PoseKey.of(spec, now)
            var x = fighter.x, y = fighter.y
            if match.phase == .intro, match.round == 1, let pose = Self.entrance(match.phaseTime) { key = pose }
            if landing[side] > 0, now.stance == .idle || now.stance == .walking { key = PoseKey(.crouch, landing[side] > 3 ? 1 : 0) }
            if let hold {
                let thrower = match.fighters[hold.side]
                let held = PoseKey.holding(thrower.spec, thrower.slot ?? .toss, progress: hold.progress)
                if side == hold.side {
                    key = held.thrower
                } else {
                    key = held.victim
                    x = thrower.x + thrower.facing * held.ahead
                    y = held.up
                }
            }
            var column = pixels(x)
            if hold == nil, struck[side], match.freeze > 0, !reducedMotion {
                // The body shudders for as long as the blow lasts.
                let reach = min(5, 1 + match.freeze / 2)
                column += stageTick % 2 == 0 ? reach : -reach
            }

            let small = max(0.45, 1 - y / 160)
            props.append(Prop(picture: .shadow(width: Int(66 * small * spec.width / 24) / 4 * 4), x: pixels(x), y: -1, z: 1))
            for (age, alpha) in [(3, 0.50), (6, 0.32), (9, 0.18)] where !reducedMotion && traces[side].count > age {
                let trace = traces[side][traces[side].count - 1 - age]
                guard trace.shown, abs(trace.x - x) + abs(trace.y - y) > 3 || trace.key != key else { continue }
                props.append(Prop(
                    picture: .trace(spec.id, trace.key, looks[side].colors), x: pixels(trace.x), y: pixels(trace.y),
                    mirrored: trace.facing < 0, alpha: alpha, z: 9 - Double(age) * 0.1))
            }
            let white = flash[side] > 2 || (flash[side] > 0 && !now.jolted)
            // Whoever is attacking is drawn in front, except a victim held overhead.
            let front = hold.map { $0.side != side } ?? (now.stance == .attacking)
            props.append(Prop(
                picture: white ? .flash(spec.id, key, looks[side].colors) : .sprite(spec.id, key, looks[side].colors),
                x: column, y: pixels(y), mirrored: fighter.facing < 0, z: front ? 21 : 20 + Double(side) * 0.1))

            if now.stance == .attacking, let slot = now.slot {
                lasting(&props, spec.move(for: slot), now, width: spec.width, echo: nil, riposte: now.riposte)
            }
        }

        if let marker, match.phase == .fighting, match.canEcho(marker), let start = match.echoStart(marker) {
            // A faint outline where the player's echo would begin.
            let body = match.echoBody(marker), spec = match.fighters[body].spec, style = looks[marker].echo
            props.append(Prop(
                picture: .ghost(spec.id, PoseKey.of(spec, start), looks[body].colors, style, phase: stageTick / 8 % style.phases),
                x: pixels(start.x), y: pixels(start.y), mirrored: start.facing < 0, alpha: 0.28, z: 2))
        }
        for echo in match.echoes {
            // Somebody else's past still shines in the colour of whoever called it.
            let spec = match.fighters[echo.body].spec, now = echo.pose, style = looks[echo.owner].echo
            props.append(Prop(
                picture: .ghost(spec.id, PoseKey.of(spec, now), looks[echo.body].colors, style, phase: stageTick / 4 % style.phases),
                x: pixels(now.x), y: pixels(now.y), mirrored: now.facing < 0, z: 10))
            if now.stance == .attacking, let slot = now.slot {
                lasting(&props, spec.move(for: slot), now, width: spec.width, echo: style, riposte: now.riposte)
            }
        }

        for shot in match.projectiles {
            // Things still waiting to fall are not there yet.
            if shot.flight == .drop, shot.age == 0, shot.y > 150 { continue }
            props.append(Prop(
                picture: .projectile(shot.visual, frame: shot.age / 4 % EffectArt.projectileFrames, echo: shot.fromEcho ? looks[shot.owner].echo : nil),
                x: pixels(shot.x), y: pixels(shot.y + shot.height / 2), mirrored: shot.vx < 0,
                alpha: shot.isArmed || shot.flight != .trap ? 1 : 0.55, z: 24))
        }
        for pickup in match.pickups {
            let bob = reducedMotion ? 0 : sine(Double(pickup.age) / 10) * 3
            props.append(Prop(
                picture: .pickup(pickup.kind, frame: stageTick / 6 % EffectArt.projectileFrames), x: pixels(pickup.x),
                y: pixels(pickup.y + 13 + bob), z: 12))
        }
        for spark in sparks {
            props.append(Prop(
                picture: .spark(spark.kind, frame: spark.age / spark.kind.pace), x: pixels(spark.x), y: pixels(spark.y),
                mirrored: spark.mirrored, z: spark.kind == .dust ? 14 : 30))
        }
        for mote in motes {
            let turning = weather == .leaves || weather == .petals ? (stageTick / 9 + Int(mote.sway * 3)) % 4 : 0
            props.append(Prop(picture: .mote(weather, shape: mote.shape + turning), x: Int(mote.x) - 20, y: Int(mote.y) - 20,
                              z: 36, onScreen: true))
        }
        return props
    }

    /// Beams and shockwaves last as long as the move that makes them, live or echoed.
    private func lasting(
        _ props: inout [Prop], _ move: Move, _ now: Snapshot, width: Double, echo: EchoStyle?, riposte: Bool
    ) {
        guard !riposte, move.isActive(at: now.time) else { return }
        if move.kind == .beam {
            props.append(Prop(
                picture: .beam(move.visual, length: ArtScale.pixels(move.reach), frame: now.time / 2 % EffectArt.beamFrames, echo: echo),
                x: ArtScale.pixels(now.x + now.facing * (width / 2 + 6)), y: ArtScale.pixels(now.y + 50), mirrored: now.facing < 0, z: 26))
        } else if move.kind == .burst {
            let frame = (now.time - move.startup) * EffectArt.burstFrames / max(1, move.active)
            props.append(Prop(
                picture: .burst(move.visual, radius: ArtScale.pixels(move.reach), frame: min(EffectArt.burstFrames - 1, max(0, frame)), echo: echo),
                x: ArtScale.pixels(now.x), y: ArtScale.pixels(now.y + 46), z: 26))
        }
    }
}
