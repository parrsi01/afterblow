// What the buttons do.

extension Match {
    mutating func control(_ side: Int) {
        if fighters[side].wants(.echo, at: tick) { callEcho(side) }

        var me = fighters[side]
        let foe = fighters[1 - side]
        let held = me.held

        if me.isFree {
            me.sprung = false
            if me.y == 0, abs(foe.x - me.x) > 1 { me.facing = foe.x > me.x ? 1 : -1 }
            me.crouched = held.contains(.down)
            let toward: Buttons = me.facing > 0 ? .right : .left
            let away: Buttons = me.facing > 0 ? .left : .right

            if me.wants(.surge, at: tick), me.surge >= 100 {
                me.consume(.surge)
                begin(.superMove, &me, side: side)
            } else if me.wants(.special, at: tick) {
                me.consume(.special)
                begin(me.crouched ? .downSpecial : .special, &me, side: side)
            } else if held.contains(.block), me.wants(.heavy, at: tick) || me.wants(.light, at: tick) {
                me.consume(.heavy)
                me.consume(.light)
                begin(.toss, &me, side: side)
            } else if me.wants(.heavy, at: tick) {
                me.consume(.heavy)
                begin(me.crouched ? .sweep : .heavy, &me, side: side)
            } else if me.wants(.light, at: tick) {
                me.consume(.light)
                begin(me.crouched ? .crouchLight : .light1, &me, side: side)
            } else if me.wants(.up, at: tick, within: 4) {
                leap(&me, side: side)
                me.y = 0.01
                me.crouched = false
            } else if held.contains(.block) {
                if me.stance != .guarding { me.enter(.guarding) }
            } else if held.contains(.down) {
                if me.stance != .crouching { me.enter(.crouching) }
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
                begin(.airLight, &me, side: side)
            } else if me.wants(.heavy, at: tick) {
                me.consume(.heavy)
                begin(.airHeavy, &me, side: side)
            } else if me.wants(.special, at: tick), let slot = airSpecial(me) {
                me.consume(.special)
                begin(slot, &me, side: side)
            }
        } else if me.stance == .attacking, me.connected, let slot = me.slot, slot.isNormal {
            if me.wants(.surge, at: tick), me.surge >= 100 {
                me.consume(.surge)
                begin(.superMove, &me, side: side)
            } else if slot != .sweep, me.wants(.special, at: tick) {
                me.consume(.special)
                begin(held.contains(.down) ? .downSpecial : .special, &me, side: side)
            } else if slot == .light1, me.wants(.light, at: tick) {
                me.consume(.light)
                begin(.light2, &me, side: side)
            } else if slot == .light2, me.wants(.light, at: tick) {
                me.consume(.light)
                begin(.light3, &me, side: side)
            } else if slot == .crouchLight, me.wants(.heavy, at: tick) {
                me.consume(.heavy)
                begin(held.contains(.down) ? .sweep : .heavy, &me, side: side)
            } else if (slot == .light1 || slot == .light2), me.wants(.heavy, at: tick) {
                me.consume(.heavy)
                begin(held.contains(.down) ? .sweep : .heavy, &me, side: side)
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

    private func airSpecial(_ me: Fighter) -> MoveSlot? {
        if me.held.contains(.down), me.spec.downSpecial.kind == .dive { return .downSpecial }
        return me.spec.special.kind == .dive ? .special : nil
    }

    mutating func begin(_ slot: MoveSlot, _ me: inout Fighter, side: Int) {
        let move = me.move(for: slot)
        me.enter(.attacking)
        me.slot = slot
        me.move = move
        me.attackSerial = nextSerial()
        me.connected = false
        me.crouched = slot == .crouchLight || slot == .sweep
        if me.y == 0 { me.vx = 0 }
        events.append(.attack(side: side, slot: slot))
        switch slot {
        case .superMove:
            me.surge = 0
            freeze = max(freeze, 40)
            events.append(.surge(side: side, name: move.name))
        case .special, .downSpecial:
            events.append(.special(side: side, name: move.name))
        default:
            break
        }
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
}
