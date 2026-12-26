// What the buttons do.

extension Match {
    mutating func control(_ side: Int) {
        if fighters[side].wants(.echo, at: tick) { callEcho(side) }

        var me = fighters[side]
        let foe = fighters[1 - side]
        let held = me.held
        // A quick step can turn into anything after its first moment.
        let stepping = me.stance == .stepping

        if me.isFree || (stepping && me.time >= 4) {
            me.sprung = false
            if me.y == 0, abs(foe.x - me.x) > 1 { me.facing = foe.x > me.x ? 1 : -1 }
            me.crouched = held.contains(.down)
            let toward: Buttons = me.facing > 0 ? .right : .left
            let away: Buttons = me.facing > 0 ? .left : .right

            if me.wants(.surge, at: tick), me.surge >= 100 {
                me.consume(.surge)
                begin(.superMove, &me, foe, side: side)
            } else if me.wants(.special, at: tick) {
                me.consume(.special)
                begin(me.crouched ? .downSpecial : .special, &me, foe, side: side)
            } else if held.contains(.block), me.wants(.heavy, at: tick) || me.wants(.light, at: tick) {
                me.consume(.heavy)
                me.consume(.light)
                begin(.toss, &me, foe, side: side)
            } else if me.wants(.heavy, at: tick) {
                me.consume(.heavy)
                begin(me.crouched ? .sweep : held.contains(toward) ? .signature : .heavy, &me, foe, side: side)
            } else if me.wants(.light, at: tick) {
                me.consume(.light)
                // Nobody swings over the head of somebody who has ducked: that one goes low as well.
                let ducked = foe.y == 0 && foe.hurtbox.maxY < me.move(for: .light1).low + 4
                begin(me.crouched || ducked ? .crouchLight : .light1, &me, foe, side: side)
            } else if me.wants(.up, at: tick, within: 4) {
                leap(&me, side: side)
                me.y = 0.01
                me.crouched = false
            } else if held.contains(.block) {
                if me.stance != .guarding { me.enter(.guarding) }
            } else if stepping {
                // On it goes.
                me.crouched = false
            } else if held.contains(.down) {
                if me.stance != .crouching { me.enter(.crouching) }
            } else if tick - me.stepWish < 6, held.contains(me.wantsStep) {
                me.stepWish = -1000
                me.enter(.stepping)
                me.walking = me.wantsStep == toward ? 1 : -1
                events.append(.step(side: side, forward: me.walking > 0))
            } else if held.contains(toward) != held.contains(away) {
                if me.stance != .walking { me.enter(.walking) }
                me.walking = held.contains(toward) ? 1 : -1
            } else if me.stance != .idle {
                me.enter(.idle)
            }
        } else if me.stance == .airborne, me.slot == nil {
            if me.canLeapAgain, me.wants(.up, at: tick, within: 4) {
                if abs(foe.x - me.x) > 1 { me.facing = foe.x > me.x ? 1 : -1 }
                me.sprung = true
                leap(&me, side: side)
            } else if me.wants(.light, at: tick) {
                me.consume(.light)
                begin(.airLight, &me, foe, side: side)
            } else if me.wants(.heavy, at: tick) {
                me.consume(.heavy)
                begin(.airHeavy, &me, foe, side: side)
            } else if me.wants(.special, at: tick) {
                me.consume(.special)
                begin(.airSpecial, &me, foe, side: side)
            }
        } else if me.stance == .attacking, me.connected, let slot = me.slot {
            if slot == .signature, me.spec.signature.isLauncher, me.wants(.up, at: tick) || held.contains(.up) {
                // After whoever has just been sent up.
                leap(&me, side: side)
                if me.vx == 0 { me.vx = me.facing * me.spec.walk * 0.7 }
                me.y = 0.01
            } else if let next = me.followUp(slot, at: tick) {
                me.consume(next.button)
                begin(next.slot, &me, foe, side: side, chained: true)
            }
        }
        fighters[side] = me
    }

    /// Up, and to the side the player is holding.
    private mutating func leap(_ me: inout Fighter, side: Int) {
        me.consume(.up)
        let direction: Double = me.held.contains(.right) ? 1 : (me.held.contains(.left) ? -1 : 0)
        let fast = me.boosts.quicksilver > 0
        me.vy = me.spec.jump * (fast ? 1.08 : 1)
        me.vx = direction * me.spec.walk * (fast ? 1.6 : 1.2)
        me.enter(.airborne)
        events.append(.jump(side: side))
    }

