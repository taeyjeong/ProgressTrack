import SwiftUI

struct AuthGateView: View {
    @Environment(AuthService.self) private var authService
    @State private var sessionVM: SessionViewModel?

    var body: some View {
        Group {
            if authService.isSignedIn {
                if let sessionVM {
                    ContentView()
                        .environment(sessionVM)
                } else {
                    ProgressView()
                }
            } else {
                NavigationStack {
                    SignInView()
                }
            }
        }
        .onChange(of: authService.currentUser?.uid, initial: true) { _, uid in
            if let uid {
                let vm = SessionViewModel()
                vm.configure(userId: uid)
                sessionVM = vm
            } else {
                sessionVM?.reset()
                sessionVM = nil
            }
        }
    }
}
