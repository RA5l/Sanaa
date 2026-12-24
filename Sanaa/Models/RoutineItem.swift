//
//  RoutineItem.swift
//  Sanaa
//
//  Created by Alanoud on 12/22/26.
//

import Foundation
import SwiftData

/// One task in the routine.
@Model
final class RoutineItem {
    @Attribute(.unique) var id: UUID
    var title: String
    var categoryName: String
    var order: Int
    @Attribute(.externalStorage) var photo: Data?
    @Attribute(.externalStorage) var video: Data?     // up to 15 seconds
    var isRemoved: Bool = false     // we hide instead of delete, so it syncs
    var updatedAt: Date = Date()
    var needsUpload: Bool = true    // not in iCloud yet

    init(id: UUID = UUID(), title: String, categoryName: String = "مهام خاصة",
         order: Int = 0, photo: Data? = nil, video: Data? = nil) {
        self.id = id
        self.title = title
        self.categoryName = categoryName
        self.order = order
        self.photo = photo
        self.video = video
    }
}
