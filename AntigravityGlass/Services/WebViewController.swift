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

    private var toastDismissTask: Task<Void, Never>?

    func loadHome() {
        connectionError = nil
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

    func goBack() {
        guard let webView, webView.canGoBack else { return }
        webView.goBack()
    }

    func jumpToAgents() {
        let js = WebInjectionScripts.navigateSectionCall("agents")
        guard let webView else { return }
        webView.evaluateJavaScript(js) { [weak self] _, error in
            Task { @MainActor [weak self] in
                if error != nil {
                    self?.showToast("Agents view ready when connected")
                }
            }
        }
    }

    func toggleTerminal() {
        let js = WebInjectionScripts.navigateSectionCall("terminal")
        guard let webView else { return }
        webView.evaluateJavaScript(js) { [weak self] _, error in
            Task { @MainActor [weak self] in
                if error != nil {
                    self?.showToast("Open a workspace session to toggle Terminal")
                }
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
        showToast("Clearing cache & reloading…")

        dataStore.fetchDataRecords(ofTypes: types) { [weak self] records in
            dataStore.removeData(ofTypes: types, for: records) {
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    self.connectionError = nil
                    self.loadHome()
                    self.showToast("Cache cleared")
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
        case "modelSwitch":
            let modelName = dict["model"] as? String ?? "Model"
            let matched = dict["matched"] as? Bool ?? false
            if matched {
                showToast("Active model: \(modelName)")
            } else {
                showToast("Preferred model: \(modelName)")
            }
        case "sectionJump":
            let section = (dict["section"] as? String ?? "").capitalized
            let matched = dict["matched"] as? Bool ?? false
            if !matched && !section.isEmpty {
                showToast("\(section) control not visible yet")
            }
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
