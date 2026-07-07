import Foundation
import FirebaseFirestore

final class FirestoreService {
    static let shared = FirestoreService()
    private init() {}

    /// Lazily accessed so Firebase is not touched before `FirebaseApp.configure()`.
    private var db: Firestore { Firestore.firestore() }

    // MARK: - User

    func fetchUserProfile(uid: String) async throws -> UserProfile? {
        let snapshot = try await FirestorePath.user(uid).getDocument()
        guard snapshot.exists else { return nil }
        return try snapshot.decode(UserProfile.self)
    }

    func createUserProfile(_ profile: UserProfile) async throws {
        try await FirestorePath.user(profile.id).setData(profile.asFirestoreData())
    }

    func updateUserProfile(uid: String, fields: [String: Any]) async throws {
        try await FirestorePath.user(uid).updateData(fields)
    }

    func updateUserStats(uid: String, stats: UserStats) async throws {
        try await FirestorePath.user(uid).updateData([
            "stats": try stats.asFirestoreData()
        ])
    }

    func updateUserPreferences(uid: String, preferences: UserPreferences) async throws {
        try await FirestorePath.user(uid).updateData([
            "preferences": try preferences.asFirestoreData()
        ])
    }

    // MARK: - Sessions

    func listenSessions(uid: String, onChange: @escaping ([WorkSession]) -> Void) -> ListenerRegistration {
        FirestorePath.sessions(uid)
            .order(by: "endTime", descending: true)
            .addSnapshotListener { snapshot, error in
                guard error == nil, let documents = snapshot?.documents else {
                    onChange([])
                    return
                }
                let sessions = documents.compactMap { doc -> WorkSession? in
                    guard let document = try? doc.decode(SessionDocument.self) else { return nil }
                    return WorkSession.from(document)
                }
                onChange(sessions)
            }
    }

    func saveCompletedSession(uid: String, session: WorkSession, stats: UserStats, notification: AppNotification?) async throws {
        let batch = db.batch()
        let sessionDoc = session.toSessionDocument()
        let sessionRef = FirestorePath.session(uid, sessionId: sessionDoc.id)
        batch.setData(try sessionDoc.asFirestoreData(), forDocument: sessionRef)

        let userRef = FirestorePath.user(uid)
        batch.updateData(["stats": try stats.asFirestoreData()], forDocument: userRef)

        let activeRef = FirestorePath.activeSession(uid)
        batch.deleteDocument(activeRef)

        if let notification {
            let notifRef = FirestorePath.notifications(uid).document(notification.id)
            batch.setData(try notification.asFirestoreData(), forDocument: notifRef)
        }

        try await batch.commit()
    }

    // MARK: - Active session

    func saveActiveSession(uid: String, document: ActiveSessionDocument) async throws {
        try await FirestorePath.activeSession(uid).setData(try document.asFirestoreData())
    }

    func fetchActiveSession(uid: String) async throws -> ActiveSessionDocument? {
        let snapshot = try await FirestorePath.activeSession(uid).getDocument()
        guard snapshot.exists else { return nil }
        return try snapshot.decode(ActiveSessionDocument.self)
    }

    func deleteActiveSession(uid: String) async throws {
        try await FirestorePath.activeSession(uid).delete()
    }

    func sessionExists(uid: String, sessionId: String) async throws -> Bool {
        let snapshot = try await FirestorePath.session(uid, sessionId: sessionId).getDocument()
        return snapshot.exists
    }

    // MARK: - Custom categories

    func listenCustomCategories(uid: String, onChange: @escaping ([CustomCategory]) -> Void) -> ListenerRegistration {
        FirestorePath.customCategories(uid)
            .order(by: "createdAt", descending: false)
            .addSnapshotListener { snapshot, error in
                guard error == nil, let documents = snapshot?.documents else {
                    onChange([])
                    return
                }
                let categories = documents.compactMap { doc -> CustomCategory? in
                    guard let document = try? doc.decode(CustomCategoryDocument.self) else { return nil }
                    return document.toCustomCategory()
                }
                onChange(categories)
            }
    }

    func addCustomCategory(uid: String, category: CustomCategory) async throws {
        let document = CustomCategoryDocument.from(category)
        try await FirestorePath.customCategories(uid).document(document.id).setData(try document.asFirestoreData())
    }

    func deleteCustomCategory(uid: String, categoryId: String) async throws {
        try await FirestorePath.customCategories(uid).document(categoryId).delete()
    }

    // MARK: - Notifications

    func listenNotifications(uid: String, onChange: @escaping ([AppNotification]) -> Void) -> ListenerRegistration {
        FirestorePath.notifications(uid)
            .order(by: "createdAt", descending: true)
            .limit(to: 50)
            .addSnapshotListener { snapshot, error in
                guard error == nil, let documents = snapshot?.documents else {
                    onChange([])
                    return
                }
                let notifications = documents.compactMap { doc -> AppNotification? in
                    try? doc.decode(AppNotification.self)
                }
                onChange(notifications)
            }
    }

    func markNotificationRead(uid: String, notificationId: String) async throws {
        try await FirestorePath.notifications(uid).document(notificationId).updateData(["read": true])
    }
}
