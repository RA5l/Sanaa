import SwiftUI
import TipKit
import Accessibility

struct RoutineView: View {
    @State private var viewModel: RoutineViewModel
    @State private var editMode: EditMode = .inactive
    @State private var isReminderPresented = false
    private let undoTip = UndoTaskTip()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale
    @Environment(\.layoutDirection) private var layoutDirection
    @AppStorage("learnerName") private var learnerName = ""
    let onSetup: () -> Void
    let onLink: () -> Void

    init(viewModel: RoutineViewModel, onSetup: @escaping () -> Void, onLink: @escaping () -> Void) {
        _viewModel = State(initialValue: viewModel)
        self.onSetup = onSetup
        self.onLink = onLink
    }

    var body: some View {
        @Bindable var viewModel = viewModel
        NavigationStack {
            content
                .navigationTitle(Text("routine.title \(learnerName)"))
                .toolbar { toolbar }
                .tint(.ink)
                .environment(\.editMode, $editMode)
                .sheet(isPresented: $viewModel.isBoxPickerPresented, onDismiss: viewModel.finishBoxPicking) {
                    boxPicker.environment(\.layoutDirection, layoutDirection)
                }
                .sheet(item: $viewModel.editingTask) { item in
                    AddTaskSheet(
                        title: item.title,
                        category: item.categoryName,
                        image: item.photo.flatMap { UIImage(data: $0) },
                        video: item.video,
                        initialRule: item.repeatRule,
                        onSave: viewModel.updateRepeat
                    )
                    .presentationDragIndicator(.visible)
                }
                .sensoryFeedback(.success, trigger: viewModel.progress.done) { old, new in new < old }
                .sheet(isPresented: $isReminderPresented) {
                    ReminderSheet(learnerName: learnerName)
                        .environment(\.layoutDirection, layoutDirection)
                }
                .sheet(isPresented: $viewModel.isBoxAlertPresented) {
                    boxRule.environment(\.layoutDirection, layoutDirection)
                }
                .sensoryFeedback(.success, trigger: viewModel.addedBoxID)
                .sensoryFeedback(.warning, trigger: viewModel.isBoxAlertPresented) { _, isPresented in isPresented }
                .onChange(of: viewModel.addedBoxID) {
                    AccessibilityNotification.Announcement(String(localized: "routine.boxAdded")).post()
                }
                .onAppear { viewModel.load() }
                .onChange(of: viewModel.hasUndoableTasks, initial: true) {
                    UndoTaskTip.hasFinishedTask = viewModel.hasUndoableTasks
                }
                .onReceive(NotificationCenter.default.publisher(for: .sanaaDidSync)) { _ in
                    withAnimation(.smooth) { viewModel.load() }
                }
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button("routine.link", systemImage: "link", action: onLink)
                .labelStyle(.iconOnly)
        }
        ToolbarSpacer(.fixed, placement: .topBarLeading)
        ToolbarItem(placement: .topBarLeading) {
            Button("reminder.title", systemImage: "bell") { isReminderPresented = true }
                .labelStyle(.iconOnly)
        }
        if !viewModel.isEmpty {
            ToolbarItem(placement: .topBarTrailing) {
                Button("routine.addBox", systemImage: "gift") { viewModel.requestBox() }
                    .labelStyle(.iconOnly)
                    .symbolEffect(.bounce, value: viewModel.addedBoxID)
            }
            ToolbarSpacer(.fixed, placement: .topBarTrailing)
            ToolbarItem(placement: .topBarTrailing) {
                Button(LocalizedStringKey(editMode.isEditing ? "common.done" : "common.edit")) {
                    withAnimation { editMode = editMode.isEditing ? .inactive : .active }
                }
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.isEmpty {
            emptyState
        } else {
            list
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label {
                Text("routine.empty.title")
                    .font(.appTitle)
                    .foregroundStyle(.ink)
            } icon: {
                Image(systemName: "calendar.badge.plus")
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(Color.accent, Color.ink)
                    .font(.system(size: 44))
                    .frame(width: 100, height: 100)
                    .background(Color.accent.opacity(0.2), in: Circle())
                    .environment(\.layoutDirection, .leftToRight)
            }
        } description: {
            Text("routine.empty.message")
                .font(.appCallout)
                .foregroundStyle(Color.secondaryInk)
        } actions: {
            PrimaryButton("routine.setup", action: onSetup)
                .frame(maxWidth: 280)
            Button("routine.linkPhone", systemImage: "link", action: onLink)
                .font(.appCallout)
                .tint(.ink)
        }
        .ignoresSafeArea(edges: .vertical)
    }

    private var list: some View {
        List {
            Section {
                progressCard
            }
            Section {
                ForEach(viewModel.todayItems) { item in
                    let canUndo = !editMode.isEditing && viewModel.canUndo(item)
                    row(item)
                        .popoverTip(item.id == firstUndoableID ? undoTip : nil, arrowEdge: .top)
                        .onTapGesture { if editMode.isEditing { viewModel.edit(item) } }
                        .moveDisabled(!editMode.isEditing || viewModel.isDone(item))
                        .deleteDisabled(!editMode.isEditing)
                        .swipeActions(edge: .leading, allowsFullSwipe: true) {
                            if canUndo {
                                Button("routine.undo", systemImage: "arrow.uturn.backward") {
                                    undoTip.invalidate(reason: .actionPerformed)
                                    withAnimation(reduceMotion ? nil : .smooth) { viewModel.undo(item) }
                                }
                                .tint(.ink)
                            }
                        }
                        .accessibilityHint(canUndo ? Text("routine.undo.hint") : Text(verbatim: ""))
                        .listRowBackground(item.id == viewModel.addedBoxID ? Color.accent.opacity(0.2) : nil)
                }
                .onMove(perform: viewModel.moveToday)
                .onDelete(perform: viewModel.deleteToday)
            } header: {
                Text("routine.today")
            }
            if !viewModel.upcomingItems.isEmpty {
                Section {
                    ForEach(viewModel.upcomingItems) { item in
                        row(item)
                            .onTapGesture { if editMode.isEditing { viewModel.edit(item) } }
                            .deleteDisabled(!editMode.isEditing)
                    }
                    .onDelete(perform: viewModel.deleteUpcoming)
                } header: {
                    Text("routine.specificDays")
                } footer: {
                    Text("routine.specificDays.footer")
                }
            }
        }
        .font(.appBody)
        .animation(reduceMotion ? nil : .smooth, value: viewModel.todayItems.map(\.id))
    }

    private var firstUndoableID: UUID? {
        editMode.isEditing ? nil : viewModel.todayItems.first(where: viewModel.canUndo)?.id
    }

    private var progressCard: some View {
        let progress = viewModel.progress
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("routine.progress \(progress.done) \(progress.total)")
                    .font(.appHeadline)
                    .foregroundStyle(.ink)
                    .contentTransition(.numericText())
                Spacer()
                if viewModel.totalBoxes > 0 {
                    Label("routine.boxes \(viewModel.openedBoxes) \(viewModel.totalBoxes)", systemImage: "gift.fill")
                        .font(.appCaption)
                        .foregroundStyle(Color.gift)
                }
            }
            ProgressView(value: Double(progress.done), total: Double(max(progress.total, 1)))
                .tint(.success)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .animation(reduceMotion ? nil : .smooth, value: progress.done)
    }

    private func row(_ item: RoutineItem) -> some View {
        let done = viewModel.isDone(item)
        let isBox = item.kind == .box
        return HStack(spacing: 10) {
            Image(systemName: isBox ? "gift" : "circle.fill")
                .font(isBox ? .body : .system(size: 9))
                .foregroundStyle(isBox ? Color.gift : Color.ink.opacity(0.35))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Group {
                    if isBox {
                        Text("routine.box")
                    } else {
                        Text(verbatim: item.title)
                    }
                }
                .strikethrough(done)
                .foregroundStyle(done ? Color.secondaryInk : isBox ? Color.gift : Color.ink)
                if isBox, let rewardName = viewModel.rewardName(for: item) {
                    Text(verbatim: rewardName)
                        .font(.appFootnote)
                        .foregroundStyle(Color.secondaryInk)
                }
            }
            if viewModel.isTodayOnly(item) {
                Text("routine.todayOnly")
                    .font(.appCaption)
                    .foregroundStyle(Color.gift)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.accent.opacity(0.25), in: Capsule())
            }
            Spacer()
            if let weekdays = viewModel.weekdays(for: item) {
                Text(daysText(weekdays))
                    .font(.appFootnote)
                    .foregroundStyle(Color.secondaryInk)
            }
            if editMode.isEditing {
                Image(systemName: "pencil")
                    .foregroundStyle(Color.secondaryInk)
                    .transition(.opacity)
                    .accessibilityHidden(true)
            }
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityValue(done ? Text("routine.done") : Text(""))
    }

