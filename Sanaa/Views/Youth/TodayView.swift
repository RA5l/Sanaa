//
//  TodayView.swift
//  Sanaa
//
//  Created by Alanoud on 12/22/26.
//

import SwiftUI
import SwiftData

struct TodayView: View {
    let container: AppContainer
    var onAllDone: () -> Void = {}
    @Query(filter: #Predicate<RoutineItem> { !$0.isRemoved }, sort: \RoutineItem.order)
    private var items: [RoutineItem]
    @Query private var completions: [Completion]
    @State private var model = TodayViewModel()

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var duration: Double { reduceMotion ? 0.2 : 0.65 }

    private var cardTransition: AnyTransition {
        guard !reduceMotion else { return .opacity }
        return .asymmetric(
            insertion: .scale(scale: 0.68, anchor: .bottom)
                .combined(with: .offset(y: 90)).combined(with: .opacity),
            removal: .scale(scale: 0.65, anchor: .top)
                .combined(with: .offset(y: -150)).combined(with: .opacity)
        )
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let today = RoutineRules.todayItems(from: items, on: context.date)
            let done = model.completedIDs(completions, on: context.date)
            let current = today.first { !done.contains($0.id) }
            VStack(spacing: 18) {
                if let current {
                    TaskProgress(items: today, current: current.id, done: done)
                    ZStack {
                        if current.kind == .box {
                            GiftView(viewModel: container.giftViewModel(for: current))
                                .id(current.id)
                                .transition(cardTransition)
                        } else {
                            YouthTaskCard(item: current, speak: { model.speak(current.title) }) {
                                model.finish(current, store: container.store)
                            }
                            .id(current.id)
                            .transition(cardTransition)
                        }
                    }
                    .allowsHitTesting(model.previousTitle == nil)
                } else {
                    DayState(isEmpty: today.isEmpty)
                        .transition(.scale(scale: 0.8).combined(with: .opacity))
                }
            }
            .task(id: current?.id) {
                guard let current, current.kind == .task else { return }
                do {
                    try await Task.sleep(for: .seconds(duration))
                    model.speak(current.title)
                } catch { return }
            }
            .animation(reduceMotion ? .easeInOut(duration: 0.2) : .smooth(duration: duration),
                       value: current?.id)
            .onChange(of: !today.isEmpty && current == nil) { _, finished in
                if finished { onAllDone() }
            }
        }
        .task(id: model.previousTitle) {
            guard model.previousTitle != nil else { return }
            do {
                // Only lock interaction while both cards animate together.
                try await Task.sleep(for: .seconds(duration))
                model.previousTitle = nil
            } catch { return }
        }
        .onDisappear { model.stop() }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .foregroundStyle(Color(.ink))
        .environment(\.layoutDirection, .rightToLeft)
    }
}

private struct TaskProgress: View {
    let items: [RoutineItem]
    let current: UUID
    let done: Set<UUID>

    var body: some View {
        let position = items.filter { done.contains($0.id) }.count + 1
        VStack(spacing: 10) {
            Text("today.progress \(position) \(items.count)").font(.appButton)
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(items) { item in
                        let completed = done.contains(item.id)
                        ZStack {
                            Circle().stroke(Color(.border))
                            if completed {
                                Circle().fill(Color(.ink))
                                Image(systemName: "checkmark").bold().foregroundStyle(Color(.accent))
                            } else if item.id == current {
                                Circle().fill(Color(.accent))
                                Text(position, format: .number).font(.appHeadline)
                            }
                        }
                        .frame(width: 34, height: 34)
                        .id(item.id)
                    }
                }.padding(1)
            }
            .scrollIndicators(.hidden)
            .defaultScrollAnchor(.center)
            .scrollPosition(id: .constant(current), anchor: .center)
            .accessibilityHidden(true)
        }
        .padding(.vertical, 10)
    }
}

private struct DayState: View {
    let isEmpty: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("celebratedDay") private var celebratedDay = ""

    private var today: String { RoutineRules.dayKey(for: .now) }
    /// The party plays once. After leaving the app, the page stays calm.
    private var isCelebrating: Bool { !isEmpty && celebratedDay != today }

    var body: some View {
        VStack(spacing: 28) {
            Spacer()
            Group {
                if isEmpty {
                    Image(systemName: "sun.max.fill")
                        .symbolEffect(.breathe)
                } else {
                    Image(systemName: "party.popper.fill")
                        .symbolEffect(.wiggle, options: .repeat(.periodic(delay: 0.8)), isActive: isCelebrating)
                }
            }
            .font(.system(size: 110))
            .foregroundStyle(Color(.accent))
            .symbolEffectsRemoved(reduceMotion)
            .accessibilityHidden(true)
            Text(LocalizedStringKey(isEmpty ? "today.empty" : "today.allDone"))
                .font(.appTitle)
                .multilineTextAlignment(.center)
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .onChange(of: scenePhase) {
            if scenePhase == .background, !isEmpty { celebratedDay = today }
        }
        .overlay {
            if isCelebrating && !reduceMotion {
                ConfettiView()
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
    }
}

private struct YouthTaskCard: View {
    let item: RoutineItem
    let speak: () -> Void
    let finish: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 12) {
                SpeakerButton(action: speak)
                Text(item.title).font(.appCardTitle).multilineTextAlignment(.center)
                    .minimumScaleFactor(0.7).lineLimit(3)
            }
            .padding(.vertical, 10)
            Group {
                if let video = item.video {
                    TaskVideoView(data: video)
                } else if let data = item.photo, let image = UIImage(data: data) {
                    Image(uiImage: image).resizable().scaledToFit()
                } else if let asset = TaskLibrary.images[item.title] {
                    Image(asset).resizable().scaledToFit()
                } else {
                    Text("today.noImage").font(.appBody)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.canvas), in: .rect(cornerRadius: 14))
            .accessibilityLabel(Text(verbatim: item.title))
            Button(action: finish) {
                HStack {
                    Text("today.done").font(.readex(42, .medium)).foregroundStyle(.white)
                    Image(systemName: "checkmark").font(.largeTitle.bold()).foregroundStyle(Color(.accent))
                }
                .frame(maxWidth: .infinity, minHeight: 78)
                .background(Color(.ink), in: .rect(cornerRadius: 30))
            }
            .padding(.horizontal, 8)
        }
        .buttonStyle(.plain)
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.brandPrimary), in: .rect(cornerRadius: 34))
    }
}

#if DEBUG
#Preview {
    let store = DemoData.caregiver()
    TodayView(container: AppContainer(store: store)).modelContainer(store.container)
}
#endif
