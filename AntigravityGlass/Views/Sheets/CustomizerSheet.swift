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
            .navigationTitle("Style")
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
                Image("AntigravityLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 30, height: 30)
                    .padding(5)
                    .background(Circle().fill(Color.white.opacity(0.08)))

                VStack(alignment: .leading, spacing: 3) {
                    Text("Antigravity Glass")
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
        .frame(height: 122)
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(Color.white.opacity(0.14), lineWidth: 0.75)
        )
    }

    private var backgroundSection: some View {
        sectionCard(title: "Micro-Dot Cloud Sky", systemImage: "cloud.fill") {
            Toggle(isOn: $settings.dotCloudsEnabled) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Animated Micro-Dot Clouds")
                        .font(.system(size: 15, weight: .medium, design: settings.fontDesign))
                        .foregroundStyle(.white)
                    Text("Sculpted drifting cumulus dots behind chat")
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

            Toggle(isOn: $settings.tintCloudsWithAccent) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Tint Clouds with Accent")
                        .font(.system(size: 15, weight: .medium, design: settings.fontDesign))
                        .foregroundStyle(.white)
                    Text("Off keeps crisp monochrome silver clouds")
                        .font(.system(size: 12, design: settings.fontDesign))
                        .foregroundStyle(Color.white.opacity(0.58))
                }
            }
            .tint(settings.accentColor)
            .disabled(!settings.shouldShowAnimatedCanvas)
            .onChange(of: settings.tintCloudsWithAccent) { _, _ in
                HapticManager.selection(enabled: settings.hapticsEnabled)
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

            sliderRow(
                label: "Cloud Density",
                valueText: "\(Int(round(settings.cloudDensity * 100)))%",
                value: $settings.cloudDensity,
                range: 0.15...1.0,
                step: 0.05,
                disabled: !settings.shouldShowAnimatedCanvas || settings.backgroundStyle != .dotClouds
            )

            sliderRow(
                label: "Dot Opacity",
                valueText: "\(Int(round(settings.dotOpacity * 100)))%",
                value: $settings.dotOpacity,
                range: 0.10...1.0,
                step: 0.01,
                disabled: !settings.shouldShowAnimatedCanvas
            )

            sliderRow(
                label: "Drift Speed",
                valueText: String(format: "%.1fx", settings.driftSpeed),
                value: $settings.driftSpeed,
                range: 0.0...2.5,
                step: 0.1,
                disabled: !settings.shouldShowAnimatedCanvas
            )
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
            sliderRow(
                label: "Floating Bars & Bubbles",
                valueText: "\(Int(round(settings.glassIntensity * 100)))%",
                value: $settings.glassIntensity,
                range: 0.15...1.0,
                step: 0.01,
                disabled: false
            )
            .onChange(of: settings.glassIntensity) { _, _ in
                onThemeChanged()
            }
        }
    }

    private func sliderRow(
        label: String,
        valueText: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        step: Double,
        disabled: Bool
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(label)
                    .font(.system(size: 13, weight: .medium, design: settings.fontDesign))
                    .foregroundStyle(Color.white.opacity(0.78))
                Spacer()
                Text(valueText)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(settings.accentHighlightColor)
            }
            Slider(value: value, in: range, step: step)
                .tint(settings.accentColor)
                .disabled(disabled)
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
                    .fill(Color(red: 0.043, green: 0.059, blue: 0.078).opacity(0.56))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.14), lineWidth: 0.75)
                    )
            )
        }
    }
}
