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
        let body = try JSONEncoder().encode([
            "userId": userId,
            "amount": "\(amount)",
            "description": description,
        ])
        let request = try authorizedRequest(path: "/ledger/deduction", method: "POST", body: body)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 201 else {
            if let errorBody = try? JSONDecoder().decode([String: String].self, from: data),
               let message = errorBody["error"] {
                throw AuthError.serverError(message)
            }
            throw AuthError.invalidResponse
        }
        return try JSONDecoder().decode(DeductionResponse.self, from: data)
    }
}
