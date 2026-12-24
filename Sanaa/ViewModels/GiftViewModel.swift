//
//  GiftViewModel.swift
//  Sanaa
//
//  Created by Shatha on 12/22/26.
//

import Foundation
import Observation

@Observable
@MainActor
final class GiftViewModel {
    static let waveformBars = 40

    private let box: RoutineItem
    private let store: DataStore
    private let media: MediaService
    private let speech: SpeechService
    let youthName: String

    private(set) var reward: Reward?
    private(set) var waveform: [Float] = []
    private(set) var isOpened = false
    private var isFinished = false

    init(box: RoutineItem, store: DataStore, media: MediaService, speech: SpeechService, youthName: String) {
        self.box = box
        self.store = store
        self.media = media
        self.speech = speech
        self.youthName = youthName
    }

    var isPlaying: Bool { media.isPlaying }

    var progress: Double { media.playbackProgress }

    func greet(in locale: Locale) {
        let text = youthName.isEmpty
            ? String(localized: "gift.bravo", bundle: locale.bundle)
            : String(localized: "gift.bravo.name \(youthName)", bundle: locale.bundle)
        speech.speak(text, locale: locale)
    }

    func open() {
        guard !isOpened else { return }
        speech.stop()
        reward = store.rewards().first { $0.id == box.rewardID }
        isOpened = true
        guard reward?.kind == .voice, let data = reward?.media else { return }
        waveform = media.waveform(of: data, bars: Self.waveformBars)
        try? media.playAudio(data)
    }

    func togglePlay() {
        if media.isPlaying {
            media.stopAudio()
        } else if let data = reward?.media {
            try? media.playAudio(data)
        }
    }

    func finish() {
        stop()
        guard !isFinished else { return }
        isFinished = true
        store.markDone(box, rewardID: reward?.id)
    }

    func stop() {
        media.stopAudio()
        speech.stop()
    }

    func videoURL() -> URL? {
        guard let reward, let data = reward.media else { return nil }
        let url = URL.temporaryDirectory.appending(path: "\(reward.id).mov")
        if !FileManager.default.fileExists(atPath: url.path()) {
            guard (try? data.write(to: url)) != nil else { return nil }
        }
        return url
    }
}
