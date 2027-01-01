import AfterblowArt
import AfterblowData
import AfterblowEngine
import SpriteKit

extension SKSpriteNode {
    /// Shows a piece at its natural size: two of its pixels to one unit of the layout.
    func show(_ texture: SKTexture) {
        // A sprite's size includes its scale, so it is only set right at a scale of one.
        let scale = (x: xScale, y: yScale)
        setScale(1)
        self.texture = texture
        size = CGSize(width: texture.size().width / 2, height: texture.size().height / 2)
        xScale = scale.x
        yScale = scale.y
    }
}

/// Health, meters, the clock and the big words across the middle. Laid out in units of two
/// pixels of the art.
final class FightHUD: SKNode {
    var reducedMotion = false

    private let textures: Textures
    private let controller: FightController
    private let seat: Seat
    private var area = CGSize(width: 480, height: 234)
    private var sides: [Side] = []
    private let timer = SKSpriteNode()
    private let pause = SKNode()
    private var pauseFrame = CGRect.zero

    private var banners: [(text: String, color: Tint, delay: Int, length: Int)] = []
    private let banner = SKSpriteNode()
    private var bannerAge = 0
    private var bannerLength = 0

    private let cutIn = SKNode()
    private var cutInAge = 0
    private var cutInSide = 0
    private let cutInLength = 52

    private var shownText: [ObjectIdentifier: String] = [:]

    /// The pieces that belong to one fighter.
    @MainActor
    private final class Side {

        let portrait = SKSpriteNode()
        let frame = SKSpriteNode()
        let healthBack = SKSpriteNode()
        let healthTrail = SKSpriteNode()
        let health = SKSpriteNode()
        let surgeBack = SKSpriteNode()
        let surge = SKSpriteNode()
        let echoBack = SKSpriteNode()
        let echo = SKSpriteNode()
        let accent: Tint
        let name = SKSpriteNode()
        let boosts = SKSpriteNode()
        /// What the last power-up does, for a moment.
        let news = SKSpriteNode()
        var newsAge = 0
        let combo = SKSpriteNode()
        var pips: [SKSpriteNode] = []
        var trail: CGFloat = 1
        var trailDelay = 0
        var comboAge = 0
        var comboShown = 0
        var barWidth: CGFloat = 150
        var surgeWidth: CGFloat = 80
        var echoWidth: CGFloat = 50
        var comboHome = CGPoint.zero

        init(accent: Tint) { self.accent = accent }
    }

