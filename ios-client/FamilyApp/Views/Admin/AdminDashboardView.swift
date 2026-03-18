import SwiftUI

struct AdminDashboardView: View {
    @ObservedObject private var sessionManager = SessionManager.shared
    @StateObject private var membersViewModel = FamilyMembersViewModel()

    var body: some View {
        TabView {
            AdminTodayView(membersViewModel: membersViewModel)
                .tabItem { Label("Today", systemImage: "calendar") }

            AdminAllTasksView(membersViewModel: membersViewModel)
                .tabItem { Label("Tasks", systemImage: "checklist") }

            AdminMoneyView(membersViewModel: membersViewModel)
                .tabItem { Label("Money", systemImage: "dollarsign.circle") }

            AdminFamilyView(membersViewModel: membersViewModel)
                .tabItem { Label("Family", systemImage: "person.3") }
        }
        .accessibilityIdentifier("adminDashboardView")
        .task { await membersViewModel.loadMembers() }
    }
}

#Preview {
    AdminDashboardView()
}
