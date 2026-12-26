// Echoes, things in flight, what connects with whom, and power-ups.

extension Match {
    mutating func advanceEchoes() {
        var index = 0
        while index < echoes.count {
            echoes[index].index += 1
            if echoes[index].index >= echoes[index].frames.count {
                if echoes[index].repeatsLeft > 0 {
                    echoes[index].repeatsLeft -= 1
                    echoes[index].index = 0
                    echoes[index].generation += 1
                } else {
                    events.append(.echoEnded(side: echoes[index].owner))
                    echoes.remove(at: index)
                    continue
                }
            }
            let echo = echoes[index]
            for shot in echo.pose.spawns {
                var ghost = shot
                let serial = nextSerial()
                ghost.id = serial
                ghost.owner = echo.owner
                ghost.fromEcho = true
                ghost.hit.key = serial * 64
                ghost.hit.damage *= Arena.echoDamage
                projectiles.append(ghost)
                events.append(.launch(visual: ghost.visual, side: echo.owner))
            }
            index += 1
        }
    }

    mutating func advanceProjectiles() {
        for index in projectiles.indices {
            var shot = projectiles[index]
            if shot.delay > 0 {
                shot.delay -= 1
                if shot.delay == 0, shot.flight == .drop {
                    let foe = fighters[1 - shot.owner]
                    shot.x = min(max(foe.x + foe.vx * 14 + shot.aim, -Arena.halfWidth), Arena.halfWidth)
                }
                projectiles[index] = shot
                continue
            }
            shot.age += 1
            shot.life -= 1
            switch shot.flight {
            case .straight, .wave, .pull, .run:
                shot.x += shot.vx
            case .arc, .slant:
                shot.x += shot.vx
                shot.y += shot.vy
                if shot.flight == .arc { shot.vy -= Arena.gravity * 0.45 }
                if shot.y <= 0 {
                    // It bursts on the floor and stays dangerous for a moment.
                    shot.y = 0
                    shot.flight = .drop
                    shot.vx = 0
                    shot.vy = 0
                    shot.width = 34
                    shot.life = min(shot.life, 8)
                }
            case .returning:
                shot.x += shot.vx
                let toOwner: Double = fighters[shot.owner].x > shot.x ? 1 : -1
                shot.vx += toOwner * 0.14
                shot.vx = min(max(shot.vx, -5), 5)
                // Coming back, it can strike once more.
                if shot.age == 34 {
                    let serial = nextSerial()
                    shot.hit.key = serial * 64
                }
                shot.hit.direction = shot.vx >= 0 ? 1 : -1
                if shot.age > 40, abs(shot.x - fighters[shot.owner].x) < 14 { shot.life = 0 }
            case .drop:
                shot.y += shot.vy
                if shot.y <= 0, shot.vy < 0 {
                    shot.y = 0
                    shot.vy = 0
                    shot.life = min(shot.life, 7)
                }
            case .trap:
                break
            }
            if abs(shot.x) > Arena.halfWidth + 40 { shot.life = 0 }
            projectiles[index] = shot
        }
        clash()
        projectiles.removeAll { $0.life <= 0 || $0.hitsLeft <= 0 }
    }

    /// Two thrown things that meet destroy each other.
    private mutating func clash() {
        guard projectiles.count > 1 else { return }
        for first in projectiles.indices {
            let a = projectiles[first]
            guard a.life > 0, a.delay == 0, a.flight.canClash else { continue }
            for second in projectiles.indices where second > first {
                let b = projectiles[second]
                guard b.owner != a.owner, b.life > 0, b.delay == 0, b.flight.canClash, a.box.overlaps(b.box) else { continue }
                let point = a.box.contact(with: b.box)
                events.append(.clash(x: point.x, y: point.y))
                projectiles[first].life = 0
                projectiles[second].life = 0
                break
            }
        }
    }

    // MARK: Contact

    private enum Source {
        case fighter(Int)
        case echo(Int)
        case projectile(Int)
    }

