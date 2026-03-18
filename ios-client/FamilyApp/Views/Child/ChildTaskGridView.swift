import SwiftUI

struct ChildTaskGridView: View {
    @StateObject private var viewModel = TaskListViewModel()

    private let columns = [
        GridItem(.flexible()),
        GridItem(.flexible()),
    ]

    var body: some View {
        NavigationView {
            Group {
                if viewModel.isLoading {
                    ProgressView("Loading tasks...")
                } else if viewModel.tasks.isEmpty {
                    Text("No tasks yet!")
                        .font(.title2)
                        .foregroundColor(.secondary)
                } else {
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 20) {
                            ForEach(viewModel.tasks) { task in
                                ChildTaskCardView(task: task, viewModel: viewModel)
                            }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("My Chores")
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
        .accessibilityIdentifier("childTaskGridView")
    }
}

private struct ChildTaskCardView: View {
    let task: Task
    @ObservedObject var viewModel: TaskListViewModel
    @State private var tapped = false

    var isCompleted: Bool { task.status == .completed }
    var isPendingReview: Bool { task.status == .pendingReview }

    var body: some View {
        Button {
            guard task.status == .assigned && !tapped else { return }
            tapped = true
            _Concurrency.Task {
                await viewModel.completeTask(self.task)
                tapped = false
            }
        } label: {
            VStack(spacing: 12) {
                Image(systemName: iconName)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 60, height: 60)
                    .foregroundColor(iconColor)

                Text(task.title)
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .foregroundColor(isCompleted ? .secondary : .primary)

                Text("$\(NSDecimalNumber(decimal: task.rewardAmount), formatter: currencyFormatter)")
                    .font(.subheadline)
                    .foregroundColor(.green)
            }
            .padding()
            .frame(maxWidth: .infinity, minHeight: 160)
            .background(isCompleted ? Color(.systemGray4) : Color(.systemGray6))
            .cornerRadius(16)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("childTaskCard_\(task.id)")
        .disabled(task.status != .assigned || tapped)
    }

    private var iconName: String {
        if isCompleted { return "checkmark.circle.fill" }
        if isPendingReview { return "clock.fill" }
        return "circle"
    }

    private var iconColor: Color {
        if isCompleted { return .gray }
        if isPendingReview { return .orange }
        return .blue
    }

    private var currencyFormatter: NumberFormatter {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.minimumFractionDigits = 2
        f.maximumFractionDigits = 2
        return f
    }
}
