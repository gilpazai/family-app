import Foundation

enum TaskStatus: String, Codable {
    case draft
    case assigned
    case pendingReview = "pending_review"
    case completed

    var displayName: String {
        switch self {
        case .draft: return "Draft"
        case .assigned: return "Assigned"
        case .pendingReview: return "Pending Review"
        case .completed: return "Completed"
        }
    }
}

struct Task: Codable, Identifiable {
    let id: UUID
    let assigneeId: UUID?
    let createdBy: UUID
    let title: String
    let description: String?
    let rewardAmount: Decimal
    let status: TaskStatus
    let requiresPhoto: Bool
    let photoUrl: String?
    let dueDate: String?
    let dueTime: String?
    let notificationMinutesBefore: Int?
    let createdAt: String
    let updatedAt: String

    enum CodingKeys: String, CodingKey {
        case id
        case assigneeId = "assignee_id"
        case createdBy = "created_by"
        case title
        case description
        case rewardAmount = "reward_amount"
        case status
        case requiresPhoto = "requires_photo"
        case photoUrl = "photo_url"
        case dueDate = "due_date"
        case dueTime = "due_time"
        case notificationMinutesBefore = "notification_minutes_before"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

struct TaskResponse: Codable {
    let task: Task
}

struct TaskListResponse: Codable {
    let tasks: [Task]
}
