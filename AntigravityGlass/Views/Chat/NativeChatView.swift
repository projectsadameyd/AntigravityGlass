import SwiftUI

struct NativeChatView: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var webController: WebViewController
    @StateObject private var speechManager = SpeechRecognizerManager()

    var isComposerFocused: FocusState<Bool>.Binding
    let onOpenDrawer: () -> Void
    let onOpenRemote: () -> Void

    @State private var attachments: [ChatAttachment] = []

    private struct QuickPrompt: Identifiable {
        let id: String
        let icon: String
        let title: String
        let prompt: String
    }

    private let quickPrompts: [QuickPrompt] = [
        QuickPrompt(
            id: "agents",
            icon: "cpu.fill",
            title: "Check agents",
            prompt: "Summarize the status of my active Antigravity agents and any pending approvals."
        ),
        QuickPrompt(
            id: "diff",
            icon: "chevron.left.forwardslash.chevron.right",
            title: "Review diff",
            prompt: "Review the latest code changes and highlight any potential bugs or edge cases."
        ),
        QuickPrompt(
            id: "plan",
            icon: "sparkles",
            title: "Plan feature",
            prompt: "Help me design a clean step-by-step implementation plan for my next feature."
        ),
        QuickPrompt(
            id: "debug",
            icon: "wrench.and.screwdriver.fill",
            title: "Fix build",
            prompt: "Help me diagnose and fix the latest failing test or build error."
        )
    ]

    var body: some View {
        VStack(spacing: 0) {
            nativeHeader
                .padding(.top, 6)
                .padding(.bottom, 6)

            if webController.messages.isEmpty {
                emptyWelcomeView
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        isComposerFocused.wrappedValue = false
                    }

                quickPromptStrip
                    .padding(.bottom, 10)
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 14) {
                            ForEach(webController.messages) { msg in
                                ChatMessageBubble(
                                    message: msg,
                                    settings: settings,
                                    onResend: { resend in
                                        webController.sendNativeMessage(
                                            text: resend.text,
                                            attachments: resend.attachments,
                                            model: settings.selectedModel
                                        )
                                    },
                                    onApproval: { request, approve in
                                        webController.respondToApproval(request, approve: approve)
                                    }
                                )
                                .id(msg.id)
                            }
                            Color.clear
                                .frame(height: 12)
                                .id("bottom-anchor")
                        }
                        .padding(.top, 10)
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .onTapGesture {
                        isComposerFocused.wrappedValue = false
                    }
                    .onChange(of: webController.messages.count) { _, _ in
                        scrollToBottom(proxy: proxy)
                    }
                    .onChange(of: webController.messages.last?.text) { _, _ in
                        scrollToBottom(proxy: proxy)
                    }
                }
            }

            NativeComposerBar(
                settings: settings,
                speechManager: speechManager,
                text: $webController.draftText,
                attachments: $attachments,
                isGenerating: webController.isGenerating,
                isFocused: isComposerFocused,
                onSend: sendCurrentDraft,
                onStop: {
                    webController.stopGenerating()
                }
            )
            .padding(.bottom, isComposerFocused.wrappedValue ? 8 : 78)
            .animation(.spring(response: 0.30, dampingFraction: 0.85), value: isComposerFocused.wrappedValue)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// Clean 3-slot Apple HIG iOS 26 header (fits cleanly with generous breathing room on all iPhones).
    private var nativeHeader: some View {
        HStack(spacing: 12) {
            Button {
                HapticManager.impact(.light, enabled: settings.hapticsEnabled)
                onOpenDrawer()
            } label: {
                Image(systemName: "sidebar.left")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 38, height: 38)
                    .liquidGlass(
                        tint: settings.accentColor,
                        intensity: settings.glassIntensity,
                        in: Circle(),
                        interactive: true
                    )
            }
            .accessibilityLabel("Conversations")

            Spacer(minLength: 8)

            ModelSelectorPill(
                settings: settings,
                statusColor: statusDotColor
            ) { model in
                webController.applyModelSelection(model)
            }

            Spacer(minLength: 8)

            Button {
                HapticManager.impact(.light, enabled: settings.hapticsEnabled)
                webController.startNewChat()
            } label: {
                Image(systemName: "square.and.pencil")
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
            .accessibilityLabel("New Chat")
        }
        .padding(.horizontal, 16)
    }

    private var emptyWelcomeView: some View {
        VStack(spacing: 16) {
            Spacer(minLength: 16)

            Image("AntigravityLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 64, height: 64)
                .shadow(color: Color.black.opacity(0.35), radius: 12, x: 0, y: 6)

            VStack(spacing: 5) {
                Text("Antigravity")
                    .font(.system(size: 26, weight: .bold, design: settings.fontDesign))
                    .foregroundStyle(.white)

                Text("How can I help today?")
                    .font(.system(size: 15, weight: .regular, design: settings.fontDesign))
                    .foregroundStyle(Color.white.opacity(0.54))
            }

            if !webController.isSignedIn {
                HStack(spacing: 10) {
                    Button {
                        HapticManager.impact(.medium, enabled: settings.hapticsEnabled)
                        webController.openSignIn()
                    } label: {
                        HStack(spacing: 7) {
                            Image(systemName: "person.badge.key.fill")
                                .font(.system(size: 13, weight: .semibold))
                            Text("Sign in with Google")
                                .font(.system(size: 14, weight: .semibold, design: settings.fontDesign))
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .liquidGlass(
                            tint: settings.accentColor,
                            intensity: max(0.75, settings.glassIntensity),
                            in: Capsule(),
                            interactive: true
                        )
                    }
                    .buttonStyle(.plain)

                    Button {
                        HapticManager.impact(.light, enabled: settings.hapticsEnabled)
                        onOpenRemote()
                    } label: {
                        Image(systemName: "macbook.and.iphone")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Color.white.opacity(0.84))
                            .frame(width: 38, height: 38)
                            .liquidGlass(
                                tint: settings.accentColor,
                                intensity: settings.glassIntensity * 0.85,
                                in: Circle(),
                                interactive: true
                            )
                    }
                    .accessibilityLabel("Open Remote Portal")
                }
                .padding(.top, 6)
            }

            Spacer(minLength: 24)
        }
        .padding(.horizontal, 24)
    }

    private var quickPromptStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(quickPrompts) { item in
                    Button {
                        HapticManager.impact(.soft, enabled: settings.hapticsEnabled)
                        webController.sendNativeMessage(
                            text: item.prompt,
                            attachments: [],
                            model: settings.selectedModel
                        )
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: item.icon)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(settings.accentHighlightColor)
                            Text(item.title)
                                .font(.system(size: 13, weight: .medium, design: settings.fontDesign))
                                .foregroundStyle(Color.white.opacity(0.92))
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                        }
                        .padding(.horizontal, 13)
                        .padding(.vertical, 9)
                        .liquidGlass(
                            tint: settings.accentColor,
                            intensity: settings.glassIntensity * 0.82,
                            in: Capsule(),
                            interactive: true
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private var statusDotColor: Color {
        switch webController.connectionState {
        case .connected:
            return Color.green.opacity(0.92)
        case .connecting:
            return settings.accentHighlightColor
        case .needsSignIn:
            return Color.orange.opacity(0.92)
        case .offline:
            return Color.red.opacity(0.92)
        }
    }

    private func sendCurrentDraft() {
        let currentAttachments = attachments
        attachments = []
        webController.sendNativeMessage(
            text: webController.draftText,
            attachments: currentAttachments,
            model: settings.selectedModel
        )
    }

    private func scrollToBottom(proxy: ScrollViewProxy) {
        withAnimation(.easeOut(duration: 0.22)) {
            proxy.scrollTo("bottom-anchor", anchor: .bottom)
        }
    }
}
