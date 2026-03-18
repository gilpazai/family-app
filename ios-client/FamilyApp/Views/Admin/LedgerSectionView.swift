import SwiftUI

struct LedgerSectionView: View {
    let userId: String
    @StateObject private var viewModel = LedgerViewModel()

    @State private var amountInput = "0"
    @State private var description = ""

    private let keys = [
        ["7", "8", "9"],
        ["4", "5", "6"],
        ["1", "2", "3"],
        [".", "0", "⌫"],
    ]

    var body: some View {
        VStack(spacing: 20) {
            balanceHeader
            keypad
            descriptionField
            submitButton
            if let error = viewModel.errorMessage {
                Text(error)
                    .foregroundColor(.red)
                    .font(.caption)
            }
        }
        .padding()
        .task { await viewModel.loadBalance(userId: userId) }
    }

    private var balanceHeader: some View {
        VStack(spacing: 4) {
            Text("Balance")
                .font(.caption)
                .foregroundColor(.secondary)
            Text("$\(NSDecimalNumber(decimal: viewModel.balance), formatter: decimalFormatter)")
                .font(.system(size: 40, weight: .bold, design: .rounded))
        }
    }

    private var keypad: some View {
        VStack(spacing: 4) {
            Text(amountInput.isEmpty ? "0" : amountInput)
                .font(.system(size: 28, weight: .semibold, design: .monospaced))
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.horizontal)

            ForEach(keys, id: \.self) { row in
                HStack(spacing: 4) {
                    ForEach(row, id: \.self) { key in
                        Button {
                            handleKey(key)
                        } label: {
                            Text(key)
                                .font(.title2)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Color(.systemGray5))
                                .cornerRadius(8)
                        }
                        .accessibilityIdentifier("key_\(key)")
                    }
                }
            }
        }
    }

    private var descriptionField: some View {
        TextField("Description (optional)", text: $description)
            .textFieldStyle(.roundedBorder)
            .accessibilityIdentifier("deductionDescription")
    }

    private var submitButton: some View {
        Button {
            _Concurrency.Task {
                let amount = Decimal(string: amountInput) ?? 0
                await viewModel.submitDeduction(userId: userId, amount: amount, description: description)
                if viewModel.errorMessage == nil {
                    amountInput = "0"
                    description = ""
                }
            }
        } label: {
            if viewModel.isLoading {
                ProgressView().frame(maxWidth: .infinity)
            } else {
                Text("Deduct $\(amountInput)")
                    .frame(maxWidth: .infinity)
            }
        }
        .buttonStyle(.borderedProminent)
        .tint(.red)
        .disabled(viewModel.isLoading || (Decimal(string: amountInput) ?? 0) <= 0)
        .accessibilityIdentifier("submitDeduction")
    }

    private func handleKey(_ key: String) {
        switch key {
        case "⌫":
            if !amountInput.isEmpty { amountInput.removeLast() }
            if amountInput.isEmpty { amountInput = "0" }
        case ".":
            if !amountInput.contains(".") { amountInput += "." }
        default:
            if amountInput == "0" {
                amountInput = key
            } else {
                let parts = amountInput.split(separator: ".")
                if parts.count == 2, parts[1].count >= 2 { return }
                amountInput += key
            }
        }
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
    LedgerSectionView(userId: "preview-user-id")
}
