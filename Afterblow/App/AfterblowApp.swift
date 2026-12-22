import SwiftUI

@main
struct AfterblowApp: App {
    @StateObject private var model = AppModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .preferredColorScheme(.dark)
                .task { await model.start() }
                #if DEBUG && targetEnvironment(macCatalyst)
                .onAppear { MacPreview.requested.apply() }
                #endif
        }
        .onChange(of: scenePhase) { phase in
            switch phase {
            case .active: model.didBecomeActive()
            case .background: model.didEnterBackground()
            default: break
            }
        }
    }
}
