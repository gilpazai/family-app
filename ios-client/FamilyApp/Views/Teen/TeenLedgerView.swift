import SwiftUI

struct TeenLedgerView: View {
    let userId: String
    @StateObject private var viewModel = LedgerViewModel()

    var body: some View {
        VStack(spacing: 0) {
            balanceHeader
            Divider()
            transactionList
        }
        .task {
            await viewModel.loadBalance(userId: userId)
            await viewModel.loadTransactions(userId: userId)
        }
    }

    private var balanceHeader: some View {
        VStack(spacing: 4) {
            Text("My Balance")
                .font(.caption)
                .foregroundColor(.secondary)
            Text("$\(viewModel.balance as NSDecimalNumber, formatter: decimalFormatter)")
                .font(.system(size: 36, weight: .bold, design: .rounded))
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.systemGroupedBackground))
    }

    private var transactionList: some View {
        Group {
            if viewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if viewModel.transactions.isEmpty {
                Text("No transactions yet")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(viewModel.transactions) { txn in
                    TransactionRowView(transaction: txn)
                }
                .listStyle(.plain)
            }
        }
    }
}

struct TransactionRowView: View {
    let transaction: Transaction

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(transaction.description ?? (transaction.type == .credit ? "Credit" : "Deduction"))
                    .font(.subheadline)
                Text(transaction.createdAt.prefix(10))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
            Text("\(transaction.type == .credit ? "+" : "-")$\(transaction.amount as NSDecimalNumber, formatter: decimalFormatter)")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(transaction.type == .credit ? .green : .red)
        }
        .padding(.vertical, 4)
    }
}

private let decimalFormatter: NumberFormatter = {
    let f = NumberFormatter()
    f.numberStyle = .decimal
    f.minimumFractionDigits = 2
    f.maximumFractionDigits = 2
    return f
}()

#Preview {
    TeenLedgerView(userId: "preview-user-id")
}
