import Foundation
import Observation
import FirebaseAuth
import FirebaseFirestore

struct AuthUser {
    var uid: String
    var displayName: String
    var email: String
}

@Observable
final class AuthService {
    var currentUser: AuthUser?
    var errorMessage: String?

    var isSignedIn: Bool { currentUser != nil }

    private var handle: AuthStateDidChangeListenerHandle?

    init() {
        handle = Auth.auth().addStateDidChangeListener { [weak self] _, firebaseUser in
            guard let self else { return }
            if let firebaseUser {
                self.currentUser = AuthUser(
                    uid: firebaseUser.uid,
                    displayName: firebaseUser.displayName ?? "",
                    email: firebaseUser.email ?? ""
                )
            } else {
                self.currentUser = nil
            }
        }
    }

    deinit {
        if let handle {
            Auth.auth().removeStateDidChangeListener(handle)
        }
    }

    @MainActor
    func signUp(displayName: String, email: String, password: String) async {
        errorMessage = nil
        do {
            let result = try await Auth.auth().createUser(withEmail: email, password: password)
            let changeRequest = result.user.createProfileChangeRequest()
            changeRequest.displayName = displayName
            try await changeRequest.commitChanges()
            try await createUserProfile(uid: result.user.uid, displayName: displayName, email: email)
            currentUser = AuthUser(uid: result.user.uid, displayName: displayName, email: email)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    @MainActor
    func signIn(email: String, password: String) async {
        errorMessage = nil
        do {
            try await Auth.auth().signIn(withEmail: email, password: password)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func signOut() {
        errorMessage = nil
        do {
            try Auth.auth().signOut()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func createUserProfile(uid: String, displayName: String, email: String) async throws {
        let defaultPreferences = UserPreferences()
        let data: [String: Any] = [
            "displayName": displayName,
            "email": email,
            "createdAt": Timestamp(date: Date()),
            "streakCount": 0,
            "longestStreak": 0,
            "totalFocusMinutes": 0,
            "preferences": defaultPreferences.firestoreData,
        ]
        try await Firestore.firestore().collection("users").document(uid).setData(data)
    }
}
