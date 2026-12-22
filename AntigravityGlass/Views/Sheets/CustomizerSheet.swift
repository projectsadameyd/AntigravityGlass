import SwiftUI

struct CustomizerSheet: View {
    @ObservedObject var settings: AppSettings
    let onThemeChanged: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    livePreviewCard
                    backgroundSection
                    accentSection
                    typographySection
                    glassSection

                    Button {
                        HapticManager.notification(.success, enabled: settings.hapticsEnabled)
                        settings.resetAppearanceToDefaults()
                        onThemeChanged()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.counterclockwise")
                            Text("Reset Appearance Defaults")
                        }
                        .font(.system(size: 14, weight: .semibold, design: settings.fontDesign))
                        .foregroundStyle(Color.white.opacity(0.86))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color.white.opacity(0.06))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .strokeBorder(Color.white.opacity(0.14), lineWidth: 0.75)
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
            }
            .navigationTitle("Customizer")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        HapticManager.impact(.light, enabled: settings.hapticsEnabled)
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

    private var livePreviewCard: some View {
        ZStack {
            DotMatrixBackgroundView(settings: settings)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

            HStack(spacing: 12) {
                Circle()
                    .fill(settings.accentColor.opacity(0.28))
                    .frame(width: 38, height: 38)
                    .overlay(
                        Image(systemName: settings.selectedModel.systemImage)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(settings.accentHighlightColor)
                    )

                VStack(alignment: .leading, spacing: 3) {
                    Text("Liquid Glass Preview")
                        .font(.system(size: 15, weight: .semibold, design: settings.fontDesign))
                        .foregroundStyle(.white)
                    Text("\(settings.backgroundStyle.title) · \(settings.accentTheme.title)")
                        .font(.system(size: 12, design: settings.fontDesign))
                        .foregroundStyle(Color.white.opacity(0.68))
                }

                Spacer()
            }
            .padding(14)
            .liquidGlass(
                tint: settings.accentColor,
                intensity: settings.glassIntensity,
                in: RoundedRectangle(cornerRadius: 16, style: .continuous),
                interactive: false
            )
            .padding(14)
        }
        .frame(height: 112)
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(Color.white.opacity(0.14), lineWidth: 0.75)
        )
    }

    private var backgroundSection: some View {
        sectionCard(title: "Animated Background", systemImage: "sparkles.tv") {
            Toggle(isOn: $settings.dotCloudsEnabled) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Animated Dot-Matrix Clouds")
                        .font(.system(size: 15, weight: .medium, design: settings.fontDesign))
                        .foregroundStyle(.white)
                    Text("Subtle drifting halftone dots behind chat")
                        .font(.system(size: 12, design: settings.fontDesign))
                        .foregroundStyle(Color.white.opacity(0.58))
                }
            }
            .tint(settings.accentColor)
            .onChange(of: settings.dotCloudsEnabled) { _, _ in
                HapticManager.selection(enabled: settings.hapticsEnabled)
                onThemeChanged()
            }

            Divider().overlay(Color.white.opacity(0.10))

            VStack(alignment: .leading, spacing: 8) {
                Text("Pattern Style")
                    .font(.system(size: 13, weight: .medium, design: settings.fontDesign))
                    .foregroundStyle(Color.white.opacity(0.75))

                Picker("Pattern Style", selection: $settings.backgroundStyleRaw) {
                    ForEach(BackgroundPatternStyle.allCases) { style in
                        Text(style.shortTitle).tag(style.rawValue)
                    }
                }
                .pickerStyle(.segmented)
                .onChange(of: settings.backgroundStyleRaw) { _, _ in
                    HapticManager.selection(enabled: settings.hapticsEnabled)
                    onThemeChanged()
                }
            }

            Divider().overlay(Color.white.opacity(0.10))

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Dot Opacity")
                        .font(.system(size: 13, weight: .medium, design: settings.fontDesign))
                        .foregroundStyle(Color.white.opacity(0.78))
                    Spacer()
                    Text("\(Int(round(settings.dotOpacity * 100)))%")
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(settings.accentHighlightColor)
                }
                Slider(value: $settings.dotOpacity, in: 0.05...0.90, step: 0.01)
                    .tint(settings.accentColor)
                    .disabled(!settings.shouldShowAnimatedCanvas)
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Drift Speed")
                        .font(.system(size: 13, weight: .medium, design: settings.fontDesign))
                        .foregroundStyle(Color.white.opacity(0.78))
                    Spacer()
                    Text(String(format: "%.1fx", settings.driftSpeed))
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(settings.accentHighlightColor)
                }
                Slider(value: $settings.driftSpeed, in: 0.0...2.5, step: 0.1)
                    .tint(settings.accentColor)
                    .disabled(!settings.shouldShowAnimatedCanvas)
            }
        }
    }

    private var accentSection: some View {
        sectionCard(title: "Accent Color", systemImage: "paintpalette.fill") {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(AccentTheme.allCases) { theme in
                    let isSelected = settings.accentTheme == theme
                    Button {
                        HapticManager.selection(enabled: settings.hapticsEnabled)
                        settings.accentTheme = theme
                        onThemeChanged()
                    } label: {
                        HStack(spacing: 10) {
                            Circle()
                                .fill(theme.color)
                                .frame(width: 22, height: 22)
                                .overlay(
                                    Circle()
                                        .strokeBorder(Color.white.opacity(isSelected ? 0.90 : 0.25), lineWidth: isSelected ? 1.5 : 0.75)
                                )

                            Text(theme.title)
                                .font(.system(size: 13, weight: isSelected ? .semibold : .medium, design: settings.fontDesign))
                                .foregroundStyle(.white)
                                .lineLimit(1)

                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(isSelected ? theme.color.opacity(0.22) : Color.white.opacity(0.05))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .strokeBorder(
                                            isSelected ? theme.highlightColor.opacity(0.70) : Color.white.opacity(0.10),
                                            lineWidth: 0.75
                                        )
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var typographySection: some View {
        sectionCard(title: "Typography", systemImage: "textformat") {
            Picker("Typography", selection: $settings.typographyStyleRaw) {
                ForEach(TypographyStyle.allCases) { style in
                    Text(style.shortTitle).tag(style.rawValue)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: settings.typographyStyleRaw) { _, _ in
                HapticManager.selection(enabled: settings.hapticsEnabled)
                onThemeChanged()
            }

            Text(settings.typographyStyle.title)
                .font(.system(size: 12, design: settings.fontDesign))
                .foregroundStyle(Color.white.opacity(0.58))
        }
    }

    private var glassSection: some View {
        sectionCard(title: "Glass Intensity", systemImage: "drop.halffull") {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Floating Bars & Overlays")
                        .font(.system(size: 13, weight: .medium, design: settings.fontDesign))
                        .foregroundStyle(Color.white.opacity(0.78))
                    Spacer()
                    Text("\(Int(round(settings.glassIntensity * 100)))%")
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(settings.accentHighlightColor)
                }
                Slider(value: $settings.glassIntensity, in: 0.15...1.0, step: 0.01)
                    .tint(settings.accentColor)
                    .onChange(of: settings.glassIntensity) { _, _ in
                        onThemeChanged()
                    }
            }
        }
    }

    private func sectionCard<Content: View>(
        title: String,
        systemImage: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: systemImage)
                .font(.system(size: 13, weight: .semibold, design: settings.fontDesign))
                .foregroundStyle(Color.white.opacity(0.74))
                .textCase(.uppercase)

            VStack(alignment: .leading, spacing: 12) {
                content()
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color(red: 0.043, green: 0.059, blue: 0.078).opacity(0.52))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.14), lineWidth: 0.75)
                    )
            )
        }
    }
}
