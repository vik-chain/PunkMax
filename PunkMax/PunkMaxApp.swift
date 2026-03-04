//
//  PunkMaxApp.swift
//  PunkMax
//

import SwiftUI
import UIKit
import GameKit

class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        supportedInterfaceOrientationsFor window: UIWindow?
    ) -> UIInterfaceOrientationMask {
        return .landscape
    }

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        // Non-blocking Game Center authentication — required for online multiplayer.
        // Auth sheet appears only when the user first selects "ONLINE" mode.
        GKLocalPlayer.local.authenticateHandler = { _, _ in }
        return true
    }
}

@main
struct PunkMaxApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup {
            AppNavigatorView()
                .preferredColorScheme(.dark)
        }
    }
}