    init(textures: Textures, controller: FightController, seat: Seat) {
        self.textures = textures
        self.controller = controller
        self.seat = seat
        super.init()
        for side in 0..<2 {
            let fighter = controller.session.match.fighters[side]
            let look = controller.plan.looks[side]
            let pieces = Side(accent: Tint(FighterArt.accent(fighter.spec.id, colors: look.colors)))
            pieces.portrait.show(textures[.portrait(fighter.spec.id, look.colors, size: 60, fierce: false)])
            pieces.portrait.xScale = side == 0 ? 1 : -1
            pieces.healthTrail.texture = textures[.fill(Tint(0xFFF0C0), height: 16)]
            pieces.surge.texture = textures[.fill(Theme.rose, height: 8)]
            pieces.echo.texture = textures[.fill(look.echo.tint, height: 8)]
            let outward = side == 0 ? CGFloat(0) : 1
            for bar in [pieces.healthBack, pieces.healthTrail, pieces.health, pieces.surgeBack, pieces.surge,
                        pieces.echoBack, pieces.echo] {
                // Bars empty towards the middle of the screen.
                bar.anchorPoint = CGPoint(x: outward, y: 0)
                addChild(bar)
            }
            pieces.healthTrail.zPosition = 0.1
            pieces.health.zPosition = 0.2
            pieces.surge.zPosition = 0.1
            pieces.echo.zPosition = 0.1
            pieces.portrait.zPosition = 0.2
            addChild(pieces.frame)
            addChild(pieces.portrait)
            pieces.name.anchorPoint = CGPoint(x: outward, y: 0)
            pieces.boosts.anchorPoint = CGPoint(x: outward, y: 0)
            pieces.news.anchorPoint = CGPoint(x: outward, y: 0)
            pieces.combo.anchorPoint = CGPoint(x: outward, y: 0.5)
            addChild(pieces.name)
            addChild(pieces.boosts)
            addChild(pieces.news)
            addChild(pieces.combo)
            for _ in 0..<controller.plan.setup.roundsToWin {
                let pip = SKSpriteNode(color: Theme.faint.uiColor, size: CGSize(width: 4, height: 4))
                pip.zRotation = .pi / 4
                pip.isHidden = controller.plan.setup.roundsToWin == 1 || controller.isTraining
                addChild(pip)
                pieces.pips.append(pip)
            }
            let isMine = seat == .end(side), name = fighter.spec.short + (side == 0 && controller.plan.hasStar ? " ★" : "")
            setText(pieces.name, isMine ? "\(name) · You" : name, color: isMine ? Theme.cyan : Theme.ink, outline: true)
            sides.append(pieces)
        }
        addChild(timer)
        timer.anchorPoint = CGPoint(x: 0.5, y: 1)

        let box = SKSpriteNode()
        box.show(textures[.frame(width: 40, height: 32, edge: Theme.edge)])
        let bars = SKSpriteNode(color: Theme.muted.uiColor, size: CGSize(width: 2, height: 8))
        let other = SKSpriteNode(color: Theme.muted.uiColor, size: CGSize(width: 2, height: 8))
        bars.position = CGPoint(x: -2.5, y: 0)
        other.position = CGPoint(x: 2.5, y: 0)
        bars.zPosition = 0.1
        other.zPosition = 0.1
        pause.addChild(box)
        pause.addChild(bars)
        pause.addChild(other)
        addChild(pause)

        banner.zPosition = 5
        banner.isHidden = true
        addChild(banner)
        cutIn.zPosition = 4
        cutIn.isHidden = true
        addChild(cutIn)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard.") }

    // MARK: Layout

    /// `base` is how much of the lower edge belongs to the buttons alone.
    func layout(size: CGSize, insets: FightScene.Insets, base: CGFloat) {
        area = size
        // Whole game pixels, so that nothing sits between two of them.
        let width = size.width.rounded(.down)
        let top = (size.height - max(insets.top, 4)).rounded(.down) - 2
        // Some phones have their camera in one corner. Both bars are the same length all the same.
        let margin = max(insets.left, insets.right, 6)
        for (index, pieces) in sides.enumerated() {
            let direction: CGFloat = index == 0 ? 1 : -1
            let edge = index == 0 ? margin : width - margin
            pieces.portrait.position = CGPoint(x: edge + 16 * direction, y: top - 16)
            pieces.frame.show(textures[.frame(width: 68, height: 68, edge: pieces.accent)])
            pieces.frame.position = pieces.portrait.position
            let start = edge + 35 * direction
            // The bars stop short of the clock.
            let room = abs(size.width / 2 - start) - 22
            pieces.barWidth = min(176, room.rounded(.down))
            pieces.surgeWidth = (pieces.barWidth * 0.55).rounded(.down)
            pieces.echoWidth = (pieces.barWidth * 0.32).rounded(.down)
            for bar in [pieces.healthBack, pieces.healthTrail, pieces.health] {
                bar.position = CGPoint(x: start, y: top - 10)
                bar.size = CGSize(width: pieces.barWidth, height: 8)
            }
            func box(_ node: SKSpriteNode, around width: CGFloat, height: Int, x: CGFloat, y: CGFloat) {
                node.show(textures[.frame(width: Int(width * 2) + 6, height: height * 2 + 6, edge: Theme.edge)])
                node.position = CGPoint(x: x - 1.5 * direction, y: y - 1.5)
            }
            box(pieces.healthBack, around: pieces.barWidth, height: 8, x: start, y: top - 10)
            pieces.surge.position = CGPoint(x: start, y: top - 18)
            pieces.surge.size = CGSize(width: pieces.surgeWidth, height: 4)
            box(pieces.surgeBack, around: pieces.surgeWidth, height: 4, x: start, y: top - 18)
            let echoStart = start + (pieces.surgeWidth + 6) * direction
            pieces.echo.position = CGPoint(x: echoStart, y: top - 18)
            pieces.echo.size = CGSize(width: pieces.echoWidth, height: 4)
            box(pieces.echoBack, around: pieces.echoWidth, height: 4, x: echoStart, y: top - 18)
            pieces.name.position = CGPoint(x: start, y: top - 33)
            pieces.boosts.position = CGPoint(x: start, y: top - 44)
            for (pip, node) in pieces.pips.enumerated() {
                node.position = CGPoint(
                    x: start + (pieces.barWidth - 4 - CGFloat(pip) * 9) * direction, y: top - 27)
            }
            pieces.news.position = CGPoint(x: edge + 2 * direction, y: top - 56)
            pieces.comboHome = CGPoint(x: edge + 4 * direction, y: top - 66)
            pieces.combo.position = pieces.comboHome
        }
        timer.position = CGPoint(x: (size.width / 2).rounded(), y: top)
        pause.position = CGPoint(x: (size.width / 2).rounded(), y: top - 28)
        pauseFrame = CGRect(x: size.width / 2 - 22, y: top - 44, width: 44, height: 32)
        banner.position = CGPoint(x: (size.width / 2).rounded(), y: (base + (size.height - base) * 0.6).rounded())
        cutIn.position = CGPoint(x: 0, y: (base + (size.height - base) * 0.52).rounded())
    }

    func isPauseButton(_ point: CGPoint) -> Bool {
        !pause.isHidden && pauseFrame.contains(point)
    }

    /// Where the pause button is, as long as there is one.
    var pauseTarget: CGRect? { controller.session.isDecided ? nil : pauseFrame }

    // MARK: Words

    /// `size` 2 is that of a name plate, 4 twice as large, 8 for the big words.
    private func setText(_ node: SKSpriteNode, _ text: String, size: Int = 2, color: Tint, outline: Bool = false) {
        let key = "\(text)|\(color.hashValue)"
        let id = ObjectIdentifier(node)
        guard shownText[id] != key else { return }
        shownText[id] = key
        guard !text.isEmpty else {
            node.texture = nil
            node.size = .zero
            return
        }
        node.show(textures[.text(text, size: size, color: color, outline: outline)])
        node.color = .white
    }

    private func announce(_ text: String, color: Tint = Theme.ink, after delay: Int = 0, for length: Int = 60) {
        banners.append((text, color, delay, length))
    }

    // MARK: Events

    func handle(_ events: [FightEvent]) {
        let session = controller.session
        let match = session.match
        for event in events {
            switch event {
            case .roundStart(let round):
                banners = []
                bannerLength = 0
                banner.isHidden = true
                sides.forEach { $0.trail = 1 }
                if session.isTeaching { break }
                if controller.isTraining {
                    announce("TRAINING", color: Theme.cyan)
                } else if round > 1, match.wins == [match.setup.roundsToWin - 1, match.setup.roundsToWin - 1] {
                    announce("FINAL ROUND", color: Theme.gold, for: 80)
                } else {
                    announce("ROUND \(round)", for: 80)
                }
            case .fight:
                if !session.isTeaching { announce("FIGHT!", color: Theme.gold, for: 40) }
            case .knockedOut:
                if !session.isTeaching { announce("K.O.", color: Theme.ember, for: 70) }
            case .timeUp:
                announce("TIME UP", color: Theme.gold, for: 70)
            case .roundEnd(let winner):
                if session.isTeaching { break }
                if let winner {
                    let fighter = match.fighters[winner]
                    if fighter.health >= fighter.maxHealth {
                        announce("PERFECT", color: Theme.cyan, after: 4, for: 50)
                    }
                    if match.winner == nil {
                        announce("\(fighter.spec.short.uppercased()) WINS", after: 4, for: 70)
                    }
                } else {
                    announce("DRAW", color: Theme.muted, after: 4, for: 70)
                }
            case .matchEnd(let winner):
                announce("\(match.fighters[winner].spec.short.uppercased()) WINS", color: Theme.gold, after: 6, for: 90)
            case .surge(let side, let name):
                showCutIn(side: side, move: name)
            case .cinema:
                // The rest is on the stage.
                cutIn.isHidden = true
            case .lunchBox(let side, _):
                if side == seat.side { announce("LUNCH!", color: Theme.gold, for: 40) }
            case .pickupAppeared(let kind):
                announce(kind.title.uppercased(), color: Theme.cyan, for: 50)
            case .pickup(let side, let kind):
                // What it does is told to whoever has it. Of a rival it is enough to know the name.
                let isMine = side == seat.side && !controller.isWatching
                setText(sides[side].news, isMine ? kind.summary : kind.title, color: isMine ? Theme.cyan : Theme.muted, outline: true)
                sides[side].newsAge = 130
            default:
                break
            }
        }
    }

    private func showCutIn(side: Int, move: String) {
        cutIn.removeAllChildren()
        cutInAge = 0
        cutInSide = side
        cutIn.isHidden = false
        let fighter = controller.session.match.fighters[side]
        let colors = controller.plan.looks[side].colors

        let band = SKSpriteNode(color: Theme.night.uiColor.withAlphaComponent(0.82), size: CGSize(width: area.width + 8, height: 46))
        band.anchorPoint = CGPoint(x: 0, y: 0.5)
        band.position = CGPoint(x: -4, y: 0)
        cutIn.addChild(band)
        for offset: CGFloat in [23, -23] {
            let line = SKSpriteNode(color: Tint(FighterArt.accent(fighter.spec.id, colors: colors)).uiColor,
                                    size: CGSize(width: area.width + 8, height: 2))
            line.anchorPoint = CGPoint(x: 0, y: 0.5)
            line.position = CGPoint(x: -4, y: offset)
            line.zPosition = 0.1
            cutIn.addChild(line)
        }
        let portrait = SKSpriteNode()
        portrait.show(textures[.portrait(fighter.spec.id, colors, size: 144, fierce: true)])
        portrait.name = "portrait"
        portrait.zPosition = 0.2
        portrait.xScale = side == 0 ? 1 : -1
        cutIn.addChild(portrait)
        let title = SKSpriteNode()
        title.show(textures[.text(move.uppercased(), size: 4, color: Theme.gold, outline: true)])
        title.name = "title"
        title.zPosition = 0.3
        title.anchorPoint = CGPoint(x: side == 0 ? 0 : 1, y: 0.5)
        cutIn.addChild(title)
        placeCutIn()
    }

    private func placeCutIn() {
        let slide = reducedMotion ? 1 : min(1, CGFloat(cutInAge) / 9)
        let eased = 1 - (1 - slide) * (1 - slide)
        let fromLeft = cutInSide == 0
        let home = fromLeft ? area.width * 0.16 : area.width * 0.84
        let start = fromLeft ? -40 : area.width + 40
        let x = (start + (home - start) * eased).rounded()
        cutIn.childNode(withName: "portrait")?.position = CGPoint(x: x, y: 13)
        cutIn.childNode(withName: "title")?.position = CGPoint(x: x + (fromLeft ? 40 : -40), y: 0)
    }

    // MARK: Time

    func tick() {
        if !cutIn.isHidden {
            cutInAge += 1
            placeCutIn()
            cutIn.alpha = min(1, CGFloat(cutInLength - cutInAge) / 8)
            if cutInAge >= cutInLength { cutIn.isHidden = true }
        }

        if bannerLength > 0 {
            bannerAge += 1
            if bannerAge >= bannerLength {
                bannerLength = 0
                banner.isHidden = true
            } else {
                let pop = reducedMotion ? 0 : max(0, 6 - bannerAge)
                banner.setScale(1 + CGFloat(pop) * 0.12)
                banner.alpha = min(1, CGFloat(bannerLength - bannerAge) / 10)
            }
        }
        if bannerLength == 0, !banners.isEmpty {
            if banners[0].delay > 0 {
                banners[0].delay -= 1
            } else {
                let next = banners.removeFirst()
                // Long words have to fit between the edges of the screen.
                let wide = CGFloat(PixelFont.width(of: next.text)) * 4 + 16 <= area.width
                setText(banner, next.text, size: wide ? 8 : 4, color: next.color, outline: true)
                banner.isHidden = false
                banner.alpha = 1
                banner.setScale(1)
                bannerAge = 0
                bannerLength = next.length
            }
        }

        for pieces in sides {
            if pieces.trailDelay > 0 { pieces.trailDelay -= 1 }
            if pieces.newsAge > 0 { pieces.newsAge -= 1 }
            if pieces.comboAge > 0 {
                pieces.comboAge -= 1
                if pieces.comboAge == 0 { pieces.comboShown = 0 }
            }
        }
    }

    // MARK: Values

    /// Everything a fighter has from power-ups, and what a rival's has done to them.
    private func words(for boosts: Boosts) -> [String] {
        var words: [String] = []
        if boosts.slowed > 0 { words.append("Slow") }
        if boosts.overdrive > 0 { words.append("Power") }
        if boosts.quicksilver > 0 { words.append("Speed") }
        if boosts.bulwark > 0 { words.append("Armor") }
        if boosts.warmth > 0 { words.append("Bun") }
        if boosts.springs > 0 { words.append("Springs") }
        if boosts.thistles > 0 { words.append("Thistles") }
        if boosts.doubleEcho { words.append("Double") }
        if boosts.borrowedEcho { words.append("Borrowed") }
        return words
    }

    func update(_ match: Match) {
        pause.isHidden = controller.session.isDecided
        for (index, pieces) in sides.enumerated() {
            let fighter = match.fighters[index]
            let share = CGFloat(max(0, fighter.health / fighter.maxHealth))
            pieces.health.size.width = (pieces.barWidth * share).rounded(.up)
            pieces.health.texture = textures[.fill(share < 0.25 ? Theme.rose : share < 0.5 ? Theme.gold : Theme.leaf, height: 16)]
            if share > pieces.trail { pieces.trail = share }
            if share < pieces.trail {
                if pieces.trailDelay == 0 { pieces.trail = max(share, pieces.trail - 0.006) }
            }
            if fighter.stance == .hurt || fighter.stance == .launched { pieces.trailDelay = 30 }
            pieces.healthTrail.size.width = (pieces.barWidth * pieces.trail).rounded(.up)

            let surge = CGFloat(fighter.surge / 100)
            pieces.surge.size.width = (pieces.surgeWidth * surge).rounded(.down)
            let surgeFull = fighter.surge >= 100
            pieces.surge.texture = textures[.fill(surgeFull && match.tick / 8 % 2 == 0 ? Theme.gold : Theme.rose, height: 8)]
            let charge = CGFloat(min(1, fighter.charge / 100))
            pieces.echo.size.width = (pieces.echoWidth * charge).rounded(.down)
            let echoReady = match.canEcho(index)
            pieces.echo.texture = textures[.fill(echoReady && match.tick / 8 % 2 == 0 ? Theme.ink : controller.plan.looks[index].echo.tint, height: 8)]

            setText(pieces.boosts, words(for: fighter.boosts).joined(separator: " · "), color: Theme.gold, outline: true)
            pieces.news.isHidden = pieces.newsAge == 0
            pieces.news.alpha = min(1, CGFloat(pieces.newsAge) / 15)

            for (pip, node) in pieces.pips.enumerated() {
                node.color = (pip < match.wins[index] ? Theme.gold : Theme.faint).uiColor
            }

            // Hits taken in a row count for the other side.
            let taken = match.fighters[1 - index].comboHits
            if taken >= 2, taken != pieces.comboShown {
                pieces.comboShown = taken
                pieces.comboAge = 70
                setText(pieces.combo, "\(taken) HITS", size: 4, color: Theme.gold, outline: true)
            }
            pieces.combo.isHidden = pieces.comboAge == 0
            pieces.combo.alpha = min(1, CGFloat(pieces.comboAge) / 15)
        }
        let seconds = match.secondsLeft.map { "\($0)" } ?? "--"
        setText(timer, seconds, size: 4, color: (match.secondsLeft ?? 99) <= 10 ? Theme.rose : Theme.ink, outline: true)
    }
}
