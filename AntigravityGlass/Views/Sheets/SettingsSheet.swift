import SwiftUI

struct SettingsSheet: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var authManager: AuthLockManager
    @ObservedObject var webController: WebViewController
    let onOpenRemote: () -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var showClearCacheConfirm: Bool = false

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "2.0.0"
    }

    private var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "2"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    accountSection
                    securitySection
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
                "Reset session, clear cached cookies, and sign in again?",
                isPresented: $showClearCacheConfirm,
                titleVisibility: .visible
            ) {
                Button("Clear Cache / Reset Session", role: .destructive) {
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

    private var accountSection: some View {
        sectionCard(title: "Antigravity Account & Session", systemImage: "person.crop.circle.fill") {
            HStack(spacing: 10) {
                Circle()
                    .fill(webController.isSignedIn ? Color.green.opacity(0.90) : Color.orange.opacity(0.90))
                    .frame(width: 9, height: 9)
                Text(webController.isSignedIn ? "Connected to Antigravity Remote" : "Sign In Required")
                    .font(.system(size: 14, weight: .semibold, design: settings.fontDesign))
                    .foregroundStyle(.white)
                Spacer()
            }

            Divider().overlay(Color.white.opacity(0.10))

            Button {
                HapticManager.impact(.light, enabled: settings.hapticsEnabled)
                dismiss()
                if webController.isSignedIn {
                    onOpenRemote()
                } else {
                    webController.openSignIn()
                }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: webController.isSignedIn ? "macbook.and.iphone" : "person.badge.key.fill")
                        .foregroundStyle(settings.accentHighlightColor)
                        .frame(width: 22)
                    Text(webController.isSignedIn ? "Open Remote Portal" : "Sign in with Google")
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
                HapticManager.impact(.light, enabled: settings.hapticsEnabled)
                webController.reload()
                webController.showToast("Reloading & syncing…")
                dismiss()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "arrow.clockwise")
                        .foregroundStyle(settings.accentHighlightColor)
                        .frame(width: 22)
                    Text("Reload & Sync Session")
                        .font(.system(size: 15, weight: .medium, design: settings.fontDesign))
                        .foregroundStyle(.white)
                    Spacer()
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

    private var aboutCreditsSection: some View {
        sectionCard(title: "About & Credits", systemImage: "info.circle.fill") {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color(red: 0.055, green: 0.067, blue: 0.086))
                        .frame(width: 50, height: 50)
                        .overlay(
                            Image("AntigravityLogo")
                                .resizable()
                                .scaledToFit()
                                .padding(8)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.20), lineWidth: 0.75)
                        )

                    VStack(alignment: .leading, spacing: 3) {
                        Text("Antigravity Glass")
                            .font(.system(size: 17, weight: .bold, design: settings.fontDesign))
                            .foregroundStyle(.white)
                        Text("Unofficial Native iOS App")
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
                    .fill(Color(red: 0.043, green: 0.059, blue: 0.078).opacity(0.56))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.14), lineWidth: 0.75)
                    )
            )
        }
    }
}
