import Foundation

@MainActor
class EventDraftViewModel: ObservableObject {
    @Published var drafts: [EventDraft] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let eventService = EventService.shared

    func loadDrafts() async {
        isLoading = true
        errorMessage = nil
        do {
            drafts = try await eventService.fetchDrafts()
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func approveDraft(_ draft: EventDraft) async {
        isLoading = true
        errorMessage = nil
        do {
            let updated = try await eventService.updateDraftStatus(draftId: draft.id.uuidString, status: .approved)
            replaceDraft(updated)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func rejectDraft(_ draft: EventDraft) async {
        isLoading = true
        errorMessage = nil
        do {
            let updated = try await eventService.updateDraftStatus(draftId: draft.id.uuidString, status: .rejected)
            replaceDraft(updated)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    private func replaceDraft(_ updated: EventDraft) {
        if let idx = drafts.firstIndex(where: { $0.id == updated.id }) {
            drafts[idx] = updated
        }
    }
}
