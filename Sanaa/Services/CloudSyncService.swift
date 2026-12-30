//
//  CloudSyncService.swift
//  Sanaa
//
//  Created by Nada on 12/22/26.
//

import CloudKit
import Foundation
import SwiftData

/// Sends local changes to iCloud, then brings the other phone's changes.
final class CloudSyncService {
    static let shared = CloudSyncService()

    private var token: CKServerChangeToken?   // "where we stopped last time"
    private var tokenZone: CKRecordZone.ID?
    private var isSyncing = false
    private var syncAgain = false
    private var newCompletions: [Completion] = []
    private var newItems: [RoutineItem] = []
    private var isZoneReady = false

    private var store: DataStore { DataStore.shared }
    private var share: CloudShareService { CloudShareService.shared }

    private let deletionsKey = "pendingDeletions"
    private var pendingDeletions: [String] {
        get { UserDefaults.standard.stringArray(forKey: deletionsKey) ?? [] }
        set { UserDefaults.standard.set(newValue, forKey: deletionsKey) }
    }

    /// Removes the record from iCloud on the next sync.
    func deleteLater(_ recordName: String) {
        if !pendingDeletions.contains(recordName) { pendingDeletions.append(recordName) }
    }

    func sync() async {
        if isSyncing { syncAgain = true; return }
        isSyncing = true
        defer { isSyncing = false }

        repeat {
            syncAgain = false
            do {
                guard let (database, zone) = try await location() else { return }
                await ensureSubscriptions(in: database, zone: zone)
                try await upload(to: database, zone: zone)
                try await download(from: database, zone: zone)
            } catch {
                // No internet is fine: needsUpload stays true and we retry later.
                print("Sync failed: \(error)")
            }
        } while syncAgain
    }

    /// Caregiver owns the zone. Learner sees it in the "shared" database.
    private func location() async throws -> (CKDatabase, CKRecordZone.ID)? {
        switch UserDefaults.standard.string(forKey: "userRole") {
        case "caregiver":
            let database = share.container.privateCloudDatabase
            if !isZoneReady {
                _ = try await database.modifyRecordZones(saving: [CKRecordZone(zoneID: share.zoneID)], deleting: [])
                isZoneReady = true
            }
            return (database, share.zoneID)
        case "learner":
            let database = share.container.sharedCloudDatabase
            let zones = try await database.allRecordZones()
            let zone = zones.first(where: { $0.zoneID.zoneName == share.zoneID.zoneName })
            let wasLinked = UserDefaults.standard.bool(forKey: "isLinked")
            UserDefaults.standard.set(zone != nil, forKey: "isLinked")
            guard let zone else {
                // The caregiver unlinked this phone: clear its copy so a new link starts fresh.
                if wasLinked {
                    UserDefaults.standard.set(false, forKey: "hasLocalCopy")
                    store.removeSyncedData()
                    token = nil
                    tokenZone = nil
                }
                return nil
            }
            return (database, zone.zoneID)
        default:
            return nil
        }
    }

    /// A silent push wakes the other phone so it syncs right away.
    private func ensureSubscriptions(in database: CKDatabase, zone: CKRecordZone.ID) async {
        guard let role = UserDefaults.standard.string(forKey: "userRole") else { return }
        let key = "subscriptions.v3.\(role).\(zone.ownerName)"
        guard !UserDefaults.standard.bool(forKey: key) else { return }

        let silent = CKSubscription.NotificationInfo()
        silent.shouldSendContentAvailable = true
        let changes = CKDatabaseSubscription(subscriptionID: "\(role)-changes")
        changes.notificationInfo = silent
        let subscriptions: [CKSubscription] = [changes]

        do {
            let result = try await database.modifySubscriptions(
                saving: subscriptions, deleting: ["task-done", "box-opened", "completion-alert"])
            var allSaved = true
            for (id, outcome) in result.saveResults {
                if case .failure(let error) = outcome {
                    allSaved = false
                    print("Subscription \(id) failed: \(error)")
                }
            }
            if allSaved { UserDefaults.standard.set(true, forKey: key) }
        } catch {
            print("Saving subscriptions failed: \(error)")
        }
    }

