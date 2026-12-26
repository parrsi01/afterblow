/// Everything needed to start a fight.
public struct MatchSetup: Sendable, Equatable {
    public var first: FighterID
    public var second: FighterID
    public var roundsToWin: Int
    /// 0 turns the clock off.
    public var roundSeconds: Int
    public var powerUps: Bool
    /// Health and meters refill, and nobody can be knocked out.
    public var training: Bool
    public var seed: UInt64
    public var firstHealth = 1.0
    public var secondHealth = 1.0
    public var firstPower = 1.0
    public var secondPower = 1.0
    /// How far apart the two can get, which is as much as the screen shows.
    public var span = Arena.maxSeparation
    /// What the first fighter brings into the first round: a share of their health, and what
    /// is in the two bars. It counts again if nobody wins that round and it is fought once more.
    public var firstStart = Start()
    /// What the first fighter has in their bag, and a power-up they bring along for when it gets
    /// tight. Never in a fight that is meant to be the same for everybody.
    public var firstPerks: Set<Perk> = []
    public var firstLunch: PickupKind?
    /// How much is shown when a surge lands. It changes how long that takes and nothing else.
    public var cutscenes = Cinema.Length.full

    public struct Start: Sendable, Equatable {
        public var health = 1.0
        public var surge = 0.0
        /// Half an echo, like everybody at the start of a round.
        public var charge = 50.0

        public init(health: Double = 1, surge: Double = 0, charge: Double = 50) {
            self.health = health
            self.surge = surge
            self.charge = charge
        }
    }

    public init(
        first: FighterID, second: FighterID, roundsToWin: Int = 2, roundSeconds: Int = 60,
        powerUps: Bool = true, training: Bool = false, seed: UInt64 = 1
    ) {
        self.first = first
        self.second = second
        self.roundsToWin = roundsToWin
        self.roundSeconds = roundSeconds
        self.powerUps = powerUps
        self.training = training
        self.seed = seed
    }
}

/// A whole fight: rounds, two fighters and everything in the arena.
///
/// Deterministic: the same setup and the same buttons on the same ticks give the same
/// fight on every device. Call `step` sixty times a second.
public struct Match: Sendable {
    public enum Phase: Sendable, Equatable {
        case intro, fighting, roundOver, matchOver
    }

    public static let introTicks = 100
    public static let roundOverTicks = 190
    static let chargePerTick = 100.0 / 540.0
    /// The share of health below which the lunch box opens.
    public static let hungry = 0.35

    public let setup: MatchSetup
    public internal(set) var fighters: [Fighter]
    public internal(set) var projectiles: [Projectile] = []
    public internal(set) var echoes: [Echo] = []
    public internal(set) var pickups: [Pickup] = []
    public internal(set) var phase = Phase.intro
    public internal(set) var phaseTime = 0
    public internal(set) var round = 1
    public internal(set) var wins = [0, 0]
    /// Ticks left in the round.
    public internal(set) var clock: Int
    /// Ticks the action stays frozen, for impact.
    public internal(set) var freeze = 0
    /// Who has the other in their hands while the action is frozen for a throw.
    public internal(set) var holder: Int?
    /// How long a throw holds its victim before letting go.
    public static let holdTicks = 27
    public internal(set) var tick = 0
    public internal(set) var events: [FightEvent] = []
    public internal(set) var winner: Int?
    /// A surge that has landed and is being shown.
    public internal(set) var cinema: Cinema?
    /// The power-up the first fighter still has with them.
    public internal(set) var lunch: PickupKind?

    /// Who took the last round, `nil` after a draw.
    var roundWinner: Int?
    var dice: Dice
    var serial = 0
    var history = [History(), History()]
    var pickupTimer = 0

    public init(setup: MatchSetup) {
        self.setup = setup
        dice = Dice(seed: setup.seed)
        lunch = setup.firstLunch
        fighters = [
            Fighter(
                spec: setup.first.spec, healthScale: setup.firstHealth * setup.firstPerks.factor(.mouthguard, 1.12),
                power: setup.firstPower * setup.firstPerks.factor(.tape, 1.08), perks: setup.firstPerks),
            Fighter(spec: setup.second.spec, healthScale: setup.secondHealth, power: setup.secondPower),
        ]
        clock = setup.roundSeconds * Arena.ticksPerSecond
        bringStart()
        placeFighters()
        pickupTimer = dice.int(420...600)
        events = [.roundStart(1)]
    }

    public var secondsLeft: Int? {
        setup.roundSeconds == 0 ? nil : (clock + Arena.ticksPerSecond - 1) / Arena.ticksPerSecond
    }

    /// Whose past an echo of this side would be if it were called now.
    public func echoBody(_ side: Int) -> Int { fighters[side].boosts.borrowedEcho ? 1 - side : side }

