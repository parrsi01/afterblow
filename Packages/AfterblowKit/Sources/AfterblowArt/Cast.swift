import AfterblowEngine

/// What each of the twenty looks like.
public enum Cast {
    public static func look(_ id: FighterID) -> Look {
        var l = Look()
        l.height = id.spec.height / 78
        switch id {
        case .juno:
            l.skin = 0xD99A6C
            l.hair = .bob; l.hairColor = 0x2E4A6B
            l.top = 0xE4572E; l.sleeves = .long
            l.legColor = 0x333348; l.shoes = 0xE9E4F5
            l.bulk = 0.94
            l.accent = 0xFF7A45
        case .bram:
            l.skin = 0x8D5A3B
            l.hair = .crop; l.hairColor = 0x1F1718
            l.top = 0xF1EAD8; l.sleeves = .rolled
            l.legColor = 0x6B4A3A; l.shoes = 0x3B2A26
            l.bulk = 1.38; l.shoulders = 1.3; l.belly = 1.0; l.hands = 1.25; l.headSize = 1.02
            l.accent = 0xF2D7A0
        case .sable:
            l.skin = 0xF0C8B0
            l.hair = .bun; l.hairColor = 0xD9D6E8
            l.top = 0x553A6E; l.sleeves = .long
            l.legColor = 0x2E2638; l.shoes = 0x3A2B27; l.boots = true
            l.gloves = 0x7A4B33
            l.bulk = 0.92
            l.accent = 0xB58CE0
        case .rook:
            l.skin = 0xD9A383
            l.hair = .crop; l.hairColor = 0x8C8794
            l.top = 0x27365C; l.sleeves = .long
            l.legColor = 0x202A46; l.shoes = 0x17131C; l.boots = true
            l.bulk = 1.18; l.shoulders = 1.22; l.hands = 1.1
            l.accent = 0x6C8AD1
        case .mika:
            l.skin = 0xEFBD97
            l.hair = .crop; l.hairColor = 0x1D1830
            l.top = 0x4FBFA0; l.sleeves = .long
            l.legs = .baggy; l.legColor = 0x3B3750; l.shoes = 0xD8434E
            l.bulk = 0.92; l.headSize = 1.08; l.feet = 1.12
            l.accent = 0x58E0BC
        case .ines:
            l.skin = 0xE9B08A
            l.hair = .curls; l.hairColor = 0x9C3D2B
            l.top = 0x2F7F86; l.sleeves = .long; l.sleeveColor = 0xE6E8F2
            l.legColor = 0x3A3550; l.shoes = 0x2B2233
            l.gloves = 0x6FBF6A
            l.accent = 0x8CE07A
        case .tobias:
            l.skin = 0xD79F7E
            l.hair = .crop; l.hairColor = 0xB9B5BE
            l.top = 0xE5B62F; l.sleeves = .long
            l.legColor = 0x2B3A55; l.shoes = 0x3F5B44; l.boots = true
            l.bulk = 1.2; l.shoulders = 1.14; l.belly = 0.25; l.hands = 1.1
            l.accent = 0xF5CE4C
        case .vesper:
            l.skin = 0xF4D3C4
            l.hair = .long; l.hairColor = 0x2C2142
            l.top = 0x35294F; l.sleeves = .long
            l.legColor = 0x2D2644; l.shoes = 0x241C33
            l.gloves = 0xF2F0FA
            l.bulk = 0.88
            l.accent = 0xC05BD6
        case .kato:
            l.skin = 0xA9714B
            l.hair = .crop; l.hairColor = 0x241A18
            l.top = 0x3E6DA8; l.sleeves = .rolled
            l.legColor = 0x9A7A50; l.shoes = 0x5A3C2A; l.boots = true
            l.gloves = 0x4A4652
            l.bulk = 1.14; l.shoulders = 1.14
            l.accent = 0xFF9F2E
        case .nova:
            l.skin = 0xB87F5E
            l.hair = .long; l.hairColor = 0x17132A
            l.top = 0x2A2F6B; l.sleeves = .long
            l.legColor = 0x221E3A; l.shoes = 0x46324A; l.boots = true
            l.bulk = 0.9
            l.accent = 0x7D8BFF
        case .wen:
            l.skin = 0xE7B993
            l.hair = .bun; l.hairColor = 0xC9C6D2
            l.top = 0xB0566B; l.sleeves = .long
            l.legColor = 0x3F4256; l.shoes = 0x56343A
            l.bulk = 1.08; l.headSize = 1.12; l.shoulders = 0.95; l.reach = 1.04
            l.accent = 0x8FC27A
        case .dex:
            l.skin = 0xC58663
            l.hair = .mohawk; l.hairColor = 0xE0409A
            l.top = 0x2B2734; l.sleeves = .bare
            l.legColor = 0x3F5378; l.shoes = 0x231C24; l.boots = true
            l.bulk = 1.02; l.shoulders = 1.08
            l.accent = 0xFF57B0
        case .ysolde:
            l.skin = 0xF2C9AC
            l.hair = .braid; l.hairColor = 0xE8C25A
            l.top = 0xE9E7F2; l.sleeves = .long
            l.legColor = 0xD6D3E4; l.shoes = 0x2C2435; l.boots = true
            l.gloves = 0x35304A
            l.bulk = 0.9
            l.accent = 0xE8E2FF
        case .bolt:
            l.skin = 0x8E9AB5
            l.hair = .none
            l.top = 0x7F8CAB; l.sleeves = .long
            l.legColor = 0x59627E; l.shoes = 0x333A52
            l.bulk = 1.2; l.shoulders = 1.3; l.hands = 1.45; l.feet = 1.2
            l.accent = 0x62E6FF
        case .odile:
            l.skin = 0x9A6245
            l.hair = .braid; l.hairColor = 0x241B22
            l.top = 0x1F3358; l.sleeves = .long
            l.legColor = 0x2A2A3C; l.shoes = 0x19151E; l.boots = true
            l.bulk = 1.12; l.shoulders = 1.14
            l.accent = 0x4FA8C9
        case .pim:
            l.skin = 0xD9976A
            l.hair = .spikes; l.hairColor = 0x6A3F2A
            l.top = 0xF0E3C4; l.sleeves = .short
            l.legs = .shorts; l.legColor = 0x3F6E5A; l.shoes = 0x8A5A3A
            l.bulk = 0.9; l.headSize = 1.12
            l.accent = 0xFF8C5A
        case .ash:
            l.skin = 0xB5774F
            l.hair = .crop; l.hairColor = 0x1E1514
            l.top = 0xB89355; l.sleeves = .long
            l.legColor = 0x3B3440; l.shoes = 0x1C161C; l.boots = true
            l.gloves = 0x6B3A2C
            l.bulk = 1.24; l.shoulders = 1.2; l.hands = 1.15
            l.accent = 0xFF5A36
        case .silas:
            l.skin = 0xEAC9BC
            l.hair = .crop; l.hairColor = 0x352E3D
            l.top = 0x4C4A64; l.sleeves = .long
            l.legColor = 0x3F3D55; l.shoes = 0x282232
            l.bulk = 0.86; l.headSize = 0.94; l.reach = 1.1; l.hands = 0.95
            l.accent = 0xC9484F
        case .lumen:
            l.skin = 0x2A2038
            l.eyes = 0xFFD873
            l.hair = .none
            l.top = 0x1F5560; l.sleeves = .long
            l.legColor = 0x17333F; l.shoes = 0x1A1620; l.boots = true
            l.gloves = 0x3A2C44
            l.bulk = 0.96
            l.accent = 0xFFC65C
        case .warden:
            l.skin = 0xD8D2E0
            l.hair = .long; l.hairColor = 0xBDB7CC
            l.top = 0x3A2B60; l.sleeves = .long
            l.legColor = 0x2C234C; l.shoes = 0x20193A; l.boots = true
            l.gloves = 0x45356C
            l.bulk = 1.16; l.shoulders = 1.34; l.headSize = 0.96; l.hands = 1.15
            l.accent = 0xF2C14E
        }
        return l
    }
}

