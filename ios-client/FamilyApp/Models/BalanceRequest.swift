import Foundation

struct BalanceRequest: Codable, Identifiable {
    let id: UUID
    let userId: UUID
    let amount: Decimal
    let type: TransactionType
    let reason: String
    let status: BalanceRequestStatus
    let displayName: String?
    let createdAt: String

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case amount
        case type
        case reason
        case status
        case displayName = "display_name"
        case createdAt = "created_at"
    }
}

enum BalanceRequestStatus: String, Codable {
    case pending
    case approved
    case rejected
}

struct BalanceRequestResponse: Codable {
    let request: BalanceRequest
}

struct BalanceRequestsResponse: Codable {
    let requests: [BalanceRequest]
}

struct ReviewRequestResponse: Codable {
    let status: BalanceRequestStatus
    let updatedBalance: Decimal?
}
