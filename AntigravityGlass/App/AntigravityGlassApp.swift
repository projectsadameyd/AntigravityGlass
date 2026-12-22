import SwiftUI

@main
struct AntigravityGlassApp: App {
    @StateObject private var settings = AppSettings()
    @StateObject private var authManager = AuthLockManager()
    @Environment(\.scenePhase) private var scenePhase

    @State private var didPerformInitialLockCheck: Bool = false

    var body: some Scene {
        WindowGroup {
            ContentView(settings: settings, authManager: authManager)
                .tint(settings.accentHighlightColor)
                .preferredColorScheme(.dark)
                .onAppear {
                    guard !didPerformInitialLockCheck else { return }
                    didPerformInitialLockCheck = true
                    if settings.faceIDLockEnabled {
                        authManager.lockIfNeeded(enabled: true)
                        authManager.unlock()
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
}
