//
//  NotificationService.swift
//  Sanaa
//
//  Created by Raseel on 12/28/26.
//

import Foundation
import UIKit
import UserNotifications

@MainActor
final class NotificationService: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationService()
    static let defaultReminderMinutes = 7 * 60

    enum Keys {
        static let reminderEnabled = "reminderEnabled"
        static let reminderMinutes = "reminderMinutes"
        static let settingsNeedUpload = "settingsNeedUpload"
    }

    private let center = UNUserNotificationCenter.current()
    private let defaults = UserDefaults.standard
    private let morningID = "morning-reminder"

    private var role: String { defaults.string(forKey: "userRole") ?? "" }

    var isReminderEnabled: Bool {
        defaults.object(forKey: Keys.reminderEnabled) == nil ? true : defaults.bool(forKey: Keys.reminderEnabled)
    }

    var reminderMinutes: Int {
        defaults.object(forKey: Keys.reminderMinutes) == nil ? Self.defaultReminderMinutes : defaults.integer(forKey: Keys.reminderMinutes)
    }

    func setUp() async {
        center.delegate = self
        guard !role.isEmpty else { return }
        _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
        UIApplication.shared.registerForRemoteNotifications()
        if role == "caregiver" { defaults.set(true, forKey: Keys.settingsNeedUpload) }
        scheduleMorningReminder()
    }

    func updateReminder(enabled: Bool, minutes: Int) {
        defaults.set(enabled, forKey: Keys.reminderEnabled)
        defaults.set(minutes, forKey: Keys.reminderMinutes)
        settingsChanged()
    }

    func settingsChanged() {
        defaults.set(true, forKey: Keys.settingsNeedUpload)
        Task { await CloudSyncService.shared.sync() }
    }

    func applyFromCloud(learnerName: String, reminderEnabled: Bool, reminderMinutes: Int) {
        defaults.set(learnerName, forKey: "learnerName")
        defaults.set(reminderEnabled, forKey: Keys.reminderEnabled)
        defaults.set(reminderMinutes, forKey: Keys.reminderMinutes)
        scheduleMorningReminder()
    }

    func scheduleMorningReminder() {
        center.removePendingNotificationRequests(withIdentifiers: [morningID])
        guard role == "learner", isReminderEnabled else { return }
        let name = defaults.string(forKey: "learnerName") ?? ""
        let content = UNMutableNotificationContent()
        content.title = name.isEmpty
            ? String(localized: "notify.morning.title")
            : String(localized: "notify.morning.title.name \(name)")
        content.body = String(localized: "notify.morning.body")
        content.sound = .default
        var time = DateComponents()
        time.hour = reminderMinutes / 60
        time.minute = reminderMinutes % 60
        let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: true)
        center.add(UNNotificationRequest(identifier: morningID, content: content, trigger: trigger))
    }

    func handleRemoteNotification() async {
        await CloudSyncService.shared.sync()
    }

    /// Each change is announced once, even if it is downloaded again later.
    private func isNew(_ id: String) -> Bool {
        var seen = defaults.stringArray(forKey: "announcedIDs") ?? []
        guard !seen.contains(id) else { return false }
        seen.append(id)
        defaults.set(Array(seen.suffix(300)), forKey: "announcedIDs")
        return true
    }

    /// A task given back can be announced again when it is finished.
    func forget(_ id: String) {
        let seen = defaults.stringArray(forKey: "announcedIDs") ?? []
        defaults.set(seen.filter { $0 != id }, forKey: "announcedIDs")
    }

    /// Tells the journey owner about tasks the caregiver just added.
    func announceNewTasks(_ items: [RoutineItem]) {
        let added = items.filter { isNew($0.id.uuidString) }
        guard let first = added.first else { return }
        let content = UNMutableNotificationContent()
        content.title = String(localized: "notify.newTasks.title")
        content.body = added.count == 1 ? first.title : String(localized: "notify.newTasks.body \(added.count)")
        content.sound = .default
        center.add(UNNotificationRequest(identifier: first.id.uuidString, content: content, trigger: nil))
    }

    /// Tells the caregiver about tasks finished and boxes opened on the other phone.
    func announceCompletions(_ completions: [Completion]) {
        let completions = completions.filter { isNew($0.id) }
        guard !completions.isEmpty else { return }
        let name = defaults.string(forKey: "learnerName") ?? ""
        let items = Dictionary(DataStore.shared.items().map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let rewards = Dictionary(DataStore.shared.allRewards().map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        for completion in completions {
            let item = items[completion.itemID]
            let content = UNMutableNotificationContent()
            if item?.kind == .box {
                let reward = completion.rewardID.flatMap { rewards[$0] } ?? ""
                content.title = String(localized: "notify.boxOpened \(name) \(reward)")
            } else {
                content.title = String(localized: "notify.taskDone \(name) \(item?.title ?? "")")
            }
            let today = RoutineRules.todayItems(from: DataStore.shared.items().filter { !$0.isRemoved }, on: .now)
            let progress = RoutineRules.progress(of: today, completions: DataStore.shared.completions(on: .now))
            print("Alert progress: \(progress.done) of \(progress.total), today: \(today.map(\.title))")
            content.body = String(localized: "notify.progress \(progress.done) \(progress.total)")
            content.sound = .default
            content.threadIdentifier = "progress"
            center.add(UNNotificationRequest(identifier: completion.id, content: content, trigger: nil))
        }
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
