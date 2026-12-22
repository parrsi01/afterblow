import AfterblowEngine

extension PoseKey {
    /// The fighting stance everything else starts from.
    static func stance(_ style: Stance.Style) -> Pose {
        var p = Pose()
        switch style {
        case .brawler:
            break
        case .heavy:
            p.lean = 10; p.hip = V(-1, 36); p.handF = V(12, -10); p.handB = V(10, -6)
            p.footF = V(13, 3); p.footB = V(-13, 3)
        case .nimble:
            p.lean = 12; p.hip = V(0, 35); p.handF = V(14, -8); p.handB = V(8, -5)
            p.footF = V(14, 3); p.footB = V(-12, 3)
        case .upright:
            p.lean = 2; p.hip = V(0, 38); p.handF = V(10, -13); p.handB = V(1, -18)
            p.footF = V(8, 3); p.footB = V(-7, 3)
        case .fencer:
            p.lean = 3; p.hip = V(-1, 35); p.handF = V(16, -8); p.handB = V(-10, 3); p.elbowBUp = true
            p.footF = V(15, 3); p.footB = V(-13, 3)
        case .elder:
            p.lean = 20; p.hip = V(-2, 35); p.handF = V(12, -11); p.handB = V(9, -12)
            p.head = V(1.5, -1.5); p.footF = V(8, 3); p.footB = V(-8, 3)
        case .robot:
            p.lean = 3; p.hip = V(0, 37); p.handF = V(13, -12); p.handB = V(6, -10)
            p.footF = V(12, 3); p.footB = V(-12, 3)
        case .tall:
            p.lean = 1; p.hip = V(0, 39); p.handF = V(7, -18); p.handB = V(-3, -20)
            p.footF = V(9, 3); p.footB = V(-9, 3)
        }
        return p
    }

    static func style(_ id: FighterID) -> Stance.Style {
        switch id {
        case .bram, .rook, .tobias, .ash, .kato, .odile: .heavy
        case .mika, .pim, .juno: .nimble
        case .vesper, .nova, .ines, .sable: .upright
        case .ysolde: .fencer
        case .wen: .elder
        case .bolt: .robot
        case .warden, .silas, .lumen: .tall
        case .dex: .brawler
        }
    }

