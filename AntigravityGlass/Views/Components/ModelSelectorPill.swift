import SwiftUI

struct ModelSelectorPill: View {
    @ObservedObject var settings: AppSettings
    let onSelect: (AIModelOption) -> Void

    var body: some View {
        Menu {
            Section("Antigravity Model") {
                ForEach(AIModelOption.allCases) { model in
                    Button {
                        HapticManager.selection(enabled: settings.hapticsEnabled)
                        settings.selectedModel = model
                        onSelect(model)
                    } label: {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(model.displayName)
                                Text(model.subtitle)
                            }
                        } icon: {
                            Image(
                                systemName: settings.selectedModel == model
                                    ? "checkmark.circle.fill"
                                    : model.systemImage
                            )
                        }
                    }
                }
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: settings.selectedModel.systemImage)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(settings.accentHighlightColor)

                Text(settings.selectedModel.shortName)
                    .font(.system(size: 13, weight: .semibold, design: settings.fontDesign))
                    .foregroundStyle(Color.white.opacity(0.95))
                    .lineLimit(1)

                Text(settings.selectedModel.badgeText)
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(settings.accentHighlightColor)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(
                        Capsule()
                            .fill(settings.accentColor.opacity(0.24))
                    )

                Image(systemName: "chevron.down")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.55))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .liquidGlass(
                tint: settings.accentColor,
                intensity: settings.glassIntensity,
                in: Capsule(),
                interactive: true
            )
        }
        .accessibilityLabel("Select AI Model. Current: \(settings.selectedModel.displayName)")
    }
}
