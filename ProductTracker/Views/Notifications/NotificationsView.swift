import SwiftUI

struct NotificationsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(SessionViewModel.self) private var vm

    var body: some View {
        NavigationStack {
            Group {
                if vm.notifications.isEmpty {
                    emptyState
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 10) {
                            ForEach(vm.notifications) { item in
                                notificationRow(item)
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 12)
                        .padding(.bottom, 40)
                    }
                }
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

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "bell.slash")
                .font(.system(size: 44))
                .foregroundColor(AppColors.border)
            Text("No notifications yet")
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(AppColors.text)
            Text("Session and streak updates will appear here.")
                .font(.system(size: 14))
                .foregroundColor(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func notificationRow(_ item: AppNotification) -> some View {
        Button(action: { vm.markNotificationRead(item) }) {
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color(hex: item.iconColorHex).opacity(0.12))
                        .frame(width: 40, height: 40)
                    Image(systemName: item.icon)
                        .font(.system(size: 16))
                        .foregroundColor(Color(hex: item.iconColorHex))
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(item.title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(AppColors.text)
                    Text(item.subtitle)
                        .font(.system(size: 13))
                        .foregroundColor(AppColors.textSecondary)
                    Text(item.createdAt, style: .relative)
                        .font(.system(size: 11))
                        .foregroundColor(AppColors.textSecondary)
                }

                Spacer()

                if !item.read {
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
        .buttonStyle(.plain)
    }
}