    private func upload(to database: CKDatabase, zone: CKRecordZone.ID) async throws {
        var records: [CKRecord] = []
        var whenSent: [String: Date] = [:]
        let items = store.items().filter(\.needsUpload)
        let done = store.completions().filter(\.needsUpload)
        let rewards = store.allRewards().filter(\.needsUpload)
        let defaults = UserDefaults.standard
        let sendsSettings = defaults.string(forKey: "userRole") == "caregiver"
            && defaults.bool(forKey: NotificationService.Keys.settingsNeedUpload)

        // Photos and videos are sent as files. Delete them when we finish.
        var temporaryFiles: [URL] = []
        defer { temporaryFiles.forEach { try? FileManager.default.removeItem(at: $0) } }

        for item in items {
            let name = item.id.uuidString
            let record = CKRecord(recordType: "RoutineItem", recordID: .init(recordName: name, zoneID: zone))
            record["title"] = item.title
            record["categoryName"] = item.categoryName
            record["order"] = item.order
            record["isRemoved"] = item.isRemoved ? 1 : 0
            record["kind"] = item.kind.rawValue
            record["rewardID"] = item.rewardID?.uuidString
            record["repeatRule"] = try? JSONEncoder().encode(item.repeatRule)
            if let photo = item.photo {
                let file = FileManager.default.temporaryDirectory.appendingPathComponent(name)
                try photo.write(to: file)
                temporaryFiles.append(file)
                record["photo"] = CKAsset(fileURL: file)
            }
            if let video = item.video {
                let file = FileManager.default.temporaryDirectory.appendingPathComponent(name + ".mp4")
                try video.write(to: file)
                temporaryFiles.append(file)
                record["video"] = CKAsset(fileURL: file)
            }
            whenSent[name] = item.updatedAt
            records.append(record)
        }
        for completion in done {
            let record = CKRecord(recordType: "Completion", recordID: .init(recordName: completion.id, zoneID: zone))
            record["itemID"] = completion.itemID.uuidString
            record["date"] = completion.date
            record["rewardID"] = completion.rewardID?.uuidString
            records.append(record)
        }
        if sendsSettings {
            let record = CKRecord(recordType: "FamilySettings", recordID: .init(recordName: "settings", zoneID: zone))
            record["learnerName"] = defaults.string(forKey: "learnerName")
            record["reminderEnabled"] = defaults.bool(forKey: NotificationService.Keys.reminderEnabled) ? 1 : 0
            record["reminderMinutes"] = NotificationService.shared.reminderMinutes
            records.append(record)
        }
        for reward in rewards {
            let name = reward.id.uuidString
            let record = CKRecord(recordType: "Reward", recordID: .init(recordName: name, zoneID: zone))
            record["name"] = reward.name
            record["kind"] = reward.kind.rawValue
            record["isRemoved"] = reward.isRemoved ? 1 : 0
            if let media = reward.media {
                let file = FileManager.default.temporaryDirectory.appendingPathComponent(name + ".reward")
                try media.write(to: file)
                temporaryFiles.append(file)
                record["media"] = CKAsset(fileURL: file)
            }
            whenSent[name] = reward.updatedAt
            records.append(record)
        }

        // CloudKit accepts a limited number at once, so send in groups.
        for start in stride(from: 0, to: records.count, by: 200) {
            let group = Array(records[start..<min(start + 200, records.count)])
            let result = try await database.modifyRecords(
                saving: group, deleting: [], savePolicy: .changedKeys, atomically: false)

            for (id, outcome) in result.saveResults {
                guard case .success = outcome else { continue }
                if let item = items.first(where: { $0.id.uuidString == id.recordName }),
                   item.updatedAt == whenSent[id.recordName] {
                    item.needsUpload = false
                }
                done.first { $0.id == id.recordName }?.needsUpload = false
                if id.recordName == "settings" {
                    defaults.set(false, forKey: NotificationService.Keys.settingsNeedUpload)
                }
                if let reward = rewards.first(where: { $0.id.uuidString == id.recordName }),
                   reward.updatedAt == whenSent[id.recordName] {
                    reward.needsUpload = false
                }
            }
        }

        let deletions = pendingDeletions
        if !deletions.isEmpty {
            let result = try await database.modifyRecords(
                saving: [], deleting: deletions.map { CKRecord.ID(recordName: $0, zoneID: zone) },
                savePolicy: .changedKeys, atomically: false)
            var finished: Set<String> = []
            for (id, outcome) in result.deleteResults {
                switch outcome {
                case .success:
                    finished.insert(id.recordName)
                case .failure(let error as CKError) where error.code == .unknownItem:
                    finished.insert(id.recordName)
                case .failure(let error):
                    print("Deleting \(id.recordName) failed: \(error)")
                }
            }
            pendingDeletions = pendingDeletions.filter { !finished.contains($0) }
        }
        try store.context.save()
    }

