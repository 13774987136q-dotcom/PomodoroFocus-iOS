import SwiftUI

@main
struct PomodoroFocusApp: App {
    @State private var store = PomodoroStore()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView(store: store)
                .preferredColorScheme(store.settings.appearance.colorScheme)
                .tint(store.mode.accentColor)
                .onChange(of: scenePhase) { _, newPhase in
                    store.handleScenePhase(newPhase)
                }
        }
    }
}
