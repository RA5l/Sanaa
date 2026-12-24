//
//  RoutineItem.swift
//  Sanaa
//
//  Created by Alanoud on 12/22/26.
//

import Foundation
import SwiftData

nonisolated enum ItemKind: String, Codable {
    case task, box
}

nonisolated enum RepeatRule: Codable, Hashable {
    case daily
    case specificDays(Set<Int>)
    case todayOnly(String)
}

@Model
final class RoutineItem {
    @Attribute(.unique) var id: UUID
    var title: String
    var categoryName: String
    var order: Int
    @Attribute(.externalStorage) var photo: Data?
    @Attribute(.externalStorage) var video: Data?
    var kind: ItemKind = ItemKind.task
    var rewardID: UUID?
    var repeatRuleData: Data?
    var isRemoved: Bool = false
    var updatedAt: Date = Date()
    var needsUpload: Bool = true

    var repeatRule: RepeatRule {
        get { repeatRuleData.flatMap { try? JSONDecoder().decode(RepeatRule.self, from: $0) } ?? .daily }
        set { repeatRuleData = try? JSONEncoder().encode(newValue) }
    }

    init(id: UUID = UUID(), title: String, categoryName: String = "", order: Int = 0,
         photo: Data? = nil, video: Data? = nil, kind: ItemKind = .task,
         rewardID: UUID? = nil, repeatRule: RepeatRule = .daily) {
        self.id = id
        self.title = title
        self.categoryName = categoryName
        self.order = order
        self.photo = photo
        self.video = video
        self.kind = kind
        self.rewardID = rewardID
        self.repeatRuleData = try? JSONEncoder().encode(repeatRule)
    }
}
