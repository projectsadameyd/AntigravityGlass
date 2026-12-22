import SwiftUI

struct ConversationsDrawerSheet: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var webController: WebViewController
    let onSelectConversation: (ConversationSummary) -> Void
    let onNewChat: () -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var searchText: String = ""

    private var filteredConversations: [ConversationSummary] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return webController.conversations }
        return webController.conversations.filter {
            $0.title.lowercased().contains(query) || $0.preview.lowercased().contains(query)
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                Button {
                    HapticManager.impact(.medium, enabled: settings.hapticsEnabled)
                    onNewChat()
                    dismiss()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 16, weight: .semibold))
                        Text("New Conversation")
                            .font(.system(size: 15, weight: .semibold, design: settings.fontDesign))
                        Spacer()
                        Image(systemName: "square.and.pencil")
                            .font(.system(size: 14))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 13)
                    .liquidGlass(
                        tint: settings.accentColor,
                        intensity: settings.glassIntensity,
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous),
                        interactive: true
                    )
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 16)

                if filteredConversations.isEmpty {
                    Spacer()
                    VStack(spacing: 10) {
                        Image("AntigravityLogo")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 44, height: 44)
                            .opacity(0.72)
                        Text(webController.isSignedIn ? "No matching conversations" : "Sign in to sync conversations")
                            .font(.system(size: 14, weight: .medium, design: settings.fontDesign))
                            .foregroundStyle(Color.white.opacity(0.70))
                        if !webController.isSignedIn {
                            Button("Sign in with Google") {
                                dismiss()
                                webController.openSignIn()
                            }
                            .font(.system(size: 13, weight: .semibold, design: settings.fontDesign))
                            .foregroundStyle(settings.accentHighlightColor)
                            .padding(.top, 4)
                        }
                    }
                    Spacer()
                } else {
                    List {
                        ForEach(filteredConversations) { conv in
                            Button {
                                HapticManager.selection(enabled: settings.hapticsEnabled)
                                onSelectConversation(conv)
                                dismiss()
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: conv.isActive ? "circle.fill" : "bubble.left")
                                        .font(.system(size: conv.isActive ? 8 : 14))
                                        .foregroundStyle(conv.isActive ? settings.accentHighlightColor : Color.white.opacity(0.55))
                                        .frame(width: 20)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(conv.title)
                                            .font(.system(size: 14.5, weight: conv.isActive ? .semibold : .medium, design: settings.fontDesign))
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
                                }
                                .padding(.vertical, 4)
                            }
                            .listRowBackground(Color.white.opacity(0.05))
                        }
                    }
                    .listStyle(.insetGrouped)
                    .scrollContentBackground(.hidden)
                }
            }
            .padding(.top, 8)
            .navigationTitle("Conversations")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "Search chats")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(settings.accentHighlightColor)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(.ultraThinMaterial)
        .preferredColorScheme(.dark)
    }
}
