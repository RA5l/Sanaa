//
//  WaitingInviteView.swift
//  Sanaa
//
//  Created by Nada on 13/07/1448 AH.
//


import SwiftUI
import AVFoundation

private let navy = Color(.displayP3, red: 32/255, green: 46/255, blue: 106/255)
private let yellow = Color(.displayP3, red: 245/255, green: 195/255, blue: 68/255)
private let cream = Color(.displayP3, red: 251/255, green: 241/255, blue: 208/255)

/// The learner sees this until the family's invitation is accepted.
struct WaitingInviteView: View {
    let onBack: () -> Void

    @State private var isChecking = false
    @State private var notFound = false
    @State private var speaker = AVSpeechSynthesizer()
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                roundButton("chevron.backward", "common.back", action: onBack)
                Spacer()
                roundButton("speaker.wave.2.fill", "common.listen") { speak() }
            }

            Spacer()

            ZStack(alignment: .bottomTrailing) {
                Image(systemName: "envelope.fill")
                    .font(.system(size: 72))
                    .foregroundStyle(navy)
                    .frame(width: 184, height: 184)
                    .background(cream, in: Circle())
                Image(systemName: "heart.fill")
                    .font(.title2)
                    .foregroundStyle(navy)
                    .frame(width: 56, height: 56)
                    .background(yellow, in: Circle())
            }
            .accessibilityHidden(true)

            Text("waiting.title")
                .font(.appTitle)
                .foregroundStyle(navy)
                .multilineTextAlignment(.center)
                .padding(.top, 32)

            Text("waiting.message")
                .font(.appBody)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.top, 12)

            Spacer()

            if notFound {
                Text("waiting.notFound")
                    .font(.appFootnote)
                    .foregroundStyle(navy)
                    .padding(.bottom, 12)
            }

            Button {
                Task { await check() }
            } label: {
                ZStack {
                    if isChecking {
                        ProgressView().tint(.white)
                    } else {
                        Text("waiting.check").font(.appButton)
                    }
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 56)
                .background(navy, in: Capsule())
            }
            .disabled(isChecking)
        }
        .padding(24)
        .background(Color.white)
    }

    private func roundButton(_ icon: String, _ label: LocalizedStringKey,
                             action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .foregroundStyle(navy)
                .frame(width: 48, height: 48)
                .background(Color(.systemGray6), in: Circle())
        }
        .accessibilityLabel(Text(label))
    }

    private func speak() {
        speaker.stopSpeaking(at: .immediate)
        let title = String(localized: "waiting.title", bundle: locale.bundle)
        let message = String(localized: "waiting.message", bundle: locale.bundle)
        let words = AVSpeechUtterance(string: "\(title). \(message)")
        words.voice = AVSpeechSynthesisVoice(language: locale.identifier(.bcp47))
        speaker.speak(words)
    }

    private func check() async {
        isChecking = true
        notFound = false
        await CloudSyncService.shared.sync()
        isChecking = false
        // If the invitation arrived, this screen is already gone.
        notFound = !UserDefaults.standard.bool(forKey: "isLinked")
    }
}

#Preview {
    WaitingInviteView {}
        .environment(\.layoutDirection, .rightToLeft)
}
