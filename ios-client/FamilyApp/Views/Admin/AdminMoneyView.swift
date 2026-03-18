import SwiftUI

struct AdminMoneyView: View {
    @ObservedObject var membersViewModel: FamilyMembersViewModel
    @StateObject private var viewModel = LedgerViewModel()
    @State private var adjustingMember: FamilyMember? = nil

    private var kids: [FamilyMember] {
        membersViewModel.members.filter { $0.role != .admin }
    }

    var body: some View {
        NavigationStack {
            List {
                balancesSection
                if !viewModel.pendingRequests.isEmpty {
                    pendingRequestsSection
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Money")
            .sheet(item: $adjustingMember) { member in
                AdminBalanceAdjustSheet(member: member, viewModel: viewModel)
            }
            .alert("Error", isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
        }
        .task {
            let ids = kids.map { $0.id.uuidString }
            await viewModel.loadKidBalances(memberIds: ids)
            await viewModel.loadPendingRequests()
        }
    }

    private var balancesSection: some View {
        Section("Balances") {
            if kids.isEmpty {
                Text("No family members yet.")
                    .foregroundColor(.secondary)
            } else {
                ForEach(kids) { member in
                    KidBalanceRow(
                        member: member,
                        balance: viewModel.kidBalances[member.id.uuidString]
                    )
                    .contentShape(Rectangle())
                    .onTapGesture { adjustingMember = member }
                }
            }
        }
    }

    private var pendingRequestsSection: some View {
        Section("Pending Requests") {
            ForEach(viewModel.pendingRequests) { request in
                PendingRequestRow(request: request, viewModel: viewModel)
            }
        }
    }
}

// MARK: - Kid balance row

private struct KidBalanceRow: View {
    let member: FamilyMember
    let balance: Decimal?

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(member.displayName).font(.subheadline).fontWeight(.medium)
                Text(member.role.rawValue.capitalized).font(.caption).foregroundColor(.secondary)
            }
            Spacer()
            if let bal = balance {
                Text(ilsString(bal))
                    .font(.subheadline).fontWeight(.semibold)
                    .foregroundColor(bal >= 0 ? .primary : .red)
            } else {
                ProgressView().scaleEffect(0.7)
            }
            Image(systemName: "chevron.right")
                .font(.caption).foregroundColor(.secondary)
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Pending request row

private struct PendingRequestRow: View {
    let request: BalanceRequest
    @ObservedObject var viewModel: LedgerViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(request.displayName ?? "Unknown")
                    .font(.subheadline).fontWeight(.medium)
                Spacer()
                Text("\(request.type == .credit ? "+" : "-")\(ilsString(request.amount))")
                    .font(.subheadline).fontWeight(.semibold)
                    .foregroundColor(request.type == .credit ? .green : .red)
            }
            Text(request.reason)
                .font(.caption).foregroundColor(.secondary)
                .lineLimit(2)
            HStack(spacing: 8) {
                Spacer()
                Button {
                    _Concurrency.Task { await viewModel.rejectRequest(request) }
                } label: {
                    Label("Reject", systemImage: "xmark.circle.fill")
                        .font(.caption)
                }
                .buttonStyle(.bordered)
                .tint(.red)

                Button {
                    _Concurrency.Task { await viewModel.approveRequest(request) }
                } label: {
                    Label("Approve", systemImage: "checkmark.circle.fill")
                        .font(.caption)
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Admin balance adjust sheet (keypad)

private struct AdminBalanceAdjustSheet: View {
    let member: FamilyMember
    @ObservedObject var viewModel: LedgerViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var adjustType: TransactionType = .credit
    @State private var amountInput = ""
    @State private var note = ""

    private let keys = [
        ["7", "8", "9"],
        ["4", "5", "6"],
        ["1", "2", "3"],
        [".", "0", "⌫"],
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                currentBalanceHeader
                typePicker
                amountDisplay
                keypadView
                noteField
                submitButton
                if let error = viewModel.errorMessage {
                    Text(error).foregroundColor(.red).font(.caption)
                }
                Spacer()
            }
            .padding()
            .navigationTitle(member.displayName)
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarItems(leading: Button("Cancel") { dismiss() })
        }
    }

    private var currentBalanceHeader: some View {
        VStack(spacing: 2) {
            Text("Current Balance")
                .font(.caption).foregroundColor(.secondary)
            let bal = viewModel.kidBalances[member.id.uuidString] ?? 0
            Text(ilsString(bal))
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .foregroundColor(bal >= 0 ? .primary : .red)
        }
    }

    private var typePicker: some View {
        Picker("Type", selection: $adjustType) {
            Text("Add (Credit)").tag(TransactionType.credit)
            Text("Deduct (Debit)").tag(TransactionType.debit)
        }
        .pickerStyle(.segmented)
    }

    private var amountDisplay: some View {
        Text(amountInput.isEmpty ? "₪0" : "₪\(amountInput)")
            .font(.system(size: 36, weight: .semibold, design: .monospaced))
            .frame(maxWidth: .infinity, alignment: .trailing)
            .padding(.horizontal)
    }

    private var keypadView: some View {
        VStack(spacing: 4) {
            ForEach(keys, id: \.self) { row in
                HStack(spacing: 4) {
                    ForEach(row, id: \.self) { key in
                        Button { handleKey(key) } label: {
                            Text(key)
                                .font(.title2)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Color(.systemGray5))
                                .cornerRadius(8)
                        }
                    }
                }
            }
        }
    }

    private var noteField: some View {
        TextField("Note (optional)", text: $note)
            .textFieldStyle(.roundedBorder)
    }

    private var submitButton: some View {
        let amount = Decimal(string: amountInput) ?? 0
        let label = adjustType == .credit
            ? "Add ₪\(amountInput.isEmpty ? "0" : amountInput)"
            : "Deduct ₪\(amountInput.isEmpty ? "0" : amountInput)"

        return Button {
            _Concurrency.Task {
                if adjustType == .credit {
                    await viewModel.submitCredit(userId: member.id.uuidString, amount: amount, description: note)
                } else {
                    await viewModel.submitDeduction(userId: member.id.uuidString, amount: amount, description: note)
                }
                if viewModel.errorMessage == nil { dismiss() }
            }
        } label: {
            if viewModel.isLoading {
                ProgressView().frame(maxWidth: .infinity)
            } else {
                Text(label).frame(maxWidth: .infinity)
            }
        }
        .buttonStyle(.borderedProminent)
        .tint(adjustType == .credit ? .green : .red)
        .disabled(viewModel.isLoading || amount <= 0)
    }

    private func handleKey(_ key: String) {
        switch key {
        case "⌫":
            if !amountInput.isEmpty { amountInput.removeLast() }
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

// MARK: - ILS formatter (module-level, reused by other views)

func ilsString(_ amount: Decimal) -> String {
    let f = NumberFormatter()
    f.numberStyle = .decimal
    f.minimumFractionDigits = 2
    f.maximumFractionDigits = 2
    let num = f.string(from: NSDecimalNumber(decimal: amount)) ?? "0.00"
    return "₪\(num)"
}
