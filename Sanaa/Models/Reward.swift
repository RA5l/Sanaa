//
//  Reward.swift
//  Sanaa
//
//  Created by Alanoud on 12/22/26.
//

import Foundation
import SwiftData

nonisolated enum RewardKind: String, Codable {
    case voice, photo, video
}

@Model
final class Reward {
    @Attribute(.unique) var id: UUID
    var kind: RewardKind
    var name: String
    @Attribute(.externalStorage) var media: Data?
    var createdAt: Date = Date()
    var isRemoved: Bool = false
    var updatedAt: Date = Date()
    var needsUpload: Bool = true

    init(id: UUID = UUID(), kind: RewardKind, name: String, media: Data?) {
        self.id = id
        self.kind = kind
        self.name = name
        self.media = media
    }
}
