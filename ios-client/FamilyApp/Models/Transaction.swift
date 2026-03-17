import Foundation

enum TransactionType: String, Codable {
    case credit
    case debit
}

struct Transaction: Codable, Identifiable {
    let id: UUID
    let userId: UUID
    let amount: Decimal
    let type: TransactionType
    let description: String?
    let referenceId: UUID?
    let createdAt: String

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case amount
        case type
        case description
        case referenceId = "reference_id"
        case createdAt = "created_at"
    }
}

struct TransactionPage: Codable {
    let transactions: [Transaction]
    let pagination: Pagination

    struct Pagination: Codable {
        let limit: Int
        let offset: Int
        let total: Int
    }
}

struct BalanceResponse: Codable {
    let userId: String
    let balance: Decimal

    enum CodingKeys: String, CodingKey {
        case userId
        case balance
    }
}

struct DeductionResponse: Codable {
    let transaction: Transaction
    let updatedBalance: Decimal
}
