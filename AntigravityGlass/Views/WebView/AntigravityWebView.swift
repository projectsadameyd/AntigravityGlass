import SwiftUI
import UIKit
import WebKit

struct AntigravityWebView: UIViewRepresentable {
    @ObservedObject var controller: WebViewController
    @ObservedObject var settings: AppSettings

    func makeCoordinator() -> Coordinator {
        Coordinator(controller: controller, settings: settings)
    }

    func makeUIView(context: Context) -> WKWebView {
        let userContentController = WKUserContentController()
        let bootstrapSource = WebInjectionScripts.bootstrapScript(settings: settings)
        let script = WKUserScript(
            source: bootstrapSource,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: true
        )
        userContentController.addUserScript(script)

        let weakHandler = WeakScriptMessageHandler(delegate: context.coordinator)
        userContentController.add(weakHandler, name: WebInjectionScripts.messageHandlerName)

        let preferences = WKWebpagePreferences()
        preferences.allowsContentJavaScript = true

        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()
        configuration.userContentController = userContentController
        configuration.defaultWebpagePreferences = preferences
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.allowsAirPlayForMediaPlayback = true
        configuration.allowsPictureInPictureMediaPlayback = true
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = true

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.customUserAgent = WebViewController.safariUserAgent
        webView.allowsBackForwardNavigationGestures = true
        webView.allowsLinkPreview = true
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator

        // Keep WKWebView backing layers transparent so the animated micro-dot Canvas shows through
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.backgroundColor = .clear
        webView.scrollView.contentInsetAdjustmentBehavior = .automatic
        webView.scrollView.alwaysBounceVertical = true
        webView.scrollView.indicatorStyle = .white

        // Extra bottom inset clearance so web composers and buttons stay clear of the floating capsule bar
        webView.scrollView.contentInset = UIEdgeInsets(top: 52, left: 0, bottom: 92, right: 0)
        webView.scrollView.scrollIndicatorInsets = UIEdgeInsets(top: 52, left: 0, bottom: 92, right: 0)

        let refreshControl = UIRefreshControl()
        refreshControl.tintColor = UIColor.white.withAlphaComponent(0.75)
        refreshControl.addTarget(
            context.coordinator,
            action: #selector(Coordinator.handlePullToRefresh(_:)),
            for: .valueChanged
        )
        webView.scrollView.refreshControl = refreshControl

        // Observe loading progress and back-stack state
        context.coordinator.observe(webView)
        controller.webView = webView
        controller.loadHome()

        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        context.coordinator.settings = settings
        context.coordinator.controller = controller
    }

    static func dismantleUIView(_ uiView: WKWebView, coordinator: Coordinator) {
        uiView.configuration.userContentController.removeScriptMessageHandler(
            forName: WebInjectionScripts.messageHandlerName
        )
        coordinator.invalidateObservations()
    }

    final class WeakScriptMessageHandler: NSObject, WKScriptMessageHandler {
        private weak var delegate: WKScriptMessageHandler?

        init(delegate: WKScriptMessageHandler) {
            self.delegate = delegate
            super.init()
        }

        func userContentController(
            _ userContentController: WKUserContentController,
            didReceive message: WKScriptMessage
        ) {
            delegate?.userContentController(userContentController, didReceive: message)
        }
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
        var controller: WebViewController
        var settings: AppSettings

        private var progressObservation: NSKeyValueObservation?
        private var canGoBackObservation: NSKeyValueObservation?
        private var urlObservation: NSKeyValueObservation?
        private var loadingObservation: NSKeyValueObservation?

        init(controller: WebViewController, settings: AppSettings) {
            self.controller = controller
            self.settings = settings
            super.init()
        }

        func observe(_ webView: WKWebView) {
            progressObservation = webView.observe(\.estimatedProgress, options: [.new]) { [weak self] wv, _ in
                let value = wv.estimatedProgress
                Task { @MainActor [weak self] in
                    self?.controller.estimatedProgress = value
                }
            }
            canGoBackObservation = webView.observe(\.canGoBack, options: [.new]) { [weak self] wv, _ in
                let value = wv.canGoBack
                Task { @MainActor [weak self] in
                    self?.controller.canGoBack = value
                }
            }
            urlObservation = webView.observe(\.url, options: [.new]) { [weak self] wv, _ in
                let value = wv.url
                Task { @MainActor [weak self] in
                    self?.controller.currentURL = value
                }
            }
            loadingObservation = webView.observe(\.isLoading, options: [.new]) { [weak self] wv, _ in
                let value = wv.isLoading
                Task { @MainActor [weak self] in
                    self?.controller.isLoading = value
                    if !value {
                        wv.scrollView.refreshControl?.endRefreshing()
                    }
                }
            }
        }

        func invalidateObservations() {
            progressObservation?.invalidate()
            canGoBackObservation?.invalidate()
            urlObservation?.invalidate()
            loadingObservation?.invalidate()
            progressObservation = nil
            canGoBackObservation = nil
            urlObservation = nil
            loadingObservation = nil
        }

