import SwiftUI

struct MockNotification: Identifiable {
    var id = UUID()
    var icon: String
    var iconColor: Color
    var title: String
    var subtitle: String
    var timeAgo: String
    var unread: Bool = false
}

struct NotificationsView: View {
    @Environment(\.dismiss) private var dismiss

    private let notifications: [MockNotification] = [
        MockNotification(icon: "flame.fill", iconColor: Color(hex: "#FF6B35"),
                          title: "5-day streak going strong!",
                          subtitle: "Keep it up — show up tomorrow to make it 6.",
                          timeAgo: "2h ago", unread: true),
        MockNotification(icon: "target", iconColor: AppColors.success,
                          title: "You hit your daily focus goal",
                          subtitle: "2 hours of focused work logged today.",
                          timeAgo: "5h ago", unread: true),
        MockNotification(icon: "checkmark.circle.fill", iconColor: AppColors.primary,
                          title: "Session completed",
                          subtitle: "\"Build ProductTracker UI\" — 1h logged.",
                          timeAgo: "1d ago"),
        MockNotification(icon: "sparkles", iconColor: Color(hex: "#AF52DE"),
                          title: "New feature: Custom categories",
                          subtitle: "Add your own color and icon when creating a category.",
                          timeAgo: "2d ago"),
        MockNotification(icon: "clock.fill", iconColor: AppColors.warning,
                          title: "Weekly summary is ready",
                          subtitle: "You focused 6h 45m this week across 8 sessions.",
                          timeAgo: "3d ago"),
    ]

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 10) {
                    ForEach(notifications) { item in
                        notificationRow(item)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 40)
            }
            .background(AppColors.background.ignoresSafeArea())
            .navigationTitle("Notifications")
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

    private func notificationRow(_ item: MockNotification) -> some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle()
                    .fill(item.iconColor.opacity(0.12))
                    .frame(width: 40, height: 40)
                Image(systemName: item.icon)
                    .font(.system(size: 16))
                    .foregroundColor(item.iconColor)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(item.title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(AppColors.text)
                Text(item.subtitle)
                    .font(.system(size: 13))
                    .foregroundColor(AppColors.textSecondary)
                Text(item.timeAgo)
                    .font(.system(size: 11))
                    .foregroundColor(AppColors.textSecondary)
            }

            Spacer()

            if item.unread {
                Circle()
                    .fill(AppColors.primary)
                    .frame(width: 8, height: 8)
                    .padding(.top, 4)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(AppColors.cardBackground)
                .shadow(color: AppColors.cardShadow, radius: 6, y: 2)
        )
    }
}
