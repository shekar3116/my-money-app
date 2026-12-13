import SwiftUI
import LocalAuthentication

/// Face ID / Touch ID / device passcode lock.
final class AppLock: ObservableObject {
    @Published var isUnlocked = false

    func unlock() {
        let context = LAContext()
        var error: NSError?
        // If the device has no passcode set, there is nothing to check against.
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            isUnlocked = true
            return
        }
        context.evaluatePolicy(.deviceOwnerAuthentication,
                               localizedReason: "Unlock your subscriptions") { success, _ in
            DispatchQueue.main.async { self.isUnlocked = success }
        }
    }

    func lock() { isUnlocked = false }
}
