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
        // Wrapped at the size it will really be drawn, which may be a little over `scale`.
        let sharp = Sharp.scale(scale, on: displayScale)
        let lines = width.map { PixelFont.wrap(text, width: max(20, Int($0 / sharp) - 3)) }
            ?? text.components(separatedBy: "\n")
        let image = Pictures.text(lines, color: color, shadow: shadow, outline: outline, alignment: alignment)
        Image(uiImage: image)
            .interpolation(.none)
            .resizable()
            .frame(width: image.size.width * sharp, height: image.size.height * sharp)
            .accessibilityElement()
            .accessibilityLabel(Text(text))
    }
}

/// Enlargements that land on whole screen pixels, so that no column comes out wider
/// than its neighbour.
enum Sharp {
    static func scale(_ scale: CGFloat, on display: CGFloat) -> CGFloat {
        max(1, (scale * display).rounded()) / display
    }
}

/// Any pixel picture, enlarged without blur.
struct PixelPicture: View {
    let image: UIImage
    var scale: CGFloat = 2
    var flipped = false

    @Environment(\.displayScale) private var displayScale

    var body: some View {
        let sharp = Sharp.scale(scale, on: displayScale)
        Image(uiImage: image)
            .interpolation(.none)
            .resizable()
            .frame(width: image.size.width * sharp, height: image.size.height * sharp)

            .scaleEffect(x: flipped ? -1 : 1, y: 1)
            .accessibilityHidden(true)
    }
}

/// A fighter breathing, punching or celebrating on a menu.
struct FighterSpriteView: View {
    let fighter: FighterID
    var actions: [PoseKey.Action] = [.idle]
    var variant = 0
    var ghost: Tint?
    var scale: CGFloat = 2
    var flipped = false

    var body: some View {
        TimelineView(.periodic(from: Date(timeIntervalSinceReferenceDate: 0), by: 0.14)) { timeline in
            let key = key(at: timeline.date)
            PixelPicture(image: Pictures.sprite(fighter, key, variant: variant, ghost: ghost), scale: scale, flipped: flipped)
        }
    }

    /// Plays each action in turn; idle lasts longest.
    private func key(at date: Date) -> PoseKey {
        let lengths = actions.map { $0 == .idle ? PoseKey.count($0) * 3 : PoseKey.count($0) + 4 }
        var step = Int(date.timeIntervalSinceReferenceDate / 0.14) % max(1, lengths.reduce(0, +))
        for (action, length) in zip(actions, lengths) {
            if step < length {
                let count = PoseKey.count(action)
                return PoseKey(action, action == .idle ? step % count : min(count - 1, step))
            }
            step -= length
        }
        return PoseKey(.idle)
    }
}

/// A stage filling the screen behind a menu, darkened so words stay readable.
struct Backdrop: View {
    let stage: StageID
    var dim = 0.45

    var body: some View {
        GeometryReader { proxy in
            Image(uiImage: Pictures.backdrop(stage))
                .interpolation(.none)
                .resizable()
                .aspectRatio(contentMode: .fill)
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
    var scale: CGFloat = 1
    var selected = false
    var locked = false
    var variant = 0
    var expression: FaceExpression = .neutral

    var body: some View {
        PixelPicture(image: Pictures.portrait(fighter, expression: expression, variant: variant), scale: scale)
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
    }
}
