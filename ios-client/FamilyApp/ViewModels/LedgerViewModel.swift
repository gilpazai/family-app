import Foundation

@MainActor
class LedgerViewModel: ObservableObject {
    @Published var balance: Decimal = 0
    @Published var transactions: [Transaction] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let ledgerService = LedgerService.shared
    private let sessionManager = SessionManager.shared

    var canDeduct: Bool {
        sessionManager.currentUser?.role == .admin
    }

    func loadBalance(userId: String) async {
        isLoading = true
        errorMessage = nil
        do {
            balance = try await ledgerService.fetchBalance(userId: userId)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func loadTransactions(userId: String) async {
        isLoading = true
        errorMessage = nil
        do {
            let page = try await ledgerService.fetchTransactions(userId: userId)
            transactions = page.transactions
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func submitDeduction(userId: String, amount: Decimal, description: String) async {
        guard canDeduct else {
            errorMessage = "Only admins can make deductions"
            return
        }
        isLoading = true
        errorMessage = nil
        do {
            let response = try await ledgerService.submitDeduction(userId: userId, amount: amount, description: description)
            balance = response.updatedBalance
            transactions.insert(response.transaction, at: 0)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
