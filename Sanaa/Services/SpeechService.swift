//
//  SpeechService.swift
//  Sanaa
//
//  Created by Shatha on 12/22/26.
//

import AVFoundation
import UIKit

@MainActor
final class SpeechService {
    private let synthesizer = AVSpeechSynthesizer()

    func speak(_ text: String, locale: Locale) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        guard !UIAccessibility.isVoiceOverRunning else {
            UIAccessibility.post(notification: .announcement, argument: text)
            return
        }
        synthesizer.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: locale.identifier(.bcp47))
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.9
        utterance.prefersAssistiveTechnologySettings = true
        synthesizer.speak(utterance)
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
    }
}

extension Locale {
    var bundle: Bundle {
        guard
            let code = language.languageCode?.identifier,
            let path = Bundle.main.path(forResource: code, ofType: "lproj"),
            let bundle = Bundle(path: path)
        else { return .main }
        return bundle
    }
}
