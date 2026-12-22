import Foundation
import WebKit

@MainActor
final class WebViewController: ObservableObject {
    static let homeURL = URL(string: "https://antigravity.google.com/remote")!

    /// Standard iOS 26 Mobile Safari user agent for Google OAuth, WebRTC, and live browser takeover compatibility.
    static let safariUserAgent =
        "Mozilla/5.0 (iPhone; CPU iPhone OS 26_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Mobile/15E148 Safari/604.1"

    weak var webView: WKWebView?

    @Published var isLoading: Bool = true
    @Published var estimatedProgress: Double = 0.0
    @Published var canGoBack: Bool = false
    @Published var currentURL: URL? = WebViewController.homeURL
    @Published var statusToast: String?
    @Published var connectionError: String?

    // Native app state synced from Antigravity Remote engine
    @Published var connectionState: RemoteConnectionState = .connecting
    @Published var isSignedIn: Bool = false
    @Published var showSignInOverlay: Bool = false
    @Published var activeConversationTitle: String = "New Chat"
    @Published var conversations: [ConversationSummary] = []
    @Published var messages: [ChatMessage] = []
    @Published var isGenerating: Bool = false
    @Published var draftText: String = ""

    private var toastDismissTask: Task<Void, Never>?
    private var optimisticGenerationTask: Task<Void, Never>?

    func loadHome() {
        connectionError = nil
        connectionState = .connecting
        let request = URLRequest(
            url: Self.homeURL,
            cachePolicy: .useProtocolCachePolicy,
            timeoutInterval: 30
        )
        webView?.load(request)
    }

    func reload() {
        connectionError = nil
        guard let webView else { return }
        if webView.url == nil {
            loadHome()
        } else {
            webView.reload()
        }
    }

    func syncNow() {
        webView?.evaluateJavaScript(WebInjectionScripts.syncNowCall(), completionHandler: nil)
    }

    func goBack() {
        guard let webView, webView.canGoBack else { return }
        webView.goBack()
    }

    func openSignIn() {
        showSignInOverlay = true
        if let host = webView?.url?.host?.lowercased(), !host.contains("google.com") {
            loadHome()
        } else if webView?.url == nil {
            loadHome()
        }
    }

    func sendNativeMessage(
        text: String,
        attachments: [ChatAttachment] = [],
        model: AIModelOption
    ) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty || !attachments.isEmpty else { return }

        let userMessage = ChatMessage(
            role: .user,
            text: trimmed,
            modelName: model.shortName,
            attachments: attachments
        )
        messages.append(userMessage)
        if activeConversationTitle == "New Chat" && !trimmed.isEmpty {
            activeConversationTitle = String(trimmed.prefix(34))
        }
        draftText = ""

        guard isSignedIn else {
            let notice = ChatMessage(
                role: .assistant,
                text: "Sign in to your Google Antigravity account to run this prompt on your remote agents. Your message is saved right here — tap **Sign in with Google** below to connect.",
                modelName: "Antigravity Glass"
            )
            messages.append(notice)
            isGenerating = false
            showSignInOverlay = true
            return
        }

