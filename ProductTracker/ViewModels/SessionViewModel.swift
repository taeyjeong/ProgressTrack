import SwiftUI
import Observation

@Observable
class SessionViewModel {
    // MARK: - History
    var sessions: [WorkSession] = WorkSession.mockSessions

    // MARK: - Active session
    var activeSession: WorkSession?
    var isSessionActive = false
    var isPaused = false
    var elapsedSeconds = 0
    var pomodoroPhase: PomodoroPhase = .work
    var pomodoroSecondsRemaining = 25 * 60
    var pomodorosCompletedThisCycle = 0
    var activeWorkMinutes = 25

    // MARK: - Categories
    var availableCategories: [SessionCategory] = SessionCategory.allCases.filter { $0 != .other }
    var customCategories: [CustomCategory] = []

    func colorForCustomCategory(_ name: String) -> Color {
        customCategories.first { $0.name == name }?.color ?? Color(hex: "#8E8E93")
    }

    func iconForCustomCategory(_ name: String) -> String {
        customCategories.first { $0.name == name }?.icon ?? "tag.fill"
    }

    func isCategoryUsed(_ category: SessionCategory) -> Bool {
        sessions.contains { $0.category == category }
    }

    func isCustomCategoryUsed(_ name: String) -> Bool {
        sessions.contains { $0.customCategoryName == name }
    }

    func removeCategory(_ category: SessionCategory) {
        guard !isCategoryUsed(category) else { return }
        availableCategories.removeAll { $0 == category }
    }

    func addCustomCategory(_ name: String, color: Color, icon: String) {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, !customCategories.contains(where: { $0.name == trimmed }) else { return }
        customCategories.append(CustomCategory(name: trimmed, color: color, icon: icon))
    }

    func removeCustomCategory(_ name: String) {
        guard !isCustomCategoryUsed(name) else { return }
        customCategories.removeAll { $0.name == name }
    }

    // MARK: - Settings
    let pomodoroWorkMinutes = 25
    let pomodoroBreakMinutes = 5
    let pomodoroLongBreakMinutes = 15
    let pomodorosUntilLongBreak = 4

    private var timer: Timer?

    var streakCount: Int { 5 }
    var recentSessions: [WorkSession] { Array(sessions.prefix(3)) }

    // MARK: - History grouping

    var sessionsByDay: [(date: Date, sessions: [WorkSession])] {
        let cal = Calendar.current
        let grouped = Dictionary(grouping: sessions) { s -> Date in
            cal.startOfDay(for: s.endTime ?? s.startTime)
        }
        return grouped
            .map { (date: $0.key, sessions: $0.value.sorted { ($0.endTime ?? $0.startTime) > ($1.endTime ?? $1.startTime) }) }
            .sorted { $0.date > $1.date }
    }

    // MARK: - Analytics

    var weeklyMinutes: [Int] {
        let cal = Calendar.current
        let now = Date()
        return (0..<7).map { i -> Int in
            let daysBack = 6 - i
            let day = cal.date(byAdding: .day, value: -daysBack, to: now)!
            let start = cal.startOfDay(for: day)
            let end = cal.date(byAdding: .day, value: 1, to: start)!
            return sessions.filter { s in
                let d = s.endTime ?? s.startTime
                return d >= start && d < end
            }.reduce(0) { $0 + $1.durationMinutes }
        }
    }

    var categoryBreakdown: [CategoryBreakdownItem] {
        var totals: [String: (color: Color, minutes: Int)] = [:]
        for s in sessions {
            let name = s.displayCategoryName
            let color = s.displayColor
            let existing = totals[name] ?? (color: color, minutes: 0)
            totals[name] = (color: color, minutes: existing.minutes + s.durationMinutes)
        }
        return totals
            .map { CategoryBreakdownItem(name: $0.key, color: $0.value.color, minutes: $0.value.minutes) }
            .sorted { $0.minutes > $1.minutes }
    }

    // MARK: - Range-scoped stats

    func sessions(in range: AnalyticsRange) -> [WorkSession] {
        let cal = Calendar.current
        switch range {
        case .allTime:
            return sessions
        case .today:
            let start = cal.startOfDay(for: Date())
            return sessions.filter { ($0.endTime ?? $0.startTime) >= start }
        case .thisWeek:
            guard let interval = cal.dateInterval(of: .weekOfYear, for: Date()) else { return [] }
            return sessions.filter { s in
                let d = s.endTime ?? s.startTime
                return d >= interval.start && d < interval.end
            }
        }
    }

