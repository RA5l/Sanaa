//
//  GiftView.swift
//  Sanaa
//
//  Created by Shatha on 12/22/26.
//

import SwiftUI
import AVKit

struct GiftView: View {
    private enum Stage: Int, Comparable {
        case closed, shaking, lidOff, prizeOut, revealed

        static func < (lhs: Stage, rhs: Stage) -> Bool {
            lhs.rawValue < rhs.rawValue
        }
    }

    private static let boxSize = CGSize(width: 240, height: 236)
    private static let lidHeight: CGFloat = 104

    @State private var viewModel: GiftViewModel
    @State private var stage: Stage = .closed
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale
    let onFinish: () -> Void

    init(viewModel: GiftViewModel, onFinish: @escaping () -> Void = {}) {
        _viewModel = State(initialValue: viewModel)
        self.onFinish = onFinish
    }

    var body: some View {
        VStack(spacing: 28) {
            if stage == .revealed {
                opened
            } else {
                closed
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.brandPrimary, in: .rect(cornerRadius: 32))
        .sensoryFeedback(.impact(weight: .medium), trigger: stage)
        .sensoryFeedback(.success, trigger: viewModel.isOpened)
        .onAppear { viewModel.greet(in: locale) }
        .onDisappear { viewModel.stop() }
    }

    private var closed: some View {
        VStack(spacing: 28) {
            HStack(spacing: 8) {
                ForEach(0..<3, id: \.self) { _ in
                    Image(systemName: "star.fill")
                }
            }
            .font(.system(size: 35))
            .foregroundStyle(Color.accent)
            .accessibilityHidden(true)
            greeting
                .font(.appLargeTitle)
                .foregroundStyle(.ink)
                .multilineTextAlignment(.center)
            Spacer()
            box
            Spacer()
            PrimaryButton("gift.open", action: openBox)
                .opacity(stage == .closed ? 1 : 0)
                .disabled(stage != .closed)
        }
        .transition(.opacity)
    }

    private var greeting: Text {
        viewModel.youthName.isEmpty ? Text("gift.bravo") : Text("gift.bravo.name \(viewModel.youthName)")
    }

    private var box: some View {
        ZStack(alignment: .top) {
            prize
                .scaleEffect(stage >= .prizeOut ? 1.2 : 0.3)
                .offset(y: stage >= .prizeOut ? -150 : 60)
                .opacity(stage >= .lidOff ? 1 : 0)
            boxPart(isLid: false)
            boxPart(isLid: true)
                .rotationEffect(.degrees(stage >= .lidOff ? -35 : 0), anchor: .bottomLeading)
                .offset(x: stage >= .lidOff ? -50 : 0, y: stage >= .lidOff ? -130 : 0)
                .opacity(stage >= .prizeOut ? 0 : 1)
            sparkles
        }
        .frame(width: Self.boxSize.width, height: Self.boxSize.height)
        .rotationEffect(.degrees(stage == .shaking ? 5 : 0))
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }

    private func boxPart(isLid: Bool) -> some View {
        Image(.gift)
            .resizable()
            .scaledToFit()
            .mask(alignment: .top) {
                if isLid {
                    Rectangle().frame(height: Self.lidHeight)
                } else {
                    Rectangle().padding(.top, Self.lidHeight)
                }
            }
    }

    private var prize: some View {
        Image(systemName: (viewModel.reward?.kind.symbol ?? "star") + ".fill")
            .font(.system(size: 40))
            .foregroundStyle(Color.accent)
            .frame(width: 100, height: 100)
            .background(Color.ink, in: Circle())
    }

    private var sparkles: some View {
        ForEach(0..<8, id: \.self) { index in
            let angle = Double(index) / 8 * 2 * .pi
            let distance: CGFloat = stage >= .prizeOut ? 110 : 0
            Image(systemName: "sparkle")
                .font(.title2)
                .foregroundStyle(Color.accent)
                .offset(x: cos(angle) * distance, y: sin(angle) * distance - 100)
                .scaleEffect(stage == .prizeOut ? 1 : 0.2)
                .opacity(stage == .prizeOut ? 1 : 0)
        }
    }

    private var opened: some View {
        VStack(spacing: 28) {
            if let reward = viewModel.reward, let data = reward.media {
                Text(verbatim: reward.name)
                    .font(.appTitle)
                    .foregroundStyle(.ink)
                    .multilineTextAlignment(.center)
                Spacer()
                media(reward.kind, data: data)
                Spacer()
            } else {
                Spacer()
                Image(systemName: "wifi.slash")
                    .font(.system(size: 80))
                    .foregroundStyle(Color.ink)
                    .accessibilityLabel(Text("gift.offline"))
                Spacer()
            }
            PrimaryButton("common.done") {
                viewModel.finish()
                onFinish()
            }
        }
        .transition(.scale(scale: 0.8).combined(with: .opacity))
    }

    @ViewBuilder
    private func media(_ kind: RewardKind, data: Data) -> some View {
        switch kind {
        case .voice:
            VStack(spacing: 32) {
                prize
                    .scaleEffect(1.2)
                    .accessibilityHidden(true)
                voicePlayer
            }
        case .photo:
            if let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .clipShape(.rect(cornerRadius: 20))
            }
        case .video:
            if let url = viewModel.videoURL() {
                VideoPlayer(player: AVPlayer(url: url))
                    .clipShape(.rect(cornerRadius: 20))
            }
        }
    }

    private var voicePlayer: some View {
        TimelineView(.periodic(from: .now, by: 0.05)) { _ in
            let isPlaying = viewModel.isPlaying
            HStack(spacing: 12) {
                Button {
                    viewModel.togglePlay()
                } label: {
                    Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                        .font(.title2)
                        .foregroundStyle(Color.accent)
                        .frame(width: 52, height: 52)
                        .contentTransition(.symbolEffect(.replace))
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.circle)
                .tint(.ink)
                .accessibilityLabel(Text(LocalizedStringKey(isPlaying ? "reward.voice.stop" : "reward.voice.play")))
                AudioWaveform(levels: viewModel.waveform, progress: viewModel.progress)
            }
            .padding(10)
            .padding(.trailing, 10)
            .background(.white, in: Capsule())
        }
    }

    private func openBox() {
        guard stage == .closed else { return }
        guard !reduceMotion else {
            viewModel.open()
            stage = .revealed
            return
        }
        withAnimation(.easeInOut(duration: 0.08).repeatCount(5, autoreverses: true)) {
            stage = .shaking
        } completion: {
            withAnimation(.spring(duration: 0.5, bounce: 0.3)) {
                stage = .lidOff
            } completion: {
                viewModel.open()
                withAnimation(.spring(duration: 0.7, bounce: 0.45)) {
                    stage = .prizeOut
                } completion: {
                    withAnimation(.smooth(duration: 0.4).delay(0.5)) {
                        stage = .revealed
                    }
                }
            }
        }
    }
}

#if DEBUG
#Preview {
    let store = DemoData.caregiver()
    let box = store.items().first { $0.kind == .box }!
    GiftView(viewModel: GiftViewModel(box: box, store: store, media: PreviewMediaService(), speech: SpeechService(), youthName: "Rashed"))
        .padding(16)
        .arabicPreview()
}

#endif
