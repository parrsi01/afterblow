import AfterblowData
import AfterblowStore
import GameController
import SwiftUI

struct SettingsScreen: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.openURL) private var openURL
    @State private var isConfirmingReset = false

    private var settings: GameSettings { model.profile.settings }

    var body: some View {
        ZStack {
            Backdrop(stage: .clock, dim: 0.72)
            VStack(alignment: .leading, spacing: 8) {
                MenuBar(title: "Settings", back: { model.go(.title, .back) })
                GeometryReader { proxy in
                    ScrollView(.vertical, showsIndicators: false) {
                        // Side by side where there is room, one under the other where not.
                        if proxy.size.width >= 650 {
                            HStack(alignment: .top, spacing: 16) {
                                VStack(alignment: .leading, spacing: 7) { feel }
                                    .frame(maxWidth: 330)
                                VStack(alignment: .leading, spacing: 10) { information(min(400, proxy.size.width - 346)) }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        } else {
                            VStack(alignment: .leading, spacing: 7) {
                                feel
                                VStack(alignment: .leading, spacing: 10) { information(min(400, proxy.size.width)) }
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
                message: Text("Story chapters, records and daily scores are removed. Settings and purchases stay."),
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
    private func information(_ textWidth: CGFloat) -> some View {
        section("Controls") {
            PixelText("Left thumb: walk, jump, crouch. Right thumb: attack.", scale: 1.5, width: textWidth)
            if GCKeyboard.coalesced != nil {
                PixelText("Keyboard: arrows or WASD, J light, K heavy, L special, U echo, I surge, Space guard, Esc pause.",
                          scale: 1.5, color: Theme.muted, width: textWidth)
            }
        }
        section("Privacy") {
            PixelText("Afterblow collects nothing and sends nothing. Your progress stays on this device.",
                      scale: 1.5, width: textWidth)
            HStack(spacing: 7) {
                link("Privacy policy", to: model.configuration.privacyPolicy)
                link("Get help", to: model.configuration.support)
            }
        }
        if model.store.isEnabled {
            section("Shop") { purchases(textWidth) }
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
    private func purchases(_ textWidth: CGFloat) -> some View {
        PixelText("New colors and echoes to wear. Paid once, and nothing that changes a fight.", scale: 1.5, width: textWidth)
        HStack(spacing: 7) {
            MenuButton(title: "Shop", primary: true, centered: true, width: 82, height: 32) { model.openShop() }
            MenuButton(title: "Restore purchases", centered: true, width: 196, height: 32) {
                model.click()
                Task { await model.store.restore() }
            }
            .disabled(model.store.activity != nil)
        }
        switch model.store.notice {
        case .restored: PixelText("Everything you bought is back.", scale: 1.5, color: Theme.leaf, width: textWidth)
        case .nothingToRestore:
            PixelText("This Apple Account has not bought anything here yet.", scale: 1.5, color: Theme.cyan, width: textWidth)
        case .failed: PixelText("That did not work. Try again later.", scale: 1.5, color: Theme.rose, width: textWidth)
        default: EmptyView()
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


    /// Opens a page in the browser.
    @ViewBuilder
    private func link(_ title: String, to address: URL?) -> some View {
        if let address {
            Button {
                model.click()
                openURL(address)
            } label: {
                PixelText(title, scale: 1.5).padding(.horizontal, 10).padding(.vertical, 6)
            }
            .buttonStyle(PixelButtonStyle())
            .accessibilityLabel(title)
            .accessibilityAddTraits(.isLink)
        }
    }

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
