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
            picture.accessibilityElement().accessibilityLabel(Text(label))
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
    var variant = 0
    var ghost: Tint?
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
            let figure = Pictures.figure(routine.fighter, pose(at: timeline.date), variant: variant, ghost: ghost)
            let left = flipped ? -CGFloat(figure.left) - figure.image.size.width : CGFloat(figure.left)
            Color.clear
                .frame(width: width, height: height)
                .overlay(alignment: .topLeading) {
                    PixelPicture(image: figure.image, pixel: pixel, flipped: flipped)
                        .fixedSize()
                        .offset(x: width / 2 + left * pixel, y: height + CGFloat(figure.top) * pixel)
                }
        }
        .accessibilityHidden(true)
    }

    private func pose(at date: Date) -> PoseKey {
        if model.profile.settings.reducedMotion { return PoseKey(.idle) }
        return routine.pose(at: Int(max(0, date.timeIntervalSince(start)) * 60))
    }
}

extension FighterSpriteView {
    init(fighter: FighterID, scale: CGFloat = 2, variant: Int = 0, flipped: Bool = false) {
        self.init(routine: Routine(fighter), variant: variant, scale: scale, flipped: flipped)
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

/// A fighter's face in a frame of their colour.
struct PortraitFrame: View {
    let fighter: FighterID
    /// 1 is 64 points across.
    var scale: CGFloat = 1
    var selected = false
    var locked = false
    var variant = 0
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
            image: Pictures.portrait(fighter, size: size, expression: expression, variant: variant), pixel: block / displayScale)
            .brightness(locked ? -1 : 0)
            .opacity(locked ? 0.7 : 1)
            .background(Tint(FighterArt.accent(fighter, variant: variant)).color.opacity(locked ? 0.08 : 0.28))
            .background(Theme.night.color)
            .overlay(PixelCorners().stroke((selected ? Theme.gold : Theme.edge).color, lineWidth: selected ? 3 : 1.5))
            .overlay(Group { if locked { PixelText("?", scale: 3, color: Theme.muted) } })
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
            PixelText(label, scale: 1.5, color: Theme.muted)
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
    let choose: (Value) -> Void

    private var current: String {
        choices.first { $0.0 == selection }?.1 ?? ""
    }

    var body: some View {
        HStack(spacing: 6) {
            PixelText(label, scale: 1.5, color: Theme.muted)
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