        isGenerating = true
        let js = WebInjectionScripts.sendMessageCall(trimmed)
        webView?.evaluateJavaScript(js) { [weak self] result, error in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let sent = (result as? [String: Any])?["sent"] as? Bool ?? false
                if error != nil || !sent {
                    self.isGenerating = false
                    self.messages.append(
                        ChatMessage(
                            role: .assistant,
                            text: "Couldn't locate an active composer in the background session yet. Open the **Remote** tab to start or connect a workspace, then come right back to Chat.",
                            modelName: "Antigravity Glass"
                        )
                    )
                } else {
                    self.startGenerationSafetyTimeout()
                }
            }
        }
    }

    private func startGenerationSafetyTimeout() {
        optimisticGenerationTask?.cancel()
        optimisticGenerationTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(18))
            guard !Task.isCancelled else { return }
            if let self, self.isGenerating {
                self.syncNow()
            }
        }
    }

    func stopGenerating() {
        isGenerating = false
        optimisticGenerationTask?.cancel()
        webView?.evaluateJavaScript(WebInjectionScripts.stopGenerationCall(), completionHandler: nil)
        showToast("Stopped generation")
    }

    func startNewChat() {
        messages = []
        activeConversationTitle = "New Chat"
        isGenerating = false
        optimisticGenerationTask?.cancel()
        webView?.evaluateJavaScript(WebInjectionScripts.startNewChatCall()) { [weak self] result, _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let started = (result as? [String: Any])?["started"] as? Bool ?? false
                if !started {
                    self.loadHome()
                }
                self.showToast("New chat ready")
            }
        }
    }

    func selectConversation(_ summary: ConversationSummary) {
        activeConversationTitle = summary.title
        let js = WebInjectionScripts.openConversationCall(href: summary.href ?? "", title: summary.title)
        webView?.evaluateJavaScript(js) { [weak self] _, _ in
            Task { @MainActor [weak self] in
                self?.syncNow()
            }
        }
        showToast("Opening \(summary.title)")
    }

    func respondToApproval(_ request: ChatApprovalRequest, approve: Bool) {
        let js = WebInjectionScripts.respondApprovalCall(approve: approve)
        webView?.evaluateJavaScript(js) { [weak self] _, _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if let idx = self.messages.firstIndex(where: { $0.approvalRequest?.id == request.id }) {
                    self.messages[idx].approvalRequest = nil
                }
                self.showToast(approve ? "Action approved" : "Action denied")
            }
        }
    }

    func applyModelSelection(_ model: AIModelOption) {
        let js = WebInjectionScripts.selectModelCall(model)
        guard let webView else {
            showToast("Preferred model: \(model.displayName)")
            return
        }

        webView.evaluateJavaScript(js) { [weak self] result, error in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if error != nil {
                    self.showToast("Saved \(model.shortName) preference")
                } else if let dict = result as? [String: Any],
                          let matched = dict["matched"] as? Bool,
                          !matched {
                    self.showToast("Saved \(model.shortName) preference")
                } else {
                    self.showToast("Switched to \(model.shortName)")
                }
            }
        }
    }

    func updateInjectedTheme(settings: AppSettings) {
        guard let webView else { return }
        let js = WebInjectionScripts.updateThemeCall(settings: settings)
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    func clearCacheAndReload() {
        let dataStore = WKWebsiteDataStore.default()
        let types = WKWebsiteDataStore.allWebsiteDataTypes()
        showToast("Resetting session…")

        dataStore.fetchDataRecords(ofTypes: types) { [weak self] records in
            dataStore.removeData(ofTypes: types, for: records) {
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    self.connectionError = nil
                    self.isSignedIn = false
                    self.connectionState = .needsSignIn
                    self.messages = []
                    self.conversations = []
                    self.activeConversationTitle = "New Chat"
                    self.loadHome()
                    self.showToast("Session reset")
                }
            }
        }
    }

    func handleBridgeMessage(_ body: Any) {
        guard let dict = body as? [String: Any],
              let type = dict["type"] as? String else {
            return
        }

        switch type {
        case "state":
            let signedIn = dict["isSignedIn"] as? Bool ?? false
            let signInPage = dict["isSignInPage"] as? Bool ?? false
            let generating = dict["isGenerating"] as? Bool ?? false
            let title = (dict["conversationTitle"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)

            self.isSignedIn = signedIn
            self.isGenerating = generating
            if !title.isEmpty && title.lowercased() != "antigravity" {
                self.activeConversationTitle = title
            }

            if signInPage || !signedIn {
                self.connectionState = .needsSignIn
            } else {
                self.connectionState = .connected
                // Automatically close native Sign-In sheet once authenticated!
                if self.showSignInOverlay {
                    self.showSignInOverlay = false
                    self.showToast("Connected to Antigravity")
                }
            }

        case "conversations":
            guard let rawItems = dict["items"] as? [[String: Any]] else { return }
            self.conversations = rawItems.compactMap { item in
                guard let title = item["title"] as? String, !title.isEmpty else { return nil }
                return ConversationSummary(
                    id: item["id"] as? String ?? title,
                    title: title,
                    href: item["href"] as? String,
                    isActive: item["isActive"] as? Bool ?? false
                )
            }

        case "messages":
            let generating = dict["isGenerating"] as? Bool ?? false
            self.isGenerating = generating
            guard let rawMsgs = dict["items"] as? [[String: Any]], !rawMsgs.isEmpty else { return }

            var approval: ChatApprovalRequest?
            if let ap = dict["approval"] as? [String: Any],
               let preview = ap["commandPreview"] as? String {
                approval = ChatApprovalRequest(
                    title: ap["title"] as? String ?? "Action Approval Required",
                    commandPreview: preview
                )
            }

            var synced: [ChatMessage] = rawMsgs.enumerated().compactMap { index, item in
                guard let text = item["text"] as? String, !text.isEmpty else { return nil }
                let roleStr = (item["role"] as? String ?? "assistant").lowercased()
                let role: ChatMessage.Role = roleStr == "user" ? .user : (roleStr == "system" ? .system : .assistant)
                let isLastAssistant = (index == rawMsgs.count - 1 && role == .assistant)
                return ChatMessage(
                    id: item["id"] as? String ?? "synced-\(index)",
                    role: role,
                    text: text,
                    modelName: role == .assistant ? "Antigravity" : nil,
                    isStreaming: isLastAssistant && generating,
                    approvalRequest: isLastAssistant ? approval : nil
                )
            }

            if !synced.isEmpty {
                // Keep any local user message with image attachments aligned when counts match
                if synced.count == messages.count {
                    for i in 0..<synced.count where !messages[i].attachments.isEmpty {
                        synced[i].attachments = messages[i].attachments
                    }
                }
                self.messages = synced
            }

        case "modelSwitch":
            let modelName = dict["model"] as? String ?? "Model"
            let matched = dict["matched"] as? Bool ?? false
            showToast(matched ? "Active model: \(modelName)" : "Preferred model: \(modelName)")

        default:
            break
        }
    }

    func showToast(_ message: String, duration: Duration = .seconds(2.2)) {
        toastDismissTask?.cancel()
        statusToast = message
        toastDismissTask = Task { [weak self] in
            try? await Task.sleep(for: duration)
            guard !Task.isCancelled else { return }
            self?.statusToast = nil
        }
    }
}
