import SwiftUI

struct AdminAllTasksView: View {
    @ObservedObject var membersViewModel: FamilyMembersViewModel
    @StateObject private var taskViewModel = TaskListViewModel()
    @State private var showCreateTask = false
    @State private var editingTask: Task? = nil
    @State private var taskToDelete: Task? = nil
    @State private var showDeleteConfirm = false

    private let statusOrder: [TaskStatus] = [.draft, .assigned, .pendingReview, .completed]

    var body: some View {
        NavigationStack {
            Group {
                if taskViewModel.isLoading {
                    ProgressView("Loading...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if taskViewModel.tasks.isEmpty {
                    ContentUnavailableView(
                        "No Tasks",
                        systemImage: "checkmark.circle",
                        description: Text("Tap + to create a task.")
                    )
                } else {
                    List {
                        ForEach(statusOrder, id: \.self) { status in
                            let group = taskViewModel.tasks.filter { $0.status == status }
                            if !group.isEmpty {
                                Section(header: Text(status.displayName)) {
                                    ForEach(group) { task in
                                        TaskManagementRowView(
                                            task: task,
                                            members: membersViewModel.members,
                                            onEdit: { editingTask = task },
                                            onDuplicate: { _Concurrency.Task { await taskViewModel.duplicateTask(task) } },
                                            onDelete: {
                                                taskToDelete = task
                                                showDeleteConfirm = true
                                            }
                                        )
                                    }
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("All Tasks")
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
            .confirmationDialog(
                "Delete \"\(taskToDelete?.title ?? "")\"?",
                isPresented: $showDeleteConfirm,
                titleVisibility: .visible
            ) {
                Button("Delete", role: .destructive) {
                    if let task = taskToDelete {
                        _Concurrency.Task { await taskViewModel.deleteTask(task) }
                    }
                }
                Button("Cancel", role: .cancel) {}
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
}

private struct TaskManagementRowView: View {
    let task: Task
    let members: [FamilyMember]
    let onEdit: () -> Void
    let onDuplicate: () -> Void
    let onDelete: () -> Void

    private var assigneeName: String? {
        guard let id = task.assigneeId else { return nil }
        return members.first(where: { $0.id == id })?.displayName
    }

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(task.title).font(.subheadline).fontWeight(.medium)
                HStack(spacing: 6) {
                    if let name = assigneeName {
                        Label(name, systemImage: "person.fill")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    if task.rewardAmount > 0 {
                        Label(formattedReward, systemImage: "dollarsign")
                            .font(.caption)
                            .foregroundColor(.green)
                    }
                }
                if let dueDate = task.dueDate {
                    Text(dueDate).font(.caption2).foregroundColor(.secondary)
                }
            }
            Spacer()
            StatusBadge(status: task.status)
        }
        .padding(.vertical, 2)
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive, action: onDelete) {
                Label("Delete", systemImage: "trash")
            }
        }
        .swipeActions(edge: .leading, allowsFullSwipe: false) {
            Button(action: onEdit) {
                Label("Edit", systemImage: "pencil")
            }
            .tint(.blue)
        }
        .contextMenu {
            Button(action: onEdit) {
                Label("Edit", systemImage: "pencil")
            }
            Button(action: onDuplicate) {
                Label("Duplicate", systemImage: "plus.square.on.square")
            }
            Button(role: .destructive, action: onDelete) {
                Label("Delete", systemImage: "trash")
            }
        }
    }

    private var formattedReward: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        return formatter.string(from: NSDecimalNumber(decimal: task.rewardAmount)) ?? "0.00"
    }
}
