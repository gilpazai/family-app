import SwiftUI

struct EventDraftReviewView: View {
    @StateObject private var viewModel = EventDraftViewModel()

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Event Drafts")
                .font(.title2)
                .bold()

            if viewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity)
            } else if viewModel.drafts.isEmpty {
                Text("No pending event drafts")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            } else {
                ForEach(viewModel.drafts) { draft in
                    EventDraftRowView(draft: draft, viewModel: viewModel)
                }
            }
        }
        .task { await viewModel.loadDrafts() }
        .alert("Error", isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .accessibilityIdentifier("eventDraftReviewView")
    }
}

private struct EventDraftRowView: View {
    let draft: EventDraft
    @ObservedObject var viewModel: EventDraftViewModel
    @State private var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(draft.parsedData.title)
                        .font(.headline)

                    if let date = draft.parsedData.date, let time = draft.parsedData.time {
                        Text("\(date) at \(time)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }

                    if let location = draft.parsedData.location, !location.isEmpty {
                        Text(location)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                Spacer()

                ConfidenceBadge(confidence: draft.parsedData.confidence)
            }

            // Collapsible raw text
            Button {
                withAnimation { isExpanded.toggle() }
            } label: {
                HStack {
                    Text(isExpanded ? "Hide original" : "Show original")
                        .font(.caption)
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption)
                }
                .foregroundColor(.blue)
            }

            if isExpanded {
                Text(draft.rawText)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(8)
                    .background(Color(.systemGray6))
                    .cornerRadius(6)
                    .transition(.opacity)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                _Concurrency.Task { await viewModel.rejectDraft(draft) }
            } label: {
                Label("Reject", systemImage: "xmark.circle.fill")
            }
        }
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            Button {
                _Concurrency.Task { await viewModel.approveDraft(draft) }
            } label: {
                Label("Approve", systemImage: "checkmark.circle.fill")
            }
            .tint(.green)
        }
        .accessibilityIdentifier("eventDraftRow_\(draft.id)")
    }
}

private struct ConfidenceBadge: View {
    let confidence: Double

    private var color: Color {
        if confidence >= 0.8 { return .green }
        if confidence >= 0.5 { return .yellow }
        return .red
    }

    var body: some View {
        Text(String(format: "%.0f%%", confidence * 100))
            .font(.caption)
            .bold()
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color.opacity(0.2))
            .foregroundColor(color)
            .cornerRadius(8)
    }
}
