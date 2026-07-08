import Foundation
import Observation
import FirebaseFirestore

@Observable
final class FirestoreService {
    private let db = Firestore.firestore()

    private(set) var userId: String?
    var sessions: [WorkSession] = []
    var customCategories: [CustomCategory] = []
    var notifications: [AppNotification] = []
    var userProfile: UserProfile?

    private var userListener: ListenerRegistration?
    private var sessionsListener: ListenerRegistration?
    private var categoriesListener: ListenerRegistration?
    private var notificationsListener: ListenerRegistration?

    private func userRef(_ userId: String) -> DocumentReference {
        db.collection("users").document(userId)
    }

    func start(userId: String) {
        stop()
        self.userId = userId
        let ref = userRef(userId)

        userListener = ref.addSnapshotListener { [weak self] snapshot, _ in
            guard let self, let data = snapshot?.data() else { return }
            self.userProfile = UserProfile(id: userId, data: data)
        }

        sessionsListener = ref.collection("sessions")
            .order(by: "startTime", descending: true)
            .addSnapshotListener { [weak self] snapshot, _ in
                guard let self, let docs = snapshot?.documents else { return }
                self.sessions = docs.compactMap { WorkSession(id: $0.documentID, data: $0.data()) }
            }

        categoriesListener = ref.collection("customCategories")
            .addSnapshotListener { [weak self] snapshot, _ in
                guard let self, let docs = snapshot?.documents else { return }
                self.customCategories = docs.compactMap { CustomCategory(data: $0.data()) }
            }

        notificationsListener = ref.collection("notifications")
            .order(by: "createdAt", descending: true)
            .addSnapshotListener { [weak self] snapshot, _ in
                guard let self, let docs = snapshot?.documents else { return }
                self.notifications = docs.compactMap { AppNotification(id: $0.documentID, data: $0.data()) }
            }
    }

    func stop() {
        userListener?.remove()
        sessionsListener?.remove()
        categoriesListener?.remove()
        notificationsListener?.remove()
        userListener = nil
        sessionsListener = nil
        categoriesListener = nil
        notificationsListener = nil

        userId = nil
        sessions = []
        customCategories = []
        notifications = []
        userProfile = nil
    }

    // MARK: - Sessions

    func createSession(_ session: WorkSession) {
        guard let userId else { return }
        userRef(userId).collection("sessions").document(session.id).setData(session.firestoreData)
    }

    func updateSession(_ session: WorkSession) {
        guard let userId else { return }
        userRef(userId).collection("sessions").document(session.id)
            .setData(session.firestoreData, merge: true)
    }

    // MARK: - Custom categories

    func addCustomCategory(_ category: CustomCategory) {
        guard let userId else { return }
        userRef(userId).collection("customCategories").document(category.name)
            .setData(category.firestoreData)
    }

    func removeCustomCategory(named name: String) {
        guard let userId else { return }
        userRef(userId).collection("customCategories").document(name).delete()
    }

    // MARK: - Notifications

    func createNotification(_ notification: AppNotification) {
        guard let userId else { return }
        userRef(userId).collection("notifications").document(notification.id)
            .setData(notification.firestoreData)
    }

    func markNotificationRead(_ id: String) {
        guard let userId else { return }
        userRef(userId).collection("notifications").document(id).updateData(["read": true])
    }

    // MARK: - User stats

    func updateUserStats(streakCount: Int, longestStreak: Int, totalFocusMinutes: Int, lastSessionDate: Date) {
        guard let userId else { return }
        userRef(userId).updateData([
            "streakCount": streakCount,
            "longestStreak": longestStreak,
            "totalFocusMinutes": totalFocusMinutes,
            "lastSessionDate": Timestamp(date: lastSessionDate),
        ])
    }
}
