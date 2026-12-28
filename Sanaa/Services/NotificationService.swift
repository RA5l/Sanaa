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

    /// A silent push arrived: sync, then tell the journey owner about tasks the caregiver just added.
    func handleRemoteNotification() async {
        let tasks = { DataStore.shared.items().filter { !$0.isRemoved && $0.kind == .task } }
        let before = Set(tasks().map(\.id))
        await CloudSyncService.shared.sync()
        guard role == "learner", !before.isEmpty else { return }
        let added = tasks().filter { !before.contains($0.id) }
        guard let first = added.first else { return }
        let content = UNMutableNotificationContent()
        content.title = String(localized: "notify.newTasks.title")
        content.body = added.count == 1 ? first.title : String(localized: "notify.newTasks.body \(added.count)")
        content.sound = .default
        try? await center.add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil))
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
