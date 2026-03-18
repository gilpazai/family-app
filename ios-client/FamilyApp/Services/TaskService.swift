import Foundation

class TaskService {
    static let shared = TaskService()
    private let baseURL = "https://backend-six-taupe-97.vercel.app"

    private init() {}

    private func authorizedRequest(path: String, method: String = "GET", body: Data? = nil) throws -> URLRequest {
        guard let url = URL(string: "\(baseURL)\(path)") else {
            throw AuthError.invalidURL
        }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let token = KeychainHelper.getToken() {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        request.httpBody = body
        return request
    }

    func fetchTasks() async throws -> [Task] {
        let request = try authorizedRequest(path: "/tasks")
        let (data, _) = try await URLSession.shared.data(for: request)
        let response = try JSONDecoder().decode(TaskListResponse.self, from: data)
        return response.tasks
    }

    func createTask(title: String, description: String?, rewardAmount: Decimal, assigneeId: String?, requiresPhoto: Bool, dueDate: String? = nil, dueTime: String? = nil, notificationMinutesBefore: Int? = nil) async throws -> Task {
        var body: [String: Any] = [
            "title": title,
            "rewardAmount": NSDecimalNumber(decimal: rewardAmount).doubleValue,
            "requiresPhoto": requiresPhoto,
        ]
        if let desc = description { body["description"] = desc }
        if let aid = assigneeId { body["assigneeId"] = aid }
        if let dd = dueDate { body["dueDate"] = dd }
        if let dt = dueTime { body["dueTime"] = dt }
        if let nmb = notificationMinutesBefore { body["notificationMinutesBefore"] = nmb }

        let encoded = try JSONSerialization.data(withJSONObject: body)
        let request = try authorizedRequest(path: "/tasks", method: "POST", body: encoded)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 201 else {
            if let errorBody = try? JSONDecoder().decode([String: String].self, from: data),
               let message = errorBody["error"] {
                throw AuthError.serverError(message)
            }
            throw AuthError.invalidResponse
        }
        return try JSONDecoder().decode(TaskResponse.self, from: data).task
    }

    func updateTask(taskId: String, title: String, description: String?, rewardAmount: Decimal, assigneeId: String?, requiresPhoto: Bool, dueDate: String?, dueTime: String?, notificationMinutesBefore: Int?) async throws -> Task {
        var body: [String: Any] = [
            "title": title,
            "rewardAmount": NSDecimalNumber(decimal: rewardAmount).doubleValue,
            "requiresPhoto": requiresPhoto,
        ]
        body["description"] = description as Any
        if let aid = assigneeId { body["assigneeId"] = aid }
        if let dd = dueDate { body["dueDate"] = dd }
        if let dt = dueTime { body["dueTime"] = dt }
        if let nmb = notificationMinutesBefore { body["notificationMinutesBefore"] = nmb }

        let encoded = try JSONSerialization.data(withJSONObject: body)
        let request = try authorizedRequest(path: "/tasks/\(taskId)", method: "PATCH", body: encoded)
        let (data, _) = try await URLSession.shared.data(for: request)
        return try JSONDecoder().decode(TaskResponse.self, from: data).task
    }

    func deleteTask(taskId: String) async throws {
        let request = try authorizedRequest(path: "/tasks/\(taskId)", method: "DELETE")
        let (_, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 204 else {
            throw AuthError.invalidResponse
        }
    }

    func duplicateTask(taskId: String) async throws -> Task {
        let request = try authorizedRequest(path: "/tasks/\(taskId)/duplicate", method: "POST")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 201 else {
            if let errorBody = try? JSONDecoder().decode([String: String].self, from: data),
               let message = errorBody["error"] {
                throw AuthError.serverError(message)
            }
            throw AuthError.invalidResponse
        }
        return try JSONDecoder().decode(TaskResponse.self, from: data).task
    }

    func updateTaskStatus(taskId: String, status: TaskStatus, assigneeId: String? = nil, photoUrl: String? = nil) async throws -> Task {
        var body: [String: Any] = ["status": status.rawValue]
        if let aid = assigneeId { body["assigneeId"] = aid }
        if let url = photoUrl { body["photoUrl"] = url }

        let encoded = try JSONSerialization.data(withJSONObject: body)
        let request = try authorizedRequest(path: "/tasks/\(taskId)", method: "PATCH", body: encoded)
        let (data, _) = try await URLSession.shared.data(for: request)
        return try JSONDecoder().decode(TaskResponse.self, from: data).task
    }
}
