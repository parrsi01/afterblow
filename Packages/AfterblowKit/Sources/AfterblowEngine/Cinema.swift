/// A surge has landed. For a moment the fight belongs to it: nothing else moves, and its damage
/// comes blow by blow. What is on the screen meanwhile is worked out in `AfterblowArt`.
public struct Cinema: Sendable, Equatable {
    public enum Length: String, Codable, Sendable, CaseIterable {
        /// A picture, four blows, and the big one.
        case full
        /// Only the big one.
        case short
    }

    /// Whose surge it is.
    public let side: Int
    public let length: Length
    public internal(set) var time = 0
    /// All of the damage it does.
    let damage: Double
    /// Which way the other one goes at the end.
    let direction: Double

    public static func total(_ length: Length) -> Int { length == .full ? 150 : 36 }

    /// When the blows land, and how much of the damage each of them does.
    public static func beats(_ length: Length) -> [(at: Int, share: Double)] {
        length == .full ? [(62, 0.1), (74, 0.1), (86, 0.1), (98, 0.1), (126, 0.6)] : [(20, 1)]
    }

    public var total: Int { Self.total(length) }
    public var beats: [(at: Int, share: Double)] { Self.beats(length) }
    /// The last blow, the one that sends them flying.
    public var climax: Int { beats.last!.at }
}

extension Match {
    /// The surge of `attacker` has got through to the other side.
    mutating func open(cinemaFor attacker: Int, _ hit: Hit) {
        let victim = fighters[1 - attacker], me = fighters[attacker]
        var damage = me.spec.superMove.impact * max(0.6, 1 - 0.1 * Double(victim.comboHits))
        damage *= me.power
        if me.boosts.overdrive > 0 { damage *= 1.35 }
        if victim.boosts.bulwark > 0 { damage *= 0.62 }
        cinema = Cinema(side: attacker, length: setup.cutscenes, damage: damage.rounded(), direction: hit.direction)
        // The rest of it is in the pictures.
        projectiles.removeAll { $0.owner == attacker && !$0.fromEcho && $0.hit.slot == .superMove }
        events.append(.cinema(side: attacker))
    }

    /// One tick of it.
    mutating func advanceCinema() {
        guard var scene = cinema else { return }
        scene.time += 1
        cinema = scene
        let side = 1 - scene.side
        if let beat = scene.beats.first(where: { $0.at == scene.time }) {
            let isLast = scene.time == scene.climax
            // Rounded so that the parts make up the whole.
            let small = (scene.damage * (scene.beats[0].share)).rounded()
            let damage = isLast ? scene.damage - small * Double(scene.beats.count - 1) : (scene.damage * beat.share).rounded()
            strike(side, by: scene, damage: damage, isLast: isLast)
        }
        if scene.time >= scene.total { close() }
    }

    private mutating func strike(_ side: Int, by scene: Cinema, damage: Double, isLast: Bool) {
        var victim = fighters[side]
        let least = isLast && !setup.training ? 0 : min(1, victim.health)
        victim.health = max(least, victim.health - damage)
        victim.comboDamage += damage
        if victim.comboSerial != fighters[scene.side].attackSerial || victim.comboHits == 0 {
            victim.comboHits += 1
            victim.comboSerial = fighters[scene.side].attackSerial
        }
        victim.boosts.warmth = 0
        fighters[side] = victim
        gain(attacker: scene.side, victim: side, damage: damage, own: false)
        events.append(.hit(
            victim: side, x: victim.x, y: victim.y + 46, damage: damage, heavy: isLast, fromEcho: false, slot: .superMove))
    }

    /// Back to the fight: one of them is in the air, the other lowers their guard.
    private mutating func close() {
        guard let scene = cinema else { return }
        cinema = nil
        var victim = fighters[1 - scene.side], me = fighters[scene.side]
        let finished = victim.health <= 0 && !setup.training
        victim.enter(.launched)
        victim.vy = finished ? 6 : 5.4
        victim.vx = 2.4 * scene.direction
        victim.y = max(victim.y, 0.01)
        victim.knockdown = true
        victim.juggle += 1
        victim.crouched = false
        victim.jolted = true
        fighters[1 - scene.side] = victim
        if me.stance == .attacking, me.slot == .superMove, let move = me.move {
            me.time = max(me.time, move.startup + move.active)
            me.connected = true
            fighters[scene.side] = me
        }
        freeze = finished ? 18 : 6
        events.append(.cinemaEnded(side: scene.side))
    }
}
