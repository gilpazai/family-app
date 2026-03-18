import SwiftUI

/// Sheet presented to teens and children to request a balance adjustment.
/// The request is held pending until an admin approves or rejects it.
struct BalanceRequestView: View {
    @StateObject private var viewModel = LedgerViewModel()
    @Environment(\.dismiss) private var dismiss

    /// If true, only credit requests are offered (used for the child's simplified UI).
    var creditOnly: Bool = false

    @State private var requestType: TransactionType = .credit
    @State private var amountText = ""
    @State private var reason = ""

    var body: some View {
        NavigationStack {
            Form {
                if !creditOnly {
                    Section("Request Type") {
                        Picker("Type", selection: $requestType) {
                            Text("Add money").tag(TransactionType.credit)
                            Text("Remove money").tag(TransactionType.debit)
                        }
                        .pickerStyle(.segmented)
                    }
                }

                Section("Amount (₪)") {
                    TextField("e.g. 50", text: $amountText)
                        .keyboardType(.decimalPad)
                }

                Section("Reason") {
                    TextField("Why are you requesting this?", text: $reason, axis: .vertical)
                        .lineLimit(3, reservesSpace: true)
                }

                if let error = viewModel.errorMessage {
                    Section {
                        Text(error).foregroundColor(.red).font(.caption)
                    }
                }

                if let success = viewModel.successMessage {
                    Section {
                        Text(success).foregroundColor(.green).font(.caption)
                    }
                }
            }
            .navigationTitle("Request Balance Change")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarItems(
                leading: Button("Cancel") { dismiss() },
                trailing: Button("Send") { send() }
                    .disabled(viewModel.isLoading || !isValid)
            )
            .onChange(of: viewModel.successMessage) { msg in
                if msg != nil {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { dismiss() }
                }
            }
        }
    }

    private var isValid: Bool {
        let amount = Decimal(string: amountText) ?? 0
        return amount > 0 && !reason.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private func send() {
        let amount = Decimal(string: amountText) ?? 0
        let type = creditOnly ? TransactionType.credit : requestType
        _Concurrency.Task {
            await viewModel.submitRequest(amount: amount, type: type, reason: reason.trimmingCharacters(in: .whitespaces))
        }
    }
}
