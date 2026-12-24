//
//  SpeechService.swift
//  Sanaa
//
//  Created by Shatha on 12/22/26.
//
//


import AVFoundation

final class SpeechService: NSObject {

    private let synthesizer = AVSpeechSynthesizer()

    // MARK: - Speak

    func speak(_ text: String) {

        let cleanText = text.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !cleanText.isEmpty else { return }

        synthesizer.stopSpeaking(at: .immediate)

        let utterance = AVSpeechUtterance(string: cleanText)

        utterance.voice = AVSpeechSynthesisVoice(language: "ar-SA")
        utterance.rate = 0.45

        synthesizer.speak(utterance)
    }

    // MARK: - Stop

    func stopSpeaking() {
        synthesizer.stopSpeaking(at: .immediate)
    }
}
