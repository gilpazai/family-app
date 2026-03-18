import SwiftUI

struct AdminTaskInboxView: View {
    @ObservedObject var viewModel: TaskListViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Task Inbox")
                .font(.title2)
                .bold()

            if viewModel.pendingReviewTasks.isEmpty {
                Text("No tasks awaiting review")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            } else {
                ForEach(viewModel.pendingReviewTasks) { task in
                    AdminTaskRowView(task: task, viewModel: viewModel)
                }
            }
        }
        .accessibilityIdentifier("adminTaskInboxView")
    }
}

private struct AdminTaskRowView: View {
    let task: Task
    @ObservedObject var viewModel: TaskListViewModel

    var body: some View {
        HStack(spacing: 12) {
            // Photo thumbnail if present
            if let photoUrl = task.photoUrl, let url = URL(string: photoUrl) {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    Color(.systemGray5)
                }
                .frame(width: 48, height: 48)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            } else {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(.systemGray5))
                    .frame(width: 48, height: 48)
                    .overlay(
                        Image(systemName: "photo")
                            .foregroundColor(.secondary)
                    )
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(task.title)
                    .font(.headline)
                Text("Reward: $\(NSDecimalNumber(decimal: task.rewardAmount), formatter: currencyFormatter)")
                    .font(.caption)
                    .foregroundColor(.green)
            }

            Spacer()
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                _Concurrency.Task { await viewModel.rejectTask(task) }
            } label: {
                Label("Reject", systemImage: "xmark.circle.fill")
            }
        }
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            Button {
                _Concurrency.Task { await viewModel.approveTask(task) }
            } label: {
                Label("Approve", systemImage: "checkmark.circle.fill")
            }
            .tint(.green)
        }
        .accessibilityIdentifier("adminTaskRow_\(task.id)")
    }

    private var currencyFormatter: NumberFormatter {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.minimumFractionDigits = 2
        f.maximumFractionDigits = 2
        return f
    }
}
