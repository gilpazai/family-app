import Foundation

class EventService {
    static let shared = EventService()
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

    func parseMessage(rawText: String) async throws -> EventDraft {
        let body = try JSONEncoder().encode(["rawText": rawText])
        let request = try authorizedRequest(path: "/events/parse", method: "POST", body: body)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 201 else {
            if let errorBody = try? JSONDecoder().decode([String: String].self, from: data),
               let message = errorBody["error"] {
                throw AuthError.serverError(message)
            }
            throw AuthError.invalidResponse
        }
        return try JSONDecoder().decode(EventDraftResponse.self, from: data).draft
    }

    func fetchDrafts() async throws -> [EventDraft] {
        let request = try authorizedRequest(path: "/events/drafts")
        let (data, _) = try await URLSession.shared.data(for: request)
        return try JSONDecoder().decode(EventDraftListResponse.self, from: data).drafts
    }

    func updateDraftStatus(draftId: String, status: EventDraftStatus) async throws -> EventDraft {
        let body = try JSONEncoder().encode(["status": status.rawValue])
        let request = try authorizedRequest(path: "/events/drafts/\(draftId)", method: "PATCH", body: body)
        let (data, _) = try await URLSession.shared.data(for: request)
        return try JSONDecoder().decode(EventDraftResponse.self, from: data).draft
    }
}
