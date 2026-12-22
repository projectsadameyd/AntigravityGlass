import SwiftUI

struct AgentsDashboardView: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var webController: WebViewController
    let onOpenChat: () -> Void
    let onOpenRemote: () -> Void

    private struct AgentAction: Identifiable {
        let id: String
        let title: String
        let subtitle: String
        let icon: String
        let prompt: String
    }

    private let quickAgents: [AgentAction] = [
        AgentAction(
            id: "new-agent",
            title: "Launch Agent",
            subtitle: "Start a background run",
            icon: "sparkles",
            prompt: "Start a new coding agent task and tell me what you'd like to inspect first."
        ),
        AgentAction(
            id: "code-review",
            title: "Code Review",
            subtitle: "Audit recent commits",
            icon: "checkmark.shield.fill",
            prompt: "Run a thorough review of the latest repository diff and summarize risks."
        ),
        AgentAction(
            id: "terminal",
            title: "Terminal Task",
            subtitle: "Run builds & tests",
            icon: "terminal.fill",
            prompt: "Check the current test suite and build status."
        ),
        AgentAction(
            id: "preview",
            title: "Live Preview",
            subtitle: "Inspect UI & state",
            icon: "macwindow",
            prompt: "Verify the app's current live preview and report any visual or layout issues."
        )
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                headerRow
                workspaceStatusCard
                quickAgentsSection
                syncedSessionsSection
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 106)
        }
    }

    private var headerRow: some View {
        HStack {
            HStack(spacing: 10) {
                Image("AntigravityLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 28, height: 28)

                VStack(alignment: .leading, spacing: 1) {
                    Text("Agents")
                        .font(.system(size: 24, weight: .bold, design: settings.fontDesign))
                        .foregroundStyle(.white)
                    Text("Active runs & remote sessions")
                        .font(.system(size: 12, design: settings.fontDesign))
                        .foregroundStyle(Color.white.opacity(0.60))
                }
            }

            Spacer()

            Button {
                HapticManager.impact(.light, enabled: settings.hapticsEnabled)
                webController.syncNow()
                webController.showToast("Syncing workspace…")
            } label: {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 38, height: 38)
                    .liquidGlass(
                        tint: settings.accentColor,
                        intensity: settings.glassIntensity,
                        in: Circle(),
                        interactive: true
                    )
            }
            .accessibilityLabel("Sync Workspace")
        }
    }

    private var workspaceStatusCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(webController.isSignedIn ? Color.green.opacity(0.18) : settings.accentColor.opacity(0.20))
                        .frame(width: 44, height: 44)
                    Image("AntigravityLogo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 26, height: 26)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(webController.isSignedIn ? "Workspace Connected" : "Sign In to Sync")
                        .font(.system(size: 16, weight: .semibold, design: settings.fontDesign))
                        .foregroundStyle(.white)
                    Text("\(webController.connectionState.label) · \(settings.selectedModel.displayName)")
                        .font(.system(size: 12, design: settings.fontDesign))
                        .foregroundStyle(Color.white.opacity(0.64))
                }

                Spacer()
            }

            HStack(spacing: 10) {
                if webController.isSignedIn {
                    Button {
                        HapticManager.impact(.light, enabled: settings.hapticsEnabled)
                        webController.syncNow()
                        webController.showToast("Workspace synced")
                    } label: {
                        Label("Sync Now", systemImage: "arrow.clockwise")
                            .font(.system(size: 13, weight: .semibold, design: settings.fontDesign))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Capsule().fill(settings.accentColor))
                    }
                    .buttonStyle(.plain)
                } else {
                    Button {
                        HapticManager.impact(.medium, enabled: settings.hapticsEnabled)
                        webController.openSignIn()
                    } label: {
                        Label("Connect Google", systemImage: "person.badge.key.fill")
                            .font(.system(size: 13, weight: .semibold, design: settings.fontDesign))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Capsule().fill(settings.accentColor))
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    HapticManager.impact(.light, enabled: settings.hapticsEnabled)
                    onOpenRemote()
                } label: {
                    Label("Remote Portal", systemImage: "macbook.and.iphone")
                        .font(.system(size: 13, weight: .semibold, design: settings.fontDesign))
                        .foregroundStyle(Color.white.opacity(0.90))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            Capsule()
                                .fill(Color.white.opacity(0.10))
                                .overlay(Capsule().strokeBorder(Color.white.opacity(0.16), lineWidth: 0.5))
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .liquidGlass(
            tint: settings.accentColor,
            intensity: settings.glassIntensity,
            in: RoundedRectangle(cornerRadius: 22, style: .continuous),
            interactive: false
        )
    }

    private var quickAgentsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("QUICK ACTIONS")
                .font(.system(size: 12, weight: .semibold, design: settings.fontDesign))
                .foregroundStyle(Color.white.opacity(0.62))

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(quickAgents) { action in
                    Button {
                        HapticManager.impact(.soft, enabled: settings.hapticsEnabled)
                        webController.sendNativeMessage(text: action.prompt, model: settings.selectedModel)
                        onOpenChat()
                    } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            Image(systemName: action.icon)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(settings.accentHighlightColor)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(action.title)
                                    .font(.system(size: 14, weight: .semibold, design: settings.fontDesign))
                                    .foregroundStyle(.white)
                                Text(action.subtitle)
                                    .font(.system(size: 11.5, design: settings.fontDesign))
                                    .foregroundStyle(Color.white.opacity(0.58))
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14)
                        .liquidGlass(
                            tint: settings.accentColor,
                            intensity: settings.glassIntensity * 0.85,
                            in: RoundedRectangle(cornerRadius: 18, style: .continuous),
                            interactive: true
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var syncedSessionsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("REMOTE CONVERSATIONS")
                .font(.system(size: 12, weight: .semibold, design: settings.fontDesign))
                .foregroundStyle(Color.white.opacity(0.62))

            if webController.conversations.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "tray")
                        .font(.system(size: 24, weight: .light))
                        .foregroundStyle(Color.white.opacity(0.42))
                    Text("No synced sessions yet")
                        .font(.system(size: 14, weight: .medium, design: settings.fontDesign))
                        .foregroundStyle(Color.white.opacity(0.74))
                    Text("Sign in or start a conversation in Chat to see your live Antigravity runs here.")
                        .font(.system(size: 12, design: settings.fontDesign))
                        .foregroundStyle(Color.white.opacity(0.52))
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 26)
                .padding(.horizontal, 16)
                .liquidGlass(
                    tint: settings.accentColor,
                    intensity: settings.glassIntensity * 0.72,
                    in: RoundedRectangle(cornerRadius: 20, style: .continuous),
                    interactive: false
                )
            } else {
                VStack(spacing: 8) {
                    ForEach(webController.conversations) { conv in
                        HStack(spacing: 12) {
                            Image(systemName: conv.isActive ? "bolt.circle.fill" : "bubble.left.fill")
                                .font(.system(size: 18))
                                .foregroundStyle(conv.isActive ? settings.accentHighlightColor : Color.white.opacity(0.58))

                            VStack(alignment: .leading, spacing: 2) {
                                Text(conv.title)
                                    .font(.system(size: 14, weight: .semibold, design: settings.fontDesign))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                if !conv.preview.isEmpty {
                                    Text(conv.preview)
                                        .font(.system(size: 12, design: settings.fontDesign))
                                        .foregroundStyle(Color.white.opacity(0.55))
                                        .lineLimit(1)
                                }
                            }

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Color.white.opacity(0.35))
                        }
                        .padding(14)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            HapticManager.selection(enabled: settings.hapticsEnabled)
                            webController.selectConversation(conv)
                            onOpenChat()
                        }
                        .liquidGlass(
                            tint: settings.accentColor,
                            intensity: settings.glassIntensity * 0.80,
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous),
                            interactive: true
                        )
                    }
                }
            }
        }
    }
}
