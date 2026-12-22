# Sanaa

An iOS app that helps young adults with Down syndrome follow their daily routine, with a caregiver setting up tasks and surprise rewards from a linked phone.

## Requirements
- Xcode 27
- iOS 26+
- iCloud account signed in on the device

## Stack
SwiftUI, SwiftData, CloudKit (CKSyncEngine + CKShare), MVVM

## Structure
- `App` entry point, dependency container, role routing
- `Models` entities, task library, routine rules
- `Data` data store protocol and SwiftData implementation
- `Services` CloudKit sync and sharing, media, speech
- `ViewModels` screen state and actions
- `Views` SwiftUI screens and components

## Rules
- One owner per file, written in the file header
- Only `DataStore` touches SwiftData
- Only `RoutineRules` holds routine logic
- Only `MediaService` handles audio, images and video
- Only the Cloud services touch CloudKit

## Branches
- `main` is protected, changes go through pull requests
- Features: `feature/<name>`
- Fixes: `fix/<name>`

## Team
Nada, Alanoud, Hind, Shatha, Raseel
