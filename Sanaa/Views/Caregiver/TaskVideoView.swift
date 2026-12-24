//
//  TaskVideoView.swift
//  Sanaa
//
//  Created by Nada on 15/07/1448 AH.
//

import SwiftUI
import AVKit

/// Plays a task's video. Use it on the learner's screen.
struct TaskVideoView: View {
    let data: Data

    @State private var player: AVPlayer?
    @State private var file = FileManager.default.temporaryDirectory
        .appendingPathComponent(UUID().uuidString + ".mp4")

    var body: some View {
        VideoPlayer(player: player)
            .frame(height: 220)
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .onAppear(perform: open)
            .onDisappear(perform: close)
    }

    private func open() {
        do {
            try data.write(to: file)
            player = AVPlayer(url: file)
        } catch {
            print("Could not open the video: \(error)")
        }
    }

    private func close() {
        player?.pause()
        player = nil
        try? FileManager.default.removeItem(at: file)
    }
}
