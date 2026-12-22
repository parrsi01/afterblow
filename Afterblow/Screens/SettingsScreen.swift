import AfterblowData
import AfterblowStore
import SwiftUI

struct SettingsScreen: View {
    @EnvironmentObject private var model: AppModel
    @State private var isConfirmingReset = false

    private var settings: GameSettings { model.profile.settings }

    var body: some View {
        ZStack {
            Backdrop(stage: .clockworks, dim: 0.72)
            VStack(alignment: .leading, spacing: 8) {
                MenuBar(title: "Settings", back: { model.go(.title, .back) })
                GeometryReader { proxy in
                    ScrollView(.vertical, showsIndicators: false) {
                        // Side by side where there is room, one under the other where not.
                        if proxy.size.width >= 650 {
                            HStack(alignment: .top, spacing: 16) {
                                VStack(alignment: .leading, spacing: 7) { feel }
                                    .frame(maxWidth: 330)
                                VStack(alignment: .leading, spacing: 10) { information }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        } else {
                            VStack(alignment: .leading, spacing: 7) {
                                feel
                                VStack(alignment: .leading, spacing: 10) { information }
                                    .padding(.top, 10)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .alert(isPresented: $isConfirmingReset) {
            Alert(
                title: Text("Erase your progress?"),
                message: Text("Story chapters, records and daily scores are removed. Settings stay."),
                primaryButton: .destructive(Text("Erase")) { model.resetProgress() },
                secondaryButton: .cancel())
        }
    }

    @ViewBuilder
    private var feel: some View {
        toggle("Sound effects", \.sound)
        toggle("Music", \.music)
        toggle("Vibration", \.haptics)
        toggle("Reduced motion", \.reducedMotion)
        ChoiceRow(label: "Buttons", choices: ControlSize.allCases.map { ($0, $0.title) },
                  selection: settings.controlSize, labelWidth: 70) { set(\.controlSize, $0) }
        ChoiceRow(label: "Opacity", choices: [(0.4, "40%"), (0.65, "65%"), (0.85, "85%"), (1.0, "100%")],
                  selection: settings.controlOpacity, labelWidth: 70) { set(\.controlOpacity, $0) }
        ChoiceRow(label: "Story", choices: StoryDifficulty.allCases.map { ($0, $0.title) },
                  selection: settings.storyDifficulty, labelWidth: 70) { set(\.storyDifficulty, $0) }
        if model.gameCenter.isAvailable {
            toggle("Game Center", \.gameCenter)
        }
    }

    @ViewBuilder
    private var information: some View {
        section("Controls") {
            PixelText("Left thumb: walk, jump, crouch. Right thumb: attack.", scale: 1.5, width: textWidth)
            PixelText("Keyboard: arrows or WASD, J light, K heavy, L special, U echo, I surge, Space guard, Esc pause.",
                      scale: 1.5, color: Theme.muted, width: textWidth)
        }
        section("Privacy") {
            PixelText("Afterblow collects nothing and sends nothing. Your progress stays on this device.",
                      scale: 1.5, width: textWidth)
        }
        if model.store.isEnabled {
            section("Premium") { purchases }
        }
        section("Records") {
            PixelText("\(model.profile.wins) won of \(model.profile.matches) · best combo \(model.profile.bestCombo) · echo hits \(model.profile.echoHits)",
                      scale: 1.5, color: Theme.muted, width: textWidth)
            MenuButton(title: "Erase progress", width: 190, height: 32) {
                model.click()
                isConfirmingReset = true
            }
        }
        #if DEBUG
        section("Developer") { developer }
        #endif
    }

    @ViewBuilder
    private var purchases: some View {
        PixelText("Second colors for every fighter at once. A single purchase; nothing that changes a fight.",
                  scale: 1.5, width: textWidth)
        switch model.store.availability {
        case .disabled:
            EmptyView()
        case .loading:
            PixelText("Loading…", scale: 1.5, color: Theme.muted)
        case .failed:
            MenuButton(title: "Store unavailable · Retry", width: 260, height: 32) {
                Task { await model.store.loadProducts() }
            }
        case .ready(let products):
            if model.isPremium {
                PixelText("★ Premium is yours. Thank you.", scale: 2, color: Theme.gold)
            } else if let premium = products.first(where: { $0.id == .premium }) {
                MenuButton(title: "Buy · \(premium.price)", primary: true, width: 220, height: 32) {
                    Task { await model.store.purchase(.premium) }
                }
            }
            MenuButton(title: "Restore purchases", width: 220, height: 32) {
                Task { await model.store.restore() }
            }
        }
        if let notice = model.store.notice {
            PixelText(message(for: notice), scale: 1.5, color: Theme.cyan, width: textWidth)
        }
    }

    private func message(for notice: StoreModel.Notice) -> String {
        switch notice {
        case .purchased: "Purchase complete."
        case .pending: "Waiting for approval."
        case .restored: "Purchases restored."
        case .nothingToRestore: "There was nothing to restore."
        case .failed: "That did not work. You were not charged."
        }
    }

    #if DEBUG
    @ViewBuilder
    private var developer: some View {
        MenuButton(title: "Unlock the story", width: 220, height: 32) {
            model.update {
                $0.completedChapters = Set(Story.chapters.map(\.id))
                $0.seenPrologue = true
            }
        }
        #if targetEnvironment(macCatalyst)
        MenuButton(title: "Next window size", width: 220, height: 32) {
            window = window.next
            window.apply()
        }
        #endif
    }

    #if targetEnvironment(macCatalyst)
    @State private var window = MacPreview.requested
    #endif
    #endif

    private let textWidth: CGFloat = 270

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            PixelText(title, scale: 2, color: Theme.gold)
            content()
        }
    }

    private func toggle(_ title: String, _ path: WritableKeyPath<GameSettings, Bool>) -> some View {
        PixelSwitch(title: title, isOn: settings[keyPath: path]) {
            set(path, !settings[keyPath: path])
        }
    }

    private func set<Value>(_ path: WritableKeyPath<GameSettings, Value>, _ value: Value) {
        model.update { $0.settings[keyPath: path] = value }
        model.click()
    }
}
