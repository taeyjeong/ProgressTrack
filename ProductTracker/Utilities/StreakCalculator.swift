import Foundation

enum StreakCalculator {
    /// Updates streak stats when a session completes, using the user's local calendar.
    static func applyCompletedSession(
        stats: inout UserStats,
        sessionEndDate: Date,
        durationMinutes: Int,
        calendar: Calendar = .current
    ) {
        stats.totalSessions += 1
        stats.totalFocusMinutes += durationMinutes

        let sessionDay = calendar.startOfDay(for: sessionEndDate)

        if let lastDate = stats.lastSessionDate {
            let lastDay = calendar.startOfDay(for: lastDate)
            let dayDiff = calendar.dateComponents([.day], from: lastDay, to: sessionDay).day ?? 0

            switch dayDiff {
            case 0:
                break
            case 1:
                stats.currentStreak += 1
            default:
                stats.currentStreak = 1
            }
        } else {
            stats.currentStreak = 1
        }

        stats.longestStreak = max(stats.longestStreak, stats.currentStreak)
        stats.lastSessionDate = sessionEndDate
    }
}
