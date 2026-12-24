//
//  TodayView.swift
//  Sanaa
//
//  Created by Alanoud on 12/22/26.
//

import SwiftUI
import SwiftData

struct TodayView: View {
    var store: DataStore = .shared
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
            let done = model.completedIDs(completions, on: context.date)
            let current = items.first { !done.contains($0.id) }
            VStack(spacing: 18) {
                if let current {
                    TaskProgress(items: items, current: current.id, done: done)
                    ZStack {
                        YouthTaskCard(item: current, speak: { model.speak(current.title) }) {
                            model.finish(current, store: store)
                        }
                        .id(current.id)
                        .transition(cardTransition)
                    }
                    .allowsHitTesting(model.previousTitle == nil)
                } else {
                    Spacer()
                    Text(items.isEmpty ? "لا توجد مهام اليوم" : "أحسنت! خلصت مهام اليوم")
                        .font(.appTitle).multilineTextAlignment(.center)
                    Spacer()
                }
            }
            .animation(reduceMotion ? .easeInOut(duration: 0.2) : .smooth(duration: duration),
                       value: current?.id)
            .onChange(of: !items.isEmpty && current == nil) { _, finished in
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

    private func number(_ value: Int) -> String {
        value.formatted(.number.locale(Locale(identifier: "ar-SA-u-nu-arab")))
    }

    var body: some View {
        let position = items.filter { done.contains($0.id) }.count + 1
        VStack(spacing: 10) {
            Text("المهمة \(number(position)) من \(number(items.count))").font(.appButton)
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
                                Text(number(position)).font(.appHeadline)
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

private struct YouthTaskCard: View {
    let item: RoutineItem
    let speak: () -> Void
    let finish: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 12) {
                Button(action: speak) {
                    Image(systemName: "speaker.wave.3.fill").font(.largeTitle)
                        .frame(minWidth: 48, minHeight: 48)
                }
                .accessibilityLabel("اسمع اسم المهمة")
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
                    Text("الصورة غير متوفرة").font(.appBody)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.canvas), in: .rect(cornerRadius: 14))
            .accessibilityLabel(item.title)
            Button(action: finish) {
                HStack {
                    Text("خلصت").font(.readex(42, .medium)).foregroundStyle(.white)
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
    let store = DemoData.today()
    TodayView(store: store).modelContainer(store.container)
}
#endif
