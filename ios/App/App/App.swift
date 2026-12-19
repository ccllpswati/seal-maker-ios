import SwiftUI
import Capacitor

@main
struct CapacitorApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup {
            CapacitorView()
                // Under the clock and the home bar, but not under the keyboard: the page gets the height that is left.
                // Otherwise iOS pushes all of it up, and the field being typed in can end under the clock.
                .ignoresSafeArea(.container)
                .background(Color(red: 0x17 / 255, green: 0x47 / 255, blue: 0x3b / 255).ignoresSafeArea())
                .onOpenURL { url in
                    SceneDelegateProxy.shared.handle(openURL: url)
                }
                .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { activity in
                    SceneDelegateProxy.shared.handle(userActivity: activity)
                }
        }
    }
}
