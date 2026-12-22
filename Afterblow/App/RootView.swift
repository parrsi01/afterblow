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

    @ViewBuilder
    private var screen: some View {
        switch model.screen {
        case .title: TitleScreen()
        case .story: StoryScreen()
        case .conversation(let talk): DialogueScreen(conversation: talk)
        case .freestyle: FreestyleScreen()
        case .daily: DailyScreen()
        case .fighters: FightersScreen()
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
        case .fighters: "fighters"
        case .settings: "settings"
        case .versus: "versus"
        case .fight(_, let id): id.uuidString
        }
    }
}
