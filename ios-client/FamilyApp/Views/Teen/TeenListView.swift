import SwiftUI

struct TeenListView: View {
    var body: some View {
        NavigationStack {
            Text("Teen View")
                .font(.title)
                .navigationTitle("My Tasks")
        }
        .accessibilityIdentifier("teenListView")
    }
}

#Preview {
    TeenListView()
}
