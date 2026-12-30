//
//  DataStore.swift
//  Sanaa
//
//  Created by Alanoud on 12/22/26.
//

import Foundation
import SwiftData

final class DataStore {
    static let shared = DataStore(inMemory: false)

    let container: ModelContainer
    var context: ModelContext { container.mainContext }

    private let inMemory: Bool

    init(inMemory: Bool) {
        self.inMemory = inMemory
        do {
            // .none: CloudSyncService does the syncing, not SwiftData.
            container = try ModelContainer(
                for: RoutineItem.self, Completion.self, Reward.self, CustomCategory.self, CustomTask.self,
                configurations: ModelConfiguration(isStoredInMemoryOnly: inMemory, cloudKitDatabase: .none))
        } catch {
            fatalError("Could not open the database: \(error)")
        }
    }

    // MARK: - Routine

    func items() -> [RoutineItem] {
        (try? context.fetch(FetchDescriptor<RoutineItem>(sortBy: [SortDescriptor(\.order)]))) ?? []
    }

    private var nextOrder: Int {
        (items().map(\.order).max() ?? 0) + 1
    }

    func addTask(title: String, photo: Data?, video: Data? = nil, categoryName: String = "مهام خاصة",
                 repeatRule: RepeatRule = .daily) {
        context.insert(RoutineItem(title: title, categoryName: categoryName, order: nextOrder,
                                   photo: photo, video: video, repeatRule: repeatRule))
        saveAndSync()
    }

    func addBox(rewardID: UUID) {
        context.insert(RoutineItem(title: "", order: nextOrder, kind: .box, rewardID: rewardID))
        saveAndSync()
    }

    func reorder(_ items: [RoutineItem]) {
        for (index, item) in items.enumerated() where item.order != index {
            item.order = index
            item.updatedAt = Date()
            item.needsUpload = true
        }
        saveAndSync()
    }

    func updateRepeat(_ item: RoutineItem, repeatRule: RepeatRule) {
        item.repeatRule = repeatRule
        touch(item)
    }

    func updateBox(_ item: RoutineItem, rewardID: UUID) {
        item.rewardID = rewardID
        touch(item)
    }

    private func touch(_ item: RoutineItem) {
        item.updatedAt = Date()
        item.needsUpload = true
        saveAndSync()
    }

    func removeTask(_ item: RoutineItem) {
        item.isRemoved = true
        item.updatedAt = Date()
        item.needsUpload = true
        saveAndSync()
    }

    // MARK: - Completions

    func completions() -> [Completion] {
        (try? context.fetch(FetchDescriptor<Completion>())) ?? []
    }

    func completions(on date: Date) -> [Completion] {
        completions().filter { Calendar.current.isDate($0.date, inSameDayAs: date) }
    }

    func markDone(_ item: RoutineItem, rewardID: UUID? = nil) {
        context.insert(Completion(itemID: item.id, rewardID: rewardID))
        saveAndSync()
    }

    /// Gives a finished task back to the journey owner, for when "done" was tapped by mistake.
    func undoCompletion(of item: RoutineItem, on date: Date = Date()) {
        let matches = completions(on: date).filter { $0.itemID == item.id }
        guard !matches.isEmpty else { return }
        for completion in matches {
            CloudSyncService.shared.deleteLater(completion.id)
            context.delete(completion)
        }
        saveAndSync()
    }

    // MARK: - Rewards

    func allRewards() -> [Reward] {
        (try? context.fetch(FetchDescriptor<Reward>(sortBy: [SortDescriptor(\.createdAt)]))) ?? []
    }

    func rewards() -> [Reward] {
        allRewards().filter { !$0.isRemoved }
    }

    func addReward(kind: RewardKind, name: String, media: Data) {
        context.insert(Reward(kind: kind, name: name, media: media))
        saveAndSync()
    }

    func updateReward(_ reward: Reward, kind: RewardKind, name: String, media: Data) {
        reward.kind = kind
        reward.name = name
        reward.media = media
        reward.updatedAt = Date()
        reward.needsUpload = true
        saveAndSync()
    }

    func removeReward(_ reward: Reward) {
        reward.isRemoved = true
        reward.updatedAt = Date()
        reward.needsUpload = true
        saveAndSync()
    }

    // MARK: - Custom categories and tasks (stay on the caregiver's phone)

    func customCategories() -> [CustomCategory] {
        (try? context.fetch(FetchDescriptor<CustomCategory>(sortBy: [SortDescriptor(\.createdAt)]))) ?? []
    }

    func customTasks() -> [CustomTask] {
        (try? context.fetch(FetchDescriptor<CustomTask>(sortBy: [SortDescriptor(\.createdAt)]))) ?? []
    }

    func addCustomCategory(name: String, photo: Data) {
        context.insert(CustomCategory(name: name, photo: photo))
        save()
    }

    func addCustomTask(category: String, title: String, photo: Data, video: Data?) {
        context.insert(CustomTask(category: category, title: title, photo: photo, video: video))
        save()
    }

    func removeCustomCategory(named name: String) {
        customCategories().filter { $0.name == name }.forEach { context.delete($0) }
        customTasks().filter { $0.category == name }.forEach { context.delete($0) }
        save()
    }

    /// Used on the journey owner's phone after the caregiver unlinks it.
    func removeSyncedData() {
        try? context.delete(model: RoutineItem.self)
        try? context.delete(model: Completion.self)
        try? context.delete(model: Reward.self)
        save()
    }

    private func save() {
        do { try context.save() } catch { print("Saving failed: \(error)") }
    }

    private func saveAndSync() {
        do { try context.save() } catch { print("Saving failed: \(error)") }
        guard !inMemory else { return }
        Task { await CloudSyncService.shared.sync() }
    }
}
