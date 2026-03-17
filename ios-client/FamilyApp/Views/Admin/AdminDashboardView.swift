import SwiftUI

struct AdminDashboardView: View {
    var body: some View {
        NavigationStack {
            Text("Admin Dashboard")
                .font(.title)
                .navigationTitle("Dashboard")
        }
        .accessibilityIdentifier("adminDashboardView")
    }
}

#Preview {
    AdminDashboardView()
}
