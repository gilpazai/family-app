import SwiftUI

struct TeenListView: View {
    @ObservedObject private var sessionManager = SessionManager.shared

    var body: some View {
        NavigationStack {
            Group {
                if let userId = sessionManager.currentUser?.id.uuidString {
                    TeenLedgerView(userId: userId)
                }
            }
            .navigationTitle("My Tasks")
        }
        .accessibilityIdentifier("teenListView")
    }
}

#Preview {
    TeenListView()
}