        @objc func handlePullToRefresh(_ sender: UIRefreshControl) {
            Task { @MainActor [weak self] in
                guard let self else {
                    sender.endRefreshing()
                    return
                }
                HapticManager.impact(.light, enabled: self.settings.hapticsEnabled)
                self.controller.reload()
            }
        }

        // MARK: - WKScriptMessageHandler

        func userContentController(
            _ userContentController: WKUserContentController,
            didReceive message: WKScriptMessage
        ) {
            guard message.name == WebInjectionScripts.messageHandlerName else { return }
            let body = message.body
            Task { @MainActor [weak self] in
                self?.controller.handleBridgeMessage(body)
            }
        }

        // MARK: - WKNavigationDelegate

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            Task { @MainActor [weak self] in
                self?.controller.connectionError = nil
                self?.controller.isLoading = true
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.controller.isLoading = false
                self.controller.connectionError = nil
                self.controller.updateInjectedTheme(settings: self.settings)
                webView.scrollView.refreshControl?.endRefreshing()
            }
        }

        func webView(
            _ webView: WKWebView,
            didFailProvisionalNavigation navigation: WKNavigation!,
            withError error: Error
        ) {
            handleNavigationError(error, in: webView)
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            handleNavigationError(error, in: webView)
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            guard let url = navigationAction.request.url else {
                decisionHandler(.allow)
                return
            }

            let scheme = (url.scheme ?? "").lowercased()
            if scheme == "http" || scheme == "https" || scheme == "about" || scheme == "blob" || scheme == "data" {
                decisionHandler(.allow)
                return
            }

            // Open mailto:, tel:, or custom app deep links externally
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
            decisionHandler(.cancel)
        }

        private func handleNavigationError(_ error: Error, in webView: WKWebView) {
            let nsError = error as NSError
            // Ignore benign cancellation errors triggered by redirects or fast navigation
            if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled {
                return
            }
            if nsError.domain == "WebKitErrorDomain" && nsError.code == 102 {
                return
            }

            Task { @MainActor [weak self] in
                self?.controller.isLoading = false
                self?.controller.connectionError = error.localizedDescription
                webView.scrollView.refreshControl?.endRefreshing()
            }
        }

        // MARK: - WKUIDelegate

        func webView(
            _ webView: WKWebView,
            createWebViewWith configuration: WKWebViewConfiguration,
            for navigationAction: WKNavigationAction,
            windowFeatures: WKWindowFeatures
        ) -> WKWebView? {
            // Load target="_blank" OAuth popups and links inline inside the main WKWebView
            if navigationAction.targetFrame == nil, let url = navigationAction.request.url {
                let scheme = (url.scheme ?? "").lowercased()
                if scheme == "http" || scheme == "https" {
                    webView.load(navigationAction.request)
                } else {
                    UIApplication.shared.open(url, options: [:], completionHandler: nil)
                }
            }
            return nil
        }

        func webView(
            _ webView: WKWebView,
            requestMediaCapturePermissionFor origin: WKSecurityOrigin,
            initiatedByFrame frame: WKFrameInfo,
            type: WKMediaCaptureType,
            decisionHandler: @escaping (WKPermissionDecision) -> Void
        ) {
            let host = origin.host.lowercased()
            let isTrustedGoogleOrigin =
                host == "antigravity.google.com" ||
                host.hasSuffix(".google.com") ||
                host.hasSuffix(".googleusercontent.com")

            if isTrustedGoogleOrigin {
                decisionHandler(.grant)
            } else {
                decisionHandler(.prompt)
            }
        }

        func webView(
            _ webView: WKWebView,
            runJavaScriptAlertPanelWithMessage message: String,
            initiatedByFrame frame: WKFrameInfo,
            completionHandler: @escaping () -> Void
        ) {
            let alert = UIAlertController(title: "Antigravity Remote", message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
            presentAlert(alert)
        }

        func webView(
            _ webView: WKWebView,
            runJavaScriptConfirmPanelWithMessage message: String,
            initiatedByFrame frame: WKFrameInfo,
            completionHandler: @escaping (Bool) -> Void
        ) {
            let alert = UIAlertController(title: "Antigravity Remote", message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in completionHandler(false) })
            alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(true) })
            presentAlert(alert)
        }

        func webView(
            _ webView: WKWebView,
            runJavaScriptTextInputPanelWithPrompt prompt: String,
            defaultText: String?,
            initiatedByFrame frame: WKFrameInfo,
            completionHandler: @escaping (String?) -> Void
        ) {
            let alert = UIAlertController(title: "Antigravity Remote", message: prompt, preferredStyle: .alert)
            alert.addTextField { textField in
                textField.text = defaultText
            }
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in completionHandler(nil) })
            alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in
                completionHandler(alert.textFields?.first?.text)
            })
            presentAlert(alert)
        }

        private func presentAlert(_ alert: UIAlertController) {
            Task { @MainActor in
                guard let scene = UIApplication.shared.connectedScenes
                    .compactMap({ $0 as? UIWindowScene })
                    .first(where: { $0.activationState == .foregroundActive }),
                      let root = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController else {
                    return
                }
                var top = root
                while let presented = top.presentedViewController {
                    top = presented
                }
                top.present(alert, animated: true)
            }
        }
    }
}
