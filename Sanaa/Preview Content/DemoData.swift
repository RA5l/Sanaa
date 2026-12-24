//
//  DemoData.swift
//  Sanaa
//
//  Created by Alanoud on 12/22/26.
//

import Foundation
import SwiftData

#if DEBUG
enum DemoData {
    static func today() -> DataStore {
        let store = DataStore(inMemory: true)
        let titles = ["شرب الماء", "ممارسة الرياضة", "غسل الفناجيل", "أداء الصلاة"]
        for (index, title) in titles.enumerated() {
            let category = TaskLibrary.categories.first { TaskLibrary.titles[$0]?.contains(title) == true }
            let item = RoutineItem(title: title, categoryName: category ?? "", order: index)
            store.context.insert(item)
            if index < 2 { store.context.insert(Completion(itemID: item.id)) }
        }
        return store
    }

    static func caregiver(empty: Bool = false) -> DataStore {
        let store = DataStore(inMemory: true)
        guard !empty else { return store }
        let voice = Reward(kind: .voice, name: "Message from dad", media: Data([0]))
        let video = Reward(kind: .video, name: "Video from mom", media: Data([0]))
        let photo = Reward(kind: .photo, name: "Restaurant photo", media: Data([0]))
        [video, voice, photo].forEach { store.context.insert($0) }
        let categories = TaskLibrary.categories
        func task(_ category: Int, _ index: Int, order: Int, repeatRule: RepeatRule = .daily) -> RoutineItem {
            let name = categories[category]
            return RoutineItem(title: TaskLibrary.titles[name]?[index] ?? "", categoryName: name,
                               order: order, repeatRule: repeatRule)
        }
        let weekday = Calendar.current.component(.weekday, from: .now)
        let items = [
            task(2, 3, order: 1),
            task(4, 8, order: 2),
            task(1, 7, order: 3),
            RoutineItem(title: "", order: 4, kind: .box, rewardID: voice.id),
            task(0, 5, order: 5, repeatRule: .todayOnly(RoutineRules.dayKey(for: .now))),
            task(1, 9, order: 6),
            task(5, 2, order: 7, repeatRule: .specificDays([weekday % 7 + 1])),
            RoutineItem(title: "", order: 8, kind: .box, rewardID: video.id)
        ]
        items.forEach { store.context.insert($0) }
        store.context.insert(Completion(itemID: items[0].id))
        store.context.insert(Completion(itemID: items[1].id))
        return store
    }
}
#endif
