import SwiftUI
import PhotosUI

struct AddRewardSheet: View {
    @Bindable var viewModel: RewardsViewModel
    @State private var pickerItem: PhotosPickerItem?
    @State private var isPickerPresented = false
    @FocusState private var isNameFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let kinds: [RewardKind] = [.voice, .photo, .video]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    field("reward.type") { kindPicker }
                    mediaCard
                        .frame(maxWidth: .infinity, minHeight: 200)
                        .padding()
                        .background(Color.accent.opacity(0.2), in: .rect(cornerRadius: 20))
                    field("reward.name") { nameField }
                }
                .padding()
                .animation(reduceMotion ? nil : .smooth, value: viewModel.draftKind)
                .animation(reduceMotion ? nil : .smooth, value: viewModel.draftMedia)
                .animation(reduceMotion ? nil : .smooth, value: viewModel.isRecording)
            }
            .scrollDismissesKeyboard(.interactively)
            .font(.appBody)
            .navigationTitle(LocalizedStringKey(viewModel.isEditing ? "reward.edit" : "reward.new"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("common.cancel", systemImage: "xmark", role: .cancel) { viewModel.closeSheet() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("common.save", systemImage: "checkmark") { viewModel.saveReward() }
                        .disabled(!viewModel.canSave)
                }
            }
            .tint(.ink)
            .photosPicker(
                isPresented: $isPickerPresented,
                selection: $pickerItem,
                matching: viewModel.draftKind == .video ? .videos : .images
            )
            .onChange(of: pickerItem) { _, item in
                guard let item else { return }
                Task {
                    guard let data = try? await item.loadTransferable(type: Data.self) else { return }
                    if viewModel.draftKind == .video {
                        await viewModel.setVideo(data)
                    } else {
                        viewModel.setPhoto(data)
                    }
                    pickerItem = nil
                }
            }
            .alert("media.error.title", isPresented: errorBinding) {
                Button("common.ok", role: .cancel) {}
            } message: {
                Text(LocalizedStringKey(viewModel.errorKey ?? ""))
            }
        }
        .interactiveDismissDisabled(viewModel.isRecording)
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { viewModel.errorKey != nil },
            set: { if !$0 { viewModel.errorKey = nil } }
        )
    }

    private func field(_ title: LocalizedStringKey, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.appFootnote)
                .foregroundStyle(Color.secondaryInk)
            content()
        }
    }

    private var kindPicker: some View {
        HStack(spacing: 8) {
            ForEach(kinds, id: \.self) { kind in
                let isSelected = viewModel.draftKind == kind
                Button(kind.titleKey, systemImage: kind.symbol) { viewModel.selectKind(kind) }
                    .font(.appCallout)
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.capsule)
                    .tint(isSelected ? Color.ink : Color.fieldFill)
                    .foregroundStyle(isSelected ? Color.white : Color.ink)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .sensoryFeedback(.selection, trigger: viewModel.draftKind)
    }

    @ViewBuilder
    private var mediaCard: some View {
        switch viewModel.draftKind {
        case .voice:
            voiceCard
        case .photo:
            pickerCard(title: "reward.photo.add", subtitle: "reward.photo.subtitle", systemImage: "photo")
        case .video:
            pickerCard(
                title: viewModel.draftMedia == nil ? "reward.video.add" : "reward.video.ready",
                subtitle: "reward.video.limit",
                systemImage: viewModel.draftMedia == nil ? "video" : "checkmark"
            )
        }
    }

    @ViewBuilder
    private var voiceCard: some View {
        if viewModel.draftMedia != nil {
            VStack(spacing: 14) {
                TimelineView(.periodic(from: .now, by: 0.05)) { _ in
                    let isPlaying = viewModel.isPlaying
                    HStack(spacing: 12) {
                        Button {
                            viewModel.togglePlayDraft()
                        } label: {
                            Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                                .foregroundStyle(Color.accent)
                                .frame(width: 40, height: 40)
                                .contentTransition(.symbolEffect(.replace))
                        }
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.circle)
                        .accessibilityLabel(Text(LocalizedStringKey(isPlaying ? "reward.voice.stop" : "reward.voice.play")))
                        AudioWaveform(levels: viewModel.draftWaveform, progress: viewModel.playbackProgress, height: 26)
                        if let duration = viewModel.draftDuration {
                            Text(duration, format: .time(pattern: .minuteSecond))
                                .font(.appFootnote)
                                .monospacedDigit()
                                .foregroundStyle(Color.secondaryInk)
                        }
                    }
                    .padding(.vertical, 8)
                    .padding(.horizontal, 12)
                    .background(.white, in: Capsule())
                }
                Button {
                    viewModel.discardMedia()
                } label: {
                    Label {
                        Text("reward.voice.rerecord").foregroundStyle(.ink)
                    } icon: {
                        Image(systemName: "arrow.counterclockwise").foregroundStyle(Color.error)
                    }
                    .font(.appFootnote)
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .tint(.white)
            }
            .transition(.scale.combined(with: .opacity))
        } else {
            VStack(spacing: 12) {
                Button {
                    Task { await viewModel.toggleRecording() }
                } label: {
                    Image(systemName: viewModel.isRecording ? "stop.fill" : "mic")
                        .font(.system(size: 32))
                        .foregroundStyle(Color.accent)
                        .frame(width: 80, height: 80)
                        .symbolEffect(.pulse, isActive: viewModel.isRecording)
                        .contentTransition(.symbolEffect(.replace))
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.circle)
                .accessibilityLabel(Text(LocalizedStringKey(viewModel.isRecording ? "reward.voice.stop" : "reward.voice.record")))
                if let start = viewModel.recordingStartedAt {
                    Text(start, style: .timer)
                        .font(.appHeadline)
                        .monospacedDigit()
                        .foregroundStyle(.ink)
                    Text("reward.voice.recording")
                        .font(.appFootnote)
                        .foregroundStyle(Color.secondaryInk)
                } else {
                    Text("reward.voice.tap")
                        .font(.appHeadline)
                        .foregroundStyle(.ink)
                    Text("reward.voice.subtitle")
                        .font(.appFootnote)
                        .foregroundStyle(Color.secondaryInk)
                }
            }
        }
    }

    private func pickerCard(title: LocalizedStringKey, subtitle: LocalizedStringKey, systemImage: String) -> some View {
        Button {
            isPickerPresented = true
        } label: {
            if viewModel.draftKind == .photo, let data = viewModel.draftMedia, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 200)
                    .clipShape(.rect(cornerRadius: 16))
            } else {
                VStack(spacing: 8) {
                    Image(systemName: systemImage)
                        .font(.system(size: 30))
                        .foregroundStyle(Color.ink)
                        .contentTransition(.symbolEffect(.replace))
                    Text(title)
                        .font(.appHeadline)
                        .foregroundStyle(.ink)
                    Text(subtitle)
                        .font(.appFootnote)
                        .foregroundStyle(Color.secondaryInk)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }

    private var nameField: some View {
        VStack(spacing: 6) {
            TextField("reward.name.placeholder", text: $viewModel.draftName)
                .focused($isNameFocused)
                .submitLabel(.done)
                .padding(.horizontal, 16)
                .frame(minHeight: 52)
                .background(.white, in: .rect(cornerRadius: 14))
                .overlay {
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(isNameFocused ? Color.ink : Color.cardBorder)
                }
                .onChange(of: viewModel.draftName) { viewModel.limitName() }
            Text("reward.name.count \(viewModel.draftName.count) \(RewardsViewModel.maxNameLength)")
                .font(.appCaption)
                .monospacedDigit()
                .foregroundStyle(viewModel.isNameFull ? Color.warning : Color.secondaryInk)
                .contentTransition(.numericText())
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .animation(reduceMotion ? nil : .smooth, value: isNameFocused)
    }
}

#if DEBUG
#Preview {
    AddRewardSheet(viewModel: RewardsViewModel(store: DemoData.caregiver(), media: PreviewMediaService()))
        .arabicPreview()
}

#endif
