//
//  CustomContent.swift
//  Sanaa
//
//  Created by Alanoud on 12/27/26.
//

import Foundation
import SwiftData

@Model
final class CustomCategory {
    @Attribute(.unique) var name: String
    @Attribute(.externalStorage) var photo: Data?
    var createdAt: Date = Date()

    init(name: String, photo: Data?) {
        self.name = name
        self.photo = photo
    }
}

@Model
final class CustomTask {
    @Attribute(.unique) var id: UUID
    var category: String
    var title: String
    @Attribute(.externalStorage) var photo: Data?
    @Attribute(.externalStorage) var video: Data?
    var createdAt: Date = Date()

    init(id: UUID = UUID(), category: String, title: String, photo: Data?, video: Data?) {
        self.id = id
        self.category = category
        self.title = title
        self.photo = photo
        self.video = video
    }
}
