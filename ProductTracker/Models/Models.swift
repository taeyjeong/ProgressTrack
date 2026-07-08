import SwiftUI
import FirebaseFirestore

// MARK: - Enums

enum SessionMode: String, CaseIterable, Identifiable {
    case pomodoro = "Pomodoro"
    case custom = "Custom"
    case open = "Open"
    var id: String { rawValue }

    var icon: String {
        switch self {
        case .pomodoro: return "timer"
        case .custom: return "slider.horizontal.3"
        case .open: return "infinity"
        }
    }

    var subtitle: String {
        switch self {
        case .pomodoro: return "25-min focus intervals"
        case .custom: return "Set your own focus interval"
        case .open: return "No focus intervals, set time limit"
        }
    }
}

enum SessionCategory: String, CaseIterable, Identifiable {
    case development = "Development"
    case design = "Design"
    case writing = "Writing"
    case research = "Research"
    case admin = "Admin"
    case other = "Other"
    var id: String { rawValue }

    var color: Color {
        switch self {
        case .development: return Color(hex: "#5856D6")
        case .design:      return Color(hex: "#FF2D55")
        case .writing:     return Color(hex: "#34C759")
        case .research:    return Color(hex: "#FF9500")
        case .admin:       return Color(hex: "#AF52DE")
        case .other:       return Color(hex: "#8E8E93")
        }
    }

    var icon: String {
        switch self {
        case .development: return "chevron.left.forwardslash.chevron.right"
        case .design:      return "paintbrush.fill"
        case .writing:     return "pencil"
        case .research:    return "magnifyingglass"
        case .admin:       return "briefcase.fill"
        case .other:       return "ellipsis.circle.fill"
        }
    }
}

enum SessionStatus: String { case inProgress, completed, abandoned }

enum AnalyticsRange: String, CaseIterable, Identifiable {
    case allTime = "All Time"
    case today = "Today"
    case thisWeek = "This Week"
    var id: String { rawValue }
}

enum PomodoroPhase {
    case work, shortBreak, longBreak

    var label: String {
        switch self {
        case .work:       return "Focus"
        case .shortBreak: return "Short Break"
        case .longBreak:  return "Long Break"
        }
    }

    var color: Color {
        switch self {
        case .work:                return AppColors.primary
        case .shortBreak, .longBreak: return AppColors.success
        }
    }
}

// MARK: - Models

struct CategoryBreakdownItem: Identifiable {
    var id: String { name }
    var name: String
    var color: Color
    var minutes: Int
}

struct CustomCategory: Identifiable, Hashable {
    var id: String { name }
    var name: String
    var color: Color
    var icon: String
    var createdAt: Date = Date()
}

extension CustomCategory {
    var firestoreData: [String: Any] {
        [
            "name": name,
            "colorHex": color.toHexString(),
            "icon": icon,
            "createdAt": Timestamp(date: createdAt),
        ]
    }

    init?(data: [String: Any]) {
        guard
            let name = data["name"] as? String,
            let colorHex = data["colorHex"] as? String,
            let icon = data["icon"] as? String
        else { return nil }
        self.name = name
        self.color = Color(hex: colorHex)
        self.icon = icon
        self.createdAt = (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
    }
}

struct SessionTask: Identifiable, Hashable {
    var id = UUID()
    var title: String
    var completed = false
    var completedAt: Date?
}

extension SessionTask {
    var firestoreData: [String: Any] {
        var data: [String: Any] = ["id": id.uuidString, "title": title, "completed": completed]
        if let completedAt { data["completedAt"] = Timestamp(date: completedAt) }
        return data
    }

    init?(data: [String: Any]) {
        guard
            let idString = data["id"] as? String,
            let id = UUID(uuidString: idString),
            let title = data["title"] as? String
        else { return nil }
        self.id = id
        self.title = title
        self.completed = data["completed"] as? Bool ?? false
        self.completedAt = (data["completedAt"] as? Timestamp)?.dateValue()
    }
}

struct WorkSession: Identifiable {
    var id: String = UUID().uuidString
    var name: String
    var category: SessionCategory
    var customCategoryName: String? = nil
    var customCategoryColor: Color? = nil
    var customCategoryIcon: String? = nil
    var mode: SessionMode
    var customIntervalMinutes: Int? = nil
    var plannedDurationMinutes: Int?
    var startTime: Date
    var endTime: Date?
    var durationMinutes = 0
    var pomodorosCompleted = 0
    var status: SessionStatus = .inProgress
    var notes = ""
    var tasks: [SessionTask] = []
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    var tasksCompleted: Int { tasks.filter { $0.completed }.count }
    var tasksTotal: Int { tasks.count }
    var formattedDuration: String { formatMinutes(durationMinutes) }

