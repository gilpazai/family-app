import SwiftUI

struct RootRouterView: View {
    @ObservedObject var sessionManager = SessionManager.shared

    var body: some View {
        Group {
            if let user = sessionManager.currentUser {
                switch user.role {
                case .admin:
                    AdminDashboardView()
                case .teen:
                    TeenListView()
                case .child:
                    ChildGridView()
                }
            } else {
                LoginView()
            }
        }
    }
}

#Preview("No User - Login") {
    let session = SessionManager.shared
    return RootRouterView(sessionManager: session)
}
