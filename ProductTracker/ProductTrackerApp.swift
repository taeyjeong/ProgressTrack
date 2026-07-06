import SwiftUI

@main
struct ProductTrackerApp: App {
    @State private var sessionVM = SessionViewModel()
    @State private var appearanceManager = AppearanceManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(sessionVM)
                .environment(appearanceManager)
                .preferredColorScheme(appearanceManager.colorScheme)
        }
    }
}
