import SwiftUI
import UIKit

struct MarkdownContentView: View {
    let text: String
    let fontDesign: Font.Design
    let accentColor: Color
    let hapticsEnabled: Bool

    private enum Segment: Identifiable {
        case prose(id: Int, content: String)
        case code(id: Int, language: String, content: String)

        var id: Int {
            switch self {
            case .prose(let id, _), .code(let id, _, _):
                return id
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(parseSegments()) { segment in
                switch segment {
                case .prose(_, let content):
                    proseBlock(content)
                case .code(_, let language, let code):
                    CodeBlockCard(
                        language: language,
                        code: code,
                        accentColor: accentColor,
                        hapticsEnabled: hapticsEnabled
                    )
                }
            }
        }
    }

    @ViewBuilder
    private func proseBlock(_ raw: String) -> some View {
        let lines = raw.components(separatedBy: "\n")
        VStack(alignment: .leading, spacing: 5) {
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                if trimmed.isEmpty {
                    Spacer().frame(height: 2)
                } else if trimmed.hasPrefix("### ") {
                    Text(String(trimmed.dropFirst(4)))
                        .font(.system(size: 15, weight: .semibold, design: fontDesign))
                        .foregroundStyle(.white)
                        .padding(.top, 4)
                } else if trimmed.hasPrefix("## ") {
                    Text(String(trimmed.dropFirst(3)))
                        .font(.system(size: 16, weight: .bold, design: fontDesign))
                        .foregroundStyle(.white)
                        .padding(.top, 5)
                } else if trimmed.hasPrefix("# ") {
                    Text(String(trimmed.dropFirst(2)))
                        .font(.system(size: 18, weight: .bold, design: fontDesign))
                        .foregroundStyle(.white)
                        .padding(.top, 6)
                } else {
                    markdownText(line)
                        .font(.system(size: 15, design: fontDesign))
                        .foregroundStyle(Color.white.opacity(0.92))
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func markdownText(_ line: String) -> Text {
        if let attributed = try? AttributedString(
            markdown: line,
            options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        ) {
            return Text(attributed)
        }
        return Text(line)
    }

    private func parseSegments() -> [Segment] {
        var segments: [Segment] = []
        let lines = text.components(separatedBy: "\n")
        var proseBuffer: [String] = []
        var codeBuffer: [String] = []
        var inCodeBlock = false
        var currentLanguage = ""
        var nextID = 0

        func flushProse() {
            let joined = proseBuffer.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
            if !joined.isEmpty {
                segments.append(.prose(id: nextID, content: joined))
                nextID += 1
            }
            proseBuffer.removeAll(keepingCapacity: true)
        }

        func flushCode() {
            let joined = codeBuffer.joined(separator: "\n")
            segments.append(.code(id: nextID, language: currentLanguage, content: joined))
            nextID += 1
            codeBuffer.removeAll(keepingCapacity: true)
            currentLanguage = ""
        }

        for line in lines {
            if line.trimmingCharacters(in: .whitespaces).hasPrefix("```") {
                if inCodeBlock {
                    flushCode()
                    inCodeBlock = false
                } else {
                    flushProse()
                    inCodeBlock = true
                    currentLanguage = String(line.trimmingCharacters(in: .whitespaces).dropFirst(3))
                        .trimmingCharacters(in: .whitespaces)
                }
            } else if inCodeBlock {
                codeBuffer.append(line)
            } else {
                proseBuffer.append(line)
            }
        }

        if inCodeBlock {
            flushCode()
        } else {
            flushProse()
        }

        return segments
    }
}

private struct CodeBlockCard: View {
    let language: String
    let code: String
    let accentColor: Color
    let hapticsEnabled: Bool

    @State private var copied: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(language.isEmpty ? "code" : language.lowercased())
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color.white.opacity(0.62))

                Spacer()

                Button {
                    UIPasteboard.general.string = code
                    HapticManager.notification(.success, enabled: hapticsEnabled)
                    withAnimation(.easeInOut(duration: 0.18)) {
                        copied = true
                    }
                    Task {
                        try? await Task.sleep(for: .seconds(1.6))
                        withAnimation(.easeInOut(duration: 0.18)) {
                            copied = false
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: copied ? "checkmark" : "doc.on.doc")
                            .font(.system(size: 10, weight: .semibold))
                        Text(copied ? "Copied" : "Copy")
                            .font(.system(size: 11, weight: .medium))
                    }
                    .foregroundStyle(copied ? accentColor : Color.white.opacity(0.75))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        Capsule()
                            .fill(Color.white.opacity(0.08))
                    )
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color.white.opacity(0.04))

            Divider().overlay(Color.white.opacity(0.08))

            ScrollView(.horizontal, showsIndicators: false) {
                Text(code)
                    .font(.system(size: 12.5, design: .monospaced))
                    .foregroundStyle(Color(red: 0.88, green: 0.92, blue: 0.98))
                    .textSelection(.enabled)
                    .padding(12)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(red: 0.043, green: 0.055, blue: 0.075).opacity(0.92))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.12), lineWidth: 0.75)
                )
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
