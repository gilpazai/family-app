import SwiftUI

struct ChildGridView: View {
    var body: some View {
        ChildTaskGridView()
            .accessibilityIdentifier("childGridView")
    }
}

#Preview {
    ChildGridView()
}
