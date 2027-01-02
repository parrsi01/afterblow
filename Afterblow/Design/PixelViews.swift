import AfterblowArt
import AfterblowEngine
import SwiftUI

/// Words in the game's own lettering.
struct PixelText: View {
    let text: String
    var scale: CGFloat
    var color: Tint
    var shadow: Tint?
    var outline: Tint?
    /// Wraps to this many points; `nil` keeps the text's own lines.
    var width: CGFloat?
    var alignment: PixelFont.Alignment

    @Environment(\.displayScale) private var displayScale

    init(
        _ text: String, scale: CGFloat = 2, color: Tint = Theme.ink, shadow: Tint? = Theme.shadow,
        outline: Tint? = nil, width: CGFloat? = nil, alignment: PixelFont.Alignment = .leading
    ) {
        self.text = text
        self.scale = scale
        self.color = color
        self.shadow = shadow
        self.outline = outline
        self.width = width
        self.alignment = alignment
    }

    var body: some View {
        // Wrapped at the size it will really be drawn, which may be a little off `scale`.
        let letters = Sharp.letters(scale, on: displayScale)
        let lines = width.map { PixelFont.wrap(text, width: max(20, Int($0 / letters.unit) - 3)) }
            ?? text.components(separatedBy: "\n")
        PixelPicture(image: Pictures.text(
            lines, size: letters.size, color: color, shadow: shadow, outline: outline, alignment: alignment), label: text)
    }
}

/// A price exactly as the App Store writes it. The game's lettering knows the usual
/// currencies; any other price is set in the system's type rather than with holes in it.
struct PriceText: View {
    let price: String
    var scale: CGFloat = 2
    var color: Tint = Theme.ink
    var shadow: Tint? = Theme.shadow

    var body: some View {
        if price.allSatisfy(PixelFont.supports) {
            PixelText(price, scale: scale, color: color, shadow: shadow)
        } else {
            Text(price)
                .font(.system(size: 8.5 * scale, weight: .bold, design: .rounded))
                .foregroundColor(color.color)
                .fixedSize()
        }
    }
}

/// Sizes that land on whole screen pixels, so that no column comes out wider than its
/// neighbour. A `scale` is always points for each unit of the game.
enum Sharp {
    /// Points for each pixel of a picture that has `density` of them to a unit.
    static func pixel(_ scale: CGFloat, density: CGFloat = 1, on display: CGFloat) -> CGFloat {
        max(1, (scale * display / density).rounded()) / display
    }

    /// Letters are drawn at the screen's own resolution: how many pixels each one of the
    /// font's gets, and how many points that makes.
    static func letters(_ scale: CGFloat, on display: CGFloat) -> (size: Int, unit: CGFloat) {
        let size = PixelFont.size(near: Double(scale * display))
        return (size, CGFloat(size) / display)
    }
}

/// Any pixel picture, enlarged without blur.
struct PixelPicture: View {
    let image: UIImage
    /// Points for each of its pixels; one pixel of the screen if left out.
    var pixel: CGFloat?
    var flipped = false
    /// What it says, for VoiceOver. A picture without words is left out there.
    var label: String?

    @Environment(\.displayScale) private var displayScale

    var body: some View {
        if let label {
            picture.accessibilityElement().accessibilityLabel(Text(label)).accessibilityAddTraits(.isStaticText)
        } else {
            picture.accessibilityHidden(true)
        }
    }

    private var picture: some View {
        let pixel = pixel ?? 1 / displayScale
        return Image(uiImage: image)
            .interpolation(.none)
            .resizable()
            .frame(width: image.size.width * pixel, height: image.size.height * pixel)
            .scaleEffect(x: flipped ? -1 : 1, y: 1)
    }
}

/// A fighter breathing, punching or celebrating on a menu. Long kicks reach past its frame.
struct FighterSpriteView: View {
    let routine: Routine
    var colors = ColorSet.first
    /// Shows an echo of this kind instead of the fighter.
    var echo: EchoStyle?
    var scale: CGFloat = 2
    var flipped = false
    /// When the routine began; a moment long ago keeps several in step.
    var start = Date(timeIntervalSinceReferenceDate: 0)

    /// Units kept free around a standing fighter.
    static let room = (width: 84.0, height: 108.0)

