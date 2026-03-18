import Foundation

class LedgerService {
    static let shared = LedgerService()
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

    func fetchBalance(userId: String) async throws -> Decimal {
        let request = try authorizedRequest(path: "/ledger/balance/\(userId)")
        let (data, _) = try await URLSession.shared.data(for: request)
        let response = try JSONDecoder().decode(BalanceResponse.self, from: data)
        return response.balance
    }

    func fetchTransactions(userId: String, limit: Int = 20, offset: Int = 0) async throws -> TransactionPage {
        let request = try authorizedRequest(path: "/ledger/transactions/\(userId)?limit=\(limit)&offset=\(offset)")
        let (data, _) = try await URLSession.shared.data(for: request)
        return try JSONDecoder().decode(TransactionPage.self, from: data)
    }

    func submitDeduction(userId: String, amount: Decimal, description: String) async throws -> DeductionResponse {
        let body: [String: Any] = [
            "userId": userId,
            "amount": NSDecimalNumber(decimal: amount).doubleValue,
            "description": description,
        ]
        let encoded = try JSONSerialization.data(withJSONObject: body)
        let request = try authorizedRequest(path: "/ledger/deduction", method: "POST", body: encoded)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 201 else {
            throw apiError(from: data, fallback: "Deduction failed")
        }
        return try JSONDecoder().decode(DeductionResponse.self, from: data)
    }

    func submitCredit(userId: String, amount: Decimal, description: String) async throws -> DeductionResponse {
        let body: [String: Any] = [
            "userId": userId,
            "amount": NSDecimalNumber(decimal: amount).doubleValue,
            "description": description,
        ]
        let encoded = try JSONSerialization.data(withJSONObject: body)
        let request = try authorizedRequest(path: "/ledger/credit", method: "POST", body: encoded)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 201 else {
            throw apiError(from: data, fallback: "Credit failed")
        }
        return try JSONDecoder().decode(DeductionResponse.self, from: data)
    }

    func submitRequest(amount: Decimal, type: TransactionType, reason: String) async throws -> BalanceRequest {
        let body: [String: Any] = [
            "amount": NSDecimalNumber(decimal: amount).doubleValue,
            "type": type.rawValue,
            "reason": reason,
        ]
        let encoded = try JSONSerialization.data(withJSONObject: body)
        let request = try authorizedRequest(path: "/ledger/request", method: "POST", body: encoded)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 201 else {
            throw apiError(from: data, fallback: "Request failed")
        }
        return try JSONDecoder().decode(BalanceRequestResponse.self, from: data).request
    }

    func fetchPendingRequests() async throws -> [BalanceRequest] {
        let request = try authorizedRequest(path: "/ledger/requests")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            // Route not yet available or error — return empty rather than crash
            return []
        }
        return try JSONDecoder().decode(BalanceRequestsResponse.self, from: data).requests
    }

    func reviewRequest(requestId: String, approve: Bool) async throws -> ReviewRequestResponse {
        let body = try JSONSerialization.data(withJSONObject: ["status": approve ? "approved" : "rejected"])
        let request = try authorizedRequest(path: "/ledger/requests/\(requestId)", method: "PATCH", body: body)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw apiError(from: data, fallback: "Review failed")
        }
        return try JSONDecoder().decode(ReviewRequestResponse.self, from: data)
    }

    /// Extracts a JSON `{"error":"..."}` message from an error response body,
    /// falling back to a generic message if the body is HTML or unparseable.
    private func apiError(from data: Data, fallback: String) -> AuthError {
        if let body = try? JSONDecoder().decode([String: String].self, from: data),
           let message = body["error"] {
            return .serverError(message)
        }
        return .serverError(fallback)
    }
}
