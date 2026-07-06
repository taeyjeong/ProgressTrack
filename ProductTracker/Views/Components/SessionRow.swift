import SwiftUI

struct SessionRow: View {
    let session: WorkSession
    var showDateTime: Bool = false

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 4)
                .fill(session.displayColor)
                .frame(width: 4, height: 44)

            VStack(alignment: .leading, spacing: 4) {
                Text(session.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(AppColors.text)
                    .lineLimit(1)

                HStack(spacing: 10) {
                    Label(session.displayCategoryName, systemImage: session.displayIcon)
                        .font(.system(size: 12))
                        .foregroundColor(session.displayColor)

                    if session.tasksTotal > 0 {
                        Text("\(session.tasksCompleted)/\(session.tasksTotal) tasks")
                            .font(.system(size: 12))
                            .foregroundColor(AppColors.textSecondary)
                    }

                    if session.pomodorosCompleted > 0 {
                        Label("\(session.pomodorosCompleted)", systemImage: "timer")
                            .font(.system(size: 12))
                            .foregroundColor(AppColors.warning)
                    }
                }

                if showDateTime {
                    Text(session.dateTimeSummary)
                        .font(.system(size: 11))
                        .foregroundColor(AppColors.textSecondary)
                }
            }

            Spacer()

            Text(session.formattedDuration)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(AppColors.textSecondary)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(AppColors.cardBackground)
                .shadow(color: AppColors.cardShadow, radius: 6, y: 2)
        )
    }
}
