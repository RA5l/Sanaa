//
//  GiftViewModel.swift
//  Sanaa
//
//  Created by Shatha on 12/22/26.
//


import Foundation
import Observation

@Observable
final class GiftViewModel {

    // MARK: - Gift State

    var isGiftOpened = false
    var isLoading = false
    var errorMessage: String?

    // MARK: - Reward Type

    enum RewardType {
        case voice
        case photo
        case video
    }

    var selectedRewardType: RewardType?

    // MARK: - Open Gift

    func openGift() {

        guard !isLoading else { return }

        isLoading = true
        errorMessage = nil

        // TODO: Select a random reward using RewardPicker.
        // TODO: Get the selected reward type from Reward.
        // TODO: Save the gift opening using BoxOpening.
        // TODO: Display the reward using MediaService.
        // TODO: Notify the caregiver.

        // Temporary transition for UI testing.
        // Replace this with the actual selected reward type.
        selectedRewardType = .voice
        isGiftOpened = true

        isLoading = false
    }

    // MARK: - Reset Gift

    func resetGift() {

        isGiftOpened = false
        isLoading = false
        errorMessage = nil
        selectedRewardType = nil
    }
}
