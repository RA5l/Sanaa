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

    func speak(_ text: String) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        guard !UIAccessibility.isVoiceOverRunning else {
            UIAccessibility.post(notification: .announcement, argument: text)
            return
        }
        synthesizer.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: Bundle.main.preferredLocalizations.first)
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.9
        utterance.prefersAssistiveTechnologySettings = true
        synthesizer.speak(utterance)
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
    }
}
