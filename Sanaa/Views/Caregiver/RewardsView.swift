import SwiftUI
import Accessibility

struct RewardsView: View {
    @State private var viewModel: RewardsViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.layoutDirection) private var layoutDirection

    init(viewModel: RewardsViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        @Bindable var viewModel = viewModel
        NavigationStack {
            content
                .navigationTitle("rewards.title")
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("rewards.add", systemImage: "plus") { viewModel.startNewReward() }
                            .labelStyle(.iconOnly)
                    }
                }
                .tint(.ink)
                .sheet(isPresented: $viewModel.isSheetPresented, onDismiss: { viewModel.closeSheet() }) {
                    AddRewardSheet(viewModel: viewModel)
                        .environment(\.layoutDirection, layoutDirection)
                }
                .sensoryFeedback(.success, trigger: viewModel.savedCount)
                .onChange(of: viewModel.savedCount) {
                    AccessibilityNotification.Announcement(String(localized: "rewards.saved")).post()
                }
                .onAppear { viewModel.load() }
        }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.rewards.isEmpty {
            ContentUnavailableView {
                Label {
                    Text("rewards.empty.title")
                        .font(.appTitle)
                        .foregroundStyle(.ink)
                } icon: {
                    Image(systemName: "gift")
                        .foregroundStyle(Color.accent)
                }
            } description: {
                Text("rewards.empty.message")
                    .font(.appCallout)
                    .foregroundStyle(Color.secondaryInk)
            } actions: {
                PrimaryButton("rewards.add") { viewModel.startNewReward() }
                    .frame(maxWidth: 280)
            }
            .ignoresSafeArea(edges: .vertical)
        } else {
            List {
                Section {
                    ForEach(viewModel.rewards) { reward in
                        Button {
                            viewModel.edit(reward)
                        } label: {
                            HStack(spacing: 12) {
                                RewardIcon(kind: reward.kind)
                                Text(verbatim: reward.name)
                                    .foregroundStyle(.ink)
                            }
                        }
                    }
                    .onDelete(perform: viewModel.delete)
                } header: {
                    Text("rewards.inBox")
                } footer: {
                    Text("rewards.footer")
                }
            }
            .font(.appBody)
            .animation(reduceMotion ? nil : .smooth, value: viewModel.rewards.map(\.id))
        }
    }
}

struct RewardIcon: View {
    let kind: RewardKind

    var body: some View {
        Image(systemName: kind.symbol)
            .font(.body)
            .foregroundStyle(kind.tint)
            .frame(width: 36, height: 36)
            .background(kind.tint.opacity(0.15), in: .rect(cornerRadius: 10))
            .accessibilityHidden(true)
    }
}

extension RewardKind {
    var symbol: String {
        switch self {
        case .voice: "mic"
        case .photo: "photo"
        case .video: "video"
        }
    }

    var tint: Color {
        switch self {
        case .voice: .accent
        case .photo: .success
        case .video: .warning
        }
    }

    var titleKey: LocalizedStringKey {
        switch self {
        case .voice: "reward.type.voice"
        case .photo: "reward.type.photo"
        case .video: "reward.type.video"
        }
    }
}

#if DEBUG
#Preview("Rewards") {
    let _ = Theme.applyAppearance()
    RewardsView(viewModel: RewardsViewModel(store: DemoData.caregiver(), media: PreviewMediaService()))
        .arabicPreview()
}

#Preview("Empty") {
    let _ = Theme.applyAppearance()
    RewardsView(viewModel: RewardsViewModel(store: DemoData.caregiver(empty: true), media: PreviewMediaService()))
        .arabicPreview()
}

#endif