    mutating func resolveHits() {
        var attempts: [(victim: Int, hit: Hit, source: Source)] = []
        for side in 0..<2 {
            if let hit = fighters[side].activeHit { attempts.append((1 - side, hit, .fighter(side))) }
        }
        for echo in echoes {
            guard echo.index >= 0, var hit = echo.pose.hit, !hit.isThrow else { continue }
            hit.key += (echo.generation + 1) << 40
            hit.damage *= Arena.echoDamage
            hit.pulls = false
            // The record of a surge that got through ends with its first touch: the rest was in the
            // pictures. So the past does all of it at once, and only once.
            if hit.slot == .superMove {
                hit.damage = fighters[echo.body].spec.superMove.impact * Arena.echoDamage
                (hit.knockdown, hit.launch, hit.push, hit.heavy) = (true, max(hit.launch, 4.4), max(hit.push, 4), true)
                hit.key = (hit.key >> 6) << 6
            }
            attempts.append((1 - echo.owner, hit, .echo(echo.owner)))
        }
        for index in projectiles.indices where projectiles[index].isArmed {
            var hit = projectiles[index].hit
            hit.box = projectiles[index].box
            attempts.append((1 - projectiles[index].owner, hit, .projectile(index)))
        }
        // Gathered first and applied afterwards, so that two blows on the same tick trade.
        var pushes = [0.0, 0.0]
        for attempt in attempts where cinema == nil {
            pushes[1 - attempt.victim] += apply(attempt.hit, to: attempt.victim, from: attempt.source)
        }
        // Not before all have landed: sliding back would save the first attacker from the second.
        for side in 0..<2 where pushes[side] > 0 { pushOff(side, by: pushes[side]) }
        projectiles.removeAll { $0.hitsLeft <= 0 }
    }

