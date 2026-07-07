import Foundation
import FirebaseAuth
import Observation

@Observable
@MainActor
final class AuthViewModel {
    private(set) var userId: String?
    private(set) var userProfile: UserProfile?
    var isLoading = false
    var errorMessage: String?

    var isSignedIn: Bool { userId != nil }

    var displayName: String {
        userProfile?.displayName ?? AuthService.shared.currentDisplayName ?? "User"
    }

    var email: String {
        userProfile?.email ?? AuthService.shared.currentEmail ?? ""
    }

    private let authService = AuthService.shared
    private let firestoreService = FirestoreService.shared
    @ObservationIgnored nonisolated(unsafe) private var authHandle: AuthStateDidChangeListenerHandle?

    init() {
        authHandle = authService.addAuthStateListener { [weak self] uid in
            Task { @MainActor in
                await self?.handleAuthChange(uid: uid)
            }
        }
    }

    deinit {
        if let authHandle {
            authService.removeAuthStateListener(authHandle)
        }
    }

    func signIn(email: String, password: String) async {
        await performAuth {
            _ = try await self.authService.signIn(email: email, password: password)
        }
    }

    func signUp(displayName: String, email: String, password: String) async {
        await performAuth {
            let uid = try await self.authService.signUp(email: email, password: password, displayName: displayName)
            let profile = UserProfile.newUser(id: uid, displayName: displayName, email: email.lowercased())
            try await self.firestoreService.createUserProfile(profile)
        }
    }

    func signOut() {
        do {
            try authService.signOut()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func clearError() {
        errorMessage = nil
    }

    func updateLocalProfile(_ profile: UserProfile) {
        userProfile = profile
    }

    private func handleAuthChange(uid: String?) async {
        userId = uid
        guard let uid else {
            userProfile = nil
            return
        }
        do {
            if let profile = try await firestoreService.fetchUserProfile(uid: uid) {
                userProfile = profile
            } else {
                let profile = UserProfile.newUser(
                    id: uid,
                    displayName: authService.currentDisplayName ?? "User",
                    email: authService.currentEmail ?? ""
                )
                try await firestoreService.createUserProfile(profile)
                userProfile = profile
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func performAuth(_ action: () async throws -> Void) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            try await action()
        } catch {
            errorMessage = friendlyAuthError(error)
        }
    }

    private func friendlyAuthError(_ error: Error) -> String {
        let nsError = error as NSError
        if nsError.domain == AuthErrorDomain,
           let code = AuthErrorCode(rawValue: nsError.code) {
            switch code {
            case .invalidEmail: return "Please enter a valid email address."
            case .wrongPassword, .invalidCredential: return "Incorrect email or password."
            case .emailAlreadyInUse: return "An account with this email already exists."
            case .weakPassword: return "Password must be at least 6 characters."
            case .userNotFound: return "No account found with this email."
            default: return error.localizedDescription
            }
        }
        return error.localizedDescription
    }
}
