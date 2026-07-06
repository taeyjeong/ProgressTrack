import SwiftUI

struct HistoryView: View {
    @Environment(SessionViewModel.self) private var vm
    @State private var selectedSession: WorkSession?
    @State private var selectedCategory: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if !vm.sessions.isEmpty {
                    categoryFilterRow
                }
                Group {
                    if vm.sessions.isEmpty {
                        emptyState
                    } else if filteredSessionsByDay.isEmpty {
                        noResultsState
                    } else {
                        sessionList
                    }
                }
            }
            .navigationTitle("History")
            .background(AppColors.background.ignoresSafeArea())
        }
        .overlay {
            if let session = selectedSession {
                SessionDetailPopup(
                    session: session,
                    isPresented: Binding(
                        get: { selectedSession != nil },
                        set: { if !$0 { selectedSession = nil } }
                    )
                )
                .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .center)))
            }
        }
        .animation(.spring(duration: 0.22), value: selectedSession?.id)
    }

    // MARK: - Category Filter

    private var availableCategoryNames: [String] {
        Set(vm.sessions.map { $0.displayCategoryName }).sorted()
    }

    private var filteredSessionsByDay: [(date: Date, sessions: [WorkSession])] {
        guard let selectedCategory else { return vm.sessionsByDay }
        return vm.sessionsByDay.compactMap { group in
            let filtered = group.sessions.filter { $0.displayCategoryName == selectedCategory }
            return filtered.isEmpty ? nil : (date: group.date, sessions: filtered)
        }
    }

    private var categoryFilterRow: some View {
        HStack {
            Text("Category")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(AppColors.textSecondary)
                .textCase(.uppercase)
                .kerning(0.5)
            Spacer()
            Picker("Category", selection: $selectedCategory) {
                Text("All Categories").tag(String?.none)
                ForEach(availableCategoryNames, id: \.self) { name in
                    Text(name).tag(String?.some(name))
                }
            }
            .pickerStyle(.menu)
            .tint(AppColors.primary)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }

    private var sessionList: some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(spacing: 24, pinnedViews: .sectionHeaders) {
                ForEach(filteredSessionsByDay, id: \.date) { group in
                    Section {
                        VStack(spacing: 10) {
                            ForEach(group.sessions) { session in
                                SessionRow(session: session)
                                    .contentShape(Rectangle())
                                    .onTapGesture { selectedSession = session }
                            }
                        }
                    } header: {
                        dayHeader(group.date, totalMinutes: group.sessions.reduce(0) { $0 + $1.durationMinutes })
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 40)
        }
    }

    private func dayHeader(_ date: Date, totalMinutes: Int) -> some View {
        HStack {
            Text(dayLabel(for: date))
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(AppColors.text)
            Spacer()
            Text(formatMinutes(totalMinutes))
                .font(.system(size: 13))
                .foregroundColor(AppColors.textSecondary)
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 20)
        .background(AppColors.background)
    }

    private func dayLabel(for date: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(date) { return "Today" }
        if cal.isDateInYesterday(date) { return "Yesterday" }
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMM d"
        return formatter.string(from: date)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "clock")
                .font(.system(size: 52))
                .foregroundColor(AppColors.border)
            Text("No sessions yet")
                .font(.system(size: 20, weight: .semibold))
                .foregroundColor(AppColors.text)
            Text("Your completed sessions will appear here.")
                .font(.system(size: 15))
                .foregroundColor(AppColors.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }

    private var noResultsState: some View {
        VStack(spacing: 16) {
            Image(systemName: "line.3.horizontal.decrease.circle")
                .font(.system(size: 52))
                .foregroundColor(AppColors.border)
            Text("No sessions found")
                .font(.system(size: 20, weight: .semibold))
                .foregroundColor(AppColors.text)
            Text("No sessions match this category.")
                .font(.system(size: 15))
                .foregroundColor(AppColors.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}
