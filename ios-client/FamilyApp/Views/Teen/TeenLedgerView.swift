import SwiftUI

struct TeenLedgerView: View {
    let userId: String
    @StateObject private var viewModel = LedgerViewModel()
    @State private var showRequestSheet = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                balanceHeader
                Divider()
                transactionList
            }
            .navigationTitle("My Money")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showRequestSheet = true } label: {
                        Label("Request", systemImage: "plus.circle")
                    }
                }
            }
            .sheet(isPresented: $showRequestSheet) {
                BalanceRequestView()
            }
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
            Text(ilsString(viewModel.balance))
                .font(.system(size: 36, weight: .bold, design: .rounded))
                .foregroundColor(viewModel.balance >= 0 ? .primary : .red)
            Button { showRequestSheet = true } label: {
                Label("Request adjustment", systemImage: "arrow.up.arrow.down.circle")
                    .font(.caption)
            }
            .padding(.top, 2)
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
            Text("\(transaction.type == .credit ? "+" : "-")\(ilsString(transaction.amount))")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(transaction.type == .credit ? .green : .red)
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    TeenLedgerView(userId: "preview-user-id")
}
