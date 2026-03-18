import UIKit
import UniformTypeIdentifiers

class ShareViewController: UIViewController {

    private let appGroupID = "group.com.familyapp.FamilyApp"
    private let baseURL = "http://localhost:3000"

    override func viewDidLoad() {
        super.viewDidLoad()
        extractTextAndPost()
    }

    private func extractTextAndPost() {
        guard let item = extensionContext?.inputItems.first as? NSExtensionItem,
              let attachments = item.attachments else {
            completeWithError("No input items found")
            return
        }

        let textType = UTType.plainText.identifier

        for attachment in attachments {
            if attachment.hasItemConformingToTypeIdentifier(textType) {
                attachment.loadItem(forTypeIdentifier: textType, options: nil) { [weak self] data, error in
                    guard let self else { return }
                    if let error {
                        self.completeWithError(error.localizedDescription)
                        return
                    }
                    let text: String
                    if let string = data as? String {
                        text = string
                    } else if let url = data as? URL, let content = try? String(contentsOf: url) {
                        text = content
                    } else {
                        self.completeWithError("Could not read text")
                        return
                    }
                    Task { await self.postToBackend(rawText: text) }
                }
                return
            }
        }

        completeWithError("No plain text found in share")
    }

    private func postToBackend(rawText: String) async {
        guard let token = readSharedToken() else {
            completeWithError("Not logged in — open FamilyApp first")
            return
        }

        guard let url = URL(string: "\(baseURL)/events/parse") else {
            completeWithError("Invalid URL")
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.httpBody = try? JSONEncoder().encode(["rawText": rawText])

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 201 {
                extensionContext?.completeRequest(returningItems: nil, completionHandler: nil)
            } else {
                completeWithError("Server returned an error")
            }
        } catch {
            completeWithError(error.localizedDescription)
        }
    }

    private func readSharedToken() -> String? {
        let defaults = UserDefaults(suiteName: appGroupID)
        return defaults?.string(forKey: "jwt_token")
    }

    private func completeWithError(_ message: String) {
        let error = NSError(domain: "FamilyAppShare", code: 1,
                            userInfo: [NSLocalizedDescriptionKey: message])
        extensionContext?.cancelRequest(withError: error)
    }
}
