import SwiftUI

struct RootView: View {
    @Environment(AuthViewModel.self) private var authVM
    @Environment(SessionViewModel.self) private var sessionVM
    @Environment(AppearanceManager.self) private var appearanceManager

    var body: some View {
        Group {
            if authVM.isSignedIn {
                ContentView()
            } else {
                AuthView()
            }
        }
        .onChange(of: authVM.userId) { _, uid in
            sessionVM.bindToUser(uid: uid)
        }
        .onChange(of: authVM.userProfile) { _, profile in
            if let profile {
                sessionVM.updateUserProfile(profile)
                appearanceManager.isDarkMode = profile.preferences.darkMode
            }
        }
        .onChange(of: appearanceManager.isDarkMode) { _, isDark in
            syncDarkModePreference(isDark)
        }
        .onAppear {
            sessionVM.bindToUser(uid: authVM.userId)
            if let profile = authVM.userProfile {
                sessionVM.updateUserProfile(profile)
                appearanceManager.isDarkMode = profile.preferences.darkMode
            }
        }
    }

    private func syncDarkModePreference(_ isDark: Bool) {
        guard var profile = authVM.userProfile,
              profile.preferences.darkMode != isDark,
              let uid = authVM.userId else { return }
        profile.preferences.darkMode = isDark
        authVM.updateLocalProfile(profile)
        Task {
            try? await FirestoreService.shared.updateUserPreferences(uid: uid, preferences: profile.preferences)
        }
    }
}

#Preview {
    RootView()
        .environment(AuthViewModel())
        .environment(SessionViewModel())
        .environment(AppearanceManager())
}
