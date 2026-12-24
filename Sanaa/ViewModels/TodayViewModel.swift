//
//  TodayViewModel.swift
//  Sanaa
//
//  Created by Alanoud on 12/22/26.
//

import Foundation
import Observation
import AVFoundation

@MainActor
@Observable
final class TodayViewModel {
    var previousTitle: String?
    private let speaker = AVSpeechSynthesizer()

    func completedIDs(_ completions: [Completion], on date: Date) -> Set<UUID> {
        Set(completions.filter { Calendar.current.isDate($0.date, inSameDayAs: date) }.map(\.itemID))
    }

    func speak(_ title: String) {
        stop()
        let utterance = AVSpeechUtterance(string: title)
        utterance.voice = AVSpeechSynthesisVoice(language: "ar-SA")
        utterance.rate = 0.42
        speaker.speak(utterance)
    }

    func stop() {
        speaker.stopSpeaking(at: .immediate)
    }

    func finish(_ item: RoutineItem, store: DataStore) {
        guard previousTitle == nil, !item.isRemoved,
              !completedIDs(store.completions(), on: Date()).contains(item.id) else { return }
        stop()
        previousTitle = item.title
        store.markDone(item)
    }
}
