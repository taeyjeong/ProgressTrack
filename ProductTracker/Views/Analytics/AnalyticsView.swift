import SwiftUI

struct AnalyticsView: View {
    @Environment(SessionViewModel.self) private var vm
    @State private var selectedRange: AnalyticsRange = .allTime

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    statsSection
                    weeklyChart
                    categoryBreakdown
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 40)
            }
            .navigationTitle("Analytics")
            .background(AppColors.background.ignoresSafeArea())
        }
    }

    // MARK: - Stats

    private var statsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Stats")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(AppColors.textSecondary)
                    .textCase(.uppercase)
                    .kerning(0.5)
                Spacer()
                rangePicker
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                statCard(
                    value: formatHours(vm.totalFocusMinutes(in: selectedRange)),
                    label: "Total Focus",
                    icon: "clock.fill",
                    color: AppColors.primary
                )
                statCard(
                    value: "\(vm.sessionsCount(in: selectedRange))",
                    label: "Sessions",
                    icon: "play.fill",
                    color: AppColors.warning
                )
                statCard(
                    value: "\(Int(vm.taskRate(in: selectedRange) * 100))%",
                    label: "Task Rate",
                    icon: "checkmark.seal.fill",
                    color: AppColors.success
                )
                statCard(
                    value: "\(vm.tasksCompleted(in: selectedRange))",
                    label: "Tasks Done",
                    icon: "checkmark.circle.fill",
                    color: Color(hex: "#AF52DE")
                )
                statCard(
                    value: formatHours(vm.averageFocusMinutes(in: selectedRange)),
                    label: "Average Focus Time",
                    icon: "gauge.medium",
                    color: Color(hex: "#FF6B35")
                )
            }
        }
        .padding(.top, 8)
    }

    private var rangePicker: some View {
        Picker("Range", selection: $selectedRange) {
            ForEach(AnalyticsRange.allCases) { range in
                Text(range.rawValue).tag(range)
            }
        }
        .pickerStyle(.menu)
        .tint(AppColors.primary)
    }

    private func statCard(value: String, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundColor(color)
            Text(value)
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(AppColors.text)
            Text(label)
                .font(.system(size: 11))
                .foregroundColor(AppColors.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(AppColors.cardBackground)
                .shadow(color: AppColors.cardShadow, radius: 6, y: 2)
        )
    }

    // MARK: - Weekly Chart

    private var weeklyChart: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("This Week")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(AppColors.text)
                Spacer()
                Text(formatMinutes(vm.weeklyMinutes.reduce(0, +)) + " total")
                    .font(.system(size: 13))
                    .foregroundColor(AppColors.textSecondary)
            }

            let days = weekDayLabels()
            let maxVal = max(vm.weeklyMinutes.max() ?? 1, 1)

            HStack(alignment: .bottom, spacing: 6) {
                ForEach(0..<7, id: \.self) { i in
                    let minutes = vm.weeklyMinutes[i]
                    let barHeight: CGFloat = max(6, CGFloat(minutes) / CGFloat(maxVal) * 100)
                    let isToday = i == 6

                    VStack(spacing: 4) {
                        if minutes > 0 {
                            Text(shortFormat(minutes))
                                .font(.system(size: 9))
                                .foregroundColor(AppColors.textSecondary)
                        }
                        Spacer()
                        RoundedRectangle(cornerRadius: 5)
                            .fill(isToday ? AppColors.primary : AppColors.primary.opacity(0.25))
                            .frame(height: barHeight)
                        Text(days[i])
                            .font(.system(size: 10))
                            .fontWeight(isToday ? .semibold : .regular)
                            .foregroundColor(isToday ? AppColors.primary : AppColors.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 130)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(AppColors.cardBackground)
                .shadow(color: AppColors.cardShadow, radius: 6, y: 2)
        )
    }

    // MARK: - Category Breakdown

    private var categoryBreakdown: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("By Category")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(AppColors.text)

            let total = max(vm.totalFocusMinutes(in: .allTime), 1)
            ForEach(vm.categoryBreakdown) { item in
                VStack(spacing: 6) {
                    HStack {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(item.color)
                                .frame(width: 8, height: 8)
                            Text(item.name)
                                .font(.system(size: 14))
                                .foregroundColor(AppColors.text)
                        }
                        Spacer()
                        Text(formatMinutes(item.minutes))
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(AppColors.textSecondary)
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(AppColors.border)
                                .frame(height: 6)
                            RoundedRectangle(cornerRadius: 4)
                                .fill(item.color)
                                .frame(width: geo.size.width * CGFloat(item.minutes) / CGFloat(total), height: 6)
                        }
                    }
                    .frame(height: 6)
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(AppColors.cardBackground)
                .shadow(color: AppColors.cardShadow, radius: 6, y: 2)
        )
    }

    // MARK: - Helpers

    private func weekDayLabels() -> [String] {
        let cal = Calendar.current
        let now = Date()
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        return (0..<7).reversed().map { daysBack -> String in
            let day = cal.date(byAdding: .day, value: -daysBack, to: now)!
            return daysBack == 0 ? "Today" : String(formatter.string(from: day).prefix(1))
        }
    }

    private func formatHours(_ minutes: Int) -> String {
        let h = minutes / 60
        let m = minutes % 60
        if h > 0 { return "\(h)h \(m)m" }
        return "\(m)m"
    }

    private func shortFormat(_ minutes: Int) -> String {
        if minutes >= 60 { return "\(minutes / 60)h" }
        return "\(minutes)m"
    }
}