    /// Returns how hard the attacker's own body pushed, for `pushOff`.
    private mutating func apply(_ blow: Hit, to side: Int, from source: Source) -> Double {
        var hit = blow
        var victim = fighters[side]
        guard !victim.isInvulnerable, !victim.hitKeys.contains(hit.key), hit.box.overlaps(victim.hurtbox) else {
            return 0
        }
        let attacker = 1 - side
        if hit.isThrow {
            // Out of a blow only a surge gets hold of somebody.
            guard hit.slot == .superMove || victim.y == 0 && (victim.isFree || victim.stance == .attacking || victim.stance == .stepping) else { return 0 }
        }
        if hit.isAround, victim.x != hit.box.midX { hit.direction = victim.x > hit.box.midX ? 1 : -1 }
        remember(hit.key, on: &victim)
        let contact = hit.box.contact(with: victim.hurtbox)
        var fromEcho = false
        var direct = false
        switch source {
        case .fighter: direct = true
        case .echo: fromEcho = true
        case .projectile(let index):
            fromEcho = projectiles[index].fromEcho
            if projectiles[index].flight != .run { projectiles[index].hitsLeft -= 1 }
            // A special that throws something can go over into a surge as well.
            if !fromEcho, fighters[attacker].stance == .attacking, fighters[attacker].slot == hit.slot { fighters[attacker].connected = true }
        }

        if victim.isCountering, !hit.isThrow {
            fighters[side] = victim
            counter(side, direct: direct)
            return 0
        }

        if isBlocking(victim, hit) {
            let chip = hit.chips ? hit.damage * 0.12 : 0
            victim.health = max(min(victim.health, 1), victim.health - chip)
            victim.enter(.blockstun)
            victim.stun = hit.blockstun
            victim.vx = hit.push * hit.direction * 0.9
            fighters[side] = victim
            if direct { fighters[attacker].connected = true }
            gain(attacker: attacker, victim: side, damage: hit.damage * 0.35)
            freeze = max(freeze, 4)
            events.append(.blocked(victim: side, x: contact.x, y: contact.y))
            return direct ? hit.push : 0
        }

        if hit.slot == .superMove, !fromEcho {
            fighters[side] = victim
            open(cinemaFor: attacker, hit)
            return 0
        }

        // A flurry or a beam is one attack in the combo, however often it touches.
        let serial = hit.key >> 6
        let repeated = victim.comboHits > 0 && serial == victim.comboSerial
        var damage = hit.damage * max(0.4, 1 - 0.1 * Double(victim.comboHits - (repeated ? 1 : 0)))
        damage *= fighters[attacker].power
        if fighters[attacker].boosts.overdrive > 0 { damage *= 1.35 }
        if victim.boosts.bulwark > 0 { damage *= 0.62 }
        damage = damage.rounded()
        victim.health = max(0, victim.health - damage)
        if !repeated { victim.comboHits += 1 }
        victim.comboSerial = serial
        victim.comboDamage += damage

        let airborne = victim.y > 0 || victim.stance == .launched || victim.stance == .airborne
        let finished = victim.health <= 0 && !setup.training
        // Dizzy once in a combo. The next time they fall over, or it would never end.
        if hit.staggers {
            if victim.staggered { (hit.launch, hit.knockdown, hit.pulls) = (3.4, true, false) }
            victim.staggered = true
        }
        if direct, !hit.isThrow, !hit.pulls { hit.push += room(for: hit, between: attacker, and: side) }
        // Whoever is out falls, even from a hook that would have held them on the ground.
        let pulls = hit.pulls && !finished
        if pulls {
            victim.enter(.hurt)
            victim.stun = max(hit.hitstun, 20)
            victim.vx = 0
            victim.y = 0
            victim.vy = 0
        } else if airborne || hit.launch > 0 || finished {
            victim.enter(.launched)
            victim.vy = hit.launch > 0 ? hit.launch : 3.4
            if finished { victim.vy = max(victim.vy, 5) }
            victim.vx = max(hit.push, 1.6) * hit.direction * 0.6
            victim.knockdown = hit.knockdown || finished || !airborne
            victim.juggle += 1
            victim.y = max(victim.y, 0.01)
        } else {
            victim.enter(.hurt)
            victim.stun = hit.hitstun
            victim.vx = hit.push * hit.direction
        }
        victim.crouched = false
        victim.jolted = hit.heavy || hit.hitstun >= 21
        victim.boosts.warmth = 0
        fighters[side] = victim
        if direct, victim.boosts.thistles > 0 { sting(attacker, with: damage, x: contact.x, y: contact.y) }
        if pulls { pull(side, toward: attacker) }
        if direct { fighters[attacker].connected = true }
        gain(attacker: attacker, victim: side, damage: damage)
        freeze = max(freeze, finished ? 24 : (hit.heavy ? 9 : 6))
        if hit.isThrow {
            holder = attacker
            freeze = Self.holdTicks
        }
        events.append(.hit(victim: side, x: contact.x, y: contact.y, damage: damage, heavy: hit.heavy, fromEcho: fromEcho, slot: hit.slot))
        return direct && !pulls ? hit.push : 0
    }

    /// Thistles hurt, but nobody is knocked out by a coat.
    private mutating func sting(_ side: Int, with blow: Double, x: Double, y: Double) {
        let pain = (blow * Boosts.sting).rounded()
        fighters[side].health = max(min(fighters[side].health, 1), fighters[side].health - pain)
        events.append(.stung(side: side, x: x, y: y, damage: pain))
    }

    private func remember(_ key: Int, on victim: inout Fighter) {
        victim.hitKeys.append(key)
        if victim.hitKeys.count > 24 { victim.hitKeys.removeFirst() }
    }

    private func isBlocking(_ victim: Fighter, _ hit: Hit) -> Bool {
        guard hit.guardType != .unblockable, victim.y == 0 else { return false }
        let holdingBack = victim.held.contains(hit.direction > 0 ? .right : .left)
        let guarding: Bool
        switch victim.stance {
        case .guarding, .blockstun: guarding = true
        case .idle, .walking, .crouching: guarding = holdingBack || victim.held.contains(.block)
        default: guarding = false
        }
        guard guarding else { return false }
        let low = victim.held.contains(.down)
        switch hit.guardType {
        case .mid: return true
        case .high: return !low
        case .low: return low
        case .unblockable: return false
        }
    }

