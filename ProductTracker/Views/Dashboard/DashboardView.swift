import SwiftUI

struct DashboardView: View {
    @Environment(AuthViewModel.self) private var authVM
    @Environment(SessionViewModel.self) private var vm
    @Binding var showSetup: Bool
    @State private var showProfile = false
    @State private var showNotifications = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 20) {
                header
                streakCard
                startButton
                recentSection
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 40)
        }
        .background(AppColors.background.ignoresSafeArea())
        .sheet(isPresented: $showProfile) {
            ProfileView()
                .environment(authVM)
                .environment(vm)
        }
        .sheet(isPresented: $showNotifications) {
            NotificationsView()
        }
    }

    // MARK: - Streak

    private var streakCard: some View {
        HStack(spacing: 16) {
            Text("🔥")
                .font(.system(size: 40))

            VStack(alignment: .leading, spacing: 4) {
                Text("\(vm.streakCount)-Day Streak")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(AppColors.text)
                Text("Keep showing up every day.")
                    .font(.system(size: 13))
                    .foregroundColor(AppColors.textSecondary)
            }

            Spacer()
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(
                    LinearGradient(
                        colors: [AppColors.streakGradientStart, AppColors.streakGradientEnd],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                )
        )
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            profileButton
            Spacer()
            Text(Date(), style: .date)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(AppColors.text)
            Spacer()
            notificationButton
        }
        .padding(.top, 16)
    }

    private var profileButton: some View {
        Button(action: { showProfile = true }) {
            Image(systemName: "person.crop.circle.fill")
                .font(.system(size: 18))
                .foregroundColor(AppColors.text)
                .frame(width: 44, height: 44)
                .background(
                    Circle()
                        .fill(AppColors.cardBackground)
                        .shadow(color: AppColors.cardShadow, radius: 8, y: 2)
                )
        }
        .buttonStyle(.plain)
    }

    private var notificationButton: some View {
        Button(action: { showNotifications = true }) {
            Image(systemName: "bell.fill")
                .font(.system(size: 18))
                .foregroundColor(AppColors.text)
                .frame(width: 44, height: 44)
                .background(
                    Circle()
                        .fill(AppColors.cardBackground)
                        .shadow(color: AppColors.cardShadow, radius: 8, y: 2)
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Start button

    private var startButton: some View {
        Button(action: { showSetup = true }) {
            HStack(spacing: 10) {
                Image(systemName: "play.fill")
                    .font(.system(size: 17, weight: .semibold))
                Text("Start Session")
                    .font(.system(size: 18, weight: .semibold))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(
                        LinearGradient(
                            colors: [AppColors.primary, Color(hex: "#6E6DDB")],
                            startPoint: .topLeading, endPoint: .bottomTrailing
                        )
                    )
                    .shadow(color: AppColors.primary.opacity(0.45), radius: 12, y: 4)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Recent

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent Sessions")
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(AppColors.text)

            if vm.recentSessions.isEmpty {
                Text("No sessions yet. Start your first one!")
                    .font(.system(size: 14))
                    .foregroundColor(AppColors.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 32)
            } else {
                ForEach(vm.recentSessions) { session in
                    SessionRow(session: session, showDateTime: true)
                }
            }
        }
    }
}
