import SwiftUI

struct AddMemberView: View {
    @ObservedObject var viewModel: FamilyMembersViewModel
    @Environment(\.dismiss) private var dismiss

    private var cancelButton: some View {
        Button("Cancel") {
            viewModel.errorMessage = nil
            dismiss()
        }
    }

    private func handleAdd() {
        _Concurrency.Task { await viewModel.addMember() }
    }

    private var addButton: some View {
        Button("Add", action: handleAdd)
            .disabled(viewModel.isLoading)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Member Details") {
                    TextField("Display Name", text: $viewModel.newName)
                        .autocorrectionDisabled()
                    TextField("Email", text: $viewModel.newEmail)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.emailAddress)
                    SecureField("Password", text: $viewModel.newPassword)
                }

                Section("Role") {
                    Picker("Role", selection: $viewModel.newRole) {
                        Text("Teen").tag("teen")
                        Text("Child").tag("child")
                    }
                    .pickerStyle(.segmented)
                }

                Section("Date of Birth (optional)") {
                    TextField("YYYY-MM-DD", text: $viewModel.newDateOfBirth)
                        .keyboardType(.numbersAndPunctuation)
                }

                if let error = viewModel.errorMessage {
                    Section {
                        Text(error)
                            .foregroundStyle(.red)
                            .font(.caption)
                    }
                }
            }
            .navigationTitle("Add Member")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarItems(leading: cancelButton, trailing: addButton)
        }
    }
}