    private mutating func counter(_ side: Int, direct: Bool) {
        var me = fighters[side]
        let foe = fighters[1 - side]
        guard let stance = me.move else { return }
        events.append(.countered(side: side))
        me.facing = foe.x >= me.x ? 1 : -1
        let gap = abs(foe.x - me.x)
        // Step in if the blow came from just out of reach.
        if gap > 34, gap < 110 { me.x = clampX(foe.x - me.facing * 30, me) }
        me.move = Move(
            stance.name, .strike, startup: 3, active: 5, recovery: 18, damage: stance.damage,
            reach: stance.reach + 8, low: stance.low, high: stance.high, push: stance.push,
            launch: stance.launch, hitstun: stance.hitstun, knockdown: true, invulnerable: 12)
        me.time = 0
        me.attackSerial = nextSerial()
        fighters[side] = me
        freeze = max(freeze, 12)
    }

    /// Cornered opponents cannot be pushed, so the attacker slides back instead.
    private mutating func pushOff(_ attacker: Int, by push: Double) {
        let victim = 1 - attacker
        let wall = Arena.halfWidth - fighters[victim].spec.width / 2
        guard abs(fighters[victim].x) >= wall - 2, fighters[attacker].y == 0 else { return }
        let away: Double = fighters[attacker].x < fighters[victim].x ? -1 : 1
        fighters[attacker].x = clampX(fighters[attacker].x + away * push * 3, fighters[attacker])
    }

    private mutating func pull(_ victim: Int, toward attacker: Int) {
        let puller = fighters[attacker]
        let gap = (puller.spec.width + fighters[victim].spec.width) / 2 + Arena.elbowRoom + 2
        let side: Double = fighters[victim].x >= puller.x ? 1 : -1
        fighters[victim].x = clampX(puller.x + side * gap, fighters[victim])
    }

    /// `own`: whether the attacker gets some of it too. A surge does not pay for the next one.
    mutating func gain(attacker: Int, victim: Int, damage: Double, own: Bool = true) {
        func add(_ amount: Double, to side: Int) {
            fighters[side].surge = min(100, fighters[side].surge + amount * fighters[side].perks.factor(.sauce, 4.0 / 3))
        }
        if own { add(damage * 0.058 + 0.6, to: attacker) }
        add(damage * 0.072, to: victim)
    }

    /// How much harder somebody is pushed because they stand too close: a fist belongs on a chin,
    /// not a yard behind it.
    private func room(for hit: Hit, between attacker: Int, and victim: Int) -> Double {
        guard hit.slot.isNormal else { return 0 }
        let far = (fighters[victim].x - fighters[attacker].x) * hit.direction
        let tip = hit.direction > 0 ? hit.box.maxX - fighters[attacker].x : fighters[attacker].x - hit.box.minX
        // Sliding covers a good five times the first tick's way.
        return min(2.6, max(0, (tip - 14 - far) / 5.5))
    }

    // MARK: Room

    mutating func arrange(previous: [Double]) {
        var a = fighters[0]
        var b = fighters[1]
        // Bodies do not pass through each other on the ground, and keep an elbow's width apart,
        // so that a fist ends on somebody's chin and not behind it.
        let room = (a.spec.width + b.spec.width) / 2 + Arena.elbowRoom
        let solid: (Fighter) -> Bool = { $0.stance != .down && $0.stance != .defeat }
        if solid(a), solid(b), abs(a.y - b.y) < 36, abs(a.x - b.x) < room {
            let overlap = room - abs(a.x - b.x)
            let direction: Double = a.x < b.x || (a.x == b.x && previous[0] <= previous[1]) ? 1 : -1
            a.x = clampX(a.x - direction * overlap / 2, a)
            b.x = clampX(b.x + direction * overlap / 2, b)
            let still = room - abs(a.x - b.x)
            if still > 0 {
                if abs(a.x) > abs(b.x) {
                    b.x = clampX(b.x + direction * still, b)
                } else {
                    a.x = clampX(a.x - direction * still, a)
                }
            }
        }
        // Neither can leave the other behind the edge of the screen.
        let apart = abs(a.x - b.x)
        if apart > setup.span {
            let excess = apart - setup.span
            let aMoved = abs(a.x - previous[0])
            let bMoved = abs(b.x - previous[1])
            let share = aMoved + bMoved > 0 ? aMoved / (aMoved + bMoved) : 0.5
            let direction: Double = a.x < b.x ? 1 : -1
            a.x += direction * excess * share
            b.x -= direction * excess * (1 - share)
        }
        fighters[0] = a
        fighters[1] = b
    }

