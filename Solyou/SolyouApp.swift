import SolyouCore
import SwiftData
import SwiftUI
import UIKit
import UserNotifications

@main
struct SolyouApp: App {
    init() {
        UNUserNotificationCenter.current().delegate = NotificationRouter.shared
        if Clock.isUITesting {
            UIView.setAnimationsEnabled(false)
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.dark)
                .tint(Palette.gold.color)
        }
        .modelContainer(SharedStore.shared)
    }
}