    /// `chained`: out of a blow that has touched somebody.
    mutating func begin(_ slot: MoveSlot, _ me: inout Fighter, _ foe: Fighter, side: Int, chained: Bool = false) {
        let move = me.move(for: slot)
        me.enter(.attacking)
        me.slot = slot
        me.move = move
        me.attackSerial = nextSerial()
        me.connected = false
        me.crouched = slot == .crouchLight || slot == .sweep
        me.stride = stride(of: me, move, slot, toward: foe, chained: chained)
        if me.y == 0 { me.vx = 0 }
        events.append(.attack(side: side, slot: slot))
        switch slot {
        case .superMove:
            me.surge = 0
            freeze = max(freeze, 40)
            events.append(.surge(side: side, name: move.name))
        case .special, .downSpecial, .airSpecial:
            events.append(.special(side: side, name: move.name))
        default:
            break
        }
    }

    /// Nobody misses by a hand's breadth: whoever strikes from just out of reach steps in while they
    /// wind up, and the second blow of a row goes after somebody the first one has pushed away.
    /// Returns how far each tick of the wind-up has to go.
    private func stride(of me: Fighter, _ move: Move, _ slot: MoveSlot, toward foe: Fighter, chained: Bool) -> Double {
        guard me.y == 0, move.kind == .strike || slot == .toss, foe.stance != .down, (foe.x - me.x) * me.facing > 0 else { return 0 }
        var gap = abs(foe.x - me.x) - (me.spec.width + foe.spec.width) / 2
        // Still sliding from the last blow.
        if foe.stance == .hurt || foe.stance == .blockstun { gap += max(0, foe.vx * me.facing * 5) }
        let missing = gap - (move.reach - 8) - Double(move.startup) * move.ownStride(slot), most: Double = chained ? 30 : 11
        guard missing > 0, chained || missing <= most else { return 0 }
        return min(missing, most) / Double(move.startup)
    }

    mutating func callEcho(_ side: Int) {
        fighters[side].consume(.echo)
        let stance = fighters[side].stance
        guard stance != .down, stance != .rising, stance != .defeat else { return }
        guard canEcho(side) else {
            events.append(.denied(side: side))
            return
        }
        let repeats = fighters[side].boosts.doubleEcho ? 1 : 0, body = echoBody(side)
        fighters[side].boosts.doubleEcho = false
        fighters[side].boosts.borrowedEcho = false
        fighters[side].charge = 0
        echoes.append(Echo(owner: side, body: body, frames: history[body].ordered, repeatsLeft: repeats))
        events.append(.echo(side: side))
    }
}

extension Move {
    /// Sends people up without knocking them down, so that somebody can go after them.
    public var isLauncher: Bool { launch >= 6 && !knockdown }

    /// How far every tick of the wind-up of the big blows goes anyway.
    func ownStride(_ slot: MoveSlot) -> Double { slot == .heavy || slot == .light3 || slot == .signature ? 0.7 : 0 }
}

extension Fighter {
    mutating func enter(_ next: Stance) {
        stance = next
        time = 0
        walking = 0
        if next != .attacking {
            slot = nil
            move = nil
        }
    }

    /// What a blow that has touched somebody can go over into, if the button for it was pressed:
    ///
    ///     LIGHT, LIGHT, LIGHT, HEAVY       three quick ones, and the tool of the trade
    ///     HEAVY, HEAVY                     a kick, and the tool of the trade
    ///     low LIGHT, LIGHT or low HEAVY    back up, or the legs from under them
    ///     anything on the ground, SPECIAL  and out of a special into a SURGE
    ///     in the air: LIGHT, HEAVY, SPECIAL
    func followUp(_ slot: MoveSlot, at tick: Int) -> (button: Buttons, slot: MoveSlot)? {
        let low = held.contains(.down)
        func asks(_ button: Buttons) -> Bool { wants(button, at: tick) }
        if y > 0 {
            if slot == .airLight, asks(.heavy) { return (.heavy, .airHeavy) }
            return (slot == .airLight || slot == .airHeavy) && asks(.special) ? (.special, .airSpecial) : nil
        }
        if slot.isNormal || slot.isSpecial, asks(.surge), surge >= 100 { return (.surge, .superMove) }
        if slot.isNormal, slot != .sweep, asks(.special) { return (.special, low ? .downSpecial : .special) }
        switch slot {
        case .light1 where asks(.light): return (.light, .light2)
        case .light2 where asks(.light): return (.light, .light3)
        case .light1 where asks(.heavy), .light2 where asks(.heavy), .crouchLight where asks(.heavy):
            return (.heavy, low ? .sweep : .heavy)
        case .crouchLight where asks(.light): return (.light, .light2)
        case .light3 where asks(.heavy), .heavy where asks(.heavy): return (.heavy, .signature)
        default: return nil
        }
    }
}
