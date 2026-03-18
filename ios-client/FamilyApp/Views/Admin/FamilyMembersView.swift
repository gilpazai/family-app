import SwiftUI

struct FamilyMembersView: View {
    @ObservedObject var viewModel: FamilyMembersViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Family Members")
                    .font(.headline)
                Spacer()
                Button {
                    viewModel.showAddSheet = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Add family member")
            }

            if viewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, alignment: .center)
            } else if viewModel.members.isEmpty {
                Text("No members yet. Tap + to add one.")
                    .foregroundStyle(.secondary)
                    .font(.subheadline)
            } else {
                ForEach(viewModel.members) { member in
                    MemberRowView(member: member)
                }
            }

            if let error = viewModel.errorMessage {
                Text(error)
                    .foregroundStyle(.red)
                    .font(.caption)
            }
        }
        .task { await viewModel.loadMembers() }
        .sheet(isPresented: $viewModel.showAddSheet) {
            AddMemberView(viewModel: viewModel)
        }
        .accessibilityIdentifier("familyMembersView")
    }
}

private struct MemberRowView: View {
    let member: FamilyMember

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(member.displayName)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Text(member.email)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(member.role.rawValue.capitalized)
                .font(.caption)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(roleColor(member.role).opacity(0.15))
                .foregroundStyle(roleColor(member.role))
                .clipShape(Capsule())
        }
        .padding(.vertical, 4)
    }

    private func roleColor(_ role: UserRole) -> Color {
        switch role {
        case .admin: return .blue
        case .teen: return .green
        case .child: return .orange
        }
    }
}
