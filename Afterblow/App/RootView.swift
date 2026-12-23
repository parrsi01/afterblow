import SwiftUI

/// Shows the current screen, filling the whole display.
struct RootView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        ZStack {
            Theme.night.color.ignoresSafeArea()
            screen
                .transition(.opacity)
                .id(identity)
                .modifier(Canvas(size: canvas))
        }
        .animation(.easeInOut(duration: 0.22), value: identity)
        .immersive()
        .alert(isPresented: Binding(
            get: { model.storageNotice != nil },
            set: { if !$0 { model.storageNotice = nil } }
        )) {
            Alert(title: Text("Saved game"), message: Text(model.storageNotice ?? ""),
                  dismissButton: .default(Text("OK")))
        }
    }

    private var canvas: CGSize? {
        #if DEBUG
        model.configuration.canvas
        #else
        nil
        #endif
    }

    @ViewBuilder
    private var screen: some View {
        switch model.screen {
        case .title: TitleScreen()
        case .story: StoryScreen()
        case .conversation(let talk): DialogueScreen(conversation: talk)
        case .freestyle: FreestyleScreen()
        case .daily: DailyScreen()
        case .night: NightScreen()
        case .fighters: FightersScreen()
        case .shop(let product, let back): ShopScreen(product: product, back: back)
        case .settings: SettingsScreen()
        case .versus(let plan): VersusScreen(plan: plan)
        case .fight(let plan, _): FightScreen(plan: plan, model: model)

        }
    }

    /// Changes exactly when the screen should be rebuilt and cross-faded.
    private var identity: String {
        switch model.screen {
        case .title: "title"
        case .story: "story"
        case .conversation(let talk): "talk-\(talk.title ?? "")-\(talk.lines.first?.text ?? "")"
        case .freestyle: "freestyle"
        case .daily: "daily"
        case .night: "night"
        case .fighters: "fighters"
        case .shop: "shop"
        case .settings: "settings"
        case .versus: "versus"
        case .fight(_, let id): id.uuidString
        }
    }
}

/// Shows the game as another screen size would, for checking layouts with one simulator.
/// Safe areas are left out: give the size that is left inside them.
private struct Canvas: ViewModifier {
    let size: CGSize?

    func body(content: Content) -> some View {
        if let size {
            GeometryReader { proxy in
                let fit = min(1, proxy.size.width / size.width, proxy.size.height / size.height)
                content
                    .frame(width: size.width, height: size.height)
                    .clipped()
                    .overlay(Rectangle().stroke(Theme.edge.color, lineWidth: 1))
                    .scaleEffect(fit)
                    .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
            }
            .ignoresSafeArea()
        } else {
            content
        }
    }
}
