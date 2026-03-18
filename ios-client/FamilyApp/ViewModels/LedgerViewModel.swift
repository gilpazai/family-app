import Foundation

@MainActor
class LedgerViewModel: ObservableObject {
    @Published var balance: Decimal = 0
    @Published var transactions: [Transaction] = []
    @Published var kidBalances: [String: Decimal] = [:]
    @Published var pendingRequests: [BalanceRequest] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var successMessage: String?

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

    func loadKidBalances(memberIds: [String]) async {
        await withTaskGroup(of: (String, Decimal?).self) { group in
            for id in memberIds {
                group.addTask { [weak self] in
                    guard let self else { return (id, nil) }
                    let bal = try? await self.ledgerService.fetchBalance(userId: id)
                    return (id, bal)
                }
            }
            for await (id, bal) in group {
                if let bal { kidBalances[id] = bal }
            }
        }
    }

    func loadPendingRequests() async {
        isLoading = true
        errorMessage = nil
        do {
            pendingRequests = try await ledgerService.fetchPendingRequests()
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
            kidBalances[userId] = response.updatedBalance
            balance = response.updatedBalance
            transactions.insert(response.transaction, at: 0)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func submitCredit(userId: String, amount: Decimal, description: String) async {
        guard canDeduct else {
            errorMessage = "Only admins can add credit"
            return
        }
        isLoading = true
        errorMessage = nil
        do {
            let response = try await ledgerService.submitCredit(userId: userId, amount: amount, description: description)
            kidBalances[userId] = response.updatedBalance
            balance = response.updatedBalance
            transactions.insert(response.transaction, at: 0)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func approveRequest(_ request: BalanceRequest) async {
        isLoading = true
        errorMessage = nil
        do {
            let result = try await ledgerService.reviewRequest(requestId: request.id.uuidString, approve: true)
            pendingRequests.removeAll { $0.id == request.id }
            if let newBalance = result.updatedBalance {
                kidBalances[request.userId.uuidString] = newBalance
            }
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func rejectRequest(_ request: BalanceRequest) async {
        isLoading = true
        errorMessage = nil
        do {
            _ = try await ledgerService.reviewRequest(requestId: request.id.uuidString, approve: false)
            pendingRequests.removeAll { $0.id == request.id }
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func submitRequest(amount: Decimal, type: TransactionType, reason: String) async {
        isLoading = true
        errorMessage = nil
        successMessage = nil
        do {
            _ = try await ledgerService.submitRequest(amount: amount, type: type, reason: reason)
            successMessage = "Request sent to parents for approval."
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
