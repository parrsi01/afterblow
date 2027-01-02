import AfterblowArt
import AfterblowData
import AfterblowEngine
import SwiftUI

struct TitleScreen: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        GeometryReader { proxy in
            let compact = proxy.size.height < 350
            let narrow = proxy.size.width < 620
            ZStack(alignment: .bottom) {
                LiveBackdrop(stage: .fair, dim: 0.22)
                HStack(alignment: .bottom, spacing: 12) {
                    VStack(alignment: .leading, spacing: compact ? 4 : 7) {
                        Logo(scale: compact ? 4 : 5)
                        PixelText("Your last three seconds fight back.", scale: 1.5, color: Theme.cyan, outline: Theme.night)
                            .padding(.bottom, compact ? 0 : 6)
                        buttons(height: compact ? 32 : proxy.size.height < 390 ? 35 : 38)
                    }
                    Spacer(minLength: 0)
                    if !narrow {
                        fighters(scale: compact ? 2 : 2.5)
                            .padding(.trailing, 14)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, compact ? 6 : 14)
                .frame(maxHeight: .infinity, alignment: .center)
                HStack(spacing: 7) {
                    MenuButton(title: "Locker", centered: true, width: 96, height: 32) { model.go(.locker) }
                    if model.store.isEnabled {
                        // With the shop in the list there is no room left for these at the bottom.
                        MenuButton(title: "Settings", centered: true, width: 112, height: 32) { model.go(.settings) }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, compact ? 8 : 14)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            }
        }
    }

    @ViewBuilder
    private func buttons(height: CGFloat) -> some View {
        let done = model.profile.completedChapters.count
        let half: CGFloat = 118, gap: CGFloat = 7, width = half * 2 + gap
        MenuButton(title: "Story", detail: "\(done)/\(Story.chapters.count)", primary: true, width: width, height: height) {
            model.openStory()
        }
        MenuButton(title: "Freestyle", detail: "1 or 2 players", width: width, height: height) {
            model.go(.freestyle, .confirm)
        }
        MenuButton(title: "Long Night", detail: nightNote, width: width, height: height) {
            model.go(.night, .confirm)
        }
        MenuButton(title: "Daily Bout", detail: dailyNote, width: width, height: height) {
            model.go(.daily, .confirm)
        }
        HStack(spacing: gap) {
            MenuButton(title: "Fighters", width: half, height: height) { model.go(.fighters) }
            if model.store.isEnabled {
                MenuButton(title: "Shop", width: half, height: height) { model.openShop() }
            } else {
                MenuButton(title: "Settings", width: half, height: height) { model.go(.settings) }
            }
        }
    }

    private var nightNote: String {
        if let night = model.profile.night { return "\(night.wins) \(night.wins == 1 ? "win" : "wins")" }
        let best = model.profile.bestNight
        return best == 0 ? "Survival" : "Best \(best)"
    }

    private var dailyNote: String {
        if let best = model.profile.daily[model.today.day] { return "\(best) pts" }
        return "New"
    }

    private static let combination: [Routine.Act] = [
        .stand(112), .move(.light1), .move(.light2), .move(.light3), .stand(84), .move(.heavy), .stand(28), .move(.special),
    ]
    /// Half a second late.
    private static let echo = Date(timeIntervalSinceReferenceDate: 0.5)

    /// The player's favourite, dressed as they like it, with their echo a few steps behind.
    private func fighters(scale: CGFloat) -> some View {
        let fighter = model.favorite, look = model.look(of: fighter)
        let routine = Routine(fighter, Self.combination)
        return ZStack(alignment: .bottom) {
            FighterSpriteView(routine: routine, colors: look.colors, echo: look.echo, scale: scale, start: Self.echo)
                .opacity(0.8)
                .offset(x: -38 * scale)
            FighterSpriteView(routine: routine, colors: look.colors, scale: scale)
        }
    }
}

/// The name, trailing its own echo.
struct Logo: View {
    var scale: CGFloat = 5

    var body: some View {
        ZStack(alignment: .topLeading) {
            PixelText("AFTERBLOW", scale: scale, color: Tint(0x7FE8FF, alpha: 80), shadow: nil)
                .offset(x: -scale * 2.6)
            PixelText("AFTERBLOW", scale: scale, color: Tint(0x7FE8FF, alpha: 150), shadow: nil)
                .offset(x: -scale * 1.3)
            PixelText("AFTERBLOW", scale: scale, color: Theme.ink, shadow: Theme.shadow, outline: Theme.night)
        }
        .padding(.leading, scale * 2.6)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Afterblow")
        .accessibilityAddTraits(.isHeader)
    }
}
