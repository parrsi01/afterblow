// What fighters and their moves do from one tick to the next.

extension Match {
    mutating func advance(_ side: Int) {
        var me = fighters[side]
        let foe = fighters[1 - side]
        me.activeHit = nil
        me.spawned = []
        me.wearOff()

        switch me.stance {
        case .idle, .crouching, .guarding, .victory, .defeat:
            me.vx = 0
            me.time += 1
        case .walking:
            me.x += me.facing * me.walking * me.pace * (me.walking < 0 ? 0.82 : 1)
            me.time += 1
        case .stepping:
            me.x += me.facing * me.walking * me.pace * (me.time < 9 ? 2.2 : 0.9) * (me.walking < 0 ? 0.9 : 1)
            me.time += 1
            if me.time >= Fighter.stepTicks { me.enter(.idle) }
        case .airborne:
            steer(&me)
            if fall(&me) {
                events.append(.land(side: side))
                me.enter(.idle)
            } else {
                me.time += 1
            }
        case .attacking:
            attack(side, &me, foe)
        case .hurt, .blockstun:
            me.x += me.vx
            me.vx *= 0.82
            me.stun -= 1
            me.time += 1
            if me.stun <= 0 { recover(&me) }
        case .launched:
            me.time += 1
            if fall(&me) {
                if me.knockdown || me.health <= 0 {
                    me.enter(.down)
                    events.append(.knockdown(side: side))
                } else {
                    events.append(.land(side: side))
                    recover(&me)
                }
            }
        case .down:
            me.time += 1
            me.vx *= 0.8
            me.x += me.vx
            if me.time >= 30, me.health > 0 { me.enter(.rising) }
        case .rising:
            me.time += 1
            if me.time >= 16 { recover(&me) }
        }
        me.x = clampX(me.x, me)
        fighters[side] = me
    }

    /// A tick that passes a slowed fighter by: they stay as they are.
    mutating func linger(_ side: Int) {
        fighters[side].wearOff()
        // Let go on the last tick already.
        fighters[side].spawned = []
    }

    /// A little say in where a jump goes.
    private func steer(_ me: inout Fighter) {
        guard me.slot == nil, me.held.contains(.left) != me.held.contains(.right) else { return }
        let most = max(abs(me.vx), me.spec.walk * 1.2)
        me.vx = min(max(me.vx + (me.held.contains(.right) ? 0.08 : -0.08), -most), most)
    }

    private func recover(_ me: inout Fighter) {
        me.enter(.idle)
        me.comboHits = 0
        me.comboDamage = 0
        me.juggle = 0
        me.staggered = false
        me.vx = 0
        me.vy = 0
        me.y = 0
        me.knockdown = false
    }

    /// Moves a body through the air. Returns true on landing.
    private func fall(_ me: inout Fighter) -> Bool {
        me.x += me.vx
        me.y += me.vy
        me.vy -= Arena.gravity
        guard me.y <= 0 else { return false }
        me.y = 0
        me.vy = 0
        me.vx = 0
        return true
    }

    // MARK: Attacks