    private func download(from database: CKDatabase, zone: CKRecordZone.ID) async throws {
        if tokenZone != zone { token = nil; tokenZone = zone }
        var more = true
        var received = false
        newCompletions = []
        newItems = []
        let hasLocalCopy = UserDefaults.standard.bool(forKey: "hasLocalCopy")
        defer {
            UserDefaults.standard.set(true, forKey: "hasLocalCopy")
            print("Sync received \(newItems.count) new tasks, \(newCompletions.count) new completions")
            if received { NotificationCenter.default.post(name: .sanaaDidSync, object: nil) }
            switch UserDefaults.standard.string(forKey: "userRole") {
            case "caregiver": NotificationService.shared.announceCompletions(newCompletions)
            case "learner" where hasLocalCopy: NotificationService.shared.announceNewTasks(newItems)
            default: break
            }
        }
        while more {
            let changes = try await database.recordZoneChanges(inZoneWith: zone, since: token)
            if !changes.modificationResultsByID.isEmpty || !changes.deletions.isEmpty { received = true }
            for (_, result) in changes.modificationResultsByID {
                apply(try result.get().record)
            }
            for deletion in changes.deletions where deletion.recordType == "Completion" {
                removeCompletion(named: deletion.recordID.recordName)
            }
            try store.context.save()
            token = changes.changeToken
            more = changes.moreComing
        }
    }

    /// Only changes from the last hour are announced, so a fresh install stays quiet.
    private func isRecent(_ record: CKRecord) -> Bool {
        (record.creationDate ?? .now).timeIntervalSinceNow > -3600
    }

    /// The caregiver gave a task back, so it shows again on the journey owner's phone.
    private func removeCompletion(named id: String) {
        guard let completion = store.completions().first(where: { $0.id == id }) else { return }
        store.context.delete(completion)
        if UserDefaults.standard.string(forKey: "userRole") == "learner" {
            UserDefaults.standard.set("", forKey: "celebratedDay")
        }
    }

    private func apply(_ record: CKRecord) {
        if record.recordType == "FamilySettings" {
            guard UserDefaults.standard.string(forKey: "userRole") == "learner" else { return }
            NotificationService.shared.applyFromCloud(
                learnerName: record["learnerName"] as? String ?? "",
                reminderEnabled: (record["reminderEnabled"] as? Int) == 1,
                reminderMinutes: record["reminderMinutes"] as? Int ?? NotificationService.defaultReminderMinutes
            )
        } else if record.recordType == "RoutineItem", let id = UUID(uuidString: record.recordID.recordName) {
            let existing = store.items().first { $0.id == id }
            if existing?.needsUpload == true { return }   // keep our unsent change

            let item = existing ?? RoutineItem(id: id, title: "")
            item.title = record["title"] as? String ?? ""
            item.categoryName = record["categoryName"] as? String ?? ""
            item.order = record["order"] as? Int ?? 0
            item.isRemoved = (record["isRemoved"] as? Int) == 1
            item.kind = (record["kind"] as? String).flatMap { ItemKind(rawValue: $0) } ?? .task
            item.rewardID = (record["rewardID"] as? String).flatMap { UUID(uuidString: $0) }
            item.repeatRule = (record["repeatRule"] as? Data)
                .flatMap { try? JSONDecoder().decode(RepeatRule.self, from: $0) } ?? .daily
            if let url = (record["photo"] as? CKAsset)?.fileURL {
                item.photo = try? Data(contentsOf: url)
            }
            if let url = (record["video"] as? CKAsset)?.fileURL {
                item.video = try? Data(contentsOf: url)
            }
            item.needsUpload = false
            if existing == nil {
                store.context.insert(item)
                if item.kind == .task, !item.isRemoved { newItems.append(item) }
            }
        } else if record.recordType == "Completion",
                  let text = record["itemID"] as? String, let itemID = UUID(uuidString: text),
                  let date = record["date"] as? Date,
                  !pendingDeletions.contains(record.recordID.recordName),
                  !store.completions().contains(where: { $0.id == record.recordID.recordName }) {
            let completion = Completion(itemID: itemID, date: date)
            completion.id = record.recordID.recordName
            completion.rewardID = (record["rewardID"] as? String).flatMap { UUID(uuidString: $0) }
            completion.needsUpload = false
            store.context.insert(completion)
            if isRecent(record) { newCompletions.append(completion) }
        } else if record.recordType == "Reward", let id = UUID(uuidString: record.recordID.recordName) {
            let existing = store.allRewards().first { $0.id == id }
            if existing?.needsUpload == true { return }

            let kind = (record["kind"] as? String).flatMap { RewardKind(rawValue: $0) } ?? .voice
            let reward = existing ?? Reward(id: id, kind: kind, name: "", media: nil)
            reward.kind = kind
            reward.name = record["name"] as? String ?? ""
            reward.isRemoved = (record["isRemoved"] as? Int) == 1
            if let url = (record["media"] as? CKAsset)?.fileURL {
                reward.media = try? Data(contentsOf: url)
            }
            reward.needsUpload = false
            if existing == nil { store.context.insert(reward) }
        }
    }
}
