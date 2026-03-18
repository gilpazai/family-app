import SwiftUI

@main
struct FamilyAppApp: App {
    @StateObject private var sessionManager = SessionManager.shared

    init() {
        #if DEBUG
        if let roleIndex = CommandLine.arguments.firstIndex(of: "--test-role"),
           roleIndex + 1 < CommandLine.arguments.count,
           let role = UserRole(rawValue: CommandLine.arguments[roleIndex + 1]) {
            let testUser = User(
                id: UUID(),
                email: "test@test.com",
                displayName: "Test User",
                role: role,
                dateOfBirth: nil,
                createdAt: ""
            )
            SessionManager.shared.currentUser = testUser
        }
        #endif
        _Concurrency.Task { await NotificationService.shared.requestPermission() }
    }

    var body: some Scene {
        WindowGroup {
            RootRouterView(sessionManager: sessionManager)
        }
    }
}
