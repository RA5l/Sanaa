//
//  LinkViewModel.swift
//  Sanaa
//
//  Created by Nada on 12/22/26.
//

import CloudKit
import Foundation
import Observation

/// A small box so SwiftUI can open a sheet for a share.
struct ShareItem: Identifiable {
    let id = UUID()
    let share: CKShare
}

@Observable
final class LinkViewModel {
    private(set) var isLoading = false
    private(set) var isLinked = false
    var shareItem: ShareItem?
    var errorMessage: String?

    private let service = CloudShareService.shared
    var container: CKContainer { service.container }

    /// Did the learner accept the invitation?
    func checkStatus() async {
        do {
            let share = try await service.existingShare()
            isLinked = share?.participants.contains {
                $0.role != .owner && $0.acceptanceStatus == .accepted
            } ?? false
        } catch {
            print("Checking the link failed: \(error)")
        }
    }

    func sendInvitation() async {
        isLoading = true
        defer { isLoading = false }
        do {
            guard try await container.accountStatus() == .available else {
                errorMessage = "سجّل دخولك في iCloud من الإعدادات"
                return
            }
            shareItem = ShareItem(share: try await service.fetchOrCreateShare())
        } catch {
            print("Creating the share failed: \(error)")
            errorMessage = "ما قدرنا نجهز الدعوة، تأكد من الإنترنت وحاول مرة ثانية"
        }
    }
}
