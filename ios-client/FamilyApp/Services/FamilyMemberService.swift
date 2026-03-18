import Foundation

enum FamilyMemberError: LocalizedError {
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

class FamilyMemberService {
    static let shared = FamilyMemberService()
    private let baseURL = "https://backend-six-taupe-97.vercel.app"

    private init() {}

    func fetchMembers(token: String) async throws -> [FamilyMember] {
        guard let url = URL(string: "\(baseURL)/auth/users") else {
            throw FamilyMemberError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw FamilyMemberError.invalidResponse
        }

        if httpResponse.statusCode == 200 {
            let decoder = JSONDecoder()
            let result = try decoder.decode(FamilyMembersResponse.self, from: data)
            return result.users
        }

        if let errorBody = try? JSONDecoder().decode([String: String].self, from: data),
           let message = errorBody["error"] {
            throw FamilyMemberError.serverError(message)
        }

        throw FamilyMemberError.serverError("Request failed with status \(httpResponse.statusCode)")
    }

    func addMember(
        email: String,
        password: String,
        displayName: String,
        role: String,
        dateOfBirth: String?
    ) async throws -> FamilyMember {
        let user = try await AuthService.shared.register(
            email: email,
            password: password,
            displayName: displayName,
            role: role,
            dateOfBirth: dateOfBirth
        )
        return FamilyMember(
            id: user.id,
            email: user.email,
            displayName: user.displayName,
            role: user.role,
            dateOfBirth: user.dateOfBirth,
            createdAt: user.createdAt
        )
    }
}
