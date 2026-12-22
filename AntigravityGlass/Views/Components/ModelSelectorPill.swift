import SwiftUI

struct ModelSelectorPill: View {
    @ObservedObject var settings: AppSettings
    var statusColor: Color = Color.green.opacity(0.90)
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
            HStack(spacing: 7) {
                Image("AntigravityLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 18, height: 18)

                Text(settings.selectedModel.shortName)
                    .font(.system(size: 14, weight: .semibold, design: settings.fontDesign))
                    .foregroundStyle(Color.white.opacity(0.96))
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)

                Circle()
                    .fill(statusColor)
                    .frame(width: 6, height: 6)

                Image(systemName: "chevron.down")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.55))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .liquidGlass(
                tint: settings.accentColor,
                intensity: settings.glassIntensity,
                in: Capsule(),
                interactive: true
            )
        }
        .fixedSize(horizontal: true, vertical: false)
        .accessibilityLabel("Select AI Model. Current: \(settings.selectedModel.displayName)")
    }
}
