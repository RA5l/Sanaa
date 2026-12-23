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
        let all = store.routineItems().sorted { $0.order < $1.order }
        todayItems = RoutineRules.todayItems(from: all, on: date)
        let todayIDs = Set(todayItems.map(\.id))
        upcomingItems = all.filter { item in
            guard case .specificDays = item.repeatRule else { return false }
            return !todayIDs.contains(item.id)
        }
        completions = store.completions(on: RoutineRules.dayKey(for: date))
        rewards = store.rewards()
    }

    func isDone(_ item: RoutineItem) -> Bool {
        completions.contains { $0.itemID == item.id }
    }

    func isTodayOnly(_ item: RoutineItem) -> Bool {
        if case .todayOnly = item.repeatRule { return true }
        return false
    }

    func taskName(for item: RoutineItem) -> String {
        if let templateID = item.templateID {
            return TaskLibrary.template(id: templateID)?.name ?? templateID
        }
        return item.name ?? ""
    }

    func rewardName(for item: RoutineItem) -> String? {
        rewards.first { $0.id == item.rewardID }?.name
    }

    func categoryID(for item: RoutineItem) -> String? {
        if let templateID = item.templateID {
            return TaskLibrary.template(id: templateID)?.category
        }
        return item.category
    }

    func weekdays(for item: RoutineItem) -> [Int]? {
        guard case .specificDays(let days) = item.repeatRule else { return nil }
        let first = Calendar.current.firstWeekday
        return days.sorted { ($0 - first + 7) % 7 < ($1 - first + 7) % 7 }
    }

    func requestBox() {
        guard RoutineRules.canAddBox(to: todayItems) else {
            isBoxAlertPresented = true
            return
        }
        isBoxPickerPresented = true
    }

    func addBox(with reward: Reward) {
        store.addBox(rewardID: reward.id)
        isBoxPickerPresented = false
        load()
        addedBoxID = todayItems.last { $0.kind == .box }?.id
    }

    func moveToday(from source: IndexSet, to destination: Int) {
        guard let from = source.first else { return }
        let item = todayItems[from]
        guard RoutineRules.canMove(item, to: destination, in: todayItems, completions: completions) else { return }
        var reordered = todayItems
        reordered.remove(at: from)
        let index = destination > from ? destination - 1 : destination
        reordered.insert(item, at: index)
        let before = index > 0 ? reordered[index - 1].order : nil
        let after = index < reordered.count - 1 ? reordered[index + 1].order : nil
        store.move(item, to: RoutineRules.order(between: before, and: after))
        load()
    }

    func deleteToday(at offsets: IndexSet) {
        offsets.map { todayItems[$0] }.forEach { store.delete($0) }
        load()
    }

    func deleteUpcoming(at offsets: IndexSet) {
        offsets.map { upcomingItems[$0] }.forEach { store.delete($0) }
        load()
    }
}
