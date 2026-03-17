import SwiftUI

struct AdminDashboardView: View {
    @ObservedObject private var sessionManager = SessionManager.shared

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    if let userId = sessionManager.currentUser?.id.uuidString {
                        LedgerSectionView(userId: userId)
                    }
                }
                .padding()
            }
            .navigationTitle("Dashboard")
        }
        .accessibilityIdentifier("adminDashboardView")
    }
}

#Preview {
    AdminDashboardView()
}
