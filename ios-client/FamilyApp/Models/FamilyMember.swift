import Foundation

struct FamilyMember: Codable, Identifiable {
    let id: UUID
    let email: String
    let displayName: String
    let role: UserRole
    let dateOfBirth: String?
    let createdAt: String
}

struct FamilyMembersResponse: Codable {
    let users: [FamilyMember]
}
