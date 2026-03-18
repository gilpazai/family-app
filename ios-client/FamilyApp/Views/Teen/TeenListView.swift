import SwiftUI

struct TeenListView: View {
    @ObservedObject private var sessionManager = SessionManager.shared

    var body: some View {
        TabView {
            TeenTaskListView()
                .tabItem {
                    Label("Tasks", systemImage: "checklist")
                }

            if let userId = sessionManager.currentUser?.id.uuidString {
                TeenLedgerView(userId: userId)
                    .tabItem {
                        Label("Ledger", systemImage: "dollarsign.circle")
                    }
            }
        }
        .accessibilityIdentifier("teenListView")
    }
}

#Preview {
    TeenListView()
}
