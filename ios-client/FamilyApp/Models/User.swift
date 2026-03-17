import Foundation

enum UserRole: String, Codable {
    case admin
    case teen
    case child
}

struct User: Codable, Identifiable {
    let id: UUID
    let email: String
    let displayName: String
    let role: UserRole
    let dateOfBirth: String?
    let createdAt: String
}

struct LoginResponse: Codable {
    let token: String
    let user: User
}
