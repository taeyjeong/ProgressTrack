import SwiftUI
import Observation
import FirebaseFirestore

@Observable
@MainActor
final class SessionViewModel {
    // MARK: - History
    var sessions: [WorkSession] = []
    var notifications: [AppNotification] = []
    var isDataLoading = false

    // MARK: - User profile (synced from Firestore)
    private(set) var userProfile: UserProfile?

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

    private var timer: Timer?
    private var sessionsListener: ListenerRegistration?
    private var categoriesListener: ListenerRegistration?
    private var notificationsListener: ListenerRegistration?
    private var currentUserId: String?

    private let firestoreService = FirestoreService.shared

    var streakCount: Int { userProfile?.stats.currentStreak ?? 0 }
    var recentSessions: [WorkSession] { Array(sessions.prefix(3)) }

    var pomodoroWorkMinutes: Int { userProfile?.preferences.pomodoroWorkMinutes ?? 25 }
    var pomodoroBreakMinutes: Int { userProfile?.preferences.pomodoroBreakMinutes ?? 5 }
    var pomodoroLongBreakMinutes: Int { userProfile?.preferences.pomodoroLongBreakMinutes ?? 15 }
    var pomodorosUntilLongBreak: Int { userProfile?.preferences.pomodorosUntilLongBreak ?? 4 }
    var dailyFocusGoalMinutes: Int { userProfile?.preferences.dailyFocusGoalMinutes ?? 120 }

    // MARK: - Auth binding

    func bindToUser(uid: String?) {
        let previousUid = currentUserId
        guard uid != currentUserId else { return }

        let inMemorySession = activeSession
        let inMemoryElapsed = elapsedSeconds
        let inMemoryPomodoros = pomodorosCompletedThisCycle
        let hadActiveSession = isSessionActive

        timer?.invalidate()
        timer = nil
        activeSession = nil
        isSessionActive = false
        isPaused = false

        tearDownListeners()
        currentUserId = uid

        guard let uid else {
            sessions = []
            customCategories = []
            notifications = []
            userProfile = nil
            availableCategories = SessionCategory.allCases.filter { $0 != .other }
            if let previousUid {
                Task {
                    if hadActiveSession, let inMemorySession {
                        await persistCompletedSession(
                            uid: previousUid,
                            session: inMemorySession,
                            elapsedSeconds: inMemoryElapsed,
                            pomodorosCompleted: inMemoryPomodoros,
                            endDate: Date(),
                            notes: ""
                        )
                    } else {
                        await finalizeOrphanedActiveSession(uid: previousUid)
                    }
                }
            }
            return
        }

        isDataLoading = true
        Task {
            await loadUserProfile(uid: uid)
            await finalizeOrphanedActiveSession(uid: uid)
            startListeners(uid: uid)
            isDataLoading = false
        }
    }

    func updateUserProfile(_ profile: UserProfile) {
        userProfile = profile
        applyHiddenCategories(profile.preferences.hiddenBuiltInCategories)
    }

    private func loadUserProfile(uid: String) async {
        do {
            if let profile = try await firestoreService.fetchUserProfile(uid: uid) {
                userProfile = profile
                applyHiddenCategories(profile.preferences.hiddenBuiltInCategories)
            }
        } catch {
            print("Failed to load user profile: \(error)")
        }
    }

    private func applyHiddenCategories(_ hidden: [String]) {
        availableCategories = SessionCategory.allCases
            .filter { $0 != .other && !hidden.contains($0.rawValue) }
    }

    private func startListeners(uid: String) {
        sessionsListener = firestoreService.listenSessions(uid: uid) { [weak self] sessions in
            Task { @MainActor in self?.sessions = sessions }
        }
        categoriesListener = firestoreService.listenCustomCategories(uid: uid) { [weak self] categories in
            Task { @MainActor in self?.customCategories = categories }
        }
        notificationsListener = firestoreService.listenNotifications(uid: uid) { [weak self] notifications in
            Task { @MainActor in self?.notifications = notifications }
        }
    }

    private func tearDownListeners() {
        sessionsListener?.remove()
        categoriesListener?.remove()
        notificationsListener?.remove()
        sessionsListener = nil
        categoriesListener = nil
        notificationsListener = nil
    }

