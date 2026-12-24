//
//  CustomTaskSheet.swift
//  Sanaa
//
//  Created by Nada on 12/22/26.
//

import SwiftUI
import PhotosUI
import UIKit
import AVFoundation
import CoreTransferable
import Observation
import UniformTypeIdentifiers

// MARK: - View

/// New task sheet, or new category when isCategory is true.
struct CustomTaskSheet: View {
    var isCategory = false
    var learnerName = ""
    /// name, picture, and video (nil if a photo was chosen)
    let onSave: (String, Data, Data?) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var viewModel = CustomTaskViewModel()
    @State private var picked: PhotosPickerItem?
    @State private var showPicker = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    mediaButton
                    if let message = viewModel.errorMessage {
                        Text(LocalizedStringKey(message)).font(.appFootnote).foregroundStyle(.red)
                    }
                    nameField
                }
                .foregroundStyle(Color.sanaNavy)
                .padding(16)
            }
            .background(Color.white)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
            .photosPicker(isPresented: $showPicker, selection: $picked,
                          matching: isCategory ? .images : .any(of: [.images, .videos]))
            .onChange(of: picked) {
                guard let item = picked else { return }
                picked = nil    // so the same item can be chosen again
                Task { await viewModel.load(item) }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .presentationDragIndicator(.visible)
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("common.close", systemImage: "xmark") { dismiss() }
        }
        ToolbarItem(placement: .principal) {
            Text(LocalizedStringKey(isCategory ? "categories.newCategory" : "categories.newTask"))
                .font(.appHeadline)
                .foregroundStyle(Color.sanaNavy)
        }
        ToolbarItem(placement: .confirmationAction) {
            Button("common.save", systemImage: "checkmark", action: save)
                .buttonStyle(.glassProminent)
                .tint(.sanaNavy)
                .disabled(!viewModel.canSave)
        }
    }

    private var mediaButton: some View {
        Button { showPicker = true } label: { mediaBox }
            .buttonStyle(.plain)
            .disabled(viewModel.isLoading)
            .overlay(alignment: .topLeading) {
                if !isCategory {
                    Text("customTask.category").font(.appFootnote)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(.white, in: Capsule())
                        .padding(12)
                }
            }
    }

    private var mediaBox: some View {
        ZStack {
            Color.sanaCream
            if viewModel.isLoading {
                ProgressView()
            } else if let media = viewModel.media, let image = UIImage(data: media.picture) {
                Image(uiImage: image).resizable().scaledToFit()
                if media.video != nil {
                    Image(systemName: "play.circle.fill")
                        .font(.system(size: 48))
                        .foregroundStyle(.white, Color.sanaNavy)
                }
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "camera")
                        .foregroundStyle(Color.sanaYellow)
                        .frame(width: 56, height: 56)
                        .background(Color.sanaNavy, in: Circle())
                    Text(LocalizedStringKey(isCategory ? "customTask.addPhoto" : "customTask.addMedia")).font(.readex(15))
                }
            }
        }
        .frame(height: 148)
        .clipShape(RoundedRectangle(cornerRadius: 24))
    }

    private var nameField: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("customTask.name").font(.readex(15))
            TextField("customTask.name.placeholder", text: $viewModel.name)
                .font(.appBody)
                .padding(.horizontal, 16)
                .frame(minHeight: 52)
                .overlay(RoundedRectangle(cornerRadius: 24).stroke(.gray.opacity(0.3)))
            Group {
                if isCategory {
                    Text("customTask.footer.category \(learnerName)")
                } else {
                    Text("customTask.footer.task \(learnerName)")
                }
            }
                .font(.appFootnote)
                .foregroundStyle(.secondary)
        }
    }

    private func save() {
        guard let media = viewModel.media else { return }
        onSave(viewModel.trimmedName, media.picture, media.video)
        dismiss()
    }
}

// MARK: - ViewModel

/// The logic behind the new task sheet.
@Observable
final class CustomTaskViewModel {
    var name = ""
    private(set) var media: ProcessedMedia?
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    var canSave: Bool { !trimmedName.isEmpty && media != nil && !isLoading }

    func load(_ item: PhotosPickerItem) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            if item.supportedContentTypes.contains(where: { $0.conforms(to: .movie) }) {
                guard let movie = try await item.loadTransferable(type: PickedVideo.self) else {
                    throw TaskMediaError.unreadable
                }
                media = try await MediaProcessor.video(at: movie.url)
            } else {
                guard let data = try await item.loadTransferable(type: Data.self) else {
                    throw TaskMediaError.unreadable
                }
                media = try MediaProcessor.photo(from: data)
            }
        } catch {
            errorMessage = (error as? TaskMediaError) == .videoTooLong ? "customTask.error.videoTooLong" : "media.error.unreadable"
        }
    }
}

// MARK: - Media processing

/// A photo or video that is ready to save.
struct ProcessedMedia {
    let picture: Data       // the photo, or the video's first frame
    let video: Data?
}

enum TaskMediaError: Error {
    case videoTooLong, unreadable
}

/// Makes photos and videos small enough to sync.
enum MediaProcessor {
    private static let maxVideoSeconds = 15.0
    private static let maxSide: CGFloat = 1024

    static func photo(from data: Data) throws -> ProcessedMedia {
        guard let image = UIImage(data: data) else { throw TaskMediaError.unreadable }
        let ratio = min(1, maxSide / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * ratio, height: image.size.height * ratio)
        guard let small = image.preparingThumbnail(of: size)?.jpegData(compressionQuality: 0.8) else {
            throw TaskMediaError.unreadable
        }
        return ProcessedMedia(picture: small, video: nil)
    }

    static func video(at url: URL) async throws -> ProcessedMedia {
        let output = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString + ".mp4")
        defer {   // always clean up the temporary files
            try? FileManager.default.removeItem(at: url)
            try? FileManager.default.removeItem(at: output)
        }

        let asset = AVURLAsset(url: url)
        let seconds = try await asset.load(.duration).seconds
        guard seconds <= maxVideoSeconds + 0.5 else { throw TaskMediaError.videoTooLong }

        guard let export = AVAssetExportSession(asset: asset, presetName: AVAssetExportPreset960x540) else {
            throw TaskMediaError.unreadable
        }
        try await export.export(to: output, as: .mp4)

        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: maxSide, height: maxSide)
        let frame = try await generator.image(at: .zero).image
        guard let picture = UIImage(cgImage: frame).jpegData(compressionQuality: 0.8) else {
            throw TaskMediaError.unreadable
        }
        return ProcessedMedia(picture: picture, video: try Data(contentsOf: output))
    }
}

/// Copies the chosen video to a place we can read.
nonisolated struct PickedVideo: Transferable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { video in
            SentTransferredFile(video.url)
        } importing: { received in
            let copy = FileManager.default.temporaryDirectory
                .appendingPathComponent(UUID().uuidString + "." + received.file.pathExtension)
            try FileManager.default.copyItem(at: received.file, to: copy)
            return PickedVideo(url: copy)
        }
    }
}

// MARK: - Preview

#Preview {
    CustomTaskSheet { _, _, _ in }
}
