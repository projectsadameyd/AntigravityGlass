import SwiftUI

struct AppLockOverlayView: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var authManager: AuthLockManager

    var body: some View {
        ZStack {
            DotMatrixBackgroundView(settings: settings)
            Color.black.opacity(0.38).ignoresSafeArea()

            VStack(spacing: 24) {
                Image("AntigravityLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 64, height: 64)
                    .shadow(color: Color.black.opacity(0.45), radius: 14, x: 0, y: 8)

                VStack(spacing: 8) {
                    Text("Antigravity Glass")
                        .font(.system(size: 22, weight: .bold, design: settings.fontDesign))
                        .foregroundStyle(.white)

                    Text("Authenticate with \(authManager.biometryDisplayName) to resume your workspace.")
                        .font(.system(size: 14, design: settings.fontDesign))
                        .foregroundStyle(Color.white.opacity(0.68))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 18)
                }

                if let error = authManager.lastErrorMessage {
                    Text(error)
                        .font(.system(size: 12, weight: .medium, design: settings.fontDesign))
                        .foregroundStyle(Color.red.opacity(0.92))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 20)
                }

                Button {
                    HapticManager.impact(.medium, enabled: settings.hapticsEnabled)
                    authManager.unlock()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: authManager.biometrySystemImage)
                        Text(authManager.isAuthenticating ? "Unlocking…" : "Unlock with \(authManager.biometryDisplayName)")
                            .fontWeight(.semibold)
                    }
                    .font(.system(size: 15, design: settings.fontDesign))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 13)
                    .liquidGlass(
                        tint: settings.accentColor,
                        intensity: max(0.75, settings.glassIntensity),
                        in: Capsule(),
                        interactive: true
                    )
                }
                .disabled(authManager.isAuthenticating)
            }
            .padding(28)
            .liquidGlass(
                tint: settings.accentColor,
                intensity: settings.glassIntensity,
                in: RoundedRectangle(cornerRadius: 30, style: .continuous),
                interactive: false
            )
            .padding(.horizontal, 24)
        }
        .transition(.opacity)
    }
}