    // MARK: - Categories

    func colorForCustomCategory(_ id: String) -> Color {
        customCategories.first { $0.id == id }?.color ?? Color(hex: "#8E8E93")
    }

    func iconForCustomCategory(_ id: String) -> String {
        customCategories.first { $0.id == id }?.icon ?? "tag.fill"
    }

    func nameForCustomCategory(_ id: String) -> String {
        customCategories.first { $0.id == id }?.name ?? "Other"
    }

    func isCategoryUsed(_ category: SessionCategory) -> Bool {
        sessions.contains { $0.category == category }
    }

    func isCustomCategoryUsed(_ id: String) -> Bool {
        sessions.contains { $0.customCategoryId == id }
    }

    func removeCategory(_ category: SessionCategory) {
        guard !isCategoryUsed(category), var profile = userProfile, let uid = currentUserId else { return }
        var hidden = profile.preferences.hiddenBuiltInCategories
        guard !hidden.contains(category.rawValue) else { return }
        hidden.append(category.rawValue)
        profile.preferences.hiddenBuiltInCategories = hidden
        userProfile = profile
        applyHiddenCategories(hidden)
        Task {
            try? await firestoreService.updateUserPreferences(uid: uid, preferences: profile.preferences)
        }
    }

    func addCustomCategory(_ name: String, color: Color, icon: String) {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, !customCategories.contains(where: { $0.name == trimmed }), let uid = currentUserId else { return }
        let category = CustomCategory(name: trimmed, color: color, icon: icon)
        customCategories.append(category)
        Task {
            try? await firestoreService.addCustomCategory(uid: uid, category: category)
        }
    }

    func removeCustomCategory(_ id: String) {
        guard !isCustomCategoryUsed(id), let uid = currentUserId else { return }
        customCategories.removeAll { $0.id == id }
        Task {
            try? await firestoreService.deleteCustomCategory(uid: uid, categoryId: id)
        }
    }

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

    func pauseSession() {
        isPaused = true
        persistActiveSessionCheckpoint()
    }

    func resumeSession() {
        isPaused = false
        persistActiveSessionCheckpoint()
    }

    func startSession(_ session: WorkSession) {
        activeSession = session
        isSessionActive = true
        isPaused = false
        elapsedSeconds = 0
        activeWorkMinutes = session.mode == .custom ? (session.customIntervalMinutes ?? pomodoroWorkMinutes) : pomodoroWorkMinutes
        pomodoroPhase = .work
        pomodoroSecondsRemaining = activeWorkMinutes * 60
        pomodorosCompletedThisCycle = 0
        startTimer()
        persistActiveSessionCheckpoint()
    }

    func endSession(notes: String) {
        timer?.invalidate()
        timer = nil
        guard let session = activeSession, let uid = currentUserId else { return }

        Task {
            await persistCompletedSession(
                uid: uid,
                session: session,
                elapsedSeconds: elapsedSeconds,
                pomodorosCompleted: pomodorosCompletedThisCycle,
                endDate: Date(),
                notes: notes
            )
        }
    }

    func toggleTask(taskId: UUID) {
        guard var session = activeSession else { return }
        guard let idx = session.tasks.firstIndex(where: { $0.id == taskId }) else { return }
        session.tasks[idx].completed.toggle()
        session.tasks[idx].completedAt = session.tasks[idx].completed ? Date() : nil
        activeSession = session
        persistActiveSessionCheckpoint()
    }

    func addTask(title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        guard var session = activeSession else { return }
        session.tasks.append(SessionTask(title: trimmed))
        activeSession = session
        persistActiveSessionCheckpoint()
    }

    func markNotificationRead(_ notification: AppNotification) {
        guard let uid = currentUserId else { return }
        if let idx = notifications.firstIndex(where: { $0.id == notification.id }) {
            notifications[idx].read = true
        }
        Task {
            try? await firestoreService.markNotificationRead(uid: uid, notificationId: notification.id)
        }
    }

