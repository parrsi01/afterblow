import AfterblowArt
import AfterblowData
import AfterblowEngine
import SwiftUI

/// The Long Night: choosing who goes out into it, and what they take along between bouts.
struct NightScreen: View {
    @EnvironmentObject private var model: AppModel
    @State private var fighter = FighterID.juno

    var body: some View {
        GeometryReader { proxy in
            let night = model.profile.night
            ZStack {
                Backdrop(stage: night?.stage ?? .clock, dim: 0.68)
                VStack(alignment: .leading, spacing: 8) {
                    MenuBar(title: "The Long Night", back: { model.go(.title, .back) }) {
                        if night != nil {
                            MenuButton(title: "Give up", centered: true, width: 104, height: 30) {
                                model.click()
                                model.question = Question(
                                    title: "Call it a night?", message: "This night ends here. Your best stays.",
                                    yes: "Give up", no: "Fight on") { model.update { $0.night = nil } }
                            }
                        }
                    }
                    if let night {
                        if night.isChoosing { gifts(night, in: proxy.size) } else { nextBout(night, in: proxy.size) }
                    } else {
                        start(in: proxy.size)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        }
        .onAppear { fighter = model.shownFighter }
    }

    // MARK: Before it starts

    private func start(in size: CGSize) -> some View {
        let tile = min(60, max(42, ((size.height - 72) / 4 - 4).rounded(.down)))
        let room = size.width - 28 - (tile * 5 + 16) - 12
        return HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 4) {
                ForEach(0..<4, id: \.self) { row in
                    HStack(spacing: 4) {
                        ForEach(0..<5, id: \.self) { column in cell(FighterID.allCases[row * 5 + column], tile: tile) }
                    }
                }
            }
            VStack(alignment: .leading, spacing: 9) {
                Matchup(
                    stage: .clock, left: fighter, right: nil, guess: "Everybody", notes: (bestNote, ""),
                    size: CGSize(width: room - 20, height: min(170, max(100, size.height - 236))))
                PixelText("Fight everybody in town with one health bar. After every win you pick one of \(model.has(.nightKit) ? "four" : "three") gifts.",
                          scale: 1.5, width: room - 20)
                MenuButton(title: "Start", primary: true, centered: true, width: min(220, room - 20)) { model.startNight(as: fighter) }
                if model.profile.bestNight > 0 {
                    PixelText("Longest night: \(model.profile.bestNight) in a row", scale: 1.5, color: Theme.gold)
                }
            }
            .padding(10)
            .frame(width: room, alignment: .leading)
            .pixelPanel(opacity: 0.85)
        }
    }

    private var bestNote: String {
        let best = model.profile.bestNight(of: fighter)
        return best == 0 ? "" : "Best \(best)"
    }

    private func cell(_ id: FighterID, tile: CGFloat) -> some View {
        let locked = !model.availableFighters.contains(id)
        return Button {
            guard !locked else { return model.click(.denied) }
            model.click()
            fighter = id
            model.shownFighter = id
        } label: {
            PortraitFrame(fighter: id, scale: tile / 64, selected: fighter == id, locked: locked, colors: model.look(of: id).colors)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(locked ? "Locked fighter" : id.spec.name)
        .accessibilityAddTraits(fighter == id ? .isSelected : [])
    }

    // MARK: Between two bouts

    private func gifts(_ night: LongNight, in size: CGSize) -> some View {
        let count = CGFloat(max(3, night.offer.count)), gap: CGFloat = 10
        let width = min(230, ((size.width - 28 - gap * (count - 1)) / count).rounded(.down))
        // Narrow ones need another line or two for the same words.
        let height: CGFloat = width < 150 ? 156 : 116
        return VStack(spacing: 12) {
            Spacer(minLength: 0)
            PixelText(night.wins == 0 ? "Before you go out, pick one:" : "\(night.wins) in a row. Pick one:", scale: 2, outline: Theme.night)
            HStack(spacing: gap) {
                ForEach(night.offer, id: \.self) { gift in
                    Button {
                        model.click(.confirm)
                        model.update { $0.night?.take(gift) }
                    } label: {
                        VStack(spacing: 8) {
                            PixelText(gift.title, scale: width < 190 ? 1.5 : 2, color: Theme.gold, width: width - 16, alignment: .center)
                            PixelText(gift.note, scale: 1.5, width: width - 24, alignment: .center)
                                .frame(minHeight: 52, alignment: .top)
                        }
                        .padding(8)
                        .frame(width: width, height: height)
                    }
                    .buttonStyle(PixelButtonStyle())
                    .accessibilityLabel("\(gift.title). \(gift.note)")
                    .accessibilityIdentifier("Gift")
                }
            }
            health(night).frame(width: width * count + gap * (count - 1))
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
    }

    private func nextBout(_ night: LongNight, in size: CGSize) -> some View {
        let width = min(520, size.width - 28)
        return VStack(spacing: 10) {
            Spacer(minLength: 0)
            PixelText("Bout \(night.wins + 1)\(night.isKeepersTurn ? " · The Warden" : "")", scale: 2, color: Theme.gold, outline: Theme.night)
            Matchup(
                stage: night.stage, left: night.player, right: night.opponent, notes: (carried(night), "\(night.skill.title) rival"),
                size: CGSize(width: width, height: min(190, max(100, size.height - 190))))
            health(night).frame(width: width)
            MenuButton(title: "Fight!", primary: true, centered: true, width: 190) { model.fightNight() }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
    }

    private func carried(_ night: LongNight) -> String {
        night.gifts.isEmpty ? "Empty-handed" : "\(night.gifts.count) \(night.gifts.count == 1 ? "gift" : "gifts")"
    }

    private func health(_ night: LongNight) -> some View {
        HStack(spacing: 8) {
            PixelText("Health", scale: 1.5, color: Theme.muted)
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Theme.night.color
                    (night.health < 0.25 ? Theme.rose : night.health < 0.5 ? Theme.gold : Theme.leaf).color
                        .frame(width: proxy.size.width * CGFloat(night.health))
                }
            }
            .frame(height: 10)
            .overlay(PixelCorners(step: 2).stroke(Theme.edge.color, lineWidth: 1.5))
            PixelText("\(Int((night.health * 100).rounded()))%", scale: 1.5)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Health \(Int((night.health * 100).rounded())) percent")
    }
}
