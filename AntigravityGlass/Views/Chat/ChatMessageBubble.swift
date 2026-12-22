import SwiftUI
import UIKit

struct ChatMessageBubble: View {
    let message: ChatMessage
    @ObservedObject var settings: AppSettings
    let onResend: (ChatMessage) -> Void
    let onApproval: (ChatApprovalRequest, Bool) -> Void

    var body: some View {
        Group {
            if message.role == .user {
                userBubble
            } else {
                assistantBlock
            }
        }
        .padding(.horizontal, 14)
    }

    private var userBubble: some View {
        HStack {
            Spacer(minLength: 46)

            VStack(alignment: .trailing, spacing: 8) {
                if !message.attachments.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(message.attachments) { att in
                                attachmentChip(att)
                            }
                        }
                    }
                }

                if !message.text.isEmpty {
                    Text(message.text)
                        .font(.system(size: 15, design: settings.fontDesign))
                        .foregroundStyle(.white)
                        .lineSpacing(2.5)
                        .textSelection(.enabled)
                        .padding(.horizontal, 15)
                        .padding(.vertical, 11)
                        .liquidGlass(
                            tint: settings.accentColor,
                            intensity: max(0.72, settings.glassIntensity),
                            in: RoundedRectangle(cornerRadius: 20, style: .continuous),
                            interactive: false
                        )
                        .contextMenu {
                            Button {
                                UIPasteboard.general.string = message.text
                                HapticManager.notification(.success, enabled: settings.hapticsEnabled)
                            } label: {
                                Label("Copy", systemImage: "doc.on.doc")
                            }
                            Button {
                                onResend(message)
                            } label: {
                                Label("Resend", systemImage: "arrow.clockwise")
                            }
                            ShareLink(item: message.text) {
                                Label("Share", systemImage: "square.and.arrow.up")
                            }
                        }
                }
            }
        }
    }

    private var assistantBlock: some View {
        HStack(alignment: .top, spacing: 10) {
            Image("AntigravityLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 24, height: 24)
                .padding(4)
                .background(
                    Circle()
                        .fill(Color.white.opacity(0.08))
                        .overlay(
                            Circle()
                                .strokeBorder(Color.white.opacity(0.16), lineWidth: 0.5)
                        )
                )
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Text(message.modelName ?? "Antigravity")
                        .font(.system(size: 12, weight: .semibold, design: settings.fontDesign))
                        .foregroundStyle(Color.white.opacity(0.74))

                    if message.isStreaming {
                        StreamingDotsIndicator(color: settings.accentHighlightColor)
                    }
                }

                MarkdownContentView(
                    text: message.text,
                    fontDesign: settings.fontDesign,
                    accentColor: settings.accentHighlightColor,
                    hapticsEnabled: settings.hapticsEnabled
                )
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Color(red: 0.067, green: 0.082, blue: 0.106).opacity(0.68 + settings.glassIntensity * 0.14))
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.12), lineWidth: 0.75)
                        )
                )
                .contextMenu {
                    Button {
                        UIPasteboard.general.string = message.text
                        HapticManager.notification(.success, enabled: settings.hapticsEnabled)
                    } label: {
                        Label("Copy", systemImage: "doc.on.doc")
                    }
                    ShareLink(item: message.text) {
                        Label("Share", systemImage: "square.and.arrow.up")
                    }
                }

                if let approval = message.approvalRequest {
                    approvalCard(approval)
                }
            }

            Spacer(minLength: 18)
        }
    }

    @ViewBuilder
    private func attachmentChip(_ attachment: ChatAttachment) -> some View {
        if attachment.isImage, let data = attachment.data, let uiImage = UIImage(data: data) {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFill()
                .frame(width: 112, height: 112)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.18), lineWidth: 0.75)
                )
        } else {
            HStack(spacing: 6) {
                Image(systemName: "doc.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(settings.accentHighlightColor)
                Text(attachment.filename)
                    .font(.system(size: 12, weight: .medium, design: settings.fontDesign))
                    .foregroundStyle(.white)
                    .lineLimit(1)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(Color.white.opacity(0.10))
                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.16), lineWidth: 0.5))
            )
        }
    }

    private func approvalCard(_ request: ChatApprovalRequest) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "shield.lefthalf.filled")
                    .foregroundStyle(settings.accentHighlightColor)
                Text(request.title)
                    .font(.system(size: 13, weight: .semibold, design: settings.fontDesign))
                    .foregroundStyle(.white)
            }

            Text(request.commandPreview)
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(Color.white.opacity(0.76))
                .lineLimit(4)

            HStack(spacing: 10) {
                Button {
                    HapticManager.notification(.success, enabled: settings.hapticsEnabled)
                    onApproval(request, true)
                } label: {
                    Text("Approve")
                        .font(.system(size: 13, weight: .semibold, design: settings.fontDesign))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(
                            Capsule().fill(settings.accentColor.opacity(0.85))
                        )
                }
                .buttonStyle(.plain)

                Button {
                    HapticManager.impact(.medium, enabled: settings.hapticsEnabled)
                    onApproval(request, false)
                } label: {
                    Text("Deny")
                        .font(.system(size: 13, weight: .semibold, design: settings.fontDesign))
                        .foregroundStyle(Color.white.opacity(0.85))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(
                            Capsule()
                                .fill(Color.white.opacity(0.10))
                                .overlay(Capsule().strokeBorder(Color.white.opacity(0.18), lineWidth: 0.5))
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(12)
        .liquidGlass(
            tint: settings.accentColor,
            intensity: settings.glassIntensity,
            in: RoundedRectangle(cornerRadius: 16, style: .continuous),
            interactive: false
        )
    }
}

struct StreamingDotsIndicator: View {
    let color: Color

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.2)) { timeline in
            let step = Int(timeline.date.timeIntervalSinceReferenceDate * 4.5) % 3
            HStack(spacing: 3) {
                ForEach(0..<3, id: \.self) { i in
                    Circle()
                        .fill(color.opacity(i == step ? 1.0 : 0.30))
                        .frame(width: 4.5, height: 4.5)
                }
            }
        }
    }
}
