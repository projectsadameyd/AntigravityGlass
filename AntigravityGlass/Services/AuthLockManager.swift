import Foundation
import LocalAuthentication

@MainActor
final class AuthLockManager: ObservableObject {
    @Published private(set) var isLocked: Bool = false
    @Published private(set) var isAuthenticating: Bool = false
    @Published private(set) var lastErrorMessage: String?

    var biometryDisplayName: String {
        let context = LAContext()
        _ = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        switch context.biometryType {
        case .faceID:
            return "Face ID"
        case .touchID:
            return "Touch ID"
        case .opticID:
            return "Optic ID"
        default:
            return "Passcode"
        }
    }

    var biometrySystemImage: String {
        let context = LAContext()
        _ = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        switch context.biometryType {
        case .faceID:
            return "faceid"
        case .touchID:
            return "touchid"
        case .opticID:
            return "opticid"
        default:
            return "lock.fill"
        }
    }

    func lockIfNeeded(enabled: Bool) {
        if enabled {
            isLocked = true
            lastErrorMessage = nil
        } else {
            isLocked = false
            lastErrorMessage = nil
        }
    }

    func unlock(reason: String = "Unlock your Antigravity Glass workspace") {
        guard !isAuthenticating else { return }

        let context = LAContext()
        context.localizedCancelTitle = "Cancel"
        var policyError: NSError?

        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &policyError) else {
            isLocked = false
            lastErrorMessage = nil
            return
        }

        isAuthenticating = true
        lastErrorMessage = nil

        context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) { [weak self] success, error in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.isAuthenticating = false
                if success {
                    self.isLocked = false
                    self.lastErrorMessage = nil
                } else {
                    self.isLocked = true
                    if let laError = error as? LAError,
                       laError.code == .userCancel || laError.code == .systemCancel || laError.code == .appCancel {
                        self.lastErrorMessage = nil
                    } else {
                        self.lastErrorMessage = error?.localizedDescription ?? "Authentication failed. Please try again."
                    }
                }
            }
        }
    }
}
