import SwiftUI

struct AuthView: View {
    @Environment(AuthViewModel.self) private var authVM
    @State private var isSignUp = false
    @State private var displayName = ""
    @State private var email = ""
    @State private var password = ""

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 28) {
                header
                form
                submitButton
                toggleModeButton
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 40)
        }
        .background(AppColors.background.ignoresSafeArea())
        .onChange(of: authVM.errorMessage) { _, _ in }
    }

    private var header: some View {
        VStack(spacing: 10) {
            Image(systemName: "timer")
                .font(.system(size: 44, weight: .semibold))
                .foregroundColor(AppColors.primary)
                .padding(.top, 24)

            Text("ProductTracker")
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(AppColors.text)

            Text(isSignUp ? "Create an account to track your focus sessions." : "Sign in to sync sessions across devices.")
                .font(.system(size: 15))
                .foregroundColor(AppColors.textSecondary)
                .multilineTextAlignment(.center)
        }
    }

    private var form: some View {
        VStack(spacing: 14) {
            if isSignUp {
                authField("Display Name", text: $displayName, contentType: .name)
            }
            authField("Email", text: $email, contentType: .emailAddress, keyboard: .emailAddress)
            authField("Password", text: $password, contentType: .password, secure: true)

            if let error = authVM.errorMessage {
                Text(error)
                    .font(.system(size: 13))
                    .foregroundColor(AppColors.warning)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private var submitButton: some View {
        Button(action: submit) {
            Group {
                if authVM.isLoading {
                    ProgressView()
                        .tint(.white)
                } else {
                    Text(isSignUp ? "Create Account" : "Sign In")
                        .font(.system(size: 17, weight: .semibold))
                }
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
        .disabled(!canSubmit || authVM.isLoading)
    }

    private var toggleModeButton: some View {
        Button(action: {
            isSignUp.toggle()
            authVM.clearError()
        }) {
            Text(isSignUp ? "Already have an account? Sign In" : "Don't have an account? Sign Up")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(AppColors.primary)
        }
        .buttonStyle(.plain)
    }

    private var canSubmit: Bool {
        !email.trimmingCharacters(in: .whitespaces).isEmpty &&
        password.count >= 6 &&
        (!isSignUp || !displayName.trimmingCharacters(in: .whitespaces).isEmpty)
    }

    private func submit() {
        authVM.clearError()
        Task {
            if isSignUp {
                await authVM.signUp(
                    displayName: displayName.trimmingCharacters(in: .whitespaces),
                    email: email.trimmingCharacters(in: .whitespaces),
                    password: password
                )
            } else {
                await authVM.signIn(
                    email: email.trimmingCharacters(in: .whitespaces),
                    password: password
                )
            }
        }
    }

    private func authField(
        _ placeholder: String,
        text: Binding<String>,
        contentType: UITextContentType? = nil,
        keyboard: UIKeyboardType = .default,
        secure: Bool = false
    ) -> some View {
        Group {
            if secure {
                SecureField(placeholder, text: text)
            } else {
                TextField(placeholder, text: text)
                    .keyboardType(keyboard)
                    .textInputAutocapitalization(keyboard == .emailAddress ? .never : .words)
                    .autocorrectionDisabled(keyboard == .emailAddress)
            }
        }
        .textContentType(contentType)
        .font(.system(size: 16))
        .foregroundStyle(AppColors.text)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(AppColors.cardBackground)
                .shadow(color: AppColors.cardShadow, radius: 4, y: 1)
        )
    }
}

#Preview {
    AuthView()
        .environment(AuthViewModel())
}