    private mutating func attack(_ side: Int, _ me: inout Fighter, _ foe: Fighter) {
        guard let move = me.move else {
            me.enter(.idle)
            return
        }
        let t = me.time, half = me.spec.width / 2
        // Whoever has slipped past before the blow is thrown does not get away with it.
        if t < move.startup, me.y == 0, move.kind == .strike || me.slot == .toss, abs(foe.x - me.x) > 4 {
            me.facing = foe.x > me.x ? 1 : -1
        }
        let f = me.facing
        let active = move.isActive(at: t)

        // Attacks started in the air, and moves that leave the ground.
        if me.y > 0 {
            if fall(&me) {
                events.append(.land(side: side))
                switch move.kind {
                case .dive:
                    // Started low over the floor, it is over before it began. Only from the
                    // floor itself does it hop first.
                    if t > 1 { me.time = max(t, move.startup + move.active) }
                case .slam:
                    // The floor shakes for as long as the last few ticks of the blow.
                    me.time = max(t, t >= move.startup ? move.startup + move.active - Self.jolt : move.startup + move.active)
                case .rising:
                    break
                default:
                    me.enter(.idle)
                    return
                }
            }
        }

        func key(_ sub: Int = 0) -> Int { me.attackSerial * 64 + sub }

        switch move.kind {
        case .strike:
            if t < move.startup, me.y == 0 { me.x += (me.stride + move.ownStride(me.slot ?? .light1)) * f }
            if active {
                // From above, whoever is right below counts as well.
                me.activeHit = strike(me, move, box: front(me, near: me.y > 0 ? -half : -half * 0.3, move: move), key: key())
            }
        case .dash:
            if active {
                if me.y == 0 { me.x += move.speed * f }
                me.activeHit = strike(me, move, box: front(me, near: -2, move: move), key: key())
            }
        case .rising:
            if t == move.startup {
                me.vy = move.launch
                me.y = max(me.y, 0.01)
            }
            if active {
                if me.y > 0 { me.x += move.speed * f }
                me.activeHit = strike(me, move, box: front(me, near: -half, move: move), key: key(), launch: 5.2)
            }
        case .dive:
            if t == 1, me.y == 0 {
                me.vy = 6.2
                me.vx = 1.1 * f
                me.y = 0.01
            }
            if t >= move.startup, me.y > 0 {
                me.vx = move.speed * f
                me.vy = -move.speed * 1.5
                me.activeHit = strike(me, move, box: front(me, near: -half, move: move), key: key(), launch: 4.4)
            }
        case .slam:
            if t == 1 {
                me.vy = 3.4
                me.vx *= 0.35
                me.y = max(me.y, 0.01)
            }
            if t >= move.startup, me.y > 0 {
                me.vx = 0
                me.vy = -move.speed
                let box = Box(minX: me.x - half - move.reach, minY: me.y + move.low, maxX: me.x + half + move.reach, maxY: me.y + move.high)
                me.activeHit = strike(me, move, box: box, key: key())
            } else if active, me.y == 0 {
                // Close by, even whoever got out of the way feels it.
                let box = Box(minX: me.x - half - 34, minY: 0, maxX: me.x + half + 34, maxY: 12)
                var hit = strike(me, move, box: box, key: key())
                (hit.guardType, hit.damage) = (.mid, move.damage * 0.5)
                me.activeHit = hit
            }
        case .airShot:
            if t == move.startup, me.y > 0 {
                fire(side, &me, move, flight: .slant, x: me.x + (half + 4) * f, y: me.y + move.low, vx: move.speed * f, vy: -move.speed * 0.72,
                     width: 18, height: move.high - move.low, life: 90)
                // The throw holds them up for a moment.
                me.vy = max(me.vy, 1.6)
                me.vx = -0.6 * f
            }
        case .grab:
            if me.slot == .toss, t < move.startup, me.y == 0 { me.x += me.stride * f }
            if active {
                var hit = strike(me, move, box: front(me, near: -half * 0.5, move: move), key: key())
                hit.isThrow = true
                hit.heavy = true
                me.activeHit = hit
            }
        case .flurry:
            if active {
                let sub = (t - move.startup) / 6
                me.x += move.speed * f
                var hit = strike(me, move, box: front(me, near: -2, move: move), key: key(sub))
                if sub == move.count - 1 {
                    hit.push = 5
                    hit.knockdown = true
                    hit.launch = 4
                }
                me.activeHit = hit
            }
        case .spin:
            if active {
                let sub = (t - move.startup) / 10
                me.x += move.speed * f
                let box = Box(
                    minX: me.x - half - move.reach * 0.8, minY: me.y + move.low,
                    maxX: me.x + half + move.reach, maxY: me.y + move.high)
                var hit = strike(me, move, box: f > 0 ? box : mirrored(box, around: me.x), key: key(sub))
                if sub == move.count - 1 {
                    hit.push = 4.5
                    hit.knockdown = true
                    hit.launch = 4
                }
                me.activeHit = hit
            }
        case .beam:
            if active {
                let sub = (t - move.startup) / 6
                var hit = strike(me, move, box: front(me, near: 0, move: move), key: key(sub))
                if sub == move.count - 1 {
                    hit.push = 4
                    hit.knockdown = true
                    hit.launch = 3.6
                }
                me.activeHit = hit
            }
        case .burst:
            if active {
                let box = Box(
                    minX: me.x - half - move.reach, minY: me.y + move.low,
                    maxX: me.x + half + move.reach, maxY: me.y + move.high)
                me.activeHit = strike(me, move, box: box, key: key())
            }
            if t == move.startup { events.append(.launch(visual: move.visual, side: side)) }
        case .counter:
            break
        case .warp:
            let steps = max(move.count, 1)
            if steps == 1 {
                if t == move.startup - 4 { warp(side, &me, foe, behind: true) }
                if active {
                    me.activeHit = strike(me, move, box: front(me, near: -half, move: move), key: key())
                }
            } else if active {
                let step = (t - move.startup) / 6
                let within = (t - move.startup) % 6
                if within == 0 { warp(side, &me, foe, behind: step % 2 == 0) }
                if within >= 1, within <= 3 {
                    var hit = strike(me, move, box: front(me, near: -half, move: move), key: key(step))
                    hit.pulls = step < steps - 1
                    if step == steps - 1 {
                        hit.push = 4.5
                        hit.knockdown = true
                        hit.launch = 4.5
                    }
                    me.activeHit = hit
                }
            }
        case .shot:
            for index in 0..<move.count where t == move.startup + index * 8 {
                fire(side, &me, move, flight: .straight, x: me.x + (half + 6) * f, y: me.y + move.low,
                     vx: move.speed * f, vy: 0, width: 16, height: move.high - move.low, life: 150)
            }
        case .lob:
            if t == move.startup {
                // Thrown to come down where the opponent is standing.
                let start = me.x + half * f
                let distance = max(30, (foe.x - start) * f)
                let speed = min(max(distance / 54, move.speed * 0.45), move.speed * 1.9)
                fire(side, &me, move, flight: .arc, x: start, y: me.y + move.high - 8,
                     vx: speed * f, vy: 3.2, width: 20, height: 20, life: 160)
            }
        case .boomerang:
            if t == move.startup {
                fire(side, &me, move, flight: .returning, x: me.x + (half + 4) * f, y: me.y + move.low,
                     vx: move.speed * f, vy: 0, width: 22, height: 20, life: 120, hits: 2)
            }
        case .pull:
            if t == move.startup {
                fire(side, &me, move, flight: .pull, x: me.x + (half + 4) * f, y: me.y + move.low,
                     vx: move.speed * f, vy: 0, width: 16, height: 18, life: 30)
            }
        case .trap:
            if t == move.startup {
                projectiles.removeAll { $0.owner == side && $0.flight == .trap && !$0.fromEcho }
                let x = min(max(me.x + (half + move.reach) * f, -Arena.halfWidth + 14), Arena.halfWidth - 14)
                fire(side, &me, move, flight: .trap, x: x, y: 0, vx: 0, vy: 0,
                     width: 28, height: move.high, life: 420)
            }
        case .wave:
            if t == move.startup {
                let directions: [Double] = move.count > 1 ? [f, -f] : [f]
                for direction in directions {
                    fire(side, &me, move, flight: .wave, x: me.x + (half + 8) * direction, y: 0,
                         vx: move.speed * direction, vy: 0, width: 24, height: move.high, life: 100)
                }
            }
        case .rain:
            if t == move.startup {
                let spread = [0.0, -20, 20, -8, 10, -30, 30, 2, -14, 14]
                for index in 0..<move.count {
                    let aim = move.count == 1 ? 0 : spread[index % spread.count]
                    fire(side, &me, move, flight: .drop, x: foe.x + aim, y: 168, vx: 0, vy: -move.speed,
                         width: 26, height: 30, life: 70, delay: 10 + index * 7, aim: aim)
                }
            }
        case .buff:
            if t == move.startup {
                me.health = min(me.maxHealth, me.health + move.damage)
                events.append(.heal(side: side))
            }
        }

        me.time += 1
        if me.time >= move.total {
            if me.y > 0 {
                // One attack a jump.
                me.slot = .airLight
                me.stance = .airborne
                me.move = nil
                me.time = 0
                me.vx *= 0.4
                me.vy = min(me.vy, 1)
            } else {
                me.enter(.idle)
            }
        }
    }