extension Figure {
    /// The things that make each fighter recognisable at a glance.
    mutating func dress(_ id: FighterID, held: Bool) {
        switch id {
        case .juno:
            scarf(0xD12B3F)
            satchel(0x8A5A34, strap: 0x5C3B24)
            stripe(0xF6E7C8, up: 12.4)
            belt(0x2A2334, buckle: 0xF2B35A)
        case .bram:
            apron(0xD9D2C0, length: 27)
            belt(0x9A6B4B)
            beard(0x1F1718)
            // A baker's hat: a band and a soft crown.
            let cloth = art.paint(0xF6F2E6)
            art.capsule(head(-5.6, 6.6), head(5.6, 7.2), 2.3, 2.3, cloth, Z.hat, tone: -1)
            art.ellipse(head(-0.4, 12.6), 8.4, 5.0, cloth, Z.hat)
            art.ellipse(head(-4.4, 13.8) + trail * 0.2, 4.6, 4.0, cloth, Z.hat)
            art.ellipse(head(4.0, 13.4), 4.4, 3.8, cloth, Z.hat)
        case .sable:
            coatSkirt(0x553A6E, length: 29)
            buttons(0xE6B84C, count: 3, forward: 6.0)
            lapels(0x7C5A9C)
            belt(0x6E4427, buckle: 0xE6B84C)
            goggles(0x9C6B33, glass: 0x7FE3D8, lifted: true)
            let brass = art.paint(0xC89438)
            if held {
                let (at, _) = grip(front: false)
                art.ellipse(at, 4.2, 4.2, brass, Z.backArm + 1)
                art.ellipse(at, 1.6, 1.6, dark, Z.backArm + 1)
            }
        case .rook:
            peakedCap(0x27365C, band: 0x1A2340, badge: 0xE6C25A)
            mustache(0x8C8794)
            buttons(0xD9D5E8, count: 3, forward: 6.6)
            belt(0x14121C, buckle: 0xC9C4DA)
            let badge = art.paint(0xE6C25A)
            art.ellipse(trunk(17.5, 5.6), 1.7, 2.0, badge, Z.torsoTrim, tone: 1)
            if held {
                let (at, along) = grip(front: false)
                let metal = art.paint(0x9AA2B8), lamp = art.paint(0xFFF1B0, glows: true)
                art.capsule(at - along * 2, at + along * 7, 1.6, 1.8, metal, Z.frontItem)
                art.ellipse(at + along * 8.6, 2.4, 2.4, lamp, Z.frontItem)
            }
        case .mika:
            beanie(0xF2C233, fold: 0xD99A1E)
            // Hoodie: a hood hanging behind and a front pocket.
            let cloth = art.paint(0x4FBFA0), pad = art.paint(0x3A3346)
            art.ellipse(trunk(20.5, -7) + trail * 0.2, 5.0, 4.4, cloth, Z.cape)
            art.capsule(trunk(7.4, 0.5), trunk(7.4, 6.4), 2.3, 2.3, cloth, Z.torsoTrim, tone: -1)
            stripe(0xF6F2E6, up: 15.6)
            art.ellipse(body.kneeF + V(1.0, -0.4), 3.4, 3.6, pad, Z.frontLeg + 1)
        case .ines:
            coatSkirt(0xE6E8F2, length: 30)
            lapels(0xC3C7DA)
            goggles(0x4A4458, glass: 0xA6F27A, lifted: false)
            let glass = art.paint(0x7CF0B0, glows: true), cork = art.paint(0x8A5A34)
            let at = trunk(4.0, -5.0)
            art.ellipse(at, 2.6, 3.0, glass, Z.skirt + 1)
            art.capsule(at + V(0, 3), at + V(0, 4.6), 1.0, 1.0, cork, Z.skirt + 1)
        case .tobias:
            coatSkirt(0xE5B62F, length: 22, open: false)
            buttons(0x6B5420, count: 4, forward: 6.4)
            beard(0xC4C0C9, length: 1.3)
            // Sou'wester.
            let oil = art.paint(0xE5B62F)
            art.ellipse(head(-0.8, 6.8), 8.0, 5.0, oil, Z.hat)
            art.capsule(head(-11.0, 2.0), head(-4.0, 6.0), 1.4, 1.8, oil, Z.hat)
            art.capsule(head(-4.0, 5.8), head(9.6, 6.0), 1.6, 1.2, oil, Z.hat)
            if held { rod(0x6E4A30, length: 34, tip: 0xC9C4DA) }
        case .vesper:
            cape(0x382A55, lining: 0x9A34AC, length: 34)
            topHat(0x2E2444, band: 0xA740C2)
            let shirt = art.paint(0xF2F0FA), tie = art.paint(0x9B3BB5)
            art.polygon([trunk(22.6, 1.4), trunk(21.8, 6.8), trunk(12.5, 4.0)], shirt, Z.torsoTrim, facing: V(0.2, 0.1))
            art.ellipse(trunk(21.6, 4.4), 2.0, 1.5, tie, Z.torsoTrim + 1)
            buttons(0xF2D27A, count: 2, forward: 4.8)
        case .kato:
            hardHat(0xFF8A1E)
            let vest = art.paint(0xF07418), tape = art.paint(0xF4F6C0, flat: true)
            art.polygon([trunk(23.0, -5.4), trunk(22.0, 2.0), trunk(14.5, 3.6), trunk(6.4, 4.4), trunk(6.4, -6.0)],
                        vest, Z.torsoTrim, round: 0.5)
            art.seam(trunk(11.0, -8), trunk(11.0, 8), tape, Z.torsoTrim)
            art.seam(trunk(12.0, -8), trunk(12.0, 8), tape, Z.torsoTrim)
            belt(0x5A3C2A, buckle: 0xC9C4DA)
            beard(0x241A18)
            let pouch = art.paint(0x6E4427)
            art.ellipse(trunk(2.4, -6.4), 3.4, 4.0, pouch, Z.torsoTrim)
        case .nova:
            coatSkirt(0x2A2F6B, length: 31)
            let star = art.paint(0xFFE58A, glows: true)
            for (up, forward) in [(19.0, -2.0), (13.0, 4.0), (8.5, -3.0), (16.0, 6.0)] {
                let p = art.project(trunk(up, forward))
                art.dot(Int(p.x), Int(p.y), star, Z.torsoTrim)
            }
            for (x, y) in [(-6.0, -12.0), (-10.0, -24.0), (-3.0, -30.0)] {
                let p = art.project(body.hip + V(x, y * 0.7))
                art.dot(Int(p.x), Int(p.y), star, Z.skirt)
            }
            spectacles(0xF2D27A)
            let streak = art.paint(0xE9E7FF)
            art.capsule(head(1.0, 7.6), head(-4.4, 2.0), 1.2, 0.7, streak, Z.hair)
            // A telescope across the back.
            let brass = art.paint(0xC89438)
            art.capsule(trunk(4, -11), trunk(28, -5), 2.6, 2.0, brass, Z.backItem)
            art.capsule(trunk(26, -5.5), trunk(29, -4.8), 2.9, 2.9, brass, Z.backItem, tone: 1)
        case .wen:
            apron(0x6E9A62, length: 24)
            let shawl = art.paint(0x8FA86E), pin = art.paint(0xE6503A)
            art.polygon([trunk(23.6, -6.4), trunk(23.0, 5.0), trunk(15.0, 2.0), trunk(13.5, -7.6)], shawl, Z.torsoTrim, round: 0.7)
            // A flower in her hair and a pin through the bun.
            art.ellipse(head(-4.0, 9.2), 2.2, 2.2, pin, Z.hat)
            art.seam(head(-10.0, 10.6), head(-1.0, 6.4), dark, Z.hat)
            art.capsule(head(-10.0, 11.0), head(-6.4, 9.4), 0.6, 0.6, art.paint(0xC89438), Z.hat)
            spectacles(0x8A6A3A)
            if held {
                let (at, _) = grip(front: false)
                let wood = art.paint(0x8A5A34)
                art.capsule(at + V(1, 3), V(at.x + 3, 1), 1.0, 1.0, wood, Z.backArm - 1)
                art.capsule(at + V(1, 3), at + V(-3, 4), 1.2, 1.2, wood, Z.backArm - 1)
            }
        case .dex:
            belt(0x6A4A2C, buckle: 0xC9C4DA)
            let band = art.paint(0x3A3446), cup = art.paint(0xFF57B0)
            art.capsule(head(-4.6, -6.6), head(4.2, -7.0), 1.8, 1.8, band, Z.neck + 1)
            art.ellipse(head(-4.4, -8.0), 2.6, 3.0, cup, Z.neck + 1)
            art.ellipse(head(4.4, -8.2), 2.4, 2.8, cup, Z.neck + 1)
            let ink = art.paint(0x3E5B73, flat: true)
            art.seam(body.shoulderF.mixed(body.elbowF, 0.45), body.shoulderF.mixed(body.elbowF, 0.75), ink, Z.frontArm)
            stripe(0xFF57B0, up: 14.0)
            let skinPatch = art.paint(look.skin)
            art.ellipse(body.kneeF + V(1.2, 0.6), 1.8, 1.0, skinPatch, Z.frontLeg + 1)
            if held {
                let wood = art.paint(0xE8C48A)
                for front in [true, false] {
                    let (at, along) = grip(front: front)
                    let direction = (along * 0.5 + V(0.3, 0.75)).unit
                    art.capsule(at - direction * 2, at + direction * 13, 0.85, 0.85, wood, front ? Z.frontItem : Z.backArm + 1)
                }
            }
        case .ysolde:
            belt(0x2A2334, buckle: 0xE6C25A)
            let sash = art.paint(0x35304A)
            art.capsule(body.shoulderB + V(2.5, 0.0), trunk(5.5, 6.0), 1.6, 1.6, sash, Z.torsoTrim)
            let crest = art.paint(0xC9364F)
            art.ellipse(trunk(17.0, 5.2), 1.8, 2.0, crest, Z.torsoTrim)
            coatSkirt(0xE9E7F2, length: 9, open: false)
            if held {
                let steel = art.paint(0xDDE4F7), guard_ = art.paint(0xC89438)
                let (at, along) = grip()
                let direction = (along * 0.75 + V(0.6, 0.18)).unit
                art.ellipse(at + direction * 1.6, 2.0, 2.8, guard_, Z.frontItem)
                art.capsule(at + direction * 2.0, at + direction * 34, 0.62, 0.55, steel, Z.frontItem)
            }
        case .bolt:
            robot()
        case .odile:
            coatSkirt(0x1F3358, length: 28)
            buttons(0xF2C14E, count: 4, forward: 6.0)
            lapels(0x2F4A7A)
            peakedCap(0xF0EEF7, band: 0x1F3358, badge: 0xF2C14E, flat: true)
            let trim = art.paint(0xF2C14E)
            art.ellipse(body.shoulderF + V(0, 3.4), 4.6, 1.7, trim, Z.frontArm + 1)
            if held {
                let (at, along) = grip()
                anchor(at: at + along * 6, size: 1.0, z: Z.frontItem)
            }
        case .pim:
            let vest = art.paint(0xE86F3A), cloth = art.paint(0xC9364F)
            art.polygon([trunk(23.0, -6.0), trunk(22.4, 1.4), trunk(6.6, 3.0), trunk(6.6, -6.4)], vest, Z.torsoTrim, round: 0.55)
            art.capsule(head(-7.0, 4.0), head(5.8, 6.6), 1.9, 1.9, cloth, Z.hat)
            art.capsule(head(-7.4, 4.0), head(-13.0, 2.0) + trail, 1.6, 0.6, cloth, Z.cape)
            art.capsule(head(-7.4, 4.4), head(-11.0, -2.0) + trail * 1.3, 1.5, 0.5, cloth, Z.cape)
            belt(0x6E4427)
            kite(at: trunk(20, -13) + trail * 0.4, size: 1.0, z: Z.cape)
        case .ash:
            coatSkirt(0xB89355, length: 21, open: false)
            stripe(0xF4F06A, up: 11.6)
            belt(0x2A2334, buckle: 0xC9C4DA)
            // A fire helmet with its long back brim and front plate.
            let shell = art.paint(0xD9342B), plate = art.paint(0xF2C14E)
            art.ellipse(head(-0.6, 7.4), 8.2, 6.0, shell, Z.hat)
            art.capsule(head(-10.6, 2.0), head(-3.0, 5.4), 1.4, 2.0, shell, Z.hat)
            art.capsule(head(-3.0, 5.2), head(9.4, 5.6), 1.6, 1.1, shell, Z.hat)
            art.seam(head(-1.6, 8.0), head(-1.0, 13.6), dark, Z.hat)
            art.ellipse(head(4.6, 9.2), 2.2, 2.8, plate, Z.hat + 1, tone: 1)
            let tank = art.paint(0x8C93AB)
            art.capsule(trunk(9, -10.5), trunk(21, -9.5), 3.4, 3.4, tank, Z.backItem)
            if held {
                let (at, along) = grip()
                let hose = art.paint(0x7A6A55), brass = art.paint(0xC89438)
                art.capsule(at - along * 1, at + along * 7, 2.0, 2.0, brass, Z.frontItem)
                art.capsule(at - along * 1, trunk(4, -6), 1.7, 1.7, hose, Z.skirt + 1, tone: -1)
            }
        case .silas:
            bowler(0x363046)
            coatSkirt(0x4C4A64, length: 24)
            lapels(0x66637F)
            let shirt = art.paint(0xEDEAF5), tie = art.paint(0xC9364F)
            art.polygon([trunk(23.0, 1.2), trunk(22.0, 6.0), trunk(14.0, 4.0)], shirt, Z.torsoTrim, facing: V(0.2, 0.1))
            art.capsule(trunk(22.0, 4.2), trunk(15.0, 4.4), 1.1, 0.7, tie, Z.torsoTrim + 1)
            let pin = art.paint(0x55536A, flat: true)
            art.seam(body.hipF + V(1.2, 0), body.kneeF + V(1.2, 0), pin, Z.frontLeg)
            art.seam(body.kneeF + V(1.2, 0), body.ankleF + V(1.2, 0), pin, Z.frontLeg)
            art.capsule(head(5.0, -1.4), head(8.6, -2.8), 1.1, 0.5, skin, Z.face)
            if held {
                let cover = art.paint(0x7A2F35), page = art.paint(0xEFE6CF)
                let (at, _) = grip(front: false)
                art.polygon([at + V(-5, 5), at + V(4, 6), at + V(5, -5), at + V(-4, -6)], cover, Z.backArm + 1, round: 0.3)
                art.seam(at + V(3.4, 5), at + V(4.2, -4.6), page, Z.backArm + 1)
            }
        case .lumen:
            hood(0x1F5560, lining: 0x0E232B)
            coatSkirt(0x1F5560, length: 33)
            let glow = art.paint(0xFFD873, glows: true)
            for up in [9.0, 14.0, 19.0] {
                art.ellipse(trunk(up, 6.2), 1.0, 1.0, glow, Z.torsoTrim)
            }
            belt(0x0E232B, buckle: 0xF2C14E)
            if held {
                let (at, _) = grip(front: false)
                let pole = art.paint(0x6E5A4A), frame = art.paint(0x3A2F2A)
                // Carried over the shoulder, so the light burns behind the hood.
                let top = at + V(-13, 36)
                art.capsule(at + V(4, -11), top, 0.9, 0.9, pole, Z.backArm - 1)
                art.capsule(top, top + V(-6, 0), 0.8, 0.8, pole, Z.backArm - 1)
                lantern(at: top + V(-6.4, -5.8), frame: frame, z: Z.backArm - 1)

            }
        case .warden:
            cape(0x45307A, lining: 0x241A45, length: 40, wide: 1.25)
            coatSkirt(0x3A2B60, length: 33)
            let gold = art.paint(0xF2C14E)
            art.capsule(trunk(5.2, -7), trunk(5.2, 8), 1.7, 1.7, gold, Z.torsoTrim)
            clockFace(at: trunk(15.4, 4.6), radius: 4.6, z: Z.torsoTrim + 1)
            art.ellipse(body.shoulderF + V(-0.4, 2.6), 6.4, 3.4, gold, Z.frontArm + 1)
            art.ellipse(body.shoulderB + V(-0.6, 2.2), 5.8, 3.0, gold, Z.backArm + 1, tone: -1)
            // A white mask and a crown of iron hands.
            let mask = art.paint(0xF1EEF8), iron = art.paint(0x4A4560)
            art.ellipse(head(2.4, -0.2), 5.6, 7.2, mask, Z.hair)
            clockHands(at: head(2.4, -0.2), size: 4.6, z: Z.hair + 1)
            let slit = art.paint(0xFFD873, glows: true)
            art.capsule(head(0.6, 1.4), head(1.8, 1.4), 0.6, 0.6, slit, Z.hair + 1)
            art.capsule(head(4.6, 1.4), head(5.8, 1.4), 0.6, 0.6, slit, Z.hair + 1)
            art.capsule(head(-5.6, 6.2), head(6.0, 7.0), 1.6, 1.6, iron, Z.hat)
            for (x, tip) in [(-5.0, 14.0), (-1.2, 17.0), (2.8, 15.0), (6.0, 12.6)] {
                art.capsule(head(x, 7.0), head(x * 1.15, tip), 1.3, 0.4, gold, Z.hat)
            }
        }
    }

