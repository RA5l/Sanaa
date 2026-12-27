import Foundation
import Observation

@Observable
@MainActor
final class RewardsViewModel {
    static let maxNameLength = 30

    private let store: DataStore
    private let media: MediaService
    private var editingReward: Reward?

    private(set) var rewards: [Reward] = []
    private(set) var savedCount = 0
    var isSheetPresented = false

    private(set) var draftKind: RewardKind = .voice
    var draftName = ""
    private(set) var draftMedia: Data?
    private(set) var draftDuration: Duration?
    private(set) var draftWaveform: [Float] = []
    private(set) var recordingStartedAt: Date?
    var errorKey: String?

    init(store: DataStore, media: MediaService) {
        self.store = store
        self.media = media
    }

    var isEditing: Bool { editingReward != nil }

    var isRecording: Bool { recordingStartedAt != nil }

    var isPlaying: Bool { media.isPlaying }

    var playbackProgress: Double { media.playbackProgress }

    var isNameFull: Bool { draftName.count >= Self.maxNameLength }

    var canSave: Bool {
        !trimmedName.isEmpty && draftMedia != nil && !isRecording
    }

    private var trimmedName: String {
        draftName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func load() {
        rewards = store.rewards()
    }

    func delete(at offsets: IndexSet) {
        offsets.map { rewards[$0] }.forEach { store.removeReward($0) }
        load()
    }

    func startNewReward() {
        openSheet(for: nil)
    }

    func edit(_ reward: Reward) {
        openSheet(for: reward)
    }

    func selectKind(_ kind: RewardKind) {
        guard kind != draftKind else { return }
        stopRecordingIfNeeded()
        media.stopAudio()
        draftKind = kind
        draftMedia = nil
        draftDuration = nil
        draftWaveform = []
    }

    func limitName() {
        guard draftName.count > Self.maxNameLength else { return }
        draftName = String(draftName.prefix(Self.maxNameLength))
    }

    func toggleRecording() async {
        if let start = recordingStartedAt {
            draftMedia = media.stopRecording()
            recordingStartedAt = nil
            if draftMedia == nil {
                errorKey = "media.error.recording"
            } else {
                draftDuration = .seconds(Date.now.timeIntervalSince(start))
                updateWaveform()
            }
            return
        }
        do {
            try await media.startRecording()
            recordingStartedAt = .now
        } catch {
            errorKey = Self.key(for: error)
        }
    }

    func togglePlayDraft() {
        if media.isPlaying {
            media.stopAudio()
            return
        }
        guard let draftMedia else { return }
        do {
            try media.playAudio(draftMedia)
        } catch {
            errorKey = "media.error.unreadable"
        }
    }

    func discardMedia() {
        media.stopAudio()
        draftMedia = nil
        draftDuration = nil
        draftWaveform = []
    }

    func setPhoto(_ data: Data) {
        guard let compressed = media.compressImage(data) else {
            errorKey = "media.error.unreadable"
            return
        }
        draftMedia = compressed
    }

    func setVideo(_ data: Data) async {
        do {
            draftMedia = try await media.prepareVideo(data)
        } catch {
            errorKey = Self.key(for: error)
        }
    }

    func saveReward() {
        guard canSave, let draftMedia else { return }
        media.stopAudio()
        if let editingReward {
            store.updateReward(editingReward, kind: draftKind, name: trimmedName, media: draftMedia)
        } else {
            store.addReward(kind: draftKind, name: trimmedName, media: draftMedia)
        }
        isSheetPresented = false
        savedCount += 1
        load()
    }

    func closeSheet() {
        stopRecordingIfNeeded()
        media.stopAudio()
        isSheetPresented = false
    }

    private func openSheet(for reward: Reward?) {
        stopRecordingIfNeeded()
        editingReward = reward
        draftKind = reward?.kind ?? .voice
        draftName = reward?.name ?? ""
        draftMedia = reward?.media
        draftDuration = nil
        updateWaveform()
        isSheetPresented = true
    }

    private func updateWaveform() {
        guard draftKind == .voice, let draftMedia else {
            draftWaveform = []
            return
        }
        draftWaveform = media.waveform(of: draftMedia, bars: GiftViewModel.waveformBars)
    }

    private func stopRecordingIfNeeded() {
        guard isRecording else { return }
        _ = media.stopRecording()
        recordingStartedAt = nil
    }

    private static func key(for error: Error) -> String {
        switch error as? MediaError {
        case .permissionDenied?: "media.error.permission"
        case .videoTooLong?: "media.error.videoTooLong"
        case .recordingFailed?: "media.error.recording"
        default: "media.error.unreadable"
        }
    }
}
