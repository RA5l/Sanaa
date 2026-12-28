//
//  CloudShareService.swift
//  Sanaa
//
//  Created by Nada on 12/22/26.
//

import CloudKit
import UIKit
import UserNotifications

/// Everything about CKShare: create it, check it, accept it.
final class CloudShareService {
    static let shared = CloudShareService()

    let container = CKContainer.default()

    /// All family data lives in this one zone, and we share the whole zone.
    let zoneID = CKRecordZone.ID(zoneName: "SanaaFamily", ownerName: CKCurrentUserDefaultName)

    private var database: CKDatabase { container.privateCloudDatabase }

    /// Returns nil if nothing was shared yet.
    func existingShare() async throws -> CKShare? {
        let id = CKRecord.ID(recordName: CKRecordNameZoneWideShare, zoneID: zoneID)
        do {
            return try await database.record(for: id) as? CKShare
        } catch let error as CKError where error.code == .unknownItem || error.code == .zoneNotFound {
            return nil
        }
    }

    /// Used by the caregiver before sending the invitation.
    func fetchOrCreateShare() async throws -> CKShare {
        let zones = try await database.modifyRecordZones(saving: [CKRecordZone(zoneID: zoneID)], deleting: [])
        _ = try zones.saveResults[zoneID]?.get()

        if let share = try await existingShare() { return share }

        let share = CKShare(recordZoneID: zoneID)
        share[CKShare.SystemFieldKey.title] = String(localized: "app.name")
        share.publicPermission = .none   // only invited people

        let result = try await database.modifyRecords(saving: [share], deleting: [])
        guard let saved = try result.saveResults[share.recordID]?.get() as? CKShare else {
            throw CKError(.internalError)
        }
        return saved
    }

    /// Removes everyone from the family zone, so a new phone can be invited.
    func deleteShare() async throws {
        let id = CKRecord.ID(recordName: CKRecordNameZoneWideShare, zoneID: zoneID)
        _ = try await database.modifyRecords(saving: [], deleting: [id])
    }

    /// Runs on the learner's phone after tapping the link.
    func accept(_ metadata: CKShare.Metadata) async {
        do {
            _ = try await CKContainer(identifier: metadata.containerIdentifier).accept(metadata)
            UserDefaults.standard.set("learner", forKey: "userRole")
            NotificationCenter.default.post(name: .sanaaShareAccepted, object: nil)
        } catch {
            print("Accepting the share failed: \(error)")
        }
    }
}

extension Notification.Name {
    static let sanaaShareAccepted = Notification.Name("sanaaShareAccepted")
    static let sanaaDidSync = Notification.Name("sanaaDidSync")
}

// MARK: - iOS tells these two classes that a link was tapped

final class SanaaAppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = NotificationService.shared
        return true
    }

    func application(_ application: UIApplication,
                     didFailToRegisterForRemoteNotificationsWithDeviceToken error: Error) {
        print("Push registration failed: \(error)")
    }

    // iCloud sends a silent push when the other phone changes something.
    nonisolated func application(_ application: UIApplication,
                                 didReceiveRemoteNotification userInfo: [AnyHashable: Any]) async -> UIBackgroundFetchResult {
        print("Push received")
        await NotificationService.shared.handleRemoteNotification()
        return .newData
    }

    func application(_ application: UIApplication,
                     configurationForConnecting session: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: session.role)
        configuration.delegateClass = ShareSceneDelegate.self
        return configuration
    }
}

final class ShareSceneDelegate: NSObject, UIWindowSceneDelegate {
    // The app was closed.
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession,
               options: UIScene.ConnectionOptions) {
        if let metadata = options.cloudKitShareMetadata {
            Task { await CloudShareService.shared.accept(metadata) }
        }
    }

    // The app was already open.
    func windowScene(_ windowScene: UIWindowScene,
                     userDidAcceptCloudKitShareWith metadata: CKShare.Metadata) {
        Task { await CloudShareService.shared.accept(metadata) }
    }
}
