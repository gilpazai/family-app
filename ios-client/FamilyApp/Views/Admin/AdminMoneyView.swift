import SwiftUI

struct AdminMoneyView: View {
    @ObservedObject private var sessionManager = SessionManager.shared

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if let userId = sessionManager.currentUser?.id.uuidString {
                        LedgerSectionView(userId: userId)
                    }
                }
                .padding()
            }
            .navigationTitle("Money")
        }
    }
}
