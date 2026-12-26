import AfterblowArt
import AfterblowData
import AfterblowEngine
import SwiftUI

/// People talking: two of them on the stage and their words underneath.
struct DialogueScreen: View {
    let conversation: Conversation
    @EnvironmentObject private var model: AppModel
    @State private var index = 0
    @State private var revealed = 0

    private var line: Line { conversation.lines[min(index, conversation.lines.count - 1)] }

    var body: some View {
        GeometryReader { proxy in
            let boxWidth = min(640, proxy.size.width - 32)
            let textWidth = boxWidth - (line.speaker == nil ? 40 : 110)
            let compact = proxy.size.height < 350
            ZStack {
                LiveBackdrop(stage: conversation.stage, dim: 0.22)
                people(scale: compact ? 1.5 : 2)
                    .padding(.bottom, compact ? 86 : 104)
                    .frame(maxHeight: .infinity, alignment: .bottom)
                VStack(spacing: 0) {
                    header
                    Spacer()
                    box(width: boxWidth, textWidth: textWidth)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
            }
            .contentShape(Rectangle())
            .onTapGesture(perform: advance)
        }
        .task(id: index) { await type() }
        .onPad(.confirm, advance)
        .accessibilityAction(named: "Next") { advance() }
    }

    private var header: some View {
        HStack {
            if let title = conversation.title {
                PixelText(title, scale: 2, color: Theme.gold, outline: Theme.night)
            }
            Spacer()
            Button {
                model.click(.back)
                model.finish(conversation)
            } label: {
                PixelText("Skip ▶", scale: 2).padding(.horizontal, 10).padding(.vertical, 5)
            }
            .buttonStyle(PixelButtonStyle())
            .accessibilityLabel("Skip the conversation")
        }
    }

    private func people(scale: CGFloat) -> some View {
        HStack(alignment: .bottom) {
            if let left = conversation.left {
                FighterSpriteView(fighter: left, scale: scale, colors: model.look(of: left).colors)
                    .brightness(line.speaker == left ? 0 : -0.25)
            }
            Spacer()
            if let right = conversation.right {
                FighterSpriteView(fighter: right, scale: scale, colors: rivalColors, flipped: true)
                    .brightness(line.speaker == right ? 0 : -0.25)
            }
        }
        .padding(.horizontal, 60)
    }

    private func box(width: CGFloat, textWidth: CGFloat) -> some View {
        HStack(alignment: .top, spacing: 12) {
            if let speaker = line.speaker {
                PortraitFrame(fighter: speaker, colors: colors(of: speaker), expression: expression(line.mood))
            }
            VStack(alignment: .leading, spacing: 4) {
                if let speaker = line.speaker {
                    PixelText(speaker.spec.name, scale: 1.5, color: Tint(FighterArt.accent(speaker, colors: colors(of: speaker))))
                }
                TypedText(
                    text: line.text, width: textWidth, revealed: revealed,
                    color: line.speaker == nil ? Theme.cyan : Theme.ink)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            PixelText("▶", scale: 1.5, color: Theme.gold)
                .opacity(revealed >= line.text.count ? 1 : 0)
                .frame(maxHeight: .infinity, alignment: .bottom)
        }
        .padding(12)
        .frame(width: width, height: 90, alignment: .top)
        .pixelPanel(Theme.night, border: Theme.edge, opacity: 0.92)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel((line.speaker?.spec.short).map { "\($0): \(line.text)" } ?? line.text)
        .accessibilityHint("Tap for the next line")
        .accessibilityAddTraits(.isButton)
    }

    /// The one on the left is the player's, and dressed the way the player likes it.
    private func colors(of speaker: FighterID) -> ColorSet {
        speaker == conversation.left ? model.look(of: speaker).colors : .first
    }

    private var rivalColors: ColorSet {
        guard let left = conversation.left else { return .first }
        return Look.rival(of: model.look(of: left), isTwin: left == conversation.right).colors
    }

    private func expression(_ mood: Line.Mood) -> FaceExpression {
        switch mood {
        case .plain: .neutral
        case .fierce: .fierce
        case .hurt: .hurt
        case .glad: .happy
        case .quiet: .closed
        }
    }

    private func type() async {
        revealed = model.settings.reducedMotion ? line.text.count : 0
        while revealed < line.text.count {
            await Task.pause(0.022)
            if Task.isCancelled { return }
            revealed += 1
        }
    }

    private func advance() {
        if revealed < line.text.count {
            revealed = line.text.count
        } else if index + 1 < conversation.lines.count {
            model.sound.play(.select, volume: 0.6)
            index += 1
            revealed = 0
        } else {
            model.click(.confirm)
            model.finish(conversation)
        }
    }
}

/// Wrapped text that appears letter by letter without moving.
struct TypedText: View {
    let text: String
    let width: CGFloat
    let revealed: Int
    var color = Theme.ink
    var scale: CGFloat = 2

    @Environment(\.displayScale) private var displayScale

    var body: some View {
        let letters = Sharp.letters(scale, on: displayScale)
        let lines = PixelFont.wrap(text, width: max(20, Int(width / letters.unit) - 3))
        PixelPicture(image: Pictures.text(
            lines, size: letters.size, color: color, shadow: Theme.shadow, outline: nil, alignment: .leading))
            .mask(Reveal(
                widths: widths(of: lines), lineHeight: CGFloat(PixelFont.lineHeight) * letters.unit, scale: letters.unit))
    }

    /// How much of each line is showing, in font pixels.
    private func widths(of lines: [String]) -> [Int] {
        var left = revealed
        return lines.map { line in
            // The break between two lines stands for the space that was there.
            let shown = max(0, min(line.count, left))
            left -= line.count + 1
            return shown == 0 ? 0 : PixelFont.width(of: String(line.prefix(shown))) + (shown == line.count ? 4 : 2)

        }
    }

    private struct Reveal: Shape {
        let widths: [Int]
        let lineHeight: CGFloat
        let scale: CGFloat

        func path(in rect: CGRect) -> Path {
            var path = Path()
            for (row, width) in widths.enumerated() where width > 0 {
                let bottom = row + 1 == widths.count ? rect.maxY : rect.minY + CGFloat(row + 1) * lineHeight
                let top = rect.minY + CGFloat(row) * lineHeight
                path.addRect(CGRect(x: rect.minX, y: top, width: CGFloat(width) * scale, height: bottom - top))
            }
            return path
        }
    }
}
