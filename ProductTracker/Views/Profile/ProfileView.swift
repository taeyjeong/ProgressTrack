import SwiftUI

struct ProfileView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(SessionViewModel.self) private var vm
    @Environment(AppearanceManager.self) private var appearanceManager
    @Environment(AuthService.self) private var authService

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    profileHeader
                    statsRow
                    settingsSection
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 40)
            }
            .background(AppColors.background.ignoresSafeArea())
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                        .foregroundColor(AppColors.primary)
                }
            }
        }
    }

    private var profileHeader: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(AppColors.primary.opacity(0.12))
                    .frame(width: 88, height: 88)
                Image(systemName: "person.crop.circle.fill")
                    .font(.system(size: 60))
                    .foregroundColor(AppColors.primary)
            }
            .padding(.top, 12)

            Text(authService.currentUser?.displayName.isEmpty == false ? authService.currentUser!.displayName : "Account")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(AppColors.text)
            Text(authService.currentUser?.email ?? "")
                .font(.system(size: 14))
                .foregroundColor(AppColors.textSecondary)
        }
    }

    private var statsRow: some View {
        HStack(spacing: 10) {
            statCard(value: "\(vm.sessionsCount(in: .allTime))", label: "sessions", icon: "play.fill", color: AppColors.warning)
            statCard(value: "\(vm.streakCount)", label: "day streak", icon: "flame.fill", color: Color(hex: "#FF6B35"))
            statCard(value: formatHours(vm.totalFocusMinutes(in: .allTime)), label: "total focus", icon: "clock.fill", color: AppColors.primary)
        }
    }

    private func statCard(value: String, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundColor(color)
            Text(value)
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(AppColors.text)
            Text(label)
                .font(.system(size: 10))
                .foregroundColor(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(AppColors.cardBackground)
                .shadow(color: AppColors.cardShadow, radius: 6, y: 2)
        )
    }

    private var settingsSection: some View {
        VStack(spacing: 1) {
            appearanceRow
            settingsRow(icon: "person.fill", label: "Account")
            settingsRow(icon: "bell.fill", label: "Notification Settings")
            settingsRow(icon: "target", label: "Focus Preferences")
            settingsRow(icon: "questionmark.circle.fill", label: "Help & Support")
            settingsRow(icon: "arrow.right.square.fill", label: "Log Out", tint: AppColors.warning) {
                authService.signOut()
                dismiss()
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(AppColors.cardBackground)
                .shadow(color: AppColors.cardShadow, radius: 6, y: 2)
        )
    }

    private var appearanceRow: some View {
        HStack(spacing: 14) {
            Image(systemName: appearanceManager.isDarkMode ? "moon.fill" : "sun.max.fill")
                .font(.system(size: 15))
                .foregroundColor(AppColors.primary)
                .frame(width: 24)
            Text("Dark Mode")
                .font(.system(size: 15))
                .foregroundColor(AppColors.text)
            Spacer()
            Toggle("", isOn: Binding(
                get: { appearanceManager.isDarkMode },
                set: { appearanceManager.isDarkMode = $0 }
            ))
            .labelsHidden()
            .tint(AppColors.primary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    private func settingsRow(icon: String, label: String, tint: Color = AppColors.text, action: (() -> Void)? = nil) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 15))
                .foregroundColor(tint)
                .frame(width: 24)
            Text(label)
                .font(.system(size: 15))
                .foregroundColor(tint)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(AppColors.textSecondary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .contentShape(Rectangle())
        .onTapGesture { action?() }
    }

    private func formatHours(_ minutes: Int) -> String {
        let h = minutes / 60
        let m = minutes % 60
        if h > 0 { return "\(h)h \(m)m" }
        return "\(m)m"
    }
}