    func totalFocusMinutes(in range: AnalyticsRange) -> Int {
        sessions(in: range).reduce(0) { $0 + $1.durationMinutes }
    }

    func sessionsCount(in range: AnalyticsRange) -> Int { sessions(in: range).count }

    func tasksCompleted(in range: AnalyticsRange) -> Int {
        sessions(in: range).reduce(0) { $0 + $1.tasksCompleted }
    }

    func taskRate(in range: AnalyticsRange) -> Double {
        let total = sessions(in: range).reduce(0) { $0 + $1.tasksTotal }
        guard total > 0 else { return 0 }
        return Double(tasksCompleted(in: range)) / Double(total)
    }

    func averageFocusMinutes(in range: AnalyticsRange) -> Int {
        let count = sessionsCount(in: range)
        guard count > 0 else { return 0 }
        return totalFocusMinutes(in: range) / count
    }

    // MARK: - Timer display

    var elapsedFormatted: String {
        let h = elapsedSeconds / 3600
        let m = (elapsedSeconds % 3600) / 60
        let s = elapsedSeconds % 60
        if h > 0 { return String(format: "%d:%02d:%02d", h, m, s) }
        return String(format: "%02d:%02d", m, s)
    }

    var pomodoroRemainingFormatted: String {
        let m = pomodoroSecondsRemaining / 60
        let s = pomodoroSecondsRemaining % 60
        return String(format: "%02d:%02d", m, s)
    }

    var pomodoroProgress: Double {
        let total: Double
        switch pomodoroPhase {
        case .work:       total = Double(activeWorkMinutes * 60)
        case .shortBreak: total = Double(pomodoroBreakMinutes * 60)
        case .longBreak:  total = Double(pomodoroLongBreakMinutes * 60)
        }
        return 1.0 - (Double(pomodoroSecondsRemaining) / total)
    }

    // MARK: - Session control

    func pauseSession() { isPaused = true }
    func resumeSession() { isPaused = false }

    func startSession(_ session: WorkSession) {
        activeSession = session
        isSessionActive = true
        isPaused = false
        elapsedSeconds = 0
        activeWorkMinutes = session.mode == .custom ? (session.customIntervalMinutes ?? pomodoroWorkMinutes) : pomodoroWorkMinutes
        pomodoroPhase = .work
        pomodoroSecondsRemaining = activeWorkMinutes * 60
        pomodorosCompletedThisCycle = 0
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            DispatchQueue.main.async { self?.tick() }
        }
    }

    func endSession(notes: String) {
        timer?.invalidate()
        timer = nil
        guard var session = activeSession else { return }
        session.endTime = Date()
        session.durationMinutes = max(1, elapsedSeconds / 60)
        session.pomodorosCompleted = pomodorosCompletedThisCycle
        session.notes = notes
        session.status = .completed
        sessions.insert(session, at: 0)
        activeSession = nil
        isSessionActive = false
        isPaused = false
    }

    func toggleTask(taskId: UUID) {
        guard var session = activeSession else { return }
        guard let idx = session.tasks.firstIndex(where: { $0.id == taskId }) else { return }
        session.tasks[idx].completed.toggle()
        session.tasks[idx].completedAt = session.tasks[idx].completed ? Date() : nil
        activeSession = session
    }

    func addTask(title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        guard var session = activeSession else { return }
        session.tasks.append(SessionTask(title: trimmed))
        activeSession = session
    }

    // MARK: - Private

    private func tick() {
        guard !isPaused else { return }
        elapsedSeconds += 1
        guard let session = activeSession, session.mode == .pomodoro || session.mode == .custom else { return }
        if pomodoroSecondsRemaining > 0 {
            pomodoroSecondsRemaining -= 1
        } else {
            advancePomodoroPhase()
        }
    }

    private func advancePomodoroPhase() {
        switch pomodoroPhase {
        case .work:
            pomodorosCompletedThisCycle += 1
            if pomodorosCompletedThisCycle % pomodorosUntilLongBreak == 0 {
                pomodoroPhase = .longBreak
                pomodoroSecondsRemaining = pomodoroLongBreakMinutes * 60
            } else {
                pomodoroPhase = .shortBreak
                pomodoroSecondsRemaining = pomodoroBreakMinutes * 60
            }
        case .shortBreak, .longBreak:
            pomodoroPhase = .work
            pomodoroSecondsRemaining = activeWorkMinutes * 60
        }
    }
}
