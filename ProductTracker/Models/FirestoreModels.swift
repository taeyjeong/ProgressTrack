import Foundation
import FirebaseFirestore
import SwiftUI

// MARK: - User

struct UserStats: Codable, Equatable {
    var currentStreak: Int = 0
    var longestStreak: Int = 0
    var totalSessions: Int = 0
    var totalFocusMinutes: Int = 0
    var lastSessionDate: Date?
}

struct UserPreferences: Codable, Equatable {
    var hiddenBuiltInCategories: [String] = []
    var pomodoroWorkMinutes: Int = 25
    var pomodoroBreakMinutes: Int = 5
    var pomodoroLongBreakMinutes: Int = 15
    var pomodorosUntilLongBreak: Int = 4
    var darkMode: Bool = false
    var dailyFocusGoalMinutes: Int = 120
}

struct UserProfile: Identifiable, Codable, Equatable {
    var id: String
    var displayName: String
    var email: String
    var photoURL: String?
    var createdAt: Date
    var stats: UserStats
    var preferences: UserPreferences

    static func newUser(id: String, displayName: String, email: String) -> UserProfile {
        UserProfile(
            id: id,
            displayName: displayName,
            email: email,
            photoURL: nil,
            createdAt: Date(),
            stats: UserStats(),
            preferences: UserPreferences()
        )
    }
}

// MARK: - Category

struct SessionCategoryRef: Codable, Equatable {
    var type: String
    var key: String
    var displayName: String?
    var colorHex: String?
    var icon: String?

    static func builtin(_ category: SessionCategory) -> SessionCategoryRef {
        SessionCategoryRef(
            type: "builtin",
            key: category.rawValue,
            displayName: category.rawValue,
            colorHex: nil,
            icon: nil
        )
    }

    static func custom(_ category: CustomCategory) -> SessionCategoryRef {
        SessionCategoryRef(
            type: "custom",
            key: category.id,
            displayName: category.name,
            colorHex: category.colorHex,
            icon: category.icon
        )
    }
}

struct CustomCategoryDocument: Identifiable, Codable, Equatable {
    var id: String
    var name: String
    var colorHex: String
    var icon: String
    var createdAt: Date

    func toCustomCategory() -> CustomCategory {
        CustomCategory(id: id, name: name, color: Color(hex: colorHex), icon: icon)
    }

    static func from(_ category: CustomCategory) -> CustomCategoryDocument {
        CustomCategoryDocument(
            id: category.id,
            name: category.name,
            colorHex: category.colorHex,
            icon: category.icon,
            createdAt: Date()
        )
    }
}

// MARK: - Session

struct SessionTaskDocument: Codable, Equatable, Identifiable {
    var id: String
    var title: String
    var completed: Bool
    var completedAt: Date?

    func toSessionTask() -> SessionTask {
        SessionTask(id: UUID(uuidString: id) ?? UUID(), title: title, completed: completed, completedAt: completedAt)
    }

    static func from(_ task: SessionTask) -> SessionTaskDocument {
        SessionTaskDocument(
            id: task.id.uuidString,
            title: task.title,
            completed: task.completed,
            completedAt: task.completedAt
        )
    }
}

struct SessionDocument: Identifiable, Codable, Equatable {
    var id: String
    var name: String
    var category: SessionCategoryRef
    var mode: String
    var customIntervalMinutes: Int?
    var plannedDurationMinutes: Int?
    var startTime: Date
    var endTime: Date?
    var durationMinutes: Int
    var pomodorosCompleted: Int
    var status: String
    var notes: String
    var tasks: [SessionTaskDocument]
    var createdAt: Date
    var updatedAt: Date
}

struct ActiveSessionDocument: Codable, Equatable {
    var session: SessionDocument
    var elapsedSeconds: Int
    var pomodoroPhase: String
    var pomodoroSecondsRemaining: Int
    var pomodorosCompletedThisCycle: Int
    var isPaused: Bool
    var activeWorkMinutes: Int
    var lastTickAt: Date
}

// MARK: - Notification

struct AppNotification: Identifiable, Codable, Equatable {
    var id: String
    var type: String
    var title: String
    var subtitle: String
    var icon: String
    var iconColorHex: String
    var read: Bool
    var relatedSessionId: String?
    var createdAt: Date
}

// MARK: - Firestore paths

enum FirestorePath {
    private static var db: Firestore { Firestore.firestore() }

    static func user(_ uid: String) -> DocumentReference {
        db.collection("users").document(uid)
    }

    static func sessions(_ uid: String) -> CollectionReference {
        user(uid).collection("sessions")
    }

    static func session(_ uid: String, sessionId: String) -> DocumentReference {
        sessions(uid).document(sessionId)
    }

