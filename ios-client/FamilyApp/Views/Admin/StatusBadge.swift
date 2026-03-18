import SwiftUI

struct StatusBadge: View {
    let status: TaskStatus

    var body: some View {
        Text(label)
            .font(.caption2).bold()
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color.opacity(0.15))
            .foregroundColor(color)
            .cornerRadius(8)
    }

    private var label: String {
        switch status {
        case .draft: return "Draft"
        case .assigned: return "To Do"
        case .pendingReview: return "Review"
        case .completed: return "Done"
        }
    }

    private var color: Color {
        switch status {
        case .draft: return .gray
        case .assigned: return .blue
        case .pendingReview: return .orange
        case .completed: return .green
        }
    }
}
