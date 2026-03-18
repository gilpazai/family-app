import Foundation

@MainActor
class FamilyMembersViewModel: ObservableObject {
    @Published var members: [FamilyMember] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showAddSheet = false

    // Add-member form state
    @Published var newName = ""
    @Published var newEmail = ""
    @Published var newPassword = ""
    @Published var newRole = "teen"
    @Published var newDateOfBirth = ""

    private let service = FamilyMemberService.shared
    private let session = SessionManager.shared

    func loadMembers() async {
        guard let token = session.token else { return }
        isLoading = true
        errorMessage = nil
        do {
            members = try await service.fetchMembers(token: token)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func addMember() async {
        guard !newName.isEmpty, !newEmail.isEmpty, !newPassword.isEmpty else {
            errorMessage = "Name, email and password are required."
            return
        }
        isLoading = true
        errorMessage = nil
        do {
            let dob = newDateOfBirth.isEmpty ? nil : newDateOfBirth
            let member = try await service.addMember(
                email: newEmail,
                password: newPassword,
                displayName: newName,
                role: newRole,
                dateOfBirth: dob
            )
            members.append(member)
            clearForm()
            showAddSheet = false
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    private func clearForm() {
        newName = ""
        newEmail = ""
        newPassword = ""
        newRole = "teen"
        newDateOfBirth = ""
    }
}
