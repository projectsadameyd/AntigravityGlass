import SwiftUI

struct ContentView: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var authManager: AuthLockManager
    @StateObject private var webController = WebViewController()

    @State private var selectedTab: NavigationTab = .home
    @State private var showCustomizerSheet: Bool = false
    @State private var showSettingsSheet: Bool = false

    var body: some View {
        ZStack {
            // Native GPU-efficient animated micro-dot cloud background
            DotMatrixBackgroundView(settings: settings)

            // Main WKWebView wrapping https://antigravity.google.com/remote
            AntigravityWebView(controller: webController, settings: settings)
                .ignoresSafeArea(edges: .bottom)

            // Connection error recovery overlay (if initial load or network fails)
            if let errorMessage = webController.connectionError {
                connectionErrorCard(message: errorMessage)
            }

            // Floating header & bottom Liquid Glass navigation bar
            VStack(spacing: 0) {
                topOverlayBar

                if let toast = webController.statusToast {
                    statusToastBanner(toast)
                        .padding(.top, 8)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

                Spacer()

                FloatingNavigationBar(
                    settings: settings,
                    selectedTab: $selectedTab,
                    onTap: handleTabTap(_:)
                )
                .padding(.bottom, 10)
            }
            .animation(.spring(response: 0.34, dampingFraction: 0.82), value: webController.statusToast)

            // Face ID / Passcode App Lock Overlay
            if authManager.isLocked {
                AppLockOverlayView(settings: settings, authManager: authManager)
                    .zIndex(10)
            }
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showCustomizerSheet) {
            CustomizerSheet(settings: settings) {
                webController.updateInjectedTheme(settings: settings)
            }
        }
        .sheet(isPresented: $showSettingsSheet) {
            SettingsSheet(
                settings: settings,
                authManager: authManager,
                webController: webController
            )
        }
    }

    private var topOverlayBar: some View {
        VStack(spacing: 6) {
            HStack(spacing: 10) {
                if webController.canGoBack {
                    Button {
                        HapticManager.impact(.light, enabled: settings.hapticsEnabled)
                        webController.goBack()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                            .liquidGlass(
                                tint: settings.accentColor,
                                intensity: settings.glassIntensity,
                                in: Circle(),
                                interactive: true
                            )
                    }
                    .accessibilityLabel("Go Back")
                }

                HStack(spacing: 6) {
                    Circle()
                        .fill(webController.isLoading ? settings.accentHighlightColor : Color.green.opacity(0.88))
                        .frame(width: 7, height: 7)
                    Text("Antigravity")
                        .font(.system(size: 13, weight: .semibold, design: settings.fontDesign))
                        .foregroundStyle(Color.white.opacity(0.92))
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 8)
                .liquidGlass(
                    tint: settings.accentColor,
                    intensity: settings.glassIntensity,
                    in: Capsule(),
                    interactive: false
                )

                Spacer()

                ModelSelectorPill(settings: settings) { model in
                    webController.applyModelSelection(model)
                }
            }
            .padding(.horizontal, 14)

            if webController.isLoading && webController.estimatedProgress < 0.99 {
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.08))
                        Capsule()
                            .fill(settings.accentHighlightColor)
                            .frame(width: max(18, proxy.size.width * webController.estimatedProgress))
                            .animation(.easeOut(duration: 0.2), value: webController.estimatedProgress)
                    }
                }
                .frame(height: 2.5)
                .padding(.horizontal, 18)
            }
        }
        .padding(.top, 6)
    }

    private func statusToastBanner(_ message: String) -> some View {
        Text(message)
            .font(.system(size: 12, weight: .medium, design: settings.fontDesign))
            .foregroundStyle(Color.white.opacity(0.94))
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .liquidGlass(
                tint: settings.accentColor,
                intensity: settings.glassIntensity,
                in: Capsule(),
                interactive: false
            )
    }

    private func connectionErrorCard(message: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 32, weight: .light))
                .foregroundStyle(settings.accentHighlightColor)

            VStack(spacing: 6) {
                Text("Unable to Reach Antigravity")
                    .font(.system(size: 18, weight: .semibold, design: settings.fontDesign))
                    .foregroundStyle(.white)
                Text(message)
                    .font(.system(size: 13, design: settings.fontDesign))
                    .foregroundStyle(Color.white.opacity(0.68))
                    .multilineTextAlignment(.center)
            }

            Button {
                HapticManager.impact(.medium, enabled: settings.hapticsEnabled)
                webController.reload()
            } label: {
                Label("Retry Connection", systemImage: "arrow.clockwise")
                    .font(.system(size: 14, weight: .semibold, design: settings.fontDesign))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .liquidGlass(
                        tint: settings.accentColor,
                        intensity: settings.glassIntensity,
                        in: Capsule(),
                        interactive: true
                    )
            }
        }
        .padding(24)
        .liquidGlass(
            tint: settings.accentColor,
            intensity: settings.glassIntensity,
            in: RoundedRectangle(cornerRadius: 24, style: .continuous),
            interactive: false
        )
        .padding(.horizontal, 28)
    }

    private func handleTabTap(_ tab: NavigationTab) {
        switch tab {
        case .home:
            selectedTab = .home
            webController.loadHome()
        case .agents:
            selectedTab = .agents
            webController.jumpToAgents()
        case .terminal:
            selectedTab = .terminal
            webController.toggleTerminal()
        case .customizer:
            showCustomizerSheet = true
        case .settings:
            showSettingsSheet = true
        }
    }
}
