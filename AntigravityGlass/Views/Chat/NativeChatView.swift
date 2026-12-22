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
        let subtitle: String
        let prompt: String
    }

    private let quickPrompts: [QuickPrompt] = [
        QuickPrompt(
            id: "agents",
            icon: "cpu.fill",
            title: "Check Agents",
            subtitle: "Summarize active runs",
            prompt: "Summarize the status of my active Antigravity agents and any pending approvals."
        ),
        QuickPrompt(
            id: "diff",
            icon: "chevron.left.forwardslash.chevron.right",
            title: "Review Diff",
            subtitle: "Spot bugs & risks",
            prompt: "Review the latest code changes and highlight any potential bugs or edge cases."
        ),
        QuickPrompt(
            id: "plan",
            icon: "sparkles",
            title: "Plan Feature",
            subtitle: "Architect cleanly",
            prompt: "Help me design a clean step-by-step implementation plan for my next feature."
        ),
        QuickPrompt(
            id: "debug",
            icon: "wrench.and.screwdriver.fill",
            title: "Fix Issue",
            subtitle: "Diagnose & patch",
            prompt: "Help me diagnose and fix the latest failing test or build error."
        )
    ]

    var body: some View {
        VStack(spacing: 0) {
            nativeHeader
                .padding(.top, 6)
                .padding(.bottom, 6)

            ScrollViewReader { proxy in
                ScrollView {
                    if webController.messages.isEmpty {
                        emptyWelcomeView
                            .padding(.top, 28)
                            .padding(.bottom, 24)
                    } else {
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
            .padding(.bottom, isComposerFocused.wrappedValue ? 10 : 80)
            .animation(.spring(response: 0.30, dampingFraction: 0.85), value: isComposerFocused.wrappedValue)
        }
    }

    private var nativeHeader: some View {
        HStack(spacing: 8) {
            Button {
                HapticManager.impact(.light, enabled: settings.hapticsEnabled)
                onOpenDrawer()
            } label: {
                Image(systemName: "sidebar.left")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .liquidGlass(
                        tint: settings.accentColor,
                        intensity: settings.glassIntensity,
                        in: Circle(),
                        interactive: true
                    )
            }
            .accessibilityLabel("Conversations")

            HStack(spacing: 6) {
                Image("AntigravityLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 18, height: 18)

                Text(webController.activeConversationTitle)
                    .font(.system(size: 13, weight: .semibold, design: settings.fontDesign))
                    .foregroundStyle(.white)
                    .lineLimit(1)

                Circle()
                    .fill(statusDotColor)
                    .frame(width: 6.5, height: 6.5)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 8)
            .liquidGlass(
                tint: settings.accentColor,
                intensity: settings.glassIntensity,
                in: Capsule(),
                interactive: false
            )

            Spacer(minLength: 4)

            ModelSelectorPill(settings: settings) { model in
                webController.applyModelSelection(model)
            }

            Button {
                HapticManager.impact(.light, enabled: settings.hapticsEnabled)
                webController.startNewChat()
            } label: {
                Image(systemName: "square.and.pencil")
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
            .accessibilityLabel("New Chat")
        }
        .padding(.horizontal, 14)
    }

    private var emptyWelcomeView: some View {
        VStack(spacing: 22) {
            VStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color(red: 0.192, green: 0.529, blue: 0.988).opacity(0.28),
                                    Color.clear
                                ],
                                center: .center,
                                startRadius: 6,
                                endRadius: 58
                            )
                        )
                        .frame(width: 112, height: 112)

                    Image("AntigravityLogo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 72, height: 72)
                        .shadow(color: Color.black.opacity(0.42), radius: 14, x: 0, y: 8)
                }

                VStack(spacing: 4) {
                    Text("Antigravity")
                        .font(.system(size: 28, weight: .bold, design: settings.fontDesign))
                        .foregroundStyle(.white)

                    Text("Native Liquid Glass Workspace")
                        .font(.system(size: 14, weight: .medium, design: settings.fontDesign))
                        .foregroundStyle(Color.white.opacity(0.62))
                }
            }

            if !webController.isSignedIn {
                connectAccountCard
                    .padding(.horizontal, 16)
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(quickPrompts) { item in
                    Button {
                        HapticManager.impact(.soft, enabled: settings.hapticsEnabled)
                        webController.sendNativeMessage(
                            text: item.prompt,
                            attachments: [],
                            model: settings.selectedModel
                        )
                    } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            Image(systemName: item.icon)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(settings.accentHighlightColor)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title)
                                    .font(.system(size: 14, weight: .semibold, design: settings.fontDesign))
                                    .foregroundStyle(.white)
                                Text(item.subtitle)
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
            .padding(.horizontal, 16)
        }
    }

    private var connectAccountCard: some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "person.badge.key.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(settings.accentHighlightColor)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Connect Google Account")
                        .font(.system(size: 15, weight: .semibold, design: settings.fontDesign))
                        .foregroundStyle(.white)
                    Text("Sign in once to sync live agents & chats")
                        .font(.system(size: 12, design: settings.fontDesign))
                        .foregroundStyle(Color.white.opacity(0.62))
                }
                Spacer()
            }

            HStack(spacing: 10) {
                Button {
                    HapticManager.impact(.medium, enabled: settings.hapticsEnabled)
                    webController.openSignIn()
                } label: {
                    Text("Sign in with Google")
                        .font(.system(size: 14, weight: .semibold, design: settings.fontDesign))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(settings.accentColor))
                }
                .buttonStyle(.plain)

                Button {
                    HapticManager.impact(.light, enabled: settings.hapticsEnabled)
                    onOpenRemote()
                } label: {
                    Text("Remote")
                        .font(.system(size: 13, weight: .semibold, design: settings.fontDesign))
                        .foregroundStyle(Color.white.opacity(0.88))
                        .padding(.horizontal, 16)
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
        .padding(14)
        .liquidGlass(
            tint: settings.accentColor,
            intensity: settings.glassIntensity,
            in: RoundedRectangle(cornerRadius: 20, style: .continuous),
            interactive: false
        )
    }

    private var statusDotColor: Color {
        switch webController.connectionState {
        case .connected:
            return Color.green.opacity(0.9)
        case .connecting:
            return settings.accentHighlightColor
        case .needsSignIn:
            return Color.orange.opacity(0.9)
        case .offline:
            return Color.red.opacity(0.9)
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
