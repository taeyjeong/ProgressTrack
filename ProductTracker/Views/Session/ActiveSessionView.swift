import SwiftUI

struct ActiveSessionView: View {
    @Environment(SessionViewModel.self) private var vm

    private enum Phase { case running, summary }
    @State private var phase: Phase = .running
    @State private var summaryNotes = ""
    @State private var newTaskText = ""

    var body: some View {
        Group {
            if phase == .running {
                runningView
            } else {
                summaryView
            }
        }
        .background(AppColors.background.ignoresSafeArea())
    }

    // MARK: - Running View

    private var runningView: some View {
        VStack(spacing: 0) {
            sessionHeader
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    timerCard
                    tasksCard
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 120)
            }
            endButton
        }
    }

    private var sessionHeader: some View {
        HStack(spacing: 12) {
            if let session = vm.activeSession {
                Circle()
                    .fill(session.displayColor)
                    .frame(width: 10, height: 10)
                VStack(alignment: .leading, spacing: 2) {
                    Text(session.name)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(AppColors.text)
                        .lineLimit(1)
                    Text(session.displayCategoryName)
                        .font(.system(size: 13))
                        .foregroundColor(AppColors.textSecondary)
                }
            }
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .background(AppColors.cardBackground)
        .shadow(color: AppColors.cardShadow, radius: 4, y: 2)
    }

    // MARK: - Timer Card

    private var timerCard: some View {
        VStack(spacing: 20) {
            if let mode = vm.activeSession?.mode, mode == .pomodoro || mode == .custom {
                pomodoroTimer
            } else {
                elapsedTimer
            }

            if let planned = vm.activeSession?.plannedDurationMinutes {
                goalProgressBar(planned: planned)
            }

            pauseResumeButton
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(AppColors.cardBackground)
                .shadow(color: AppColors.cardShadow, radius: 12, y: 4)
        )
        .padding(.top, 20)
    }

    private var pauseResumeButton: some View {
        Button(action: { vm.isPaused ? vm.resumeSession() : vm.pauseSession() }) {
            HStack(spacing: 8) {
                Image(systemName: vm.isPaused ? "play.fill" : "pause.fill")
                    .font(.system(size: 15, weight: .semibold))
                Text(vm.isPaused ? "Resume" : "Pause")
                    .font(.system(size: 15, weight: .semibold))
            }
            .foregroundColor(vm.isPaused ? .white : AppColors.primary)
            .padding(.horizontal, 28)
            .padding(.vertical, 10)
            .background(
                Capsule()
                    .fill(vm.isPaused ? AppColors.primary : AppColors.primary.opacity(0.1))
            )
        }
        .buttonStyle(.plain)
        .animation(.spring(duration: 0.2), value: vm.isPaused)
    }

    private func goalProgressBar(planned: Int) -> some View {
        let progress = min(1.0, Double(vm.elapsedSeconds) / Double(planned * 60))
        return VStack(spacing: 6) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(AppColors.border)
                        .frame(height: 6)
                    RoundedRectangle(cornerRadius: 4)
                        .fill(
                            LinearGradient(
                                colors: [AppColors.primary, AppColors.primaryLight],
                                startPoint: .leading, endPoint: .trailing
                            )
                        )
                        .frame(width: geo.size.width * progress, height: 6)
                        .animation(.linear(duration: 1), value: progress)
                }
            }
            .frame(height: 6)
            .padding(.horizontal, 28)

            HStack {
                Text(vm.elapsedFormatted)
                Spacer()
                Text("Goal: \(formatMinutes(planned))")
            }
            .font(.system(size: 11))
            .foregroundColor(AppColors.textSecondary)
            .padding(.horizontal, 28)
        }
    }

    private var pomodoroTimer: some View {
        VStack(spacing: 20) {
            Text(vm.isPaused ? "Paused" : vm.pomodoroPhase.label)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(vm.isPaused ? AppColors.warning : vm.pomodoroPhase.color)
                .textCase(.uppercase)
                .kerning(1)

            ZStack {
                Circle()
                    .stroke(vm.pomodoroPhase.color.opacity(0.15), lineWidth: 14)
                    .frame(width: 200, height: 200)
                Circle()
                    .trim(from: 0, to: vm.pomodoroProgress)
                    .stroke(
                        vm.pomodoroPhase.color,
                        style: StrokeStyle(lineWidth: 14, lineCap: .round)
                    )
                    .frame(width: 200, height: 200)
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 1), value: vm.pomodoroProgress)

                VStack(spacing: 4) {
                    Text(vm.pomodoroRemainingFormatted)
                        .font(.system(size: 44, weight: .bold, design: .monospaced))
                        .foregroundColor(AppColors.text)
                    Text(vm.elapsedFormatted + " elapsed")
                        .font(.system(size: 12))
                        .foregroundColor(AppColors.textSecondary)
                }
            }

            HStack(spacing: 16) {
                ForEach(0..<4, id: \.self) { i in
                    Circle()
                        .fill(i < vm.pomodorosCompletedThisCycle ? AppColors.primary : AppColors.border)
                        .frame(width: 10, height: 10)
                }
            }

            Text("\(vm.pomodorosCompletedThisCycle) pomodoro\(vm.pomodorosCompletedThisCycle == 1 ? "" : "s") completed")
                .font(.system(size: 13))
                .foregroundColor(AppColors.textSecondary)
        }
    }

    private var elapsedTimer: some View {
        VStack(spacing: 12) {
            Text(vm.isPaused ? "Paused" : "Time Elapsed")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(vm.isPaused ? AppColors.warning : AppColors.textSecondary)
                .textCase(.uppercase)
                .kerning(1)

            Text(vm.elapsedFormatted)
                .font(.system(size: 64, weight: .bold, design: .monospaced))
                .foregroundColor(vm.isPaused ? AppColors.textSecondary : AppColors.text)
                .monospacedDigit()
                .opacity(vm.isPaused ? 0.5 : 1.0)
                .animation(.easeInOut(duration: 0.2), value: vm.isPaused)
        }
    }

    // MARK: - Tasks Card

    private var tasksCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Tasks")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(AppColors.text)
                Spacer()
                if let session = vm.activeSession, session.tasksTotal > 0 {
                    Text("\(session.tasksCompleted)/\(session.tasksTotal)")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(AppColors.primary)
                }
            }

            if let session = vm.activeSession {
                ForEach(session.tasks) { task in
                    taskRow(task)
                }
            }

            HStack(spacing: 10) {
                Image(systemName: "plus")
                    .font(.system(size: 14))
                    .foregroundColor(AppColors.textSecondary)
                TextField("Add a task...", text: $newTaskText)
                    .font(.system(size: 15))
                    .foregroundStyle(AppColors.text)
                    .onSubmit {
                        vm.addTask(title: newTaskText)
                        newTaskText = ""
                    }
            }
            .padding(.top, 4)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(AppColors.cardBackground)
                .shadow(color: AppColors.cardShadow, radius: 6, y: 2)
        )
    }

    private func taskRow(_ task: SessionTask) -> some View {
        Button(action: { vm.toggleTask(taskId: task.id) }) {
            HStack(spacing: 12) {
                Image(systemName: task.completed ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20))
                    .foregroundColor(task.completed ? AppColors.success : AppColors.border)
                    .animation(.spring(duration: 0.2), value: task.completed)

                Text(task.title)
                    .font(.system(size: 15))
                    .foregroundColor(task.completed ? AppColors.textSecondary : AppColors.text)
                    .strikethrough(task.completed, color: AppColors.textSecondary)
                    .animation(.easeInOut(duration: 0.15), value: task.completed)

                Spacer()
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }

    // MARK: - End Button

    private var endButton: some View {
        VStack(spacing: 0) {
            Divider()
            Button(action: { withAnimation { phase = .summary } }) {
                Text("End Session")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(AppColors.primary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
        }
        .background(AppColors.cardBackground)
    }

    // MARK: - Summary View

    private var summaryView: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 28) {
                    summaryHeader
                    summaryStats
                    notesField
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
            }
            saveButton
        }
    }

    private var summaryHeader: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(AppColors.success.opacity(0.15))
                    .frame(width: 72, height: 72)
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 44))
                    .foregroundColor(AppColors.success)
            }
            .padding(.top, 40)

            Text("Session Complete")
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(AppColors.text)

            if let session = vm.activeSession {
                Text(session.name)
                    .font(.system(size: 15))
                    .foregroundColor(AppColors.textSecondary)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private var summaryStats: some View {
        HStack(spacing: 12) {
            summaryStatCard(
                value: vm.elapsedFormatted,
                label: "Duration",
                icon: "clock.fill",
                color: AppColors.primary
            )
            if let session = vm.activeSession {
                if session.mode == .pomodoro || session.mode == .custom {
                    summaryStatCard(
                        value: "\(vm.pomodorosCompletedThisCycle)",
                        label: session.mode == .pomodoro ? "Pomodoros" : "Intervals",
                        icon: "timer",
                        color: AppColors.warning
                    )
                }
                if session.tasksTotal > 0 {
                    summaryStatCard(
                        value: "\(session.tasksCompleted)/\(session.tasksTotal)",
                        label: "Tasks",
                        icon: "checkmark.circle.fill",
                        color: AppColors.success
                    )
                }
            }
        }
    }

    private func summaryStatCard(value: String, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(color)
            Text(value)
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(AppColors.text)
            Text(label)
                .font(.system(size: 12))
                .foregroundColor(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(AppColors.cardBackground)
                .shadow(color: AppColors.cardShadow, radius: 6, y: 2)
        )
    }

    private var notesField: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Reflection Notes")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(AppColors.textSecondary)
                .textCase(.uppercase)
                .kerning(0.5)

            TextEditor(text: $summaryNotes)
                .font(.system(size: 15))
                .foregroundStyle(AppColors.text)
                .scrollContentBackground(.hidden)
                .frame(minHeight: 100)
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(AppColors.cardBackground)
                        .shadow(color: AppColors.cardShadow, radius: 4, y: 1)
                )
                .overlay(
                    Group {
                        if summaryNotes.isEmpty {
                            Text("What did you accomplish? Any blockers?")
                                .font(.system(size: 15))
                                .foregroundColor(AppColors.textSecondary.opacity(0.6))
                                .padding(.horizontal, 16)
                                .padding(.vertical, 20)
                                .allowsHitTesting(false)
                                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                        }
                    }
                )
        }
    }

    private var saveButton: some View {
        VStack(spacing: 0) {
            Divider()
            Button(action: { vm.endSession(notes: summaryNotes) }) {
                Text("Save & Done")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 14)
                            .fill(AppColors.primary)
                    )
            }
            .buttonStyle(.plain)
            .padding(20)
        }
        .background(AppColors.cardBackground)
    }
}
