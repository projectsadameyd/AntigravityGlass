import SwiftUI

struct ContentView: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var authManager: AuthLockManager
    @StateObject private var webController = WebViewController()

    @State private var selectedTab: NavigationTab = .chat
    @State private var showConversationsDrawer: Bool = false
    @State private var showCustomizerSheet: Bool = false
    @State private var showSettingsSheet: Bool = false
    @FocusState private var isComposerFocused: Bool

    private var showNativeShell: Bool {
        selectedTab != .remote && !webController.showSignInOverlay
    }

    var body: some View {
        ZStack {
            // Persistent background sync engine (stays mounted across tabs so login & streams stay live)
            AntigravityWebView(controller: webController, settings: settings)
                .ignoresSafeArea(edges: .bottom)
                .opacity(showNativeShell ? 0.005 : 1.0)
                .allowsHitTesting(!showNativeShell)

            // Active native screen (100% SwiftUI — zero browser chrome)
            if showNativeShell {
                Group {
                    switch selectedTab {
                    case .chat:
                        NativeChatView(
                            settings: settings,
                            webController: webController,
                            isComposerFocused: $isComposerFocused,
                            onOpenDrawer: { showConversationsDrawer = true },
                            onOpenRemote: { selectedTab = .remote }
                        )
                    case .agents:
                        AgentsDashboardView(
                            settings: settings,
                            webController: webController,
                            onOpenChat: { selectedTab = .chat },
                            onOpenRemote: { selectedTab = .remote }
                        )
                    default:
                        EmptyView()
                    }
                }
                .transition(.opacity)
            }

            // Remote Portal native floating header pill (when inspecting the full workspace)
            if selectedTab == .remote && !webController.showSignInOverlay {
                VStack {
                    remotePortalHeader
                    Spacer()
                }
            }

            // Clean Sign-In modal header overlay when authenticating with Google
            if webController.showSignInOverlay {
                VStack {
                    signInOverlayHeader
                    Spacer()
                }
                .zIndex(6)
            }

            // Status toast pill
            if let toast = webController.statusToast {
                VStack {
                    Text(toast)
                        .font(.system(size: 12, weight: .medium, design: settings.fontDesign))
                        .foregroundStyle(Color.white.opacity(0.95))
                        .lineLimit(1)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .liquidGlass(
                            tint: settings.accentColor,
                            intensity: settings.glassIntensity,
                            in: Capsule(),
                            interactive: false
                        )
                        .padding(.top, 56)
                    Spacer()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
                .zIndex(8)
                .allowsHitTesting(false)
            }

            // Floating bottom Liquid Glass capsule bar (auto-hides while typing in chat)
            if !webController.showSignInOverlay && !(selectedTab == .chat && isComposerFocused) {
                VStack {
                    Spacer()
                    FloatingNavigationBar(
                        settings: settings,
                        selectedTab: $selectedTab,
                        onTap: handleTabTap(_:)
                    )
                    .padding(.bottom, 8)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .zIndex(5)
            }

            // Face ID / Passcode App Lock Overlay
            if authManager.isLocked {
                AppLockOverlayView(settings: settings, authManager: authManager)
                    .zIndex(12)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            DotMatrixBackgroundView(settings: settings)
                .ignoresSafeArea()
        }
        .animation(.spring(response: 0.30, dampingFraction: 0.84), value: selectedTab)
        .animation(.spring(response: 0.30, dampingFraction: 0.84), value: isComposerFocused)
        .animation(.spring(response: 0.30, dampingFraction: 0.84), value: webController.statusToast)
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showConversationsDrawer) {
            ConversationsDrawerSheet(
                settings: settings,
                webController: webController,
                onSelectConversation: { summary in
                    webController.selectConversation(summary)
                    selectedTab = .chat
                },
                onNewChat: {
                    webController.startNewChat()
                    selectedTab = .chat
                }
            )
        }
        .sheet(isPresented: $showCustomizerSheet) {
            CustomizerSheet(settings: settings) {
                webController.updateInjectedTheme(settings: settings)
            }
        }
        .sheet(isPresented: $showSettingsSheet) {
            SettingsSheet(
                settings: settings,
                authManager: authManager,
                webController: webController,
                onOpenRemote: { selectedTab = .remote }
            )
        }
    }

    private var remotePortalHeader: some View {
        HStack(spacing: 8) {
            HStack(spacing: 6) {
                Image("AntigravityLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 18, height: 18)
                Text("Remote Portal")
                    .font(.system(size: 13, weight: .semibold, design: settings.fontDesign))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .liquidGlass(
                tint: settings.accentColor,
                intensity: settings.glassIntensity,
                in: Capsule(),
                interactive: false
            )

            Spacer()

            Button {
                HapticManager.impact(.light, enabled: settings.hapticsEnabled)
                webController.syncNow()
                selectedTab = .chat
            } label: {
                Label("Chat", systemImage: "bubble.left.and.text.bubble.right.fill")
                    .font(.system(size: 13, weight: .semibold, design: settings.fontDesign))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .padding(.horizontal, 13)
                    .padding(.vertical, 8)
                    .liquidGlass(
                        tint: settings.accentColor,
                        intensity: settings.glassIntensity,
                        in: Capsule(),
                        interactive: true
                    )
            }
            .buttonStyle(.plain)

            Button {
                HapticManager.impact(.light, enabled: settings.hapticsEnabled)
                webController.reload()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .liquidGlass(
                        tint: settings.accentColor,
                        intensity: settings.glassIntensity,
                        in: Circle(),
                        interactive: true
                    )
            }
            .accessibilityLabel("Reload Remote Portal")
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
    }

    private var signInOverlayHeader: some View {
        HStack {
            HStack(spacing: 8) {
                Image("AntigravityLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 18, height: 18)
                Text("Sign in to Antigravity")
                    .font(.system(size: 14, weight: .semibold, design: settings.fontDesign))
                    .foregroundStyle(.white)
                    .lineLimit(1)
            }

            Spacer()

            Button("Done") {
                HapticManager.impact(.light, enabled: settings.hapticsEnabled)
                webController.showSignInOverlay = false
                webController.syncNow()
            }
            .font(.system(size: 14, weight: .semibold, design: settings.fontDesign))
            .foregroundStyle(settings.accentHighlightColor)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .liquidGlass(
            tint: settings.accentColor,
            intensity: max(0.85, settings.glassIntensity),
            in: Capsule(),
            interactive: true
        )
        .padding(.horizontal, 16)
        .padding(.top, 6)
    }

    private func handleTabTap(_ tab: NavigationTab) {
        switch tab {
        case .chat:
            selectedTab = .chat
            webController.syncNow()
        case .agents:
            selectedTab = .agents
            webController.syncNow()
        case .remote:
            isComposerFocused = false
            selectedTab = .remote
        case .customizer:
            showCustomizerSheet = true
        case .settings:
            showSettingsSheet = true
        }
    }
}
