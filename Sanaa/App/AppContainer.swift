//
//  AppContainer.swift
//  Sanaa
//
//  Created by Shatha on 12/22/26.
//

import Foundation
import Observation

@Observable
@MainActor
final class AppContainer {
    let store: DataStore
    let media: MediaService
    let speech: SpeechService
    let routine: RoutineViewModel
    let rewards: RewardsViewModel

    init(store: DataStore) {
        let media = AppMediaService()
        self.store = store
        self.media = media
        speech = SpeechService()
        routine = RoutineViewModel(store: store)
        rewards = RewardsViewModel(store: store, media: media)
    }

    func giftViewModel(for box: RoutineItem) -> GiftViewModel {
        let name = UserDefaults.standard.string(forKey: "learnerName") ?? ""
        return GiftViewModel(box: box, store: store, media: media, speech: speech, youthName: name)
    }
}
