import SwiftUI

struct PrimaryButton: View {
    let titleKey: LocalizedStringKey
    let action: () -> Void

    init(_ titleKey: LocalizedStringKey, action: @escaping () -> Void) {
        self.titleKey = titleKey
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(titleKey)
                .font(.appButton)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .tint(.ink)
    }
}

struct ChipOption<Value: Hashable>: Identifiable {
    let value: Value
    let titleKey: LocalizedStringKey
    var systemImage: String?

    var id: Value { value }
}

struct ChipPicker<Value: Hashable>: View {
    let options: [ChipOption<Value>]
    let isSelected: (Value) -> Bool
    let onTap: (Value) -> Void

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(options) { option in
                    Toggle(isOn: Binding(get: { isSelected(option.value) }, set: { _ in onTap(option.value) })) {
                        HStack(spacing: 6) {
                            if let systemImage = option.systemImage {
                                Image(systemName: systemImage)
                            }
                            Text(option.titleKey)
                        }
                    }
                    .toggleStyle(.button)
                }
            }
        }
        .scrollIndicators(.hidden)
        .font(.appCallout)
        .buttonBorderShape(.capsule)
        .tint(.ink)
    }
}

struct SpeakerButton: View {
    let action: () -> Void

    var body: some View {
        Button("common.listen", systemImage: "speaker.wave.2.fill", action: action)
            .labelStyle(.iconOnly)
            .font(.title2)
            .buttonStyle(.bordered)
            .buttonBorderShape(.circle)
            .controlSize(.large)
            .tint(.ink)
    }
}

struct ProgressDots: View {
    let total: Int
    let done: Int

    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<total, id: \.self) { index in
                Image(systemName: index < done ? "checkmark.circle.fill" : index == done ? "circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(index == done ? Color.accent : Color.ink)
                    .contentTransition(.symbolEffect(.replace))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("progress.label \(done) \(total)"))
    }
}

struct AudioWaveform: View {
    let levels: [Float]
    var progress: Double = 0
    var height: CGFloat = 32

    var body: some View {
        HStack(spacing: 3) {
            ForEach(levels.indices, id: \.self) { index in
                let isPlayed = Double(index) / Double(levels.count) < progress
                Capsule()
                    .fill(isPlayed ? Color.ink : Color.ink.opacity(0.25))
                    .frame(maxWidth: .infinity)
                    .frame(height: max(4, CGFloat(levels[index]) * height))
            }
        }
        .frame(height: height)
        .animation(.linear(duration: 0.1), value: progress)
        .accessibilityHidden(true)
    }
}

#Preview {
    VStack(spacing: 24) {
        PrimaryButton("routine.setup") {}
        ChipPicker(
            options: [
                ChipOption(value: 1, titleKey: "reward.type.voice", systemImage: "mic.fill"),
                ChipOption(value: 2, titleKey: "reward.type.photo", systemImage: "photo")
            ],
            isSelected: { $0 == 1 },
            onTap: { _ in }
        )
        SpeakerButton {}
        ProgressDots(total: 4, done: 2)
        AudioWaveform(levels: (0..<40).map { Float(abs(sin(Double($0) * 0.7))) * 0.8 + 0.2 }, progress: 0.4)
    }
    .padding()
    .arabicPreview()
}