    mutating func hood(_ color: UInt32, lining: UInt32) {
        let outer = art.paint(color), inner = art.paint(lining, flat: true)
        art.ellipse(head(-1.8, 2.6), 9.4, 9.6, outer, Z.backArm - 1)
        art.capsule(head(-7.6, 1.0), head(-11.0, -6.0) + trail, 4.6, 1.6, outer, Z.cape)
        art.ellipse(head(-4.6, 2.0), 5.6, 8.6, outer, Z.hair)
        art.capsule(head(-4.0, 8.0), head(6.4, 8.2), 3.2, 1.8, outer, Z.hair)
        art.capsule(head(6.4, 8.2), head(8.6, 4.8), 1.8, 0.8, outer, Z.hair)
        art.seam(head(-1.0, 6.4), head(7.0, 5.8), inner, Z.face)
        art.seam(head(-1.4, 6.0), head(-1.6, -4.0), inner, Z.face)
        // Eyes that burn in the shadow.
        let glow = art.paint(look.eyes, glows: true)
        for x in [1.8, 5.6] { art.ellipse(head(x, 0.4), 1.2, 1.0, glow, Z.hair + 1) }
    }

    mutating func lantern(at p: V, frame: Int, z: Int) {
        let glow = art.paint(0xFFD873, glows: true)
        art.ellipse(p, 3.4, 4.4, glow, z + 1)
        art.capsule(p + V(-3.4, 4.6), p + V(3.4, 4.6), 1.0, 1.0, frame, z + 1)
        art.capsule(p + V(-2.8, -4.6), p + V(2.8, -4.6), 1.0, 1.0, frame, z + 1)
        art.capsule(p + V(0, 4.6), p + V(0, 6.6), 0.6, 0.6, frame, z + 1)
    }

