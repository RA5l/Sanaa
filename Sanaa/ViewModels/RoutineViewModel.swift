//
//  RoutineViewModel.swift
//  Sanaa
//
//  Created by Raseel on 12/22/26.
//

import Foundation
import Observation

@Observable
@MainActor
final class RoutineViewModel {
    private let store: DataStore
    private let now: () -> Date
    private var completions: [Completion] = []

    private(set) var todayItems: [RoutineItem] = []
    private(set) var upcomingItems: [RoutineItem] = []
    private(set) var rewards: [Reward] = []
    private(set) var addedBoxID: UUID?
    var isBoxPickerPresented = false
    var isBoxAlertPresented = false
    var editingTask: RoutineItem?
    private(set) var editingBox: RoutineItem?

    init(store: DataStore, now: @escaping () -> Date = { Date() }) {
        self.store = store
        self.now = now
    }

    var isEmpty: Bool {
        todayItems.isEmpty && upcomingItems.isEmpty
    }

    var progress: (done: Int, total: Int) {
        RoutineRules.progress(of: todayItems, completions: completions)
    }

    var totalBoxes: Int {
        todayItems.filter { $0.kind == .box }.count
    }

    var openedBoxes: Int {
        todayItems.filter { $0.kind == .box && isDone($0) }.count
    }

    func load() {
        let date = now()
        let all = activeItems()
        todayItems = RoutineRules.todayItems(from: all, on: date)
        let todayIDs = Set(todayItems.map(\.id))
        upcomingItems = all.filter { item in
            guard case .specificDays = item.repeatRule else { return false }
            return !todayIDs.contains(item.id)
        }
        completions = store.completions(on: date)
        rewards = store.rewards()
    }

    func isDone(_ item: RoutineItem) -> Bool {
        completions.contains { $0.itemID == item.id }
    }

    func canUndo(_ item: RoutineItem) -> Bool {
        item.kind == .task && isDone(item)
    }

    var hasUndoableTasks: Bool {
        todayItems.contains(where: canUndo)
    }

    func undo(_ item: RoutineItem) {
        for completion in completions where completion.itemID == item.id {
            NotificationService.shared.forget(completion.id)
        }
        store.undoCompletion(of: item, on: now())
        load()
    }

    func isTodayOnly(_ item: RoutineItem) -> Bool {
        if case .todayOnly = item.repeatRule { return true }
        return false
    }

    func rewardName(for item: RoutineItem) -> String? {
        rewards.first { $0.id == item.rewardID }?.name
    }

    func weekdays(for item: RoutineItem) -> [Int]? {
        guard case .specificDays(let days) = item.repeatRule else { return nil }
        let first = Calendar.current.firstWeekday
        return days.sorted { ($0 - first + 7) % 7 < ($1 - first + 7) % 7 }
    }

    func edit(_ item: RoutineItem) {
        if item.kind == .box {
            editingBox = item
            isBoxPickerPresented = true
        } else {
            editingTask = item
        }
    }

    func updateRepeat(_ repeatRule: RepeatRule) {
        guard let editingTask else { return }
        store.updateRepeat(editingTask, repeatRule: repeatRule)
        self.editingTask = nil
        load()
    }

    func finishBoxPicking() {
        editingBox = nil
    }

    func requestBox() {
        guard RoutineRules.canAddBox(to: todayItems) else {
            isBoxAlertPresented = true
            return
        }
        isBoxPickerPresented = true
    }

    func addBox(with reward: Reward) {
        isBoxPickerPresented = false
        if let editingBox {
            store.updateBox(editingBox, rewardID: reward.id)
            self.editingBox = nil
            load()
            return
        }
        store.addBox(rewardID: reward.id)
        load()
        addedBoxID = todayItems.last { $0.kind == .box }?.id
    }

    func moveToday(from source: IndexSet, to destination: Int) {
        guard let from = source.first else { return }
        let index = destination > from ? destination - 1 : destination
        guard RoutineRules.canMove(to: index, in: todayItems, completions: completions) else { return }
        let item = todayItems[from]
        var today = todayItems
        today.remove(at: from)
        today.insert(item, at: index)
        var all = activeItems()
        all.removeAll { $0.id == item.id }
        if index + 1 < today.count, let next = all.firstIndex(where: { $0.id == today[index + 1].id }) {
            all.insert(item, at: next)
        } else if index > 0, let previous = all.firstIndex(where: { $0.id == today[index - 1].id }) {
            all.insert(item, at: previous + 1)
        } else {
            all.append(item)
        }
        store.reorder(all)
        load()
    }

    func deleteToday(at offsets: IndexSet) {
        offsets.map { todayItems[$0] }.forEach { store.removeTask($0) }
        load()
    }

    func deleteUpcoming(at offsets: IndexSet) {
        offsets.map { upcomingItems[$0] }.forEach { store.removeTask($0) }
        load()
    }

    private func activeItems() -> [RoutineItem] {
        store.items().filter { !$0.isRemoved }
    }
}