    private func mirrored(_ box: Box, around x: Double) -> Box {
        Box(minX: 2 * x - box.maxX, minY: box.minY, maxX: 2 * x - box.minX, maxY: box.maxY)
    }

    private func front(_ me: Fighter, near: Double, move: Move) -> Box {
        .ahead(
            x: me.x, facing: me.facing, near: near, far: me.spec.width / 2 + move.reach, bottom: me.y + move.low, top: me.y + move.high)
    }

    func strike(_ me: Fighter, _ move: Move, box: Box, key: Int, launch: Double? = nil) -> Hit {
        let normal = me.slot?.isNormal == true || me.slot == .airLight || me.slot == .airHeavy || me.slot == .toss
        var hit = Hit(
            box: box, key: key, damage: move.damage, guardType: move.guardType, push: move.push,
            launch: launch ?? move.launch, hitstun: move.hitstun, blockstun: move.blockstun,
            knockdown: move.knockdown, chips: !normal, direction: me.facing,
            heavy: move.damage >= 70, isAround: move.kind == .burst || move.kind == .spin || move.kind == .slam, slot: me.slot ?? .light1)
        (hit.pulls, hit.staggers) = (move.pulls, move.staggers)
        return hit
    }

    /// How long the floor shakes after somebody has come straight down on it.
    static let jolt = 4

