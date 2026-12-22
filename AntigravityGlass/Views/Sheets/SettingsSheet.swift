import SwiftUI

struct SettingsSheet: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var authManager: AuthLockManager
    @ObservedObject var webController: WebViewController
    @Environment(\.dismiss) private var dismiss

    @State private var showClearCacheConfirm: Bool = false

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }

    private var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    securitySection
                    sessionSection
                    aboutCreditsSection
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
            }
            .navigationTitle("Settings")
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
            .confirmationDialog(
                "Clear cached cookies, storage, and reload Antigravity Remote?",
                isPresented: $showClearCacheConfirm,
                titleVisibility: .visible
            ) {
                Button("Clear Cache & Reload", role: .destructive) {
                    HapticManager.notification(.warning, enabled: settings.hapticsEnabled)
                    webController.clearCacheAndReload()
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(.ultraThinMaterial)
        .preferredColorScheme(.dark)
    }

    private var securitySection: some View {
        sectionCard(title: "Security & Feedback", systemImage: "lock.shield.fill") {
            Toggle(isOn: $settings.faceIDLockEnabled) {
                HStack(spacing: 10) {
                    Image(systemName: authManager.biometrySystemImage)
                        .foregroundStyle(settings.accentHighlightColor)
                        .frame(width: 22)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Face ID / Passcode App Lock")
                            .font(.system(size: 15, weight: .medium, design: settings.fontDesign))
                            .foregroundStyle(.white)
                        Text("Require authentication when reopening app")
                            .font(.system(size: 12, design: settings.fontDesign))
                            .foregroundStyle(Color.white.opacity(0.58))
                    }
                }
            }
            .tint(settings.accentColor)
            .onChange(of: settings.faceIDLockEnabled) { _, _ in
                HapticManager.selection(enabled: settings.hapticsEnabled)
            }

            Divider().overlay(Color.white.opacity(0.10))

            Toggle(isOn: $settings.hapticsEnabled) {
                HStack(spacing: 10) {
                    Image(systemName: "waveform")
                        .foregroundStyle(settings.accentHighlightColor)
                        .frame(width: 22)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Haptic Feedback")
                            .font(.system(size: 15, weight: .medium, design: settings.fontDesign))
                            .foregroundStyle(.white)
                        Text("Subtle spring taps on glass controls")
                            .font(.system(size: 12, design: settings.fontDesign))
                            .foregroundStyle(Color.white.opacity(0.58))
                    }
                }
            }
            .tint(settings.accentColor)
        }
    }

    private var sessionSection: some View {
        sectionCard(title: "Workspace Session", systemImage: "arrow.triangle.2.circlepath") {
            Button {
                HapticManager.impact(.light, enabled: settings.hapticsEnabled)
                webController.reload()
                dismiss()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "arrow.clockwise")
                        .foregroundStyle(settings.accentHighlightColor)
                        .frame(width: 22)
                    Text("Reload Session")
                        .font(.system(size: 15, weight: .medium, design: settings.fontDesign))
                        .foregroundStyle(.white)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.35))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Divider().overlay(Color.white.opacity(0.10))

            Button {
                HapticManager.impact(.medium, enabled: settings.hapticsEnabled)
                showClearCacheConfirm = true
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "trash.fill")
                        .foregroundStyle(Color.red.opacity(0.90))
                        .frame(width: 22)
                    Text("Clear Cache / Reload Session")
                        .font(.system(size: 15, weight: .medium, design: settings.fontDesign))
                        .foregroundStyle(Color.red.opacity(0.92))
                    Spacer()
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private var aboutCreditsSection: some View {
        sectionCard(title: "About & Credits", systemImage: "info.circle.fill") {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.063, green: 0.204, blue: 0.651),
                                    Color(red: 0.259, green: 0.522, blue: 0.957)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 48, height: 48)
                        .overlay(
                            Image(systemName: "atom")
                                .font(.system(size: 22, weight: .semibold))
                                .foregroundStyle(.white)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.28), lineWidth: 0.75)
                        )

                    VStack(alignment: .leading, spacing: 3) {
                        Text("Antigravity Glass")
                            .font(.system(size: 17, weight: .bold, design: settings.fontDesign))
                            .foregroundStyle(.white)
                        Text("Unofficial iOS Wrapper")
                            .font(.system(size: 12, weight: .medium, design: settings.fontDesign))
                            .foregroundStyle(Color.white.opacity(0.65))
                    }

                    Spacer()
                }

                Divider().overlay(Color.white.opacity(0.10))

                VStack(alignment: .leading, spacing: 6) {
                    Text("Built & Designed by Adam Eyd")
                        .font(.system(size: 14, weight: .semibold, design: settings.fontDesign))
                        .foregroundStyle(.white)

                    if let githubURL = URL(string: "https://github.com/projectsadameyd") {
                        Link(destination: githubURL) {
                            HStack(spacing: 6) {
                                Image(systemName: "link")
                                    .font(.system(size: 12, weight: .semibold))
                                Text("github.com/projectsadameyd")
                                    .font(.system(size: 13, weight: .medium, design: .monospaced))
                            }
                            .foregroundStyle(settings.accentHighlightColor)
                        }
                    }
                }

                HStack(spacing: 8) {
                    Text("Version \(appVersion) (\(buildNumber))")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(Color.white.opacity(0.84))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(
                            Capsule()
                                .fill(Color.white.opacity(0.08))
                                .overlay(Capsule().strokeBorder(Color.white.opacity(0.14), lineWidth: 0.5))
                        )

                    Label("iOS 26 Liquid Glass", systemImage: "sparkles")
                        .font(.system(size: 11, weight: .semibold, design: settings.fontDesign))
                        .foregroundStyle(settings.accentHighlightColor)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(
                            Capsule()
                                .fill(settings.accentColor.opacity(0.20))
                                .overlay(Capsule().strokeBorder(settings.accentHighlightColor.opacity(0.40), lineWidth: 0.5))
                        )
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