    var displayCategoryName: String {
        if category == .other, let custom = customCategoryName, !custom.isEmpty {
            return custom
        }
        return category.rawValue
    }

    var displayColor: Color {
        if category == .other, let color = customCategoryColor { return color }
        return category.color
    }

    var displayIcon: String {
        if category == .other, let icon = customCategoryIcon { return icon }
        return category.icon
    }

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "h:mm a"
        return f
    }()

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "EEE, MMM d"
        return f
    }()

    var dateText: String { Self.dateFormatter.string(from: startTime) }

    var timeRangeText: String {
        let start = Self.timeFormatter.string(from: startTime)
        guard let endTime else { return start }
        return "\(start) – \(Self.timeFormatter.string(from: endTime))"
    }

    var dateTimeSummary: String { "\(dateText) · \(timeRangeText)" }
}

// MARK: - Firestore Bridge

extension WorkSession {
    var firestoreData: [String: Any] {
        let isCustom = category == .other && customCategoryName != nil
        var data: [String: Any] = [
            "name": name,
            "categoryKey": isCustom ? (customCategoryName ?? category.rawValue) : category.rawValue,
            "isCustomCategory": isCustom,
            "mode": mode.rawValue,
            "startTime": Timestamp(date: startTime),
            "durationMinutes": durationMinutes,
            "pomodorosCompleted": pomodorosCompleted,
            "status": status.rawValue,
            "notes": notes,
            "tasks": tasks.map { $0.firestoreData },
            "createdAt": Timestamp(date: createdAt),
            "updatedAt": Timestamp(date: Date()),
        ]
        if let endTime { data["endTime"] = Timestamp(date: endTime) }
        if let customIntervalMinutes { data["customIntervalMinutes"] = customIntervalMinutes }
        if let plannedDurationMinutes { data["plannedDurationMinutes"] = plannedDurationMinutes }
        if isCustom, let hex = customCategoryColor?.toHexString() { data["customCategoryColorHex"] = hex }
        if isCustom, let icon = customCategoryIcon { data["customCategoryIcon"] = icon }
        return data
    }

    init?(id: String, data: [String: Any]) {
        guard
            let name = data["name"] as? String,
            let categoryKey = data["categoryKey"] as? String,
            let modeRaw = data["mode"] as? String,
            let mode = SessionMode(rawValue: modeRaw),
            let startTime = (data["startTime"] as? Timestamp)?.dateValue(),
            let statusRaw = data["status"] as? String,
            let status = SessionStatus(rawValue: statusRaw)
        else { return nil }

        let isCustom = data["isCustomCategory"] as? Bool ?? false
        self.id = id
        self.name = name
        self.category = isCustom ? .other : (SessionCategory(rawValue: categoryKey) ?? .other)
        self.customCategoryName = isCustom ? categoryKey : nil
        self.customCategoryColor = (data["customCategoryColorHex"] as? String).map { Color(hex: $0) }
        self.customCategoryIcon = data["customCategoryIcon"] as? String
        self.mode = mode
        self.customIntervalMinutes = data["customIntervalMinutes"] as? Int
        self.plannedDurationMinutes = data["plannedDurationMinutes"] as? Int
        self.startTime = startTime
        self.endTime = (data["endTime"] as? Timestamp)?.dateValue()
        self.durationMinutes = data["durationMinutes"] as? Int ?? 0
        self.pomodorosCompleted = data["pomodorosCompleted"] as? Int ?? 0
        self.status = status
        self.notes = data["notes"] as? String ?? ""
        self.tasks = (data["tasks"] as? [[String: Any]] ?? []).compactMap { SessionTask(data: $0) }
        self.createdAt = (data["createdAt"] as? Timestamp)?.dateValue() ?? startTime
        self.updatedAt = (data["updatedAt"] as? Timestamp)?.dateValue() ?? startTime
    }
}

