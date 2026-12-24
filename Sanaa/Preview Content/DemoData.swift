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
}
#endif