    @EnvironmentObject private var model: AppModel
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        let pixel = Sharp.pixel(scale, density: ArtScale.density, on: displayScale)
        let width = Self.room.width * ArtScale.density * pixel, height = Self.room.height * ArtScale.density * pixel
        TimelineView(.periodic(from: start, by: 1.0 / 30)) { timeline in
            let figure = Pictures.figure(
                routine.fighter, pose(at: timeline.date), colors: colors, echo: echo, phase: phase(at: timeline.date))
            let left = flipped ? -CGFloat(figure.left) - figure.image.size.width : CGFloat(figure.left)
            Color.clear
                .frame(width: width, height: height)
                .overlay(alignment: .topLeading) {
                    PixelPicture(image: figure.image, pixel: pixel, flipped: flipped)
                        .fixedSize()
                        .offset(x: width / 2 + left * pixel, y: height + CGFloat(figure.top) * pixel)
                }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func pose(at date: Date) -> PoseKey {
        if model.settings.reducedMotion { return PoseKey(.idle) }
        return routine.pose(at: Int(max(0, date.timeIntervalSince(start)) * 60))
    }

    private func phase(at date: Date) -> Int {
        guard let echo, !model.settings.reducedMotion else { return 0 }
        return Int(date.timeIntervalSinceReferenceDate * 15) % echo.phases
    }
}

extension FighterSpriteView {
    init(fighter: FighterID, scale: CGFloat = 2, colors: ColorSet = .first, flipped: Bool = false) {
        self.init(routine: Routine(fighter), colors: colors, scale: scale, flipped: flipped)
    }
}

/// A stage filling the screen behind a menu, darkened so words stay readable.
struct Backdrop: View {
    let stage: StageID
    var dim = 0.45

    @Environment(\.displayScale) private var displayScale

