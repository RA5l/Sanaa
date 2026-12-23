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
    }
    .padding()
    .arabicPreview()
}
