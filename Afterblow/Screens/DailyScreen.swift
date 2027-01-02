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
        GeometryReader { proxy in
            let compact = proxy.size.height < 380
            ZStack {
                Backdrop(stage: bout.stage, dim: 0.62)
                VStack(spacing: compact ? 6 : 10) {
                    MenuBar(title: "Daily Bout", back: { model.go(.title, .back) }) {
                        PixelText(bout.day, scale: 2, outline: Theme.night)
                    }
                    Spacer(minLength: 0)
                    Matchup(
                        stage: bout.stage, left: bout.player, right: bout.opponent, notes: ("You", "\(bout.skill.title) rival"),
                        size: CGSize(width: min(440, proxy.size.width - 32), height: compact ? 122 : 146))
                    // Everybody finds their day.
                    PixelText("\(bout.stage.title) · One round · Mondays are easy, weekends are hard", scale: 1.5, outline: Theme.night,
                              width: proxy.size.width - 32, alignment: .center)
                    HStack(spacing: 18) {
                        score("Today's best", best, compact: compact)
                        score("Best ever", model.profile.daily.values.max(), compact: compact)
                    }
                    HStack(spacing: 10) {
                        MenuButton(title: best == nil ? "Fight!" : "Fight again", primary: true, centered: true, width: 170,
                                   height: compact ? 32 : 38) {
                            model.fightDaily()
                        }
                        if model.gameCenter.isSignedIn {
                            MenuButton(title: "Leaderboard", centered: true, width: 170, height: compact ? 32 : 38) {
                                model.gameCenter.showLeaderboards()
                            }
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, compact ? 6 : 8)
            }
        }
    }

    private func score(_ label: String, _ value: Int?, compact: Bool) -> some View {
        VStack(spacing: 2) {
            PixelText(label, scale: 1.5, color: Theme.muted)
            PixelText(value.map(String.init) ?? "—", scale: compact ? 2 : 3, color: Theme.gold)
        }
        .frame(width: 150)
        .padding(.vertical, compact ? 3 : 6)
        .pixelPanel()
        .accessibilityElement(children: .combine)
    }
}
