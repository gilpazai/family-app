import SwiftUI

struct TeenTaskListView: View {
    @StateObject private var viewModel = TaskListViewModel()

    var body: some View {
        NavigationView {
            Group {
                if viewModel.isLoading {
                    ProgressView("Loading tasks...")
                } else if viewModel.tasks.isEmpty {
                    Text("No tasks assigned")
                        .foregroundColor(.secondary)
                } else {
                    List(viewModel.tasks) { task in
                        TeenTaskRowView(task: task, viewModel: viewModel)
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("My Tasks")
            .alert("Error", isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
        }
        .task { await viewModel.loadTasks() }
        .accessibilityIdentifier("teenTaskListView")
    }
}

private struct TeenTaskRowView: View {
    let task: Task
    @ObservedObject var viewModel: TaskListViewModel

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(task.title)
                    .font(.headline)
                    .foregroundColor(task.status == .completed ? .secondary : .primary)
                if let description = task.description {
                    Text(description)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Text("Reward: $\(NSDecimalNumber(decimal: task.rewardAmount), formatter: currencyFormatter)")
                    .font(.subheadline)
                    .foregroundColor(.green)
            }

            Spacer()

            switch task.status {
            case .assigned:
                Button("Mark Done") {
                    _Concurrency.Task { await viewModel.completeTask(task) }
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("markDoneButton_\(task.id)")
            case .pendingReview:
                Label("Pending Review", systemImage: "clock")
                    .font(.caption)
                    .foregroundColor(.orange)
            case .completed:
                Label("Done", systemImage: "checkmark.circle.fill")
                    .font(.caption)
                    .foregroundColor(.green)
            case .draft:
                EmptyView()
            }
        }
        .padding(.vertical, 4)
        .opacity(task.status == .completed ? 0.6 : 1.0)
    }

    private var currencyFormatter: NumberFormatter {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.minimumFractionDigits = 2
        f.maximumFractionDigits = 2
        return f
    }
}
