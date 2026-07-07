import SwiftUI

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

enum SessionStatus: String {
    case inProgress, completed, abandoned
}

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
    var id: String
    var name: String
    var color: Color
    var icon: String

    init(id: String = UUID().uuidString, name: String, color: Color, icon: String) {
        self.id = id
        self.name = name
        self.color = color
        self.icon = icon
    }
}

struct SessionTask: Identifiable {
    var id = UUID()
    var title: String
    var completed = false
    var completedAt: Date?
}

struct WorkSession: Identifiable {
    var id = UUID()
    var name: String
    var category: SessionCategory
    var customCategoryId: String? = nil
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

// MARK: - Mock Data

extension WorkSession {
    static let mockSessions: [WorkSession] = {
        let cal = Calendar.current
        let now = Date()

        func ago(_ h: Int) -> Date { cal.date(byAdding: .hour, value: -h, to: now)! }
        func daysAgo(_ d: Int) -> Date { cal.date(byAdding: .day, value: -d, to: now)! }

        return [
            WorkSession(
                id: UUID(), name: "Build ProductTracker UI",
                category: .development, mode: .pomodoro, plannedDurationMinutes: 100,
                startTime: ago(3), endTime: ago(1), durationMinutes: 60,
                pomodorosCompleted: 2, status: .completed,
                notes: "Dashboard and setup sheet done. Timer logic needs polish.",
                tasks: [
                    SessionTask(title: "Dashboard layout", completed: true),
                    SessionTask(title: "Session setup sheet", completed: true),
                    SessionTask(title: "Active timer view", completed: true),
                    SessionTask(title: "History tab", completed: false),
                ]
            ),
            WorkSession(
                id: UUID(), name: "Write onboarding copy",
                category: .writing, mode: .custom, plannedDurationMinutes: 45,
                startTime: ago(26), endTime: ago(25), durationMinutes: 45,
                pomodorosCompleted: 0, status: .completed,
                notes: "All three screens covered.",
                tasks: [
                    SessionTask(title: "Welcome screen copy", completed: true),
                    SessionTask(title: "Feature highlights text", completed: true),
                    SessionTask(title: "CTA button text", completed: true),
                ]
            ),
            WorkSession(
                id: UUID(), name: "Competitor research",
                category: .research, mode: .open, plannedDurationMinutes: nil,
                startTime: ago(29), endTime: ago(27), durationMinutes: 90,
                pomodorosCompleted: 0, status: .completed, notes: "",
                tasks: [
                    SessionTask(title: "Notion analysis", completed: true),
                    SessionTask(title: "Todoist review", completed: true),
                    SessionTask(title: "Linear UI patterns", completed: false),
                ]
            ),
            WorkSession(
                id: UUID(), name: "Design system setup",
                category: .design, mode: .pomodoro, plannedDurationMinutes: 125,
                startTime: daysAgo(2),
                endTime: cal.date(byAdding: .hour, value: 2, to: daysAgo(2))!,
                durationMinutes: 120, pomodorosCompleted: 5, status: .completed,
                notes: "Color tokens, typography, component stubs done.",
                tasks: [
                    SessionTask(title: "Color tokens", completed: true),
                    SessionTask(title: "Typography scale", completed: true),
                    SessionTask(title: "Button variants", completed: true),
                    SessionTask(title: "Card components", completed: true),
                    SessionTask(title: "Input fields", completed: false),
                ]
            ),
            WorkSession(
                id: UUID(), name: "Q3 planning doc",
                category: .admin, mode: .custom, plannedDurationMinutes: 30,
                startTime: daysAgo(3),
                endTime: cal.date(byAdding: .minute, value: 28, to: daysAgo(3))!,
                durationMinutes: 28, pomodorosCompleted: 0, status: .completed, notes: "",
                tasks: [
                    SessionTask(title: "Review last quarter OKRs", completed: true),
                    SessionTask(title: "Draft Q3 roadmap", completed: true),
                ]
            ),
            WorkSession(
                id: UUID(), name: "API integration",
                category: .development, mode: .pomodoro, plannedDurationMinutes: 100,
                startTime: daysAgo(5),
                endTime: cal.date(byAdding: .hour, value: 1, to: daysAgo(5))!,
                durationMinutes: 75, pomodorosCompleted: 3, status: .completed, notes: "",
                tasks: [
                    SessionTask(title: "Auth flow", completed: true),
                    SessionTask(title: "Session endpoints", completed: true),
                    SessionTask(title: "Error handling", completed: false),
                ]
            ),
        ]
    }()
}