    // MARK: - Private

    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
    }

    private func tick() {
        guard !isPaused else { return }
        elapsedSeconds += 1
        guard let session = activeSession, session.mode == .pomodoro || session.mode == .custom else { return }
        if pomodoroSecondsRemaining > 0 {
            pomodoroSecondsRemaining -= 1
        } else {
            advancePomodoroPhase()
        }
        if elapsedSeconds % 30 == 0 {
            persistActiveSessionCheckpoint()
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

    private func persistActiveSessionCheckpoint() {
        guard let uid = currentUserId, let session = activeSession else { return }
        let document = ActiveSessionDocument(
            session: session.toSessionDocument(),
            elapsedSeconds: elapsedSeconds,
            pomodoroPhase: pomodoroPhase.firestoreValue,
            pomodoroSecondsRemaining: pomodoroSecondsRemaining,
            pomodorosCompletedThisCycle: pomodorosCompletedThisCycle,
            isPaused: isPaused,
            activeWorkMinutes: activeWorkMinutes,
            lastTickAt: Date()
        )
        Task {
            try? await firestoreService.saveActiveSession(uid: uid, document: document)
        }
    }

    private func finalizeOrphanedActiveSession(uid: String) async {
        guard let document = try? await firestoreService.fetchActiveSession(uid: uid) else { return }

        let session = WorkSession.from(document.session)
        if (try? await firestoreService.sessionExists(uid: uid, sessionId: session.id.uuidString)) == true {
            try? await firestoreService.deleteActiveSession(uid: uid)
            return
        }

        await persistCompletedSession(
            uid: uid,
            session: session,
            elapsedSeconds: document.elapsedSeconds,
            pomodorosCompleted: document.pomodorosCompletedThisCycle,
            endDate: document.lastTickAt,
            notes: ""
        )
    }

    private func persistCompletedSession(
        uid: String,
        session: WorkSession,
        elapsedSeconds: Int,
        pomodorosCompleted: Int,
        endDate: Date,
        notes: String
    ) async {
        var session = session
        session.endTime = endDate
        session.durationMinutes = max(1, elapsedSeconds / 60)
        session.pomodorosCompleted = pomodorosCompleted
        session.notes = notes
        session.status = .completed

        var stats = userProfile?.stats ?? UserStats()
        StreakCalculator.applyCompletedSession(
            stats: &stats,
            sessionEndDate: endDate,
            durationMinutes: session.durationMinutes
        )

        if var profile = userProfile {
            profile.stats = stats
            userProfile = profile
        }

        timer?.invalidate()
        timer = nil
        activeSession = nil
        isSessionActive = false
        isPaused = false

        let notification = makeSessionCompletedNotification(for: session)
        do {
            try await firestoreService.saveCompletedSession(
                uid: uid,
                session: session,
                stats: stats,
                notification: notification
            )
            if let goalNotification = makeDailyGoalNotificationIfNeeded(addedMinutes: session.durationMinutes) {
                try? await FirestorePath.notifications(uid).document(goalNotification.id)
                    .setData(try goalNotification.asFirestoreData())
            }
        } catch {
            print("Failed to save completed session: \(error)")
        }
    }


    private func makeSessionCompletedNotification(for session: WorkSession) -> AppNotification {
        AppNotification(
            id: UUID().uuidString,
            type: "sessionCompleted",
            title: "Session completed",
            subtitle: "\"\(session.name)\" — \(session.formattedDuration) logged.",
            icon: "checkmark.circle.fill",
            iconColorHex: "#5856D6",
            read: false,
            relatedSessionId: session.id.uuidString,
            createdAt: Date()
        )
    }

    private func makeDailyGoalNotificationIfNeeded(addedMinutes: Int = 0) -> AppNotification? {
        let todayMinutes = totalFocusMinutes(in: .today) + addedMinutes
        guard todayMinutes >= dailyFocusGoalMinutes else { return nil }
        let alreadyNotified = notifications.contains {
            $0.type == "goalHit" && Calendar.current.isDateInToday($0.createdAt)
        }
        guard !alreadyNotified else { return nil }
        return AppNotification(
            id: UUID().uuidString,
            type: "goalHit",
            title: "You hit your daily focus goal",
            subtitle: "\(formatMinutes(todayMinutes)) of focused work logged today.",
            icon: "target",
            iconColorHex: "#34C759",
            read: false,
            relatedSessionId: nil,
            createdAt: Date()
        )
    }
}
