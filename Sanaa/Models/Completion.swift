//
//  Completion.swift
//  Sanaa
//
//  Created by Alanoud on 12/22/26.
//

import Foundation
import SwiftData

/// "This task was done on this day." A new day starts unchecked.
@Model
final class Completion {
    @Attribute(.unique) var id: String
    var itemID: UUID
    var date: Date
    var needsUpload: Bool = true

    init(itemID: UUID, date: Date = Date()) {
        self.id = Completion.makeID(itemID: itemID, date: date)
        self.itemID = itemID
        self.date = date
    }

    static func makeID(itemID: UUID, date: Date) -> String {
        let day = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
        return "done-\(itemID.uuidString)-\(day.year!)-\(day.month!)-\(day.day!)"
    }
}
