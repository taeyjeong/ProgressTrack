import SwiftUI

struct SignUpView: View {
    @Environment(AuthService.self) private var authService
    @Environment(\.dismiss) private var dismiss

    @State private var displayName = ""
    @State private var email = ""
    @State private var password = ""
    @State private var isSubmitting = false
    @FocusState private var focusedField: Field?

    private enum Field { case name, email, password }

    private var canSubmit: Bool {
        !displayName.trimmingCharacters(in: .whitespaces).isEmpty
            && !email.trimmingCharacters(in: .whitespaces).isEmpty
            && password.count >= 6
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 24) {
                header

                VStack(spacing: 14) {
                    textField("Name", text: $displayName, icon: "person.fill")
                        .focused($focusedField, equals: .name)
                    textField("Email", text: $email, icon: "envelope.fill", keyboard: .emailAddress)
                        .focused($focusedField, equals: .email)
                    secureField("Password (min. 6 characters)", text: $password, icon: "lock.fill")
                        .focused($focusedField, equals: .password)
                }

                if let error = authService.errorMessage {
                    Text(error)
                        .font(.system(size: 13))
                        .foregroundColor(AppColors.warning)
                        .multilineTextAlignment(.center)
                }

                submitButton
            }
            .padding(.horizontal, 24)
            .padding(.top, 24)
            .padding(.bottom, 40)
        }
        .background(AppColors.background.ignoresSafeArea())
        .navigationTitle("Create Account")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        VStack(spacing: 8) {
            Image(systemName: "person.crop.circle.badge.plus")
                .font(.system(size: 40))
                .foregroundColor(AppColors.primary)
            Text("Create Your Account")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(AppColors.text)
            Text("Start tracking your focus sessions.")
                .font(.system(size: 14))
                .foregroundColor(AppColors.textSecondary)
        }
    }

    private var submitButton: some View {
        Button(action: submit) {
            HStack(spacing: 8) {
                if isSubmitting { ProgressView().tint(.white) }
                Text("Create Account")
                    .font(.system(size: 16, weight: .semibold))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(canSubmit ? AppColors.primary : AppColors.primary.opacity(0.4))
            )
        }
        .buttonStyle(.plain)
        .disabled(!canSubmit || isSubmitting)
    }

    private func submit() {
        focusedField = nil
        isSubmitting = true
        Task {
            await authService.signUp(
                displayName: displayName.trimmingCharacters(in: .whitespaces),
                email: email.trimmingCharacters(in: .whitespaces),
                password: password
            )
            isSubmitting = false
        }
    }
}
