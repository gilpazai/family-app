import Foundation

enum EventDraftStatus: String, Codable {
    case draft
    case approved
    case rejected
}

struct ParsedEventData: Codable {
    let title: String
    let date: String?
    let time: String?
    let location: String?
    let participants: [String]?
    let notes: String?
    let confidence: Double
}

struct EventDraft: Codable, Identifiable {
    let id: UUID
    let rawText: String
    let parsedData: ParsedEventData
    let status: EventDraftStatus
    let createdBy: UUID?
    let createdAt: String
    let updatedAt: String

    enum CodingKeys: String, CodingKey {
        case id
        case rawText = "raw_text"
        case parsedData = "parsed_data"
        case status
        case createdBy = "created_by"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

struct EventDraftListResponse: Codable {
    let drafts: [EventDraft]
}

struct EventDraftResponse: Codable {
    let draft: EventDraft
}
