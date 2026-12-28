//
//  CategoriesViewModel.swift
//  Sanaa
//
//  Created by Alanoud on 12/22/26.
//

import Foundation
import UIKit
import Observation

@MainActor
@Observable
final class CategoriesViewModel {
    var category: String?
    var selection: [String] = []
    var queue: [String] = []
    private(set) var queueTotal = 0
    var covers: [String: Data] = [:]
    var customPhotos: [String: [String: Data]] = [:]
    private var customVideos: [String: [String: Data]] = [:]
    var error: String?

    func load(from store: DataStore) {
        covers = Dictionary(store.customCategories().map { ($0.name, $0.photo ?? Data()) }, uniquingKeysWith: { first, _ in first })
        customPhotos = [:]
        customVideos = [:]
        for task in store.customTasks() {
            customPhotos[task.category, default: [:]][task.title] = task.photo ?? Data()
            if let video = task.video { customVideos[task.category, default: [:]][task.title] = video }
        }
    }

    var categories: [String] {
        TaskLibrary.categories + covers.keys.sorted()
    }

    var titles: [String] {
        guard let category else { return [] }
        return (TaskLibrary.titles[category] ?? []) + (customPhotos[category] ?? [:]).keys.sorted()
    }

    func isCustom(_ category: String) -> Bool {
        covers[category] != nil
    }

    func removeCategory(_ category: String, in store: DataStore) {
        guard isCustom(category) else { return }
        store.removeCustomCategory(named: category)
        covers[category] = nil
        customPhotos[category] = nil
        customVideos[category] = nil
    }

    func toggle(_ title: String) {
        if selection.contains(title) {
            selection.removeAll { $0 == title }
        } else {
            selection.append(title)
        }
    }

    func addCustom(_ name: String, photo: Data, video: Data? = nil, in store: DataStore) {
        if let category {
            guard !titles.contains(name) else {
                error = "categories.error.taskExists"
                return
            }
            customPhotos[category, default: [:]][name] = photo
            if let video { customVideos[category, default: [:]][name] = video }
            store.addCustomTask(category: category, title: name, photo: photo, video: video)
            selection.append(name)
        } else {
            guard !categories.contains(name) else {
                error = "categories.error.categoryExists"
                return
            }
            covers[name] = photo
            store.addCustomCategory(name: name, photo: photo)
        }
    }

    func image(for title: String) -> UIImage? {
        if let category, let data = customPhotos[category]?[title] {
            return UIImage(data: data)
        }
        guard let asset = TaskLibrary.images[title] else { return nil }
        return UIImage(named: asset)
    }

    func video(for title: String) -> Data? {
        guard let category else { return nil }
        return customVideos[category]?[title]
    }

    func startConfiguring() {
        queue = selection
        queueTotal = selection.count
    }

    /// Which chosen task is open now, counted from 1.
    var step: (current: Int, total: Int)? {
        guard queueTotal > 1, !queue.isEmpty else { return nil }
        return (queueTotal - queue.count + 1, queueTotal)
    }

    func saveCurrent(in store: DataStore, repeatRule: RepeatRule) {
        guard let category, let title = queue.first,
              let photo = customPhotos[category]?[title] ?? image(for: title)?.pngData() else {
            error = "categories.error.image"
            return
        }
        store.addTask(title: title, photo: photo, video: video(for: title), categoryName: category, repeatRule: repeatRule)
        selection.removeAll { $0 == title }
        queue.removeFirst()
    }
}