    /// The pose for this key, for a fighter who stands a particular way.
    public func pose(for id: FighterID) -> Pose {
        let base = Self.stance(Self.style(id))
        let f = frame
        func key(_ change: (inout Pose) -> Void) -> Pose { base.with(change) }

        switch action {
        case .idle:
            // Breathing: the body sinks and lifts a little.
            let breath = [0.0, 0.5, 1.0, 1.0, 0.5, 0.0][f]
            return key {
                $0.hip.y -= breath * 1.1
                $0.handF.y -= [0.0, 0.0, 0.4, 0.8, 0.6, 0.2][f]
                $0.handB.y += breath * 0.5
                $0.head.y -= [0.0, 0.0, 0.3, 0.5, 0.3, 0.0][f]
                $0.flow = 0.25 + breath * 0.15
            }
        case .walk:
            let angle = Double(f) / 8 * 2 * Double.pi
            let swing = cosine(angle), lift = sine(angle)
            return key {
                $0.footF = V(swing * 11 + 2, 3 + max(0, lift) * 6.5)
                $0.footB = V(-swing * 11 - 2, 3 + max(0, -lift) * 6.5)
                $0.hip.y += abs(lift) * 1.6 - 0.6
                $0.handF.x += -swing * 2.5
                $0.handB.x += swing * 2.5
                $0.flow = 0.6 + abs(swing) * 0.2
            }
        case .crouch:
            return key {
                $0.hip = V(-2, 22); $0.lean = 18; $0.handF = V(13, -5); $0.handB = V(9, -1)
                $0.footF = V(13, 3); $0.footB = V(-12, 3)
            }
        case .guardHigh:
            return key {
                $0.hip = V(-3, 35); $0.lean = -3; $0.handF = V(9, 3); $0.handB = V(9, 7)
                $0.head = V(-1, -1); $0.face = .fierce; $0.footF = V(10, 3); $0.footB = V(-14, 3)
            }
        case .guardLow:
            return key {
                $0.hip = V(-3, 21); $0.lean = 12; $0.handF = V(10, 1); $0.handB = V(9, 5)
                $0.head = V(-1, -1); $0.face = .fierce; $0.footF = V(11, 3); $0.footB = V(-13, 3)
            }
        case .rise:
            return key {
                $0.hip = V(0, f == 0 ? 40 : 42); $0.lean = 4
                $0.footF = f == 0 ? V(7, 6) : V(13, 17); $0.footB = f == 0 ? V(-9, 4) : V(-7, 14)
                $0.handF = V(11, f == 0 ? -12 : 1); $0.handB = V(2, f == 0 ? -12 : 4)
                $0.flow = -0.4; $0.stretch = f == 0 ? 1.06 : 1.0
            }
        case .fall:
            return key {
                $0.hip = V(0, 40); $0.lean = 10
                $0.footF = f == 0 ? V(14, 13) : V(12, 6); $0.footB = f == 0 ? V(-9, 12) : V(-10, 4)
                $0.handF = V(14, 2); $0.handB = V(-6, 6); $0.elbowBUp = true; $0.flow = -0.8
            }
        case .hurt:
            return key {
                $0.hip = V(f == 0 ? -5 : -3, 36); $0.lean = f == 0 ? -22 : -13; $0.head = V(f == 0 ? -3 : -1.5, -1)
                $0.handF = V(f == 0 ? 2 : 6, -15); $0.handB = V(-9, -9); $0.openF = true; $0.openB = true
                $0.face = .hurt; $0.footF = V(9, 3); $0.footB = V(-14, 3); $0.flow = 1.1
            }
        case .hurtLow:
            return key {
                $0.hip = V(-4, 24); $0.lean = -10; $0.head = V(-3, -2); $0.handF = V(8, -12); $0.handB = V(-4, -10)
                $0.face = .hurt; $0.footF = V(12, 3); $0.footB = V(-14, 3)
            }
        case .launched:
            return key {
                $0.hip = V(f == 0 ? -2 : -4, f == 0 ? 36 : 28); $0.lean = f == 0 ? -46 : -76
                $0.head = V(-2, 0); $0.handF = V(f == 0 ? -2 : -12, f == 0 ? 12 : 6); $0.elbowFUp = true
                $0.handB = V(-18, f == 0 ? 2 : -2); $0.openF = true; $0.openB = true
                $0.footF = V(f == 0 ? 20 : 26, f == 0 ? 24 : 30); $0.footB = V(f == 0 ? 4 : 14, f == 0 ? 8 : 20)
                $0.face = .hurt; $0.flow = -0.6
            }
        case .down:
            return key {
                $0.hip = V(2, 7); $0.lean = -88; $0.head = V(-0.5, 0.5); $0.handF = V(-4, -5); $0.handB = V(-12, -3)
                $0.openF = true; $0.openB = true; $0.footF = V(36, 6); $0.footB = V(30, 3); $0.face = .closed
                $0.flow = 0
            }
        case .getUp:
            return f == 0
                ? key {
                    $0.hip = V(-6, 14); $0.lean = 4; $0.handF = V(8, -20); $0.handB = V(-8, -18); $0.openB = true
                    $0.footF = V(14, 3); $0.footB = V(-6, 3); $0.face = .hurt
                }
                : key {
                    $0.hip = V(-4, 27); $0.lean = 24; $0.handF = V(12, -13); $0.handB = V(8, -12)
                    $0.footF = V(13, 3); $0.footB = V(-11, 3)
                }
        case .victory:
            return f == 0
                ? key { $0.hip = V(0, 36); $0.handF = V(8, -12); $0.handB = V(4, -12); $0.face = .happy }
                : key {
                    $0.hip = V(0, f == 1 ? 39 : 38); $0.lean = -3; $0.handF = V(8, 22); $0.elbowFUp = false
                    $0.handB = V(-2, -18); $0.footF = V(9, 3); $0.footB = V(-9, 3); $0.face = .happy
                    $0.flow = f == 1 ? 0.6 : 0.9
                }
        case .defeat:
            return key {
                $0.hip = V(-6, 17); $0.lean = 34; $0.head = V(2, -4); $0.handF = V(8, -22); $0.handB = V(2, -22)
                $0.openF = true; $0.footF = V(8, 3); $0.footB = V(-20, 5); $0.face = .closed; $0.flow = 0
            }

        // MARK: Punches and kicks

        case .jab:
            switch f {
            case 0: return key { $0.handF = V(7, -5); $0.lean -= 2; $0.face = .fierce }
            case 1: return key {
                $0.handF = V(27, -1); $0.lean += 7; $0.hip.x += 4; $0.handB = V(6, -6); $0.face = .fierce
                $0.smear = .frontHand; $0.flow = 0.9
            }
            default: return key { $0.handF = V(17, -5); $0.lean += 2; $0.hip.x += 2 }
            }
        case .cross:
            switch f {
            case 0: return key { $0.handB = V(0, -3); $0.handF = V(12, -4); $0.lean -= 4; $0.face = .fierce }
            case 1: return key {
                $0.handB = V(31, -2); $0.handF = V(6, -9); $0.lean += 13; $0.hip.x += 6; $0.face = .fierce
                $0.footF = V(17, 3); $0.smear = .backHand; $0.flow = 1.0
            }
            default: return key { $0.handB = V(18, -5); $0.lean += 6; $0.hip.x += 3 }
            }
        case .finisher:
            switch f {
            case 0: return key { $0.handF = V(2, -18); $0.handB = V(-8, -10); $0.hip.y -= 6; $0.lean += 6; $0.face = .fierce }
            case 1: return key {
                $0.handF = V(23, 11); $0.handB = V(-12, -12); $0.lean += 10; $0.hip.x += 7; $0.hip.y += 2
                $0.footF = V(19, 3); $0.face = .fierce; $0.smear = .frontHand; $0.flow = 1.2
            }
            default: return key { $0.handF = V(15, 4); $0.lean += 6; $0.hip.x += 4 }
            }
        case .heavy:
            switch f {
            case 0: return key { $0.hip.x -= 3; $0.lean += 4; $0.handF = V(6, -2); $0.handB = V(-4, -6); $0.face = .fierce }
            case 1: return key {
                $0.hip = V(-4, 39); $0.lean = -8; $0.footF = V(11, 24); $0.footB = V(-8, 3); $0.handF = V(8, -4)
                $0.handB = V(-8, -6); $0.face = .fierce
            }
            case 2: return key {
                $0.hip = V(2, 40); $0.lean = -24; $0.head = V(1, -1); $0.footF = V(40, 45); $0.footB = V(-7, 3)
                $0.handF = V(2, -14); $0.handB = V(-12, -4); $0.face = .fierce; $0.smear = .frontFoot; $0.flow = 1.2
                $0.openB = true
            }
            default: return key {
                $0.hip = V(0, 38); $0.lean = -8; $0.footF = V(22, 16); $0.footB = V(-9, 3); $0.handF = V(8, -10)
            }
            }
        case .lowPoke:
            let low = key { $0.hip = V(-2, 21); $0.lean = 20; $0.footF = V(13, 3); $0.footB = V(-12, 3); $0.face = .fierce }
            switch f {
            case 0: return low.with { $0.handF = V(6, -6); $0.handB = V(6, -2) }
            case 1: return low.with { $0.handF = V(27, -9); $0.handB = V(4, -4); $0.hip.x += 4; $0.lean += 6; $0.smear = .frontHand }
            default: return low.with { $0.handF = V(16, -8); $0.handB = V(7, -3) }
            }
        case .sweep:
            switch f {
            case 0: return key { $0.hip = V(-4, 20); $0.lean = 22; $0.handF = V(10, -14); $0.handB = V(-2, -16); $0.face = .fierce }
            case 1: return key {
                $0.hip = V(-6, 13); $0.lean = 30; $0.handF = V(12, -22); $0.handB = V(-6, -18); $0.openB = true
                $0.footF = V(4, 3); $0.footB = V(-20, 4); $0.face = .fierce
            }
            case 2: return key {
                $0.hip = V(-6, 13); $0.lean = -18; $0.handF = V(2, -16); $0.handB = V(-16, -16); $0.openB = true
                $0.footF = V(34, 3); $0.footB = V(-14, 3); $0.face = .fierce; $0.smear = .frontFoot; $0.flow = 1.4
            }
            default: return key {
                $0.hip = V(-5, 19); $0.lean = 10; $0.handF = V(10, -14); $0.footF = V(18, 3); $0.footB = V(-14, 3)
            }
            }
        case .airKnee:
            let air = key { $0.hip = V(0, 40); $0.footB = V(-11, 13); $0.face = .fierce; $0.flow = -0.3 }
            switch f {
            case 0: return air.with { $0.footF = V(6, 20); $0.handF = V(10, -4) }
            case 1: return air.with { $0.footF = V(15, 25); $0.lean = -6; $0.handF = V(4, 4); $0.handB = V(-8, 0) }
            default: return air.with { $0.footF = V(10, 14); $0.handF = V(11, -6) }
            }
        case .airKick:
            let air = key { $0.hip = V(-2, 40); $0.face = .fierce; $0.flow = -0.5 }
            switch f {
            case 0: return air.with { $0.footF = V(6, 24); $0.footB = V(-12, 16); $0.handF = V(8, 2); $0.handB = V(-6, 4) }
            case 1: return air.with { $0.footF = V(16, 22); $0.footB = V(-10, 20); $0.lean = -10; $0.handF = V(6, -4) }
            default: return air.with {
                $0.footF = V(36, 14); $0.footB = V(-6, 24); $0.lean = -28; $0.handF = V(-4, 6); $0.handB = V(-16, 2)
                $0.openB = true; $0.smear = .frontFoot
            }
            }
        case .toss:
            switch f {
            case 0: return key { $0.handF = V(20, -3); $0.handB = V(20, 0); $0.openF = true; $0.openB = true; $0.lean += 4 }
            case 1: return key { $0.handF = V(25, -2); $0.handB = V(24, 1); $0.lean += 10; $0.hip.x += 5; $0.face = .fierce }
            case 2: return key {
                $0.handF = V(2, 24); $0.handB = V(-6, 22); $0.elbowFUp = true; $0.elbowBUp = true; $0.lean = -18
                $0.face = .fierce; $0.hip = V(-2, 36); $0.flow = 1.0
            }
            default: return key { $0.handF = V(24, -14); $0.handB = V(20, -12); $0.lean += 20; $0.hip = V(4, 30); $0.face = .fierce }
            }

        // MARK: Specials

        case .cast:
            switch f {
            case 0: return key { $0.handF = V(0, -12); $0.handB = V(-6, -10); $0.lean -= 6; $0.hip.x -= 2 }
            case 1: return key { $0.handF = V(-8, -8); $0.handB = V(-10, -6); $0.lean -= 10; $0.hip.x -= 4; $0.face = .fierce }
            case 2: return key {
                $0.handF = V(27, -4); $0.handB = V(22, -4); $0.openF = true; $0.openB = true; $0.lean += 13
                $0.hip.x += 5; $0.footF = V(18, 3); $0.face = .fierce; $0.flow = 1.1
            }
            default: return key { $0.handF = V(18, -10); $0.handB = V(8, -10); $0.lean += 6; $0.hip.x += 3 }
            }
        case .overarm:
            switch f {
            case 0: return key { $0.handB = V(-12, 6); $0.elbowBUp = true; $0.handF = V(16, -4); $0.lean -= 8 }
            case 1: return key {
                $0.handB = V(-10, 19); $0.elbowBUp = true; $0.handF = V(18, 2); $0.openF = true; $0.lean -= 16
                $0.hip.x -= 3; $0.face = .fierce
            }
            case 2: return key {
                $0.handB = V(26, 6); $0.handF = V(2, -14); $0.lean += 15; $0.hip.x += 6; $0.footF = V(18, 3)
                $0.openB = true; $0.face = .fierce; $0.smear = .backHand; $0.flow = 1.1
            }
            default: return key { $0.handB = V(20, -14); $0.handF = V(4, -14); $0.lean += 12; $0.hip.x += 4 }
            }
        case .lunge:
            switch f {
            case 0: return key { $0.hip = V(-5, 32); $0.lean = 12; $0.handF = V(4, -6); $0.handB = V(-6, -4); $0.face = .fierce }
            case 1: return key {
                $0.hip = V(-9, 28); $0.lean = 22; $0.handF = V(-2, -4); $0.handB = V(-10, -2); $0.footB = V(-16, 3)
                $0.face = .fierce; $0.stretch = 0.95
            }
            case 2: return key {
                $0.hip = V(8, 29); $0.lean = 34; $0.handF = V(28, -4); $0.handB = V(-12, 4); $0.openB = true
                $0.footF = V(27, 3); $0.footB = V(-21, 6); $0.face = .fierce; $0.smear = .frontHand; $0.flow = 1.7
            }
            default: return key { $0.hip = V(4, 33); $0.lean = 18; $0.handF = V(18, -8); $0.footF = V(20, 3); $0.flow = 0.9 }
            }
        case .uppercut:
            switch f {
            case 0: return key { $0.hip = V(-2, 27); $0.lean = 18; $0.handF = V(8, -18); $0.handB = V(2, -12); $0.face = .fierce }
            case 1: return key {
                $0.hip = V(-2, 23); $0.lean = 24; $0.handF = V(2, -20); $0.handB = V(-4, -14); $0.face = .fierce
                $0.stretch = 0.94
            }
            case 2: return key {
                $0.hip = V(3, 44); $0.lean = -8; $0.handF = V(10, 26); $0.handB = V(-6, -14); $0.footF = V(10, 12)
                $0.footB = V(-7, 5); $0.face = .fierce; $0.smear = .frontHand; $0.stretch = 1.1; $0.flow = -0.9
            }
            default: return key { $0.hip = V(1, 40); $0.handF = V(12, 10); $0.handB = V(-4, -8); $0.footF = V(12, 12); $0.footB = V(-8, 8) }
            }
        case .dive:
            switch f {
            case 0: return key { $0.hip = V(0, 40); $0.lean = -10; $0.footF = V(10, 20); $0.footB = V(-10, 18); $0.handF = V(6, 8) }
            case 1: return key {
                $0.hip = V(0, 42); $0.lean = -24; $0.footF = V(12, 27); $0.footB = V(-4, 25); $0.handF = V(-2, 16)
                $0.handB = V(-12, 12); $0.elbowFUp = true; $0.face = .fierce
            }
            default: return key {
                $0.hip = V(-4, 42); $0.lean = -34; $0.footF = V(29, 13); $0.footB = V(8, 26); $0.handF = V(-6, 10)
                $0.handB = V(-18, 8); $0.elbowFUp = true; $0.openB = true; $0.face = .fierce; $0.smear = .frontFoot
                $0.flow = -1.4
            }
            }
        case .spin:
            switch f {
            case 0: return key {
                $0.hip = V(2, 39); $0.lean = -14; $0.footF = V(38, 34); $0.footB = V(-5, 3); $0.handF = V(-6, -4)
                $0.handB = V(-16, 0); $0.openB = true; $0.face = .fierce; $0.smear = .frontFoot; $0.flow = 1.5
            }
            case 1: return key {
                $0.hip = V(0, 39); $0.lean = 0; $0.footF = V(8, 26); $0.footB = V(-4, 3); $0.handF = V(14, 4)
                $0.handB = V(-14, 4); $0.turned = true; $0.flow = 1.5
            }
            case 2: return key {
                $0.hip = V(2, 39); $0.lean = -14; $0.footF = V(38, 34); $0.footB = V(-5, 3); $0.handF = V(-6, -4)
                $0.handB = V(-16, 0); $0.openB = true; $0.turned = true; $0.face = .fierce; $0.smear = .frontFoot
                $0.flow = 1.5
            }
            default: return key {
                $0.hip = V(0, 37); $0.lean = 4; $0.footF = V(10, 10); $0.footB = V(-8, 3); $0.handF = V(12, 0)
                $0.handB = V(-10, 0); $0.flow = 1.1
            }
            }
        case .rush:
            let rush = key { $0.hip = V(5, 33); $0.lean = 22; $0.footF = V(21, 3); $0.footB = V(-15, 3); $0.face = .fierce; $0.flow = 1.5 }
            switch f {
            case 0: return rush.with { $0.handF = V(28, -3); $0.handB = V(4, -6); $0.smear = .frontHand }
            case 1: return rush.with { $0.handF = V(8, -5); $0.handB = V(30, 3); $0.smear = .backHand }
            case 2: return rush.with { $0.handF = V(26, 8); $0.handB = V(6, -10); $0.hip.y += 2; $0.smear = .frontHand }
            default: return rush.with { $0.handF = V(10, -6); $0.handB = V(2, -4); $0.lean = 12; $0.flow = 0.7 }
            }
        case .aim:
            switch f {
            case 0: return key { $0.handF = V(2, -10); $0.handB = V(-4, -8); $0.lean -= 4; $0.hip.y -= 3 }
            case 1: return key { $0.handF = V(-2, -8); $0.handB = V(-6, -6); $0.lean -= 8; $0.hip.y -= 6; $0.face = .fierce }
            case 2: return key {
                $0.handF = V(25, -3); $0.handB = V(22, -1); $0.lean = 6; $0.hip = V(1, 31); $0.footF = V(18, 3)
                $0.footB = V(-17, 3); $0.openF = true; $0.openB = true; $0.face = .fierce; $0.flow = 1.4
            }
            default: return key { $0.handF = V(17, -9); $0.handB = V(12, -8); $0.lean = 8; $0.hip.y -= 2 }
            }
        case .parry:
            return f == 0
                ? key {
                    $0.hip = V(-4, 35); $0.lean = -5; $0.handF = V(19, 2); $0.handB = V(-6, -10); $0.openF = true
                    $0.footF = V(9, 3); $0.footB = V(-15, 3); $0.face = .fierce; $0.head = V(-0.5, 0)
                }
                : key { $0.hip = V(-2, 36); $0.handF = V(14, -6); $0.handB = V(-2, -8); $0.openF = true }
        case .burst:
            switch f {
            case 0: return key { $0.hip = V(0, 28); $0.lean = 20; $0.handF = V(9, -16); $0.handB = V(3, -14); $0.face = .fierce }
            case 1: return key {
                $0.hip = V(0, 24); $0.lean = 26; $0.handF = V(2, -12); $0.handB = V(-2, -12); $0.head = V(0, -2)
                $0.face = .closed; $0.stretch = 0.94
            }
            case 2: return key {
                $0.hip = V(0, 40); $0.lean = -10; $0.handF = V(17, 19); $0.handB = V(-19, 16); $0.openF = true
                $0.openB = true; $0.footF = V(14, 3); $0.footB = V(-14, 3); $0.face = .fierce; $0.stretch = 1.06
                $0.flow = -0.8
            }
            default: return key { $0.hip = V(0, 37); $0.handF = V(16, 2); $0.handB = V(-12, 0) }
            }
        case .plant:
            switch f {
            case 0: return key { $0.handF = V(6, 10); $0.handB = V(-6, 12); $0.elbowBUp = true; $0.lean -= 8 }
            case 1: return key {
                $0.handF = V(4, 22); $0.handB = V(-4, 21); $0.elbowFUp = true; $0.elbowBUp = true; $0.lean = -10
                $0.face = .fierce
            }
            case 2: return key {
                $0.hip = V(2, 22); $0.lean = 46; $0.handF = V(18, -20); $0.handB = V(16, -20); $0.openF = true
                $0.openB = true; $0.footF = V(17, 3); $0.footB = V(-15, 3); $0.face = .fierce; $0.flow = 1.0
            }
            default: return key { $0.hip = V(0, 30); $0.lean = 24; $0.handF = V(14, -14); $0.handB = V(10, -14) }
            }
        case .grab:
            switch f {
            case 0: return key { $0.handF = V(14, 6); $0.handB = V(10, 8); $0.openF = true; $0.openB = true; $0.lean -= 6 }
            case 1: return key { $0.handF = V(12, 9); $0.handB = V(8, 11); $0.openF = true; $0.openB = true; $0.lean -= 12; $0.face = .fierce }
            case 2: return key {
                $0.hip = V(7, 33); $0.lean = 26; $0.handF = V(26, -2); $0.handB = V(24, 2); $0.footF = V(21, 3)
                $0.face = .fierce; $0.flow = 1.2
            }
            default: return key { $0.hip = V(2, 34); $0.lean = 12; $0.handF = V(16, -6); $0.handB = V(14, -4); $0.face = .fierce }
            }
        case .cheer:
            return f == 0
                ? key { $0.handF = V(6, -4); $0.handB = V(8, -2); $0.lean += 6; $0.face = .closed; $0.hip.y -= 4 }
                : key { $0.handF = V(14, 12); $0.handB = V(-8, 14); $0.openF = true; $0.openB = true; $0.elbowBUp = true; $0.face = .happy; $0.lean = -4 }
        case .vanish:
            return key {
                $0.hip = V(0, 22); $0.lean = 30; $0.handF = V(8, -10); $0.handB = V(4, -8); $0.face = .closed
                $0.stretch = 0.92; $0.flow = -1.2
            }
        }
    }
}

extension Stance {
    /// How a fighter holds themself when nothing is happening.
    public enum Style: Sendable {
        case brawler, heavy, nimble, upright, fencer, elder, robot, tall
    }
}