    static func customCategories(_ uid: String) -> CollectionReference {
        user(uid).collection("customCategories")
    }

    static func notifications(_ uid: String) -> CollectionReference {
        user(uid).collection("notifications")
    }

    static func activeSession(_ uid: String) -> DocumentReference {
        user(uid).collection("activeSession").document("current")
    }
}

// MARK: - Mapping helpers

extension SessionMode {
    var firestoreValue: String { rawValue.lowercased() }

    static func fromFirestore(_ value: String) -> SessionMode {
        allCases.first { $0.rawValue.lowercased() == value.lowercased() } ?? .open
    }
}

extension SessionStatus {
    var firestoreValue: String {
        switch self {
        case .inProgress: return "inProgress"
        case .completed: return "completed"
        case .abandoned: return "abandoned"
        }
    }

    static func fromFirestore(_ value: String) -> SessionStatus {
        switch value {
        case "completed": return .completed
        case "abandoned": return .abandoned
        default: return .inProgress
        }
    }
}

extension PomodoroPhase {
    var firestoreValue: String {
        switch self {
        case .work: return "work"
        case .shortBreak: return "shortBreak"
        case .longBreak: return "longBreak"
        }
    }

    static func fromFirestore(_ value: String) -> PomodoroPhase {
        switch value {
        case "shortBreak": return .shortBreak
        case "longBreak": return .longBreak
        default: return .work
        }
    }
}

extension CustomCategory {
    var colorHex: String {
        color.toHex()
    }
}

extension WorkSession {
    func toSessionDocument() -> SessionDocument {
        let categoryRef: SessionCategoryRef
        if category == .other, let customName = customCategoryName, !customName.isEmpty {
            categoryRef = SessionCategoryRef(
                type: "custom",
                key: customCategoryId ?? customName,
                displayName: customName,
                colorHex: customCategoryColor?.toHex(),
                icon: customCategoryIcon
            )
        } else {
            categoryRef = SessionCategoryRef.builtin(category)
        }

        let now = Date()
        return SessionDocument(
            id: id.uuidString,
            name: name,
            category: categoryRef,
            mode: mode.firestoreValue,
            customIntervalMinutes: customIntervalMinutes,
            plannedDurationMinutes: plannedDurationMinutes,
            startTime: startTime,
            endTime: endTime,
            durationMinutes: durationMinutes,
            pomodorosCompleted: pomodorosCompleted,
            status: status.firestoreValue,
            notes: notes,
            tasks: tasks.map(SessionTaskDocument.from),
            createdAt: startTime,
            updatedAt: now
        )
    }

    static func from(_ document: SessionDocument) -> WorkSession {
        let mode = SessionMode.fromFirestore(document.mode)
        let status = SessionStatus.fromFirestore(document.status)

        var category = SessionCategory.other
        var customName: String?
        var customColor: Color?
        var customIcon: String?
        var customId: String?

        if document.category.type == "builtin",
           let builtIn = SessionCategory(rawValue: document.category.key) {
            category = builtIn
        } else {
            category = .other
            customId = document.category.key
            customName = document.category.displayName ?? document.category.key
            if let hex = document.category.colorHex { customColor = Color(hex: hex) }
            customIcon = document.category.icon
        }

        return WorkSession(
            id: UUID(uuidString: document.id) ?? UUID(),
            name: document.name,
            category: category,
            customCategoryId: customId,
            customCategoryName: customName,
            customCategoryColor: customColor,
            customCategoryIcon: customIcon,
            mode: mode,
            customIntervalMinutes: document.customIntervalMinutes,
            plannedDurationMinutes: document.plannedDurationMinutes,
            startTime: document.startTime,
            endTime: document.endTime,
            durationMinutes: document.durationMinutes,
            pomodorosCompleted: document.pomodorosCompleted,
            status: status,
            notes: document.notes,
            tasks: document.tasks.map { $0.toSessionTask() }
        )
    }
}

extension Color {
    func toHex() -> String {
        #if canImport(UIKit)
        let uiColor = UIColor(self)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        uiColor.getRed(&r, green: &g, blue: &b, alpha: &a)
        return String(format: "#%02X%02X%02X", Int(r * 255), Int(g * 255), Int(b * 255))
        #else
        return "#8E8E93"
        #endif
    }
}

extension DocumentSnapshot {
    func decode<T: Decodable>(_ type: T.Type) throws -> T {
        let data = data() ?? [:]
        return try Firestore.Decoder().decode(T.self, from: data)
    }
}

extension Encodable {
    func asFirestoreData() throws -> [String: Any] {
        try Firestore.Encoder().encode(self)
    }
}
