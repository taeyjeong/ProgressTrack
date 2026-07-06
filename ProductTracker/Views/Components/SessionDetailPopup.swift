import SwiftUI

struct SessionDetailPopup: View {
    let session: WorkSession
    @Binding var isPresented: Bool

    var body: some View {
        ZStack {
            AppColors.scrim
                .ignoresSafeArea()
                .onTapGesture { isPresented = false }

            VStack(spacing: 0) {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        header
                        timeCard
                        statsRow
                        if session.tasksTotal > 0 {
                            tasksSection
                        }
                        if !session.notes.isEmpty {
                            notesSection
                        }
                    }
                    .padding(20)
                }
                .frame(maxHeight: 480)

                Divider()

                Button(action: { isPresented = false }) {
                    Text("Close")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(AppColors.primary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .buttonStyle(.plain)
            }
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(AppColors.cardBackground)
                    .shadow(color: AppColors.modalShadow, radius: 24, y: 8)
            )
            .padding(.horizontal, 24)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: session.displayIcon)
                    .font(.system(size: 12))
                Text(session.displayCategoryName)
                    .font(.system(size: 13, weight: .medium))
            }
            .foregroundColor(session.displayColor)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                Capsule().fill(session.displayColor.opacity(0.12))
            )

            Text(session.name)
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(AppColors.text)
        }
    }

    private var timeCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(session.dateText, systemImage: "calendar")
                Spacer()
            }
            HStack {
                Label(session.timeRangeText, systemImage: "clock")
                Spacer()
                Text(session.formattedDuration)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(AppColors.text)
            }
        }
        .font(.system(size: 13))
        .foregroundColor(AppColors.textSecondary)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(AppColors.background)
        )
    }

    private var statsRow: some View {
        HStack(spacing: 10) {
            if session.pomodorosCompleted > 0 {
                statCard(value: "\(session.pomodorosCompleted)", label: "pomodoros", icon: "timer", color: AppColors.warning)
            }
            if session.tasksTotal > 0 {
                statCard(value: "\(session.tasksCompleted)/\(session.tasksTotal)", label: "tasks", icon: "checkmark.circle.fill", color: AppColors.success)
            }
            statCard(value: session.mode.rawValue, label: "mode", icon: session.mode.icon, color: AppColors.primary)
        }
    }

    private func statCard(value: String, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 15))
                .foregroundColor(color)
            Text(value)
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(AppColors.text)
            Text(label)
                .font(.system(size: 10))
                .foregroundColor(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(AppColors.background)
        )
    }

    private var tasksSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionLabel("Tasks")
            VStack(spacing: 8) {
                ForEach(session.tasks) { task in
                    HStack(spacing: 10) {
                        Image(systemName: task.completed ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 16))
                            .foregroundColor(task.completed ? AppColors.success : AppColors.border)
                        Text(task.title)
                            .font(.system(size: 14))
                            .foregroundColor(task.completed ? AppColors.textSecondary : AppColors.text)
                            .strikethrough(task.completed, color: AppColors.textSecondary)
                        Spacer()
                    }
                }
            }
        }
    }

    private var notesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionLabel("Notes")
            Text(session.notes)
                .font(.system(size: 14))
                .foregroundColor(AppColors.text)
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(AppColors.background)
                )
        }
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12, weight: .semibold))
            .foregroundColor(AppColors.textSecondary)
            .textCase(.uppercase)
            .kerning(0.5)
    }
}