    mutating func clockFace(at p: V, radius: Double, z: Int) {
        let rim = art.paint(0xF2C14E), face = art.paint(0xF1EEF8, flat: true)
        art.ellipse(p, radius, radius, rim, z)
        art.ellipse(p, radius - 1.3, radius - 1.3, face, z)
        clockHands(at: p, size: radius - 1.2, z: z + 1)
    }

    /// Three seconds short of midnight.
    mutating func clockHands(at p: V, size: Double, z: Int) {
        art.capsule(p, p + V(0, size * 0.95), 0.55, 0.4, dark, z)
        art.capsule(p, p + V(-size * 0.55, size * 0.62), 0.6, 0.5, dark, z)
        art.ellipse(p, 0.8, 0.8, dark, z)
    }

    mutating func anchor(at p: V, size: Double, z: Int) {
        let iron = art.paint(0x5C6480)
        let s = size
        art.capsule(p + V(0, 7 * s), p + V(0, -7 * s), 1.6 * s, 1.6 * s, iron, z)
        art.ellipse(p + V(0, 9 * s), 2.6 * s, 2.6 * s, iron, z)
        art.capsule(p + V(-4 * s, 4 * s), p + V(4 * s, 4 * s), 1.2 * s, 1.2 * s, iron, z)
        art.capsule(p + V(0, -7 * s), p + V(-7 * s, -2 * s), 1.8 * s, 1.0 * s, iron, z)
        art.capsule(p + V(0, -7 * s), p + V(7 * s, -2 * s), 1.8 * s, 1.0 * s, iron, z)
    }

