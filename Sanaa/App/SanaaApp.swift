//
//  SanaaApp.swift
//  Sanaa
//
//  Created by Shatha on 12/22/26.
//

import SwiftUI

@main
struct SanaaApp: App {
    @UIApplicationDelegateAdaptor(SanaaAppDelegate.self) private var appDelegate
    @State private var container = AppContainer(store: .shared)

    init() {
        Theme.applyAppearance()
    }

    var body: some Scene {
        WindowGroup {
            OnboardingView(container: container)
        }
    }
}
