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
                .modifier(Canvas(sizes: canvases))
        }
        .animation(.easeInOut(duration: 0.22), value: identity)
        .immersive()
        .alert(item: $model.question) { $0.alert }
    }

    private var canvases: [CGSize] {
        #if DEBUG
        model.configuration.canvases
        #else
        []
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
        case .locker: LockerScreen()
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
        case .locker: "locker"
        case .shop(let product, _): "shop-\(product?.rawValue ?? "")"
        case .settings: "settings"
        case .versus: "versus"
        case .fight(_, let id): id.uuidString
        }
    }
}

/// Shows the game as another screen size would, for checking layouts with one simulator.
/// Safe areas are left out: give the size that is left inside them.
private struct Canvas: ViewModifier {
    let sizes: [CGSize]
    /// A phone that folds has two.
    @State private var isOpen = false

    func body(content: Content) -> some View {
        if let first = sizes.first, let last = sizes.last {
            let size = isOpen ? last : first
            GeometryReader { proxy in
                let fit = min(1, proxy.size.width / size.width, proxy.size.height / size.height)
                content
                    .frame(width: size.width, height: size.height)
                    .clipped()
                    .overlay(Rectangle().stroke(Theme.edge.color, lineWidth: 1))
                    .scaleEffect(fit)
                    .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
            }
            .overlay(alignment: .topLeading) {
                if sizes.count > 1 {
                    Button { isOpen.toggle(); trylog("fold, open \(isOpen)") } label: { Theme.edge.color.frame(width: 30, height: 24) }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Fold")
                }
            }
            .ignoresSafeArea()
        } else {
            content
        }
    }
}
