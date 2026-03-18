import Foundation

enum AuthError: LocalizedError {
    case invalidURL
    case invalidResponse
    case serverError(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid server URL"
        case .invalidResponse: return "Invalid response from server"
        case .serverError(let message): return message
        }
    }
}

class AuthService {
    static let shared = AuthService()
    private let baseURL = "https://backend-six-taupe-97.vercel.app"

    private init() {}

    func login(email: String, password: String) async throws -> LoginResponse {
        guard let url = URL(string: "\(baseURL)/auth/login") else {
            throw AuthError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(["email": email, "password": password])

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AuthError.invalidResponse
        }

        if httpResponse.statusCode == 200 {
            let decoder = JSONDecoder()
            return try decoder.decode(LoginResponse.self, from: data)
        }

        if let errorBody = try? JSONDecoder().decode([String: String].self, from: data),
           let message = errorBody["error"] {
            throw AuthError.serverError(message)
        }

        throw AuthError.serverError("Login failed with status \(httpResponse.statusCode)")
    }

    func register(email: String, password: String, displayName: String, role: String, dateOfBirth: String?) async throws -> User {
        guard let url = URL(string: "\(baseURL)/auth/register") else {
            throw AuthError.invalidURL
        }

        var body: [String: String] = [
            "email": email,
            "password": password,
            "displayName": displayName,
            "role": role,
        ]
        if let dob = dateOfBirth {
            body["dateOfBirth"] = dob
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AuthError.invalidResponse
        }

        if httpResponse.statusCode == 201 {
            let wrapper = try JSONDecoder().decode([String: User].self, from: data)
            guard let user = wrapper["user"] else { throw AuthError.invalidResponse }
            return user
        }

        if let errorBody = try? JSONDecoder().decode([String: String].self, from: data),
           let message = errorBody["error"] {
            throw AuthError.serverError(message)
        }

        throw AuthError.serverError("Registration failed with status \(httpResponse.statusCode)")
    }
}