    private mutating func warp(_ side: Int, _ me: inout Fighter, _ foe: Fighter, behind: Bool) {
        events.append(.warp(side: side, x: me.x, y: me.y))
        let relative: Double = foe.x >= me.x ? 1 : -1
        let gap = (me.spec.width + foe.spec.width) / 2 + 8
        var x = foe.x + (behind ? relative : -relative) * gap
        if abs(clampX(x, me) - x) > 1 { x = foe.x - (x - foe.x) }
        me.x = clampX(x, me)
        me.y = 0
        me.vy = 0
        me.facing = foe.x >= me.x ? 1 : -1
    }

    private mutating func fire(
        _ side: Int, _ me: inout Fighter, _ move: Move, flight: Flight,
        x: Double, y: Double, vx: Double, vy: Double, width: Double, height: Double,
        life: Int, delay: Int = 0, hits: Int = 1, aim: Double = 0
    ) {
        let serial = nextSerial()
        var hit = strike(me, move, box: .centred(x: x, bottom: y, width: width, height: height), key: serial * 64)
        hit.direction = vx != 0 ? (vx > 0 ? 1 : -1) : me.facing
        hit.pulls = flight == .pull
        var projectile = Projectile(
            id: serial, flight: flight, visual: move.visual, owner: side, x: x, y: y, vx: vx, vy: vy,
            width: width, height: height, life: life, delay: delay, hit: hit)
        projectile.hitsLeft = hits
        projectile.aim = aim
        projectiles.append(projectile)
        me.spawned.append(projectile)
        events.append(.launch(visual: move.visual, side: side))
    }
}
