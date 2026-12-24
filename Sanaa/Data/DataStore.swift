//
//  DataStore.swift
//  Sanaa
//
//  Created by Alanoud on 12/22/26.
//

import Foundation
import SwiftData

/// The only place that saves and reads data on the phone.
final class DataStore {
    static let shared = DataStore(inMemory: false)

    let container: ModelContainer
    var context: ModelContext { container.mainContext }

    private let inMemory: Bool

    init(inMemory: Bool) {
        self.inMemory = inMemory
        do {
            // .none: CloudSyncService does the syncing, not SwiftData.
            // Team: add your models (like Reward.self) to this list.
            container = try ModelContainer(
                for: RoutineItem.self, Completion.self,
                configurations: ModelConfiguration(isStoredInMemoryOnly: inMemory, cloudKitDatabase: .none))
        } catch {
            fatalError("Could not open the database: \(error)")
        }
    }

    func items() -> [RoutineItem] {
        (try? context.fetch(FetchDescriptor<RoutineItem>(sortBy: [SortDescriptor(\.order)]))) ?? []
    }

    func completions() -> [Completion] {
        (try? context.fetch(FetchDescriptor<Completion>())) ?? []
    }

    func addTask(title: String, photo: Data?, video: Data? = nil, categoryName: String = "مهام خاصة") {
        let order = (items().map(\.order).max() ?? 0) + 1
        context.insert(RoutineItem(title: title, categoryName: categoryName, order: order, photo: photo, video: video))
        saveAndSync()
    }

    func removeTask(_ item: RoutineItem) {
        item.isRemoved = true
        item.updatedAt = Date()
        item.needsUpload = true
        saveAndSync()
    }

    func markDone(_ item: RoutineItem) {
        context.insert(Completion(itemID: item.id))
        saveAndSync()
    }

    private func saveAndSync() {
        do { try context.save() } catch { print("Saving failed: \(error)") }
        guard !inMemory else { return }
        Task { await CloudSyncService.shared.sync() }
    }
}
