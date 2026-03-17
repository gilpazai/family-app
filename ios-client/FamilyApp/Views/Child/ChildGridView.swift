import SwiftUI

struct ChildGridView: View {
    var body: some View {
        NavigationStack {
            Text("My Chores")
                .font(.largeTitle)
                .fontWeight(.bold)
                .navigationTitle("Chores")
        }
        .accessibilityIdentifier("childGridView")
    }
}

#Preview {
    ChildGridView()
}
