import AVFoundation
import UIKit

enum MediaError: Error {
    case permissionDenied
    case recordingFailed
    case videoTooLong
    case unreadable
}

@MainActor
protocol MediaService {
    func startRecording() async throws
    func stopRecording() -> Data?
    func playAudio(_ data: Data) throws
    func stopAudio()
    func compressImage(_ data: Data) -> Data?
    func prepareVideo(_ data: Data) async throws -> Data
}

@MainActor
final class AppMediaService: MediaService {
    static let maxDuration: TimeInterval = 60
    static let maxImageSide: CGFloat = 1600

    private var recorder: AVAudioRecorder?
    private var player: AVAudioPlayer?

    private var recordingURL: URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("recording.m4a")
    }

    func startRecording() async throws {
        guard await AVAudioApplication.requestRecordPermission() else {
            throw MediaError.permissionDenied
        }
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
        try session.setActive(true)
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44_100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]
        let recorder = try AVAudioRecorder(url: recordingURL, settings: settings)
        guard recorder.record(forDuration: Self.maxDuration) else {
            throw MediaError.recordingFailed
        }
        self.recorder = recorder
    }

    func stopRecording() -> Data? {
        recorder?.stop()
        recorder = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        return try? Data(contentsOf: recordingURL)
    }

    func playAudio(_ data: Data) throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback)
        try session.setActive(true)
        let player = try AVAudioPlayer(data: data)
        player.play()
        self.player = player
    }

    func stopAudio() {
        player?.stop()
        player = nil
    }

    func compressImage(_ data: Data) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        let longest = max(image.size.width, image.size.height)
        let scale = min(1, Self.maxImageSide / longest)
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let resized = UIGraphicsImageRenderer(size: size).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        return resized.jpegData(compressionQuality: 0.7)
    }

    func prepareVideo(_ data: Data) async throws -> Data {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("mov")
        try data.write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        let duration = try await AVURLAsset(url: url).load(.duration)
        guard duration.seconds <= Self.maxDuration else {
            throw MediaError.videoTooLong
        }
        return data
    }
}

#if DEBUG
@MainActor
final class PreviewMediaService: MediaService {
    func startRecording() async throws {}
    func stopRecording() -> Data? { Data([0]) }
    func playAudio(_ data: Data) throws {}
    func stopAudio() {}
    func compressImage(_ data: Data) -> Data? { data }
    func prepareVideo(_ data: Data) async throws -> Data { data }
}
#endif
