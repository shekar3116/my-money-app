import SwiftUI

struct RootView: View {
    @EnvironmentObject var lock: AppLock
    @AppStorage("lockOn") private var lockOn = true
    @Environment(\.scenePhase) private var phase

    private var covered: Bool { lockOn && !lock.isUnlocked }

    var body: some View {
        ZStack {
            ContentView()
                // Hide the list in the app switcher while the app is not active.
                .blur(radius: (lockOn && phase != .active) ? 25 : 0)

            if covered {
                ZStack {
                    Rectangle().fill(.background).ignoresSafeArea()
                    VStack(spacing: 16) {
                        Image(systemName: "lock.fill").font(.system(size: 44))
                        Text("My Money App is locked").font(.headline)
                        Button("Unlock") { lock.unlock() }
                            .buttonStyle(.borderedProminent)
                    }
                }
            }
        }
        .onAppear { if lockOn { lock.unlock() } }
        .onChange(of: phase) { newPhase in
            if newPhase == .background { lock.lock() }
            if newPhase == .active, lockOn, !lock.isUnlocked { lock.unlock() }
        }
    }
}
