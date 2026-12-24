import SwiftUI
import AVKit

/// Plays a task's video. Use it on the learner's screen.
struct TaskVideoView: View {
    let data: Data
    @State private var player: AVPlayer?

    var body: some View {
        VideoPlayer(player: player)
            .frame(height: 220)
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .onAppear {
                // The player needs a file, so we write one.
                let file = FileManager.default.temporaryDirectory
                    .appendingPathComponent(UUID().uuidString + ".mp4")
                do {
                    try data.write(to: file)
                    player = AVPlayer(url: file)
                } catch {
                    print("Could not open the video: \(error)")
                }
            }
            .onDisappear { player?.pause() }
    }
}