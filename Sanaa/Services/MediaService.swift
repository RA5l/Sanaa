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
    var isPlaying: Bool { get }
    var playbackProgress: Double { get }
    func startRecording() async throws
    func stopRecording() -> Data?
    func playAudio(_ data: Data) throws
    func stopAudio()
    func waveform(of data: Data, bars: Int) -> [Float]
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

    var isPlaying: Bool {
        player?.isPlaying ?? false
    }

    var playbackProgress: Double {
        guard let player, player.duration > 0 else { return 0 }
        return player.currentTime / player.duration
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

    func waveform(of data: Data, bars: Int) -> [Float] {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("m4a")
        guard bars > 0, (try? data.write(to: url)) != nil else { return [] }
        defer { try? FileManager.default.removeItem(at: url) }
        guard
            let file = try? AVAudioFile(forReading: url),
            let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)),
            (try? file.read(into: buffer)) != nil,
            let samples = buffer.floatChannelData?[0]
        else { return [] }
        let count = Int(buffer.frameLength)
        guard count > 0 else { return [] }
        let chunk = max(count / bars, 1)
        let levels: [Float] = stride(from: 0, to: count, by: chunk).prefix(bars).map { start in
            let end = min(start + chunk, count)
            var sum: Float = 0
            for index in start..<end {
                sum += samples[index] * samples[index]
            }
            return (sum / Float(end - start)).squareRoot()
        }
        guard let peak = levels.max(), peak > 0 else { return levels }
        return levels.map { $0 / peak }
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
    var isPlaying: Bool { false }
    var playbackProgress: Double { 0.4 }
    func startRecording() async throws {}
    func stopRecording() -> Data? { Data([0]) }
    func playAudio(_ data: Data) throws {}
    func stopAudio() {}
    func waveform(of data: Data, bars: Int) -> [Float] {
        (0..<bars).map { Float(abs(sin(Double($0) * 0.7))) * 0.8 + 0.2 }
    }
    func compressImage(_ data: Data) -> Data? { data }
    func prepareVideo(_ data: Data) async throws -> Data { data }
}
#endif