    mutating func kite(at p: V, size: Double, z: Int) {
        let red = art.paint(0xE8483F), yellow = art.paint(0xF4C542), wood = art.paint(0x6E4A30)
        let s = size
        let top = p + V(-1 * s, 13 * s), right = p + V(8 * s, 2 * s), bottom = p + V(0, -12 * s), left = p + V(-9 * s, 1 * s)
        art.polygon([top, right, p], red, z, facing: V(0.3, 0.4), round: 0)
        art.polygon([top, p, left], yellow, z, facing: V(-0.2, 0.4), round: 0)
        art.polygon([left, p, bottom], red, z, facing: V(-0.3, -0.2), round: 0)
        art.polygon([p, right, bottom], yellow, z, facing: V(0.2, -0.2), round: 0)
        art.capsule(top, bottom, 0.55, 0.55, wood, z + 1)
        art.capsule(left, right, 0.55, 0.55, wood, z + 1)
    }

    /// Bolt is built from plates rather than muscle.
    mutating func robot() {
        let steel = art.paint(0x8E9AB5), darkSteel = art.paint(0x4A536F), orange = art.paint(0xF07418)
        let visor = art.paint(0x0E1424, flat: true), light = art.paint(0x62E6FF, glows: true)
        let z = Z.torsoTrim
        // Chassis.
        art.polygon(
            [trunk(24.5, -8.0), trunk(25.0, 7.0), trunk(21.0, 10.0), trunk(7.0, 8.0), trunk(5.0, -6.0), trunk(10.0, -8.8)],
            steel, z, round: 0.8)
        art.seam(trunk(11.0, -9), trunk(11.0, 10), dark, z)
        art.polygon([trunk(20.0, -1.0), trunk(20.0, 8.6), trunk(13.0, 8.0), trunk(13.0, -1.0)], orange, z + 1, round: 0.4)
        art.ellipse(trunk(16.6, 4.0), 2.0, 2.0, light, z + 2)
        for up in [7.4, 9.0] { art.seam(trunk(up, -3), trunk(up, 6), dark, z + 2) }
        // Dome head.
        art.ellipse(head(0.2, 0.6), 8.6, 8.2, steel, Z.hair)
        art.capsule(head(-6.0, -5.0), head(6.4, -5.0), 2.2, 2.2, darkSteel, Z.hair)
        art.capsule(head(-0.4, 0.6), head(7.6, 0.6), 3.2, 3.2, visor, Z.hat)
        let eyeWide = pose.face == .hurt ? 0.5 : 1.6
        art.capsule(head(2.6, 0.8), head(2.6 + eyeWide, 0.8), 1.2, 1.2, light, Z.hat + 1)
        art.capsule(head(6.0, 0.8), head(6.2, 0.8), 1.2, 1.2, light, Z.hat + 1)
        art.capsule(head(-2.0, 8.4), head(-4.4, 14.0) + trail * 0.3, 0.8, 0.6, darkSteel, Z.hat)
        art.ellipse(head(-4.6, 14.8) + trail * 0.3, 1.8, 1.8, orange, Z.hat)
        // Joints.
        for (point, layer) in [(body.elbowF, Z.frontArm), (body.kneeF, Z.frontLeg), (body.elbowB, Z.backArm), (body.kneeB, Z.backLeg)] {
            art.ellipse(point, 3.3, 3.3, darkSteel, layer + 1)
        }
        art.ellipse(body.shoulderF + V(0, 0.6), 6.0, 5.6, orange, Z.frontArm + 1)
        art.ellipse(body.shoulderB, 5.4, 5.0, orange, Z.backArm + 1, tone: -1)
    }
}