    private func daysText(_ weekdays: [Int]) -> String {
        var calendar = Calendar.current
        calendar.locale = locale
        let formatter = ListFormatter()
        formatter.locale = locale
        return formatter.string(from: weekdays.map { calendar.weekdaySymbols[$0 - 1] }) ?? ""
    }

    private var boxRule: some View {
        ContentUnavailableView {
            Label {
                Text("routine.boxAlert.title")
                    .font(.appTitle)
                    .foregroundStyle(.ink)
            } icon: {
                Image(systemName: "gift")
                    .foregroundStyle(Color.gift)
            }
        } description: {
            Text("routine.boxAlert.message")
                .font(.appCallout)
                .foregroundStyle(Color.secondaryInk)
        } actions: {
            PrimaryButton("common.ok") { viewModel.isBoxAlertPresented = false }
                .frame(maxWidth: 280)
        }
        .presentationDetents([.height(340)])
        .presentationDragIndicator(.visible)
        .presentationBackground(.white)
    }

    private var boxPicker: some View {
        NavigationStack {
            Group {
                if viewModel.rewards.isEmpty {
                    ContentUnavailableView {
                        Label {
                            Text("routine.noGifts.title")
                                .font(.appTitle)
                                .foregroundStyle(.ink)
                        } icon: {
                            Image(systemName: "gift")
                                .foregroundStyle(Color.accent)
                        }
                    } description: {
                        Text("routine.noGifts.message")
                            .font(.appCallout)
                            .foregroundStyle(Color.secondaryInk)
                    }
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("rewards.inBox")
                                .font(.appFootnote)
                                .foregroundStyle(Color.secondaryInk)
                            VStack(spacing: 0) {
                                ForEach(viewModel.rewards) { reward in
                                    giftRow(reward)
                                    if reward.id != viewModel.rewards.last?.id {
                                        Divider()
                                            .padding(.leading, 64)
                                    }
                                }
                            }
                            .background(.white, in: .rect(cornerRadius: 16))
                            .overlay {
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(Color.cardBorder)
                            }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("routine.chooseGift")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("common.cancel", systemImage: "xmark", role: .cancel) {
                        viewModel.isBoxPickerPresented = false
                    }
                }
            }
            .tint(.ink)
        }
        .presentationDetents([.medium, .large])
        .presentationBackground(.white)
    }

    private func giftRow(_ reward: Reward) -> some View {
        Button {
            viewModel.addBox(with: reward)
        } label: {
            HStack(spacing: 12) {
                RewardIcon(kind: reward.kind)
                Text(verbatim: reward.name)
                    .font(.appBody)
                    .foregroundStyle(.ink)
                Spacer()
                Image(systemName: viewModel.editingBox?.rewardID == reward.id ? "checkmark.circle.fill" : "plus.circle.fill")
                    .font(.title3)
                    .foregroundStyle(Color.ink)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

#if DEBUG
#Preview("Routine") {
    let _ = Theme.applyAppearance()
    RoutineView(viewModel: RoutineViewModel(store: DemoData.caregiver()), onSetup: {}, onLink: {})
        .arabicPreview()
}

#Preview("Empty") {
    let _ = Theme.applyAppearance()
    RoutineView(viewModel: RoutineViewModel(store: DemoData.caregiver(empty: true)), onSetup: {}, onLink: {})
        .arabicPreview()
}
#endif
