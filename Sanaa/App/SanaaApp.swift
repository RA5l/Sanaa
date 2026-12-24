//
//  SanaaApp.swift
//  Sanaa
//
//  Created by Shatha on 12/22/26.
//

import SwiftUI

@main
struct SanaaApp: App {

    
    @State private var appContainer = AppContainer()

    var body: some Scene {
        WindowGroup {
            GiftView(userName: "راشد")
                .environment(appContainer)
        }
        }
    }