// MARK: - User Profile

struct UserPreferences {
    var pomodoroWorkMinutes = 25
    var pomodoroBreakMinutes = 5
    var pomodoroLongBreakMinutes = 15
    var pomodorosUntilLongBreak = 4
    var dailyFocusGoalMinutes = 120
    var darkMode = false

    init() {}

    init(data: [String: Any]) {
        pomodoroWorkMinutes = data["pomodoroWorkMinutes"] as? Int ?? 25
        pomodoroBreakMinutes = data["pomodoroBreakMinutes"] as? Int ?? 5
        pomodoroLongBreakMinutes = data["pomodoroLongBreakMinutes"] as? Int ?? 15
        pomodorosUntilLongBreak = data["pomodorosUntilLongBreak"] as? Int ?? 4
        dailyFocusGoalMinutes = data["dailyFocusGoalMinutes"] as? Int ?? 120
        darkMode = data["darkMode"] as? Bool ?? false
    }

    var firestoreData: [String: Any] {
        [
            "pomodoroWorkMinutes": pomodoroWorkMinutes,
            "pomodoroBreakMinutes": pomodoroBreakMinutes,
            "pomodoroLongBreakMinutes": pomodoroLongBreakMinutes,
            "pomodorosUntilLongBreak": pomodorosUntilLongBreak,
            "dailyFocusGoalMinutes": dailyFocusGoalMinutes,
            "darkMode": darkMode,
        ]
    }
}

struct UserProfile {
    var id: String
    var displayName: String
    var email: String
    var streakCount: Int
    var longestStreak: Int
    var totalFocusMinutes: Int
    var lastSessionDate: Date?
    var preferences: UserPreferences

    init?(id: String, data: [String: Any]) {
        self.id = id
        self.displayName = data["displayName"] as? String ?? ""
        self.email = data["email"] as? String ?? ""
        self.streakCount = data["streakCount"] as? Int ?? 0
        self.longestStreak = data["longestStreak"] as? Int ?? 0
        self.totalFocusMinutes = data["totalFocusMinutes"] as? Int ?? 0
        self.lastSessionDate = (data["lastSessionDate"] as? Timestamp)?.dateValue()
        self.preferences = UserPreferences(data: data["preferences"] as? [String: Any] ?? [:])
    }
}

// MARK: - Notifications

enum NotificationKind: String {
    case sessionCompleted, goalHit, streak, weeklySummary, feature
}

struct AppNotification: Identifiable {
    var id: String
    var kind: NotificationKind
    var icon: String
    var iconColorHex: String
    var title: String
    var subtitle: String
    var read: Bool
    var createdAt: Date
    var relatedSessionId: String?

    var iconColor: Color { Color(hex: iconColorHex) }

    var timeAgoText: String {
        Self.relativeFormatter.localizedString(for: createdAt, relativeTo: Date())
    }

    private static let relativeFormatter: RelativeDateTimeFormatter = {
        let f = RelativeDateTimeFormatter()
        f.unitsStyle = .abbreviated
        return f
    }()
}

extension AppNotification {
    var firestoreData: [String: Any] {
        var data: [String: Any] = [
            "type": kind.rawValue,
            "icon": icon,
            "iconColorHex": iconColorHex,
            "title": title,
            "subtitle": subtitle,
            "read": read,
            "createdAt": Timestamp(date: createdAt),
        ]
        if let relatedSessionId { data["relatedSessionId"] = relatedSessionId }
        return data
    }

    init?(id: String, data: [String: Any]) {
        guard
            let typeRaw = data["type"] as? String,
            let kind = NotificationKind(rawValue: typeRaw),
            let icon = data["icon"] as? String,
            let iconColorHex = data["iconColorHex"] as? String,
            let title = data["title"] as? String,
            let subtitle = data["subtitle"] as? String
        else { return nil }
        self.id = id
        self.kind = kind
        self.icon = icon
        self.iconColorHex = iconColorHex
        self.title = title
        self.subtitle = subtitle
        self.read = data["read"] as? Bool ?? false
        self.createdAt = (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
        self.relatedSessionId = data["relatedSessionId"] as? String
    }
}