    /// Where an echo would begin if it were called now.
    public func echoStart(_ side: Int) -> Snapshot? {
        let past = history[echoBody(side)]
        return past.count >= 90 ? past[0] : nil
    }

    public func canEcho(_ side: Int) -> Bool {
        fighters[side].charge >= 100 && history[side].count >= 90 && !echoes.contains { $0.owner == side }
    }

    /// How far a throw has got, from 0 as the hands close to 1 as they let go.
    public var hold: (side: Int, progress: Double)? {
        holder.map { ($0, 1 - Double(freeze) / Double(Self.holdTicks)) }
    }

    /// How many ticks into an echo its first blow would reach the opponent where they are
    /// now, or `nil` if it would miss.
    public func echoWouldConnect(_ side: Int) -> Int? {
        let target = fighters[1 - side].hurtbox
        let wide = Box(minX: target.minX - 6, minY: target.minY, maxX: target.maxX + 6, maxY: target.maxY)
        let past = history[echoBody(side)]
        var index = 0
        while index < past.count {
            let frame = past[index]
            if let hit = frame.hit, !hit.isThrow, hit.box.overlaps(wide) { return index }
            for shot in frame.spawns where shot.flight != .drop {
                let ahead = (target.midX - shot.x) * shot.vx >= 0
                if ahead, shot.box.minY < wide.maxY, shot.box.maxY > wide.minY { return index }
                if shot.flight == .trap, shot.box.overlaps(wide) { return index }
            }
            index += 1
        }
        return nil
    }

    /// Ticks until an opponent's echo lands a blow on this fighter, looking a little ahead.
    func echoThreat(to side: Int, within: Int = 14) -> (ticks: Int, key: Int, low: Bool)? {
        let target = fighters[side].hurtbox
        for echo in echoes where echo.owner != side {
            var offset = 1
            while offset <= within, echo.index + offset < echo.frames.count {
                if let hit = echo.frames[echo.index + offset].hit, hit.box.overlaps(target) {
                    return (offset, hit.key, hit.guardType == .low)
                }
                offset += 1
            }
        }
        return nil
    }

    // MARK: Time

    public mutating func step(_ inputs: [Buttons]) {
        events.removeAll(keepingCapacity: true)
        tick += 1
        for side in 0..<2 {
            fighters[side].note(side < inputs.count ? inputs[side] : [], at: tick)
        }
        if cinema != nil {
            advanceCinema()
            // Whatever was hammered meanwhile was for the pictures.
            for side in 0..<2 {
                for button in Buttons.taps { fighters[side].consume(button) }
            }
            return
        }
        if freeze > 0 {
            freeze -= 1
            if freeze == 0 { holder = nil }
            // Presses made during the freeze are still fresh when it ends.
            for side in 0..<2 {
                for index in fighters[side].pressedAt.indices where tick - fighters[side].pressedAt[index] < 40 {
                    fighters[side].pressedAt[index] += 1
                }
            }
            return
        }
        phaseTime += 1
        switch phase {
        case .intro:
            for side in 0..<2 { fighters[side].time += 1 }
            if phaseTime >= Self.introTicks {
                enter(.fighting)
                for side in 0..<2 {
                    for button in Buttons.taps { fighters[side].consume(button) }
                }
                events.append(.fight)
            }
        case .fighting:
            fight()
        case .roundOver:
            settle()
            if phaseTime >= Self.roundOverTicks { nextRound() }
        case .matchOver:
            settle()
        }
    }

    mutating func enter(_ next: Phase) {
        phase = next
        phaseTime = 0
    }

    private mutating func fight() {
        let before = fighters.map(\.x)
        let waits = (fighters[0].isWaiting(at: tick), fighters[1].isWaiting(at: tick))
        if !waits.0 { control(0) }
        if !waits.1 { control(1) }
        if waits.0 { linger(0) } else { advance(0) }
        if waits.1 { linger(1) } else { advance(1) }
        advanceEchoes()
        advanceProjectiles()
        resolveHits()
        openLunchBox()
        arrange(previous: before)
        record()
        advancePickups()
        refill()
        if setup.roundSeconds > 0 { clock -= 1 }
        checkRoundEnd()
    }

    // MARK: Rounds

    /// Gives the first fighter what they bring along. Surge from a round without a winner stays.
    private mutating func bringStart() {
        let start = setup.firstStart
        fighters[0].health = fighters[0].maxHealth * min(1, max(0.01, start.health))
        fighters[0].surge = min(100, max(fighters[0].surge, start.surge))
        fighters[0].charge = min(100, max(0, start.charge))
    }

    private mutating func placeFighters() {
        for side in 0..<2 {
            fighters[side].x = side == 0 ? -Arena.startOffset : Arena.startOffset
            fighters[side].facing = side == 0 ? 1 : -1
        }
    }

