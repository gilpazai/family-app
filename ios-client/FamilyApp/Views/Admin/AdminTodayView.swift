import SwiftUI

struct AdminTodayView: View {
    @ObservedObject var membersViewModel: FamilyMembersViewModel
    @StateObject private var taskViewModel = TaskListViewModel()
    @State private var showCreateTask = false
    @State private var editingTask: Task? = nil

    var body: some View {
        NavigationStack {
            Group {
                if taskViewModel.isLoading {
                    ProgressView("Loading...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 20) {
                            if !taskViewModel.pendingReviewTasks.isEmpty {
                                pendingReviewSection
                            }
                            tasksByKidSection
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("Today")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showCreateTask = true }) {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showCreateTask) {
                CreateTaskView(membersViewModel: membersViewModel) {
                    _Concurrency.Task { await taskViewModel.loadTasks() }
                }
            }
            .sheet(item: $editingTask) { task in
                CreateTaskView(editingTask: task, membersViewModel: membersViewModel) {
                    _Concurrency.Task { await taskViewModel.loadTasks() }
                }
            }
            .alert("Error", isPresented: Binding(
                get: { taskViewModel.errorMessage != nil },
                set: { if !$0 { taskViewModel.errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(taskViewModel.errorMessage ?? "")
            }
        }
        .task { await taskViewModel.loadTasks() }
    }

    private var pendingReviewSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Needs Review")
                .font(.title3).bold()
            ForEach(taskViewModel.pendingReviewTasks) { task in
                AdminTaskRowView(task: task, viewModel: taskViewModel, members: membersViewModel.members)
            }
        }
    }

    private var tasksByKidSection: some View {
        let nonAdminMembers = membersViewModel.members.filter { $0.role.rawValue != "admin" }
        let allActiveTasks = taskViewModel.tasks.filter { $0.status != .completed }

        return VStack(alignment: .leading, spacing: 20) {
            if nonAdminMembers.isEmpty && allActiveTasks.isEmpty {
                Text("No tasks for today")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            } else {
                ForEach(nonAdminMembers) { member in
                    let memberTasks = taskViewModel.tasks.filter {
                        $0.assigneeId?.uuidString == member.id.uuidString
                    }
                    if !memberTasks.isEmpty {
                        kidSection(member: member, tasks: memberTasks)
                    }
                }

                let unassigned = taskViewModel.tasks.filter { $0.assigneeId == nil }
                if !unassigned.isEmpty {
                    kidSection(name: "Unassigned", tasks: unassigned)
                }
            }
        }
    }

    private func kidSection(member: FamilyMember, tasks: [Task]) -> some View {
        kidSection(name: member.displayName, tasks: tasks)
    }

    private func kidSection(name: String, tasks: [Task]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(name)
                .font(.title3).bold()
            ForEach(tasks) { task in
                TaskStatusRowView(task: task, viewModel: taskViewModel, editingTask: $editingTask)
            }
        }
    }
}

private struct AdminTaskRowView: View {
    let task: Task
    @ObservedObject var viewModel: TaskListViewModel
    let members: [FamilyMember]

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(task.title).font(.headline)
                if let assigneeName = members.first(where: { $0.id == task.assigneeId })?.displayName {
                    Text(assigneeName).font(.caption).foregroundColor(.secondary)
                }
                Text("$\(task.rewardAmount as NSDecimalNumber, formatter: currencyFormatter)")
                    .font(.caption).foregroundColor(.green)
            }
            Spacer()
            StatusBadge(status: task.status)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                _Concurrency.Task { await viewModel.rejectTask(task) }
            } label: { Label("Reject", systemImage: "xmark.circle.fill") }
        }
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            Button {
                _Concurrency.Task { await viewModel.approveTask(task) }
            } label: { Label("Approve", systemImage: "checkmark.circle.fill") }
            .tint(.green)
        }
    }

    private var currencyFormatter: NumberFormatter {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.minimumFractionDigits = 2
        f.maximumFractionDigits = 2
        return f
    }
}

private struct TaskStatusRowView: View {
    let task: Task
    @ObservedObject var viewModel: TaskListViewModel
    @Binding var editingTask: Task?

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(task.title).font(.subheadline)
                if let t = task.dueTime {
                    Text(t).font(.caption).foregroundColor(.secondary)
                }
            }
            Spacer()
            StatusBadge(status: task.status)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color(.systemGray6))
        .cornerRadius(8)
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive) {
                _Concurrency.Task { await viewModel.deleteTask(task) }
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
        .swipeActions(edge: .leading, allowsFullSwipe: false) {
            Button {
                editingTask = task
            } label: {
                Label("Edit", systemImage: "pencil")
            }
            .tint(.blue)
        }
        .contextMenu {
            Button {
                editingTask = task
            } label: {
                Label("Edit", systemImage: "pencil")
            }
            Button {
                _Concurrency.Task { await viewModel.duplicateTask(task) }
            } label: {
                Label("Duplicate", systemImage: "plus.square.on.square")
            }
            Button(role: .destructive) {
                _Concurrency.Task { await viewModel.deleteTask(task) }
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }
}
