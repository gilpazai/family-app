import Foundation

@MainActor
class LoginViewModel: ObservableObject {
    @Published var email = ""
    @Published var password = ""
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let authService = AuthService.shared
    private let sessionManager = SessionManager.shared

#if DEBUG
    func devLogin(role: UserRole) {
        let user = User(
            id: UUID(),
            email: "dev-\(role.rawValue)@familyapp.local",
            displayName: role.rawValue.capitalized,
            role: role,
            dateOfBirth: nil,
            createdAt: ""
        )
        sessionManager.currentUser = user
    }
#endif

    func login() async {
        guard !email.isEmpty, !password.isEmpty else {
            errorMessage = "Please enter email and password"
            return
        }

        isLoading = true
        errorMessage = nil

        do {
            let response = try await authService.login(email: email, password: password)
            sessionManager.setSession(token: response.token, user: response.user)
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }
}
