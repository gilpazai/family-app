import SwiftUI

struct ChildGridView: View {
    @ObservedObject private var sessionManager = SessionManager.shared
    @StateObject private var ledgerViewModel = LedgerViewModel()
    @State private var showRequestSheet = false

    var body: some View {
        TabView {
            ChildTaskGridView()
                .tabItem { Label("Tasks", systemImage: "star.fill") }

            childMoneyView
                .tabItem { Label("My Money", systemImage: "banknote") }
        }
        .accessibilityIdentifier("childGridView")
        .task {
            if let userId = sessionManager.currentUser?.id.uuidString {
                await ledgerViewModel.loadBalance(userId: userId)
            }
        }
    }

    private var childMoneyView: some View {
        NavigationStack {
            VStack(spacing: 32) {
                Spacer()

                VStack(spacing: 8) {
                    Image(systemName: "banknote.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.green)
                    Text("My Money")
                        .font(.title2).bold()
                    Text(ilsString(ledgerViewModel.balance))
                        .font(.system(size: 52, weight: .bold, design: .rounded))
                        .foregroundColor(ledgerViewModel.balance >= 0 ? .primary : .red)
                }

                Button {
                    showRequestSheet = true
                } label: {
                    Label("Ask for Money", systemImage: "hand.raised.fill")
                        .font(.title3)
                        .frame(maxWidth: 260)
                        .padding(.vertical, 16)
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)

                Spacer()
            }
            .navigationTitle("My Money")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showRequestSheet) {
                BalanceRequestView(creditOnly: true)
            }
        }
    }
}

#Preview {
    ChildGridView()
}
