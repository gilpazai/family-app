import SwiftUI

struct CreateTaskView: View {
    @StateObject private var viewModel: CreateTaskViewModel
    @ObservedObject var membersViewModel: FamilyMembersViewModel
    @Environment(\.dismiss) private var dismiss
    private let isEditing: Bool

    var onSaved: (() -> Void)?

    // Default init: create new task
    init(membersViewModel: FamilyMembersViewModel, onSaved: (() -> Void)? = nil) {
        _viewModel = StateObject(wrappedValue: CreateTaskViewModel())
        self.membersViewModel = membersViewModel
        self.onSaved = onSaved
        self.isEditing = false
    }

    // Edit init: pre-populate form from existing task
    init(editingTask: Task, membersViewModel: FamilyMembersViewModel, onSaved: (() -> Void)? = nil) {
        _viewModel = StateObject(wrappedValue: CreateTaskViewModel(editingTask: editingTask))
        self.membersViewModel = membersViewModel
        self.onSaved = onSaved
        self.isEditing = true
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Task Details") {
                    TextField("Title", text: $viewModel.title)
                    TextField("Description (optional)", text: $viewModel.description)
                    TextField("Reward ($)", text: $viewModel.rewardAmount)
                        .keyboardType(.decimalPad)
                }

                Section("Assign To") {
                    Picker("Assignee", selection: $viewModel.selectedAssigneeId) {
                        Text("Unassigned").tag(Optional<String>.none)
                        ForEach(membersViewModel.members.filter { $0.role.rawValue != "admin" }, id: \.id) { member in
                            Text(member.displayName).tag(Optional(member.id.uuidString))
                        }
                    }
                }

                Section("Schedule") {
                    Toggle("Set due date", isOn: $viewModel.hasDueDate)
                    if viewModel.hasDueDate {
                        DatePicker("Due date", selection: $viewModel.dueDate, displayedComponents: .date)
                        Toggle("Set due time", isOn: $viewModel.hasDueTime)
                        if viewModel.hasDueTime {
                            DatePicker("Due time", selection: $viewModel.dueTime, displayedComponents: .hourAndMinute)
                        }
                        Picker("Notify before", selection: $viewModel.notificationMinutesBefore) {
                            ForEach(viewModel.notificationOptions, id: \.self) { minutes in
                                Text(minuteLabel(minutes)).tag(minutes)
                            }
                        }
                    }
                }

                Section("Verification") {
                    Toggle("Requires photo", isOn: $viewModel.requiresPhoto)
                }

                if let error = viewModel.errorMessage {
                    Section {
                        Text(error).foregroundStyle(.red).font(.caption)
                    }
                }
            }
            .navigationTitle(isEditing ? "Edit Task" : "New Task")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarItems(
                leading: Button("Cancel") { dismiss() },
                trailing: Button("Save") { handleSave() }.disabled(viewModel.isLoading)
            )
            .onChange(of: viewModel.didSave) { saved in
                if saved { onSaved?(); dismiss() }
            }
        }
    }

    private func handleSave() {
        _Concurrency.Task { await viewModel.save() }
    }

    private func minuteLabel(_ minutes: Int) -> String {
        if minutes < 60 { return "\(minutes) min before" }
        return "\(minutes / 60) hr before"
    }
}
