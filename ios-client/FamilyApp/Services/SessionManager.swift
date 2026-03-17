import Foundation

@MainActor
class SessionManager: ObservableObject {
    static let shared = SessionManager()

    @Published var currentUser: User?
    @Published var token: String?

    private init() {
        if let savedToken = KeychainHelper.getToken() {
            self.token = savedToken
            self.currentUser = decodeUserFromToken(savedToken)
        }
    }

    func setSession(token: String, user: User) {
        self.token = token
        self.currentUser = user
        KeychainHelper.saveToken(token)
    }

    func logout() {
        self.token = nil
        self.currentUser = nil
        KeychainHelper.deleteToken()
    }

    private func decodeUserFromToken(_ token: String) -> User? {
        let parts = token.split(separator: ".")
        guard parts.count == 3 else { return nil }

        var base64 = String(parts[1])
        while base64.count % 4 != 0 {
            base64.append("=")
        }

        guard let data = Data(base64Encoded: base64),
              let payload = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let userId = payload["userId"] as? String,
              let email = payload["email"] as? String,
              let roleString = payload["role"] as? String,
              let role = UserRole(rawValue: roleString),
              let uuid = UUID(uuidString: userId) else {
            return nil
        }

        return User(
            id: uuid,
            email: email,
            displayName: email,
            role: role,
            dateOfBirth: nil,
            createdAt: ""
        )
    }
}
