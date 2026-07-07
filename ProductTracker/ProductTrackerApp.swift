import SwiftUI
import FirebaseCore

@main
struct ProductTrackerApp: App {
    @State private var authVM: AuthViewModel
    @State private var sessionVM: SessionViewModel
    @State private var appearanceManager = AppearanceManager()

    init() {
        FirebaseApp.configure()
        _authVM = State(initialValue: AuthViewModel())
        _sessionVM = State(initialValue: SessionViewModel())
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(authVM)
                .environment(sessionVM)
                .environment(appearanceManager)
                .preferredColorScheme(appearanceManager.colorScheme)
        }
    }
}
