import Foundation

@MainActor
class CreateTaskViewModel: ObservableObject {
    @Published var title = ""
    @Published var description = ""
    @Published var rewardAmount = ""
    @Published var selectedAssigneeId: String? = nil
    @Published var dueDate: Date = Date()
    @Published var hasDueDate = false
    @Published var hasDueTime = false
    @Published var dueTime: Date = Date()
    @Published var notificationMinutesBefore: Int = 30
    @Published var requiresPhoto = false
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var didSave = false

    let notificationOptions = [15, 30, 60, 120]

    private let taskService = TaskService.shared
    private let editingTaskId: String?

    init(editingTask: Task? = nil) {
        editingTaskId = editingTask?.id.uuidString
        guard let task = editingTask else { return }

        title = task.title
        description = task.description ?? ""
        rewardAmount = NSDecimalNumber(decimal: task.rewardAmount).stringValue
        selectedAssigneeId = task.assigneeId?.uuidString
        requiresPhoto = task.requiresPhoto

        if let dueDateStr = task.dueDate {
            hasDueDate = true
            let df = DateFormatter()
            df.dateFormat = "yyyy-MM-dd"
            dueDate = df.date(from: dueDateStr) ?? Date()
        }
        if let dueTimeStr = task.dueTime {
            hasDueTime = true
            let tf = DateFormatter()
            tf.dateFormat = "HH:mm:ss"
            if let t = tf.date(from: dueTimeStr) {
                dueTime = t
            } else {
                let tf2 = DateFormatter()
                tf2.dateFormat = "HH:mm"
                dueTime = tf2.date(from: dueTimeStr) ?? Date()
            }
        }
        if let nmb = task.notificationMinutesBefore {
            notificationMinutesBefore = nmb
        }
    }

    func save() async {
        guard !title.trimmingCharacters(in: .whitespaces).isEmpty else {
            errorMessage = "Title is required"
            return
        }
        let reward = Decimal(string: rewardAmount) ?? 0
        isLoading = true
        errorMessage = nil

        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
        let timeFormatter = DateFormatter()
        timeFormatter.dateFormat = "HH:mm"

        let dueDateStr = hasDueDate ? dateFormatter.string(from: dueDate) : nil
        let dueTimeStr = (hasDueDate && hasDueTime) ? timeFormatter.string(from: dueTime) : nil
        let notifMinutes = hasDueDate ? notificationMinutesBefore : nil

        do {
            if let taskId = editingTaskId {
                _ = try await taskService.updateTask(
                    taskId: taskId,
                    title: title,
                    description: description.isEmpty ? nil : description,
                    rewardAmount: reward,
                    assigneeId: selectedAssigneeId,
                    requiresPhoto: requiresPhoto,
                    dueDate: dueDateStr,
                    dueTime: dueTimeStr,
                    notificationMinutesBefore: notifMinutes
                )
            } else {
                _ = try await taskService.createTask(
                    title: title,
                    description: description.isEmpty ? nil : description,
                    rewardAmount: reward,
                    assigneeId: selectedAssigneeId,
                    requiresPhoto: requiresPhoto,
                    dueDate: dueDateStr,
                    dueTime: dueTimeStr,
                    notificationMinutesBefore: notifMinutes
                )
            }
            didSave = true
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
