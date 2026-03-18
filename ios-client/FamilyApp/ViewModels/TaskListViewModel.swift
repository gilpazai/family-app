import Foundation

@MainActor
class TaskListViewModel: ObservableObject {
    @Published var tasks: [Task] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let taskService = TaskService.shared
    private let sessionManager = SessionManager.shared

    var pendingReviewTasks: [Task] {
        tasks.filter { $0.status == .pendingReview }
    }

    var assignedTasks: [Task] {
        tasks.filter { $0.status == .assigned }
    }

    var allActiveTasks: [Task] {
        let order: [TaskStatus] = [.assigned, .pendingReview, .completed]
        return tasks
            .filter { order.contains($0.status) }
            .sorted { order.firstIndex(of: $0.status)! < order.firstIndex(of: $1.status)! }
    }

    func loadTasks() async {
        isLoading = true
        errorMessage = nil
        do {
            tasks = try await taskService.fetchTasks()
            NotificationService.shared.rescheduleAll(tasks)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func completeTask(_ task: Task, photoUrl: String? = nil) async {
        isLoading = true
        errorMessage = nil
        do {
            let updated = try await taskService.updateTaskStatus(
                taskId: task.id.uuidString,
                status: .pendingReview,
                photoUrl: photoUrl
            )
            replaceTask(updated)
            NotificationService.shared.cancel(taskId: task.id)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func approveTask(_ task: Task) async {
        guard sessionManager.currentUser?.role == .admin else {
            errorMessage = "Only admins can approve tasks"
            return
        }
        isLoading = true
        errorMessage = nil
        do {
            let updated = try await taskService.updateTaskStatus(
                taskId: task.id.uuidString,
                status: .completed
            )
            replaceTask(updated)
            NotificationService.shared.cancel(taskId: task.id)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func rejectTask(_ task: Task) async {
        guard sessionManager.currentUser?.role == .admin else {
            errorMessage = "Only admins can reject tasks"
            return
        }
        isLoading = true
        errorMessage = nil
        do {
            let updated = try await taskService.updateTaskStatus(
                taskId: task.id.uuidString,
                status: .assigned
            )
            replaceTask(updated)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func deleteTask(_ task: Task) async {
        isLoading = true
        errorMessage = nil
        do {
            try await taskService.deleteTask(taskId: task.id.uuidString)
            tasks.removeAll { $0.id == task.id }
            NotificationService.shared.cancel(taskId: task.id)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func duplicateTask(_ task: Task) async {
        isLoading = true
        errorMessage = nil
        do {
            let newTask = try await taskService.duplicateTask(taskId: task.id.uuidString)
            tasks.append(newTask)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    private func replaceTask(_ updated: Task) {
        if let idx = tasks.firstIndex(where: { $0.id == updated.id }) {
            tasks[idx] = updated
        }
    }
}
