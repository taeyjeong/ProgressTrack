import SwiftUI
import FirebaseCore

@main
struct ProductTrackerApp: App {
    @State private var authService: AuthService
    @State private var appearanceManager = AppearanceManager()

    init() {
        // FirebaseApp.configure() must run before AuthService() touches Auth.auth(),
        // so authService is assigned here rather than via a default property value
        // (default value expressions run before this init body).
        FirebaseApp.configure()
        _authService = State(initialValue: AuthService())
    }

    var body: some Scene {
        WindowGroup {
            AuthGateView()
                .environment(authService)
                .environment(appearanceManager)
                .preferredColorScheme(appearanceManager.colorScheme)
        }
    }
}
