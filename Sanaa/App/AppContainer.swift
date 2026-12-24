//
//  AppContainer.swift
//  Sanaa
//
//  Created by Shatha on 12/22/26.
//

//
//  AppContainer.swift
//  Sanaa
//
//  Created by Shatha on 12/22/26.
//

import Foundation
import Observation

@Observable
final class AppContainer {

    // MARK: - Services

    let speechService: SpeechService

    // MARK: - Initialization

    init() {
        speechService = SpeechService()
    }
}
//ملف AppContainer.swift وظيفته تجميع الخدمات وربطها، مو تنفيذ وظائفها نفسها. والخدمات الثانية مثل MediaService وCloudSyncService
