import SwiftUI

struct SignInView: View {
    @Environment(AuthService.self) private var authService

    @State private var email = ""
    @State private var password = ""
    @State private var isSubmitting = false
    @FocusState private var focusedField: Field?

    private enum Field { case email, password }

    private var canSubmit: Bool {
        !email.trimmingCharacters(in: .whitespaces).isEmpty && password.count >= 6
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 24) {
                header

                VStack(spacing: 14) {
                    textField("Email", text: $email, icon: "envelope.fill", keyboard: .emailAddress)
                        .focused($focusedField, equals: .email)
                    secureField("Password", text: $password, icon: "lock.fill")
                        .focused($focusedField, equals: .password)
                }

                if let error = authService.errorMessage {
                    Text(error)
                        .font(.system(size: 13))
                        .foregroundColor(AppColors.warning)
                        .multilineTextAlignment(.center)
                }

                submitButton

                NavigationLink("Don't have an account? Sign Up") {
                    SignUpView()
                }
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(AppColors.primary)
            }
            .padding(.horizontal, 24)
            .padding(.top, 40)
            .padding(.bottom, 40)
        }
        .background(AppColors.background.ignoresSafeArea())
        .navigationTitle("Sign In")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        VStack(spacing: 8) {
            Image(systemName: "timer")
                .font(.system(size: 40))
                .foregroundColor(AppColors.primary)
            Text("Welcome Back")
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(AppColors.text)
            Text("Sign in to keep tracking your focus.")
                .font(.system(size: 14))
                .foregroundColor(AppColors.textSecondary)
        }
    }

    private var submitButton: some View {
        Button(action: submit) {
            HStack(spacing: 8) {
                if isSubmitting { ProgressView().tint(.white) }
                Text("Sign In")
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
            await authService.signIn(email: email.trimmingCharacters(in: .whitespaces), password: password)
            isSubmitting = false
        }
    }
}

func textField(_ placeholder: String, text: Binding<String>, icon: String, keyboard: UIKeyboardType = .default) -> some View {
    HStack(spacing: 10) {
        Image(systemName: icon)
            .foregroundColor(AppColors.textSecondary)
            .frame(width: 20)
        TextField(placeholder, text: text)
            .font(.system(size: 15))
            .foregroundStyle(AppColors.text)
            .keyboardType(keyboard)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
    }
    .padding(14)
    .background(
        RoundedRectangle(cornerRadius: 12)
            .fill(AppColors.cardBackground)
            .shadow(color: AppColors.cardShadow, radius: 4, y: 1)
    )
}

func secureField(_ placeholder: String, text: Binding<String>, icon: String) -> some View {
    HStack(spacing: 10) {
        Image(systemName: icon)
            .foregroundColor(AppColors.textSecondary)
            .frame(width: 20)
        SecureField(placeholder, text: text)
            .font(.system(size: 15))
            .foregroundStyle(AppColors.text)
    }
    .padding(14)
    .background(
        RoundedRectangle(cornerRadius: 12)
            .fill(AppColors.cardBackground)
            .shadow(color: AppColors.cardShadow, radius: 4, y: 1)
    )
}
