//
//  GiftView.swift
//  Sanaa
//
//  Created by Shatha on 12/22/26.
//

import SwiftUI

struct GiftView: View {

    var userName: String

    @State private var viewModel = GiftViewModel()
    
    @Environment(AppContainer.self) private var appContainer
    
  
    var body: some View {

        Group {

            if viewModel.isGiftOpened,
               let selectedRewardType = viewModel.selectedRewardType {

                RewardContentView(
                    rewardType: {
                        switch selectedRewardType {
                        case .voice:
                            return .voice
                        case .photo:
                            return .photo
                        case .video:
                            return .video
                        }
                    }()
                )

            } else {

                giftBoxView
                    .onAppear {
                        appContainer.speechService.speak(
                            "أحسنت يا \(userName)"
                        )
                    }
            }
        }
    }


    // MARK: - Gift Box

    private var giftBoxView: some View {

        ZStack {

            RoundedRectangle(cornerRadius: 32)
                .fill(Color("BrandPrimary"))
                .frame(width: 365, height: 704)
                .offset(y: 30)

            VStack(spacing: 30) {

                HStack(spacing: 8) {
                    Image(systemName: "star.fill")
                    Image(systemName: "star.fill")
                    Image(systemName: "star.fill")
                }
                .foregroundStyle(Color("Accent"))
                .font(.system(size: 35))

                Text("أحسنت يا \(userName)")
                    .font(.appLargeTitle)
                    .foregroundStyle(Color("Ink"))

                Image("Gift")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 242, height: 252)
                    .offset(y: 40)

                Button {
                    viewModel.openGift()
                } label: {
                    Text("أفتح")
                        .font(.appButton)
                        .foregroundStyle(.white)
                        .frame(width: 285, height: 64)
                        .background(Color("Ink"))
                        .clipShape(RoundedRectangle(cornerRadius: 24))
                }
                .offset(y: 120)
            }
            .frame(maxHeight: .infinity, alignment: .top)
            .padding(.top, 90)
        }
    }
}

// MARK: - Audio Waveform

struct AudioWaveformView: View {

    private let barHeights: [CGFloat] = [
        12, 18, 25, 15, 30, 20, 34,
        17, 22, 32, 16, 27, 35, 19,
        29, 14, 24, 32, 18, 27, 15,
        22, 30, 17, 25, 12, 20, 28
    ]

    var progress: CGFloat = 0.45

    var body: some View {

        let playedBars = Int(
            CGFloat(barHeights.count) * min(max(progress, 0), 1)
        )

        HStack(spacing: 5) {

            ForEach(barHeights.indices, id: \.self) { index in

                Capsule()
                    .fill(
                        index >= barHeights.count - playedBars
                        ? Color("Ink")
                        : Color("Border")
                    )
                    .frame(
                        width: 3,
                        height: barHeights[index]
                    )
            }
        }
    }
}

// MARK: - Reward Content

struct RewardContentView: View {

    enum RewardType {
        case voice
        case photo
        case video
    }

    var rewardType: RewardType = .photo

    private let titleColor = Color(
        red: 143 / 255,
        green: 100 / 255,
        blue: 32 / 255
    )

    var body: some View {

        ZStack {

            Color.white
                .ignoresSafeArea()

            // Main Card

            RoundedRectangle(cornerRadius: 32)
                .fill(Color("BrandPrimary"))
                .frame(width: 365, height: 704)
                .offset(y: 30)

            Group {

                switch rewardType {

                // MARK: Voice

                case .voice:

                    VStack(spacing: 55) {

                        Text("رسالة من أمك")
                            .font(.appCardTitle)
                            .foregroundStyle(Color("Ink"))

                        HStack(spacing: 10) {

                            // Recording duration
                            Text("00:32")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Color("Border"))

                            // Audio waveform
                            AudioWaveformView(progress: 0.45)
                                .frame(maxWidth: .infinity)

                            // Play button
                            Button {
                                // TODO: ربط تشغيل الصوت مع MediaService
                            } label: {
                                Image(systemName: "play.fill")
                                    .font(.system(size: 16))
                                    .foregroundStyle(Color("Accent"))
                                    .frame(width: 44, height: 44)
                                    .background(Color("Ink"))
                                    .clipShape(Circle())
                            }
                        }
                        .padding(.horizontal, 14)
                        .frame(width: 335, height: 58)
                        .background(Color.white)
                        .clipShape(Capsule())
                        .environment(\.layoutDirection, .leftToRight)
                    }

                // MARK: Photo

                case .photo:

                    rewardMediaCard(
                        title: "صورة",
                        icon: "photo"
                    )

                // MARK: Video

                case .video:

                    rewardMediaCard(
                        title: "فيديو",
                        icon: "play.fill"
                    )
                }
            }
            .frame(width: 338, height: 300)
        }
    }

    // MARK: - Shared Media Card

    private func rewardMediaCard(
        title: String,
        icon: String
    ) -> some View {

        ZStack {

            RoundedRectangle(cornerRadius: 14)
                .fill(Color("Canvas"))

            RoundedRectangle(cornerRadius: 14)
                .stroke(Color("Border"), lineWidth: 1)

            VStack(spacing: 0) {

                Text(title)
                    .font(.appCallout)
                    .foregroundStyle(titleColor)
                    .padding(.top, 8)

                Spacer()

                Image(systemName: icon)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color("Accent"))
                    .frame(width: 56, height: 56)
                    .background(Color("Ink"))
                    .clipShape(Circle())

                Spacer()
            }
        }
        .frame(width: 338, height: 300)
    }
}

// MARK: - Canvas Previews

#Preview("Gift Box") {
    GiftView(userName: "أحمد")
        .environment(AppContainer())
}

#Preview("Photo Reward") {
    RewardContentView(rewardType: .photo)
}

#Preview("Voice Reward") {
    RewardContentView(rewardType: .voice)
}

#Preview("Video Reward") {
    RewardContentView(rewardType: .video)
}
