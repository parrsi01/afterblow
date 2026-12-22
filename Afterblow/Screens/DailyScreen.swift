import AfterblowArt
import AfterblowData
import AfterblowEngine
import SwiftUI

/// One fight a day, the same for everyone.
struct DailyScreen: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        let bout = model.today
        let best = model.profile.daily[bout.day]
        ZStack {
            Backdrop(stage: bout.stage, dim: 0.62)
            VStack(spacing: 10) {
                MenuBar(title: "Daily Bout", back: { model.go(.title, .back) }) {
                    PixelText(bout.day, scale: 2, color: Theme.muted)
                }
                Spacer(minLength: 0)
                HStack(spacing: 22) {
                    card(bout.player, note: "You")
                    PixelText("VS", scale: 4, color: Theme.ember, outline: Theme.night)
                    card(bout.opponent, note: "\(bout.skill.title) rival")
                }
                PixelText("\(bout.stage.title) · one round of sixty seconds", scale: 1.5, color: Theme.muted)
                HStack(spacing: 18) {
                    score("Today's best", best)
                    score("Best ever", model.profile.daily.values.max())
                }
                HStack(spacing: 10) {
                    MenuButton(title: best == nil ? "Fight!" : "Fight again", primary: true, width: 170) {
                        model.fightDaily()
                    }
                    if model.gameCenter.isSignedIn {
                        MenuButton(title: "Leaderboard", width: 170) { model.gameCenter.showLeaderboards() }
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
    }

    private func card(_ id: FighterID, note: String) -> some View {
        VStack(spacing: 4) {
            PortraitFrame(fighter: id, scale: 1.5)
            PixelText(id.spec.name, scale: 2, outline: Theme.night)
            PixelText(note, scale: 1.5, color: Theme.muted)
        }
        .frame(width: 180)
        .accessibilityElement(children: .combine)
    }

    private func score(_ label: String, _ value: Int?) -> some View {
        VStack(spacing: 2) {
            PixelText(label, scale: 1.5, color: Theme.muted)
            PixelText(value.map(String.init) ?? "—", scale: 3, color: Theme.gold)
        }
        .frame(width: 150)
        .padding(.vertical, 6)
        .pixelPanel()
        .accessibilityElement(children: .combine)
    }
}
