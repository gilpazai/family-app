import SwiftUI

struct AdminFamilyView: View {
    @ObservedObject var membersViewModel: FamilyMembersViewModel

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    FamilyMembersView(viewModel: membersViewModel)
                    EventDraftReviewView()
                }
                .padding()
            }
            .navigationTitle("Family")
        }
        .task { await membersViewModel.loadMembers() }
    }
}
