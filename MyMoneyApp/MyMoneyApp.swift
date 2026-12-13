import SwiftUI

@main
struct MyMoneyApp: App {
    @StateObject private var store = SubscriptionStore()
    @StateObject private var lock = AppLock()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(lock)
        }
    }
}