    // MARK: Power-ups

    mutating func advancePickups() {
        guard setup.powerUps else { return }
        if pickups.isEmpty {
            pickupTimer -= 1
            if pickupTimer <= 0 {
                let kind = dice.pick(PickupKind.allCases)
                pickups.append(Pickup(kind: kind, x: dice.range(-168...168).rounded(), y: 186))
                pickupTimer = dice.int(560...780)
                events.append(.pickupAppeared(kind))
            }
        }
        var index = 0
        while index < pickups.count {
            var pickup = pickups[index]
            if pickup.y > 0 {
                pickup.y = max(0, pickup.y - 1.15)
            } else {
                pickup.age += 1
            }
            var taken = false
            for side in 0..<2 {
                let fighter = fighters[side]
                guard fighter.stance != .down, fighter.health > 0, fighter.hurtbox.overlaps(pickup.box) else { continue }
                collect(pickup.kind, by: side)
                taken = true
                break
            }
            if taken || pickup.age > 420 {
                pickups.remove(at: index)
            } else {
                pickups[index] = pickup
                index += 1
            }
        }
    }

    /// What the first fighter brought along comes out once, when they need it.
    mutating func openLunchBox() {
        guard let kind = lunch, fighters[0].health > 0, fighters[0].health < fighters[0].maxHealth * Self.hungry else { return }
        lunch = nil
        events.append(.lunchBox(side: 0, kind: kind))
        collect(kind, by: 0)
    }

    mutating func collect(_ kind: PickupKind, by side: Int) {
        var me = fighters[side]
        switch kind {
        case .mend: me.health = min(me.maxHealth, me.health + me.maxHealth * 0.18)
        case .overdrive: me.boosts.overdrive = me.lasting
        case .quicksilver: me.boosts.quicksilver = me.lasting
        case .bulwark: me.boosts.bulwark = me.lasting
        case .doubleEcho:
            me.boosts.doubleEcho = true
            me.charge = 100
        case .surgeSpark: me.surge = min(100, me.surge + 65)
        case .warmBun: me.boosts.warmth = me.lasting
        case .springHeels: me.boosts.springs = me.lasting
        case .thistleCoat: me.boosts.thistles = me.lasting
        case .slowHour: fighters[1 - side].boosts.slowed = Boosts.slowness * me.lasting / Boosts.duration
        case .borrowedEcho:
            me.boosts.borrowedEcho = true
            me.charge = 100
        case .millCat: callCat(for: side)
        }
        fighters[side] = me
        events.append(.pickup(side: side, kind: kind))
    }

    /// The cat of the mill comes running from behind whoever called it. It trips up the other
    /// one, unless they jump or guard low, and goes on to wherever it was going.
    private mutating func callCat(for side: Int) {
        let me = fighters[side], ahead: Double = fighters[1 - side].x >= me.x ? 1 : -1
        let edge = Arena.halfWidth + 36, serial = nextSerial()
        let cat = Projectile(
            id: serial, flight: .run, visual: .cat, owner: side, x: min(max(me.x - ahead * 150, -edge), edge), y: 0,
            vx: ahead * 4.2, vy: 0, width: 30, height: 22, life: 200,
            hit: Hit(
                box: Box(minX: 0, minY: 0, maxX: 0, maxY: 0), key: serial * 64, damage: 55, guardType: .low, push: 1.8, launch: 3.4,
                hitstun: 18, blockstun: 12, knockdown: true, chips: true, direction: ahead, heavy: false, slot: .special))
        projectiles.append(cat)
        events.append(.launch(visual: .cat, side: side))
    }
}

extension Flight {
    /// Whether it breaks when it meets something from the other side in the air.
    var canClash: Bool { self == .straight || self == .returning || self == .arc || self == .slant }
}