    private mutating func checkRoundEnd() {
        if setup.training { return }
        let out = fighters.map { $0.health <= 0 }
        if out[0] || out[1] {
            for side in 0..<2 where out[side] { events.append(.knockedOut(side: side)) }
            endRound(winner: out[0] && out[1] ? nil : (out[0] ? 1 : 0))
        } else if setup.roundSeconds > 0, clock <= 0 {
            events.append(.timeUp)
            let share = fighters.map { $0.health / $0.maxHealth }
            endRound(winner: share[0] == share[1] ? nil : (share[0] > share[1] ? 0 : 1))
        }
    }

    private mutating func endRound(winner: Int?) {
        if let winner {
            wins[winner] += 1
        } else if wins[0] + 1 < setup.roundsToWin, wins[1] + 1 < setup.roundsToWin {
            // A draw gives both a point, but never the last one: a match is decided by a win.
            wins[0] += 1
            wins[1] += 1
        }
        roundWinner = winner
        projectiles.removeAll()
        echoes.removeAll()
        pickups.removeAll()
        events.append(.roundEnd(winner: winner))
        enter(.roundOver)
    }

    private mutating func nextRound() {
        if let champion = wins.firstIndex(where: { $0 >= setup.roundsToWin }) {
            winner = champion
            events.append(.matchEnd(winner: champion))
            enter(.matchOver)
            return
        }
        round += 1
        for side in 0..<2 {
            var fresh = Fighter(
                spec: fighters[side].spec,
                healthScale: fighters[side].maxHealth / fighters[side].spec.health,
                power: fighters[side].power, perks: fighters[side].perks)
            // Surge carries over; everything else starts clean.
            fresh.surge = fighters[side].surge
            fresh.held = fighters[side].held
            fighters[side] = fresh
            history[side].clear()
        }
        // After a draw in the first round nothing is decided, so it starts the way it did before.
        if wins == [0, 0] { bringStart() }
        placeFighters()
        clock = setup.roundSeconds * Arena.ticksPerSecond
        pickupTimer = dice.int(420...600)
        events.append(.roundStart(round))
        enter(.intro)
    }

    /// Lets bodies finish falling after a round, without any input.
    private mutating func settle() {
        for side in 0..<2 {
            var me = fighters[side]
            let pose: Stance = roundWinner.map { $0 == side ? .victory : .defeat } ?? .idle
            me.activeHit = nil
            me.time += 1
            if me.y > 0 || me.vy > 0 {
                me.x = clampX(me.x + me.vx, me)
                me.y += me.vy
                me.vy -= Arena.gravity
                if me.y <= 0 {
                    me.y = 0
                    me.vy = 0
                    me.vx = 0
                    if me.health <= 0 { me.stance = .defeat; me.time = 0; events.append(.knockdown(side: side)) }
                }
            } else if me.health <= 0 {
                if me.stance != .defeat { me.stance = .defeat; me.time = 0 }
            } else if me.stance != pose, phaseTime > 40 {
                me.stance = pose
                me.time = 0
                me.move = nil
                me.slot = nil
                me.crouched = false
            }
            fighters[side] = me
        }
    }

    // MARK: Meters and the record

    private mutating func record() {
        for side in 0..<2 { history[side].push(fighters[side].snapshot) }
    }

    private mutating func refill() {
        for side in 0..<2 {
            let busy = echoes.contains { $0.owner == side }
            if setup.training {
                fighters[side].charge = busy ? fighters[side].charge : min(100, fighters[side].charge + 2)
                fighters[side].surge = min(100, fighters[side].surge + 0.6)
                if fighters[side].isFree {
                    fighters[side].health = min(fighters[side].maxHealth, fighters[side].health + 6)
                }
                fighters[side].health = max(1, fighters[side].health)
            } else if !busy {
                fighters[side].charge = min(
                    100, fighters[side].charge + Self.chargePerTick * fighters[side].perks.factor(.stopwatch, 1.5))
            }
        }
    }

    mutating func nextSerial() -> Int {
        serial += 1
        return serial
    }

    func clampX(_ x: Double, _ fighter: Fighter) -> Double {
        let limit = Arena.halfWidth - fighter.spec.width / 2
        return min(max(x, -limit), limit)
    }

    /// A fingerprint of the state, for tests of determinism.
    public var digest: UInt64 {
        var hash: UInt64 = 0xcbf2_9ce4_8422_2325
        func mix(_ value: Double) {
            hash = (hash ^ value.bitPattern) &* 0x0000_0100_0000_01b3
        }
        for fighter in fighters {
            mix(fighter.x); mix(fighter.y); mix(fighter.health); mix(fighter.surge); mix(fighter.charge)
        }
        for projectile in projectiles { mix(projectile.x); mix(projectile.y) }
        for pickup in pickups { mix(pickup.x); mix(pickup.y) }
        mix(Double(clock)); mix(Double(round)); mix(Double(wins[0] * 10 + wins[1])); mix(Double(echoes.count)); mix(Double(cinema?.time ?? -1))
        return hash
    }
}
