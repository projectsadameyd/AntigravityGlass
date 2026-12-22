import SwiftUI

@main
struct AntigravityGlassApp: App {
    @StateObject private var settings = AppSettings()
    @StateObject private var authManager = AuthLockManager()
    @Environment(\.scenePhase) private var scenePhase

    @State private var didPerformInitialLockCheck: Bool = false
    @State private var showLaunchSplash: Bool = true

    var body: some Scene {
        WindowGroup {
            ZStack {
                ContentView(settings: settings, authManager: authManager)
                    .tint(settings.accentHighlightColor)
                    .preferredColorScheme(.dark)

                if showLaunchSplash {
                    launchSplashView
                        .transition(.opacity)
                        .zIndex(50)
                }
            }
            .onAppear {
                guard !didPerformInitialLockCheck else { return }
                didPerformInitialLockCheck = true
                if settings.faceIDLockEnabled {
                    authManager.lockIfNeeded(enabled: true)
                    authManager.unlock()
                }
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(650))
                    withAnimation(.easeOut(duration: 0.42)) {
                        showLaunchSplash = false
                    }
                }
            }
            .onChange(of: scenePhase) { _, newPhase in
                switch newPhase {
                case .background:
                    if settings.faceIDLockEnabled {
                        authManager.lockIfNeeded(enabled: true)
                    }
                case .active:
                    if settings.faceIDLockEnabled && authManager.isLocked {
                        authManager.unlock()
                    }
                default:
                    break
                }
            }
        }
    }

    private var launchSplashView: some View {
        ZStack {
            Color(red: 0.047, green: 0.059, blue: 0.078).ignoresSafeArea()
            VStack(spacing: 14) {
                Image("AntigravityLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 82, height: 82)
                Text("Antigravity")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(.white)
            }
        }
    }
}
