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
    var covers: [String: Data] = [:]
    var customPhotos: [String: [String: Data]] = [:]
    private var customVideos: [String: [String: Data]] = [:]
    var error: String?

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

    func removeCategory(_ category: String) {
        guard isCustom(category) else { return }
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

    func addCustom(_ name: String, photo: Data, video: Data? = nil) {
        if let category {
            guard !titles.contains(name) else {
                error = "categories.error.taskExists"
                return
            }
            customPhotos[category, default: [:]][name] = photo
            if let video { customVideos[category, default: [:]][name] = video }
            selection.append(name)
        } else {
            guard !categories.contains(name) else {
                error = "categories.error.categoryExists"
                return
            }
            covers[name] = photo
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
