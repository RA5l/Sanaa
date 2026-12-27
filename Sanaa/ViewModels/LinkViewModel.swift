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
    private(set) var hasShare = false
    var isUnlinkConfirmationPresented = false
    var shareItem: ShareItem?
    var errorMessage: String?

    private let service = CloudShareService.shared
    var container: CKContainer { service.container }

    /// Did the learner accept the invitation?
    func checkStatus() async {
        do {
            let share = try await service.existingShare()
            hasShare = share != nil
            isLinked = share?.participants.contains {
                $0.role != .owner && $0.acceptanceStatus == .accepted
            } ?? false
        } catch {
            print("Checking the link failed: \(error)")
        }
    }

    func unlink() async {
        isLoading = true
        defer { isLoading = false }
        do {
            try await service.deleteShare()
            hasShare = false
            isLinked = false
        } catch {
            print("Removing the link failed: \(error)")
            errorMessage = "link.error.unlink"
        }
    }

    func sendInvitation() async {
        isLoading = true
        defer { isLoading = false }
        do {
            guard try await container.accountStatus() == .available else {
                errorMessage = "link.error.icloud"
                return
            }
            shareItem = ShareItem(share: try await service.fetchOrCreateShare())
        } catch {
            print("Creating the share failed: \(error)")
            errorMessage = "link.error.network"
        }
    }
}