    var body: some View {
        GeometryReader { proxy in
            let image = Pictures.backdrop(stage)
            let fill = max(proxy.size.width / image.size.width, proxy.size.height / image.size.height)
            PixelPicture(image: image, pixel: max(1, (fill * displayScale).rounded(.up)) / displayScale)
                .frame(width: proxy.size.width, height: proxy.size.height, alignment: .bottom)
                .clipped()
                .overlay(Theme.night.color.opacity(dim))
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

extension View {
    /// Puts the night and a shade of something else behind this, and nowhere else: left to itself,
    /// a colour runs on into the edge of the screen that the camera takes, if the view gets there.
    func tile(_ shade: Color = .clear) -> some View {
        background(shade, ignoresSafeAreaEdges: []).background(Theme.night.color, ignoresSafeAreaEdges: [])
    }
}

/// A fighter's face in a frame of their colour.
struct PortraitFrame: View {
    let fighter: FighterID
    /// 1 is 64 points across.
    var scale: CGFloat = 1
    var selected = false
    var locked = false
    var colors = ColorSet.first
    var expression: FaceExpression = .neutral

    @Environment(\.displayScale) private var displayScale

    /// Screen pixels for each of the picture's, and how many of those there are across.
    private var measure: (block: CGFloat, size: Int) {
        let wanted = 64 * scale * displayScale, most = CGFloat(FighterArt.portraitSize)
        let block = max(displayScale >= 3 ? 2 : 1, (wanted * 0.88 / most).rounded(.up))
        return (block, Int(min(most, (wanted / block).rounded())))
    }

    var body: some View {
        let (block, size) = measure
        PixelPicture(
            image: Pictures.portrait(fighter, size: size, expression: expression, colors: colors), pixel: block / displayScale)
            .brightness(locked ? -1 : 0)
            .opacity(locked ? 0.7 : 1)
            .tile(Tint(FighterArt.accent(fighter, colors: colors)).color.opacity(locked ? 0.08 : 0.28))
            .overlay(PixelCorners().stroke((selected ? Theme.gold : Theme.edge).color, lineWidth: selected ? 3 : 1.5))
            .overlay(Group { if locked { PixelText("?", scale: 3, color: Theme.muted) } })
    }
}

/// A fighter in something they could wear: a small face, with a padlock if it is not theirs yet.
struct Swatch: View {
    let fighter: FighterID
    var colors = ColorSet.first
    /// Shows this echo of the face instead.
    var echo: EchoStyle?
    var size: CGFloat = 34
    var isWorn = false
    var isShown = false
    var isOwned = true

    @Environment(\.displayScale) private var displayScale

    var body: some View {
        let block: CGFloat = displayScale >= 3 ? 2 : 1
        let pixels = min(FighterArt.portraitSize, Int((size * displayScale / block).rounded()))
        PixelPicture(image: Pictures.portrait(fighter, size: pixels, colors: colors, echo: echo), pixel: block / displayScale)
            .opacity(isOwned ? 1 : 0.6)
            .tile((echo?.tint ?? Tint(FighterArt.accent(fighter, colors: colors))).color.opacity(echo == nil ? 0.28 : 0.12))
            .overlay(alignment: .bottomTrailing) {
                if !isOwned {
                    PixelText(String(PixelFont.lock), scale: 1, color: Theme.ink, outline: Theme.night).padding(1)
                }
            }
            .overlay(PixelCorners(step: 2).stroke(
                (isShown ? Theme.gold : isWorn ? Theme.leaf : Theme.edge).color, lineWidth: isShown || isWorn ? 2.5 : 1.5))
    }
}

/// A perk, something from the shop or a power-up.
struct ThingPicture: View {
    let thing: Pictures.Thing
    var size: CGFloat = 40
    var isOwned = true

    @Environment(\.displayScale) private var displayScale

    var body: some View {
        let block: CGFloat = displayScale >= 3 ? 2 : 1
        PixelPicture(image: Pictures.thing(thing, size: max(8, Int((size * displayScale / block).rounded()))), pixel: block / displayScale)
            .frame(width: size, height: size)
            .saturation(isOwned ? 1 : 0.25)
            .opacity(isOwned ? 1 : 0.55)
            .overlay(alignment: .bottomTrailing) {
                if !isOwned { PixelText(String(PixelFont.lock), scale: 1.5, color: Theme.ink, outline: Theme.night) }
            }
    }
}

/// A window onto a stage, with everything at the size it has in a fight.
struct StageWindow<Figures: View>: View {
    let stage: StageID
    let size: CGSize
    var scale: CGFloat = 1
    /// Whoever stands there. They are placed with their feet on the floor, from the middle.
    @ViewBuilder let figures: () -> Figures

    @Environment(\.displayScale) private var displayScale

    var body: some View {
        let pixel = Sharp.pixel(scale, density: ArtScale.density, on: displayScale)
        let ground = 10 * scale
        ZStack(alignment: .bottom) {
            PixelPicture(image: Pictures.backdrop(stage), pixel: pixel)
                .fixedSize()
                .offset(y: CGFloat(StageArt.bottomRow - StageArt.floorRow) * pixel - ground)
                .id(stage)
                .transition(.opacity)
            figures()
                .offset(y: -ground)
        }
        .frame(width: size.width, height: size.height, alignment: .bottom)
        .clipShape(PixelCorners())
        .overlay(PixelCorners().stroke(Theme.edge.color, lineWidth: 2))
        // What is cut off would still catch the taps meant for its neighbours.
        .allowsHitTesting(false)
    }
}

/// A fighter with a shadow underneath.
struct StandingFighter: View {
    let routine: Routine
    var colors = ColorSet.first
    var scale: CGFloat = 1
    var flipped = false
    var start = Date(timeIntervalSinceReferenceDate: 0)

    @Environment(\.displayScale) private var displayScale

    var body: some View {
        let pixel = Sharp.pixel(scale, density: ArtScale.density, on: displayScale)
        ZStack(alignment: .bottom) {
            PixelPicture(image: Pictures.shadow(width: 68), pixel: pixel).offset(y: 6 * pixel)
            FighterSpriteView(routine: routine, colors: colors, scale: scale, flipped: flipped, start: start)
        }
    }
}

/// The two who will fight, warming up where they will do it.
struct Matchup: View {
    let stage: StageID
    let left: FighterID
    /// `nil` while it is anybody's guess, and then `guess` stands there instead of a name.
    let right: FighterID?
    var guess = "Random"
    /// A line below each name. Empty for none.
    var notes: (left: String, right: String)
    let size: CGSize

    @EnvironmentObject private var model: AppModel

    /// How far from the middle they stand: just out of reach of each other.
    private var aside: CGFloat { min(56, size.width * 0.16) }

    var body: some View {
        let turns = Routine.turns(left, right ?? left)
        let start = Date(timeIntervalSinceReferenceDate: 0)
        let look = model.look(of: left)
        StageWindow(stage: stage, size: size) {
            ZStack(alignment: .bottom) {
                StandingFighter(routine: turns.first, colors: look.colors, start: start).offset(x: -aside)
                if let right {
                    StandingFighter(
                        routine: turns.second, colors: Look.rival(of: look, isTwin: right == left).colors, flipped: true,
                        start: start.addingTimeInterval(Double(turns.delay) / 60)
                    )
                    .offset(x: aside)
                } else {
                    // On the smallest phones a large one would reach up into the words.
                    PixelText("?", scale: size.width < 260 ? 4 : 6, color: Theme.gold, outline: Theme.night).offset(x: aside, y: -14)
                }
            }
        }
        .overlay(alignment: .topLeading) { caption(left, notes.left, .leading) }
        .overlay(alignment: .topTrailing) { caption(right, notes.right, .trailing) }
        .accessibilityElement(children: .combine)
    }

    private func caption(_ fighter: FighterID?, _ note: String, _ side: HorizontalAlignment) -> some View {
        // The words stay beside the heads. A long name gives way to the short one.
        let room = size.width / 2 - aside - 34
        let full = fighter?.spec.name ?? guess
        let name = CGFloat(PixelFont.width(of: full)) * 1.5 <= room ? full : fighter?.spec.short ?? full
        return VStack(alignment: side, spacing: 1) {
            PixelText(name, scale: 1.5, outline: Theme.night)
            if !note.isEmpty {
                PixelText(note, scale: 1, color: Theme.gold, outline: Theme.night, width: room, alignment: side == .leading ? .leading : .trailing)
            }
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 5)
    }
}

/// The bar at the top of every menu: back, a title, and room for one more control.
struct MenuBar<Trailing: View>: View {
    let title: String
    let back: () -> Void
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        HStack(spacing: 12) {
            Button(action: back) {
                PixelText("◀ Back", scale: 2).padding(.horizontal, 10).padding(.vertical, 5)
            }
            .buttonStyle(PixelButtonStyle())
            .onPad(.back, back)
            .accessibilityLabel("Back")
            PixelText(title, scale: 3, color: Theme.gold)
            Spacer(minLength: 8)
            trailing()
        }
    }
}

extension MenuBar where Trailing == EmptyView {
    init(title: String, back: @escaping () -> Void) {
        self.init(title: title, back: back) { EmptyView() }
    }
}

/// One choice out of a few, side by side.
struct ChoiceRow<Value: Hashable>: View {
    let label: String
    let choices: [(Value, String)]
    let selection: Value
    var labelWidth: CGFloat = 96
    let choose: (Value) -> Void

    var body: some View {
        HStack(spacing: 6) {
            PixelText(label, scale: 1.5, outline: Theme.night)
                .frame(width: labelWidth, alignment: .leading)
            ForEach(choices, id: \.0) { value, title in
                Button {
                    choose(value)
                } label: {
                    PixelText(title, scale: 1.5, color: value == selection ? Theme.night : Theme.ink,
                              shadow: value == selection ? nil : Theme.shadow)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                }
                .buttonStyle(PixelButtonStyle(fill: value == selection ? Theme.gold : Theme.raised))
                .accessibilityLabel("\(label): \(title)")
                .accessibilityAddTraits(value == selection ? .isSelected : [])
            }
        }
    }
}

/// One choice out of several where there is no room to lay them side by side:
/// a tap moves on to the next.
struct CycleRow<Value: Hashable>: View {
    let label: String
    let choices: [(Value, String)]
    let selection: Value
    var labelWidth: CGFloat = 96
    /// Right on a stage instead of on a panel, where words need an edge.
    var isOnStage = false
    let choose: (Value) -> Void

    private var current: String {
        choices.first { $0.0 == selection }?.1 ?? ""
    }

    var body: some View {
        HStack(spacing: 6) {
            PixelText(label, scale: 1.5, color: isOnStage ? Theme.ink : Theme.muted, outline: isOnStage ? Theme.night : nil)
                .frame(width: labelWidth, alignment: .leading)
            Button {
                let index = choices.firstIndex { $0.0 == selection } ?? -1
                choose(choices[(index + 1) % choices.count].0)
            } label: {
                PixelText("\(current) ▶", scale: 1.5)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
            }
            .buttonStyle(PixelButtonStyle())
            .accessibilityLabel("\(label): \(current)")
            .accessibilityHint("Tap to change")
            .accessibilityIdentifier(label)
        }
    }
}

/// An on and off switch drawn like the rest of the game.
struct PixelSwitch: View {
    let title: String
    let isOn: Bool
    let toggle: () -> Void

    var body: some View {
        Button(action: toggle) {
            HStack {
                PixelText(title, scale: 2)
                Spacer()
                PixelText(isOn ? "On" : "Off", scale: 2, color: isOn ? Theme.night : Theme.muted, shadow: nil)
                    .frame(width: 54, height: 24)
                    .background(PixelCorners().fill((isOn ? Theme.leaf : Theme.night).color))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
        }
        .buttonStyle(PixelButtonStyle())
        .accessibilityLabel(title)
        .accessibilityValue(isOn ? "On" : "Off")
        .accessibilityIdentifier(title)
    }
}
