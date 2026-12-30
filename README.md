<div align="center">

<img src="Sanaa/Resources/Assets.xcassets/AppPerson.imageset/AppPerson.png" width="120" alt="Sanaa app icon">

# سنع · Sanaa

**A daily routine companion that helps young adults with Down syndrome build independence, one task at a time.**

![Platform](https://img.shields.io/badge/platform-iOS%2027-202E6A)
![Swift](https://img.shields.io/badge/Swift-6-F5C344)
![SwiftUI](https://img.shields.io/badge/UI-SwiftUI-202E6A)
![CloudKit](https://img.shields.io/badge/sync-CloudKit-F5C344)

Apple Developer Academy · Challenge 3 "Be the Impact"

</div>

---

## About

Sanaa (سنع) runs on two linked iPhones:

- **The journey owner (صاحب الرحلة)** sees today's tasks one at a time, with a photo or video, a spoken title, and a surprise gift box after a set of tasks.
- **The caregiver (مقدم الرعاية)** builds the routine, records gifts, and follows progress from their own phone.

The app is Arabic-first and right-to-left throughout, built with Apple's native components and accessibility settings in mind.

## Screenshots

### Caregiver: building the routine
<p align="center">
  <img src="docs/screenshots/01-splash.png" width="200" alt="Splash">
  <img src="docs/screenshots/02-categories.png" width="200" alt="Task categories">
  <img src="docs/screenshots/03-task-step-1.png" width="200" alt="Task setup, step 1">
  <img src="docs/screenshots/04-task-step-2.png" width="200" alt="Task setup, step 2">
</p>
<p align="center">
  <img src="docs/screenshots/05-task-step-3.png" width="200" alt="Task setup, step 3">
  <img src="docs/screenshots/06-routine.png" width="200" alt="Routine">
  <img src="docs/screenshots/07-routine-edit.png" width="200" alt="Editing the routine">
  <img src="docs/screenshots/08-rewards.png" width="200" alt="Rewards">
</p>
<p align="center">
  <img src="docs/screenshots/09-reward-voice.png" width="200" alt="Voice gift">
  <img src="docs/screenshots/10-reward-photo.png" width="200" alt="Photo gift">
  <img src="docs/screenshots/11-link.png" width="200" alt="Linking phones">
  <img src="docs/screenshots/15-caregiver-alert.png" width="200" alt="Progress alert">
</p>

### Journey owner: following the day
<p align="center">
  <img src="docs/screenshots/12-today-new-task.png" width="200" alt="Today's task with a new-task alert">
  <img src="docs/screenshots/13-gift.png" width="200" alt="Gift box">
  <img src="docs/screenshots/14-day-done.png" width="200" alt="Day complete">
</p>

## Features

### For the journey owner
- One clear task card at a time, with photo or video and large type
- Every task is read aloud, and VoiceOver is fully supported
- Gift boxes that open with an animation to reveal a voice message, photo or video
- A calm celebration with confetti when the day is done, played once per day
- A morning reminder and an alert when a new task is added

### For the caregiver
- A library of ready tasks in seven categories, including school, plus custom categories and tasks
- Tasks are numbered in the order they are picked and set up one by one
- Repeat rules: daily, specific weekdays, or today only
- Gift boxes placed anywhere in the routine, with voice, photo or video rewards
- Live progress, plus an alert when a task is done or a box is opened
- Give a finished task back with a swipe when "done" was tapped by mistake; it returns to the journey owner within seconds
- A one-time native tip shows the caregiver how to give a task back
- A configurable morning reminder for the journey owner

### Linking
- Phones are linked through an iCloud share sent by Messages or Mail
- Changes sync both ways within seconds, using silent pushes and short polling while the app is open
- Unlinking clears the journey owner's copy and returns it to the waiting screen

## Tech stack

| Layer | Technology |
| --- | --- |
| UI | SwiftUI, Liquid Glass, SF Symbols, Readex Pro |
| Architecture | MVVM with `@Observable` view models and a dependency container |
| Storage | SwiftData |
| Sync | CloudKit private and shared databases, `CKShare`, change tokens, database subscriptions |
| Notifications | `UserNotifications`, local alerts built after each sync |
| Onboarding tips | TipKit |
| Media and speech | AVFoundation, `AVSpeechSynthesizer`, `CAEmitterLayer` |
| Localization | String Catalogs (`Localizable.xcstrings`, `InfoPlist.xcstrings`), Arabic only |

## Project structure

```
Sanaa/
├── App/            Entry point, AppContainer, app delegate
├── Models/         SwiftData models, task library, RoutineRules
├── Data/           DataStore, the only type that touches SwiftData
├── Services/       CloudKit sync and sharing, media, speech, notifications
├── ViewModels/     Screen state and actions
├── Views/
│   ├── Caregiver/  Routine, tasks, rewards, linking, reminder
│   ├── Youth/      Today, gift box
│   └── ...         Onboarding, splash, waiting screen, shared components, theme
└── Resources/      Icon Composer icon, assets, fonts, string catalogs
```

## Getting started

### Requirements
- Xcode 27
- iOS 27 device or simulator
- An Apple Developer team with the iCloud container `iCloud.com.team17.sanaa`
- Two iCloud accounts on two devices to test linking

### Run
```bash
git clone https://github.com/RA5l/Sanaa.git
cd Sanaa
open Sanaa.xcodeproj
```
1. Select the **Sanaa** target and set your development team under **Signing & Capabilities**.
2. Make sure **iCloud (CloudKit)**, **Push Notifications** and **Background Modes → Remote notifications** are enabled.
3. Build and run on a real device. Silent pushes don't arrive reliably on the simulator.

### CloudKit schema
Record types in zone `SanaaFamily`:

| Record type | Purpose |
| --- | --- |
| `RoutineItem` | Tasks and gift boxes, with order, repeat rule and media |
| `Completion` | A finished task or opened box on a given day |
| `Reward` | A gift's name, kind and media |
| `FamilySettings` | The journey owner's name and morning reminder time |

Deploy schema changes to **Production** before shipping a TestFlight build.

## Code guidelines
- `DataStore` is the only type that touches SwiftData.
- `RoutineRules` is the only place for routine logic.
- `MediaService` handles audio, images and video.
- Only the Cloud services touch CloudKit.
- All user-facing text lives in the String Catalog with English keys. No literal UI strings in code.
- Previews that use demo data are wrapped in `#if DEBUG`.
- Task illustrations are added as 720 × 720 PNG files, not SVG, to keep builds fast.
- Respect Reduce Motion, Dynamic Type and VoiceOver in every screen.

## Branching
- `main` holds the released code.
- `pre-usability-testing` keeps the version from before the usability testing feedback.
- Work happens on `feature/<name>` branches and is merged into `main`.

## Team

| Name | Role |
| --- | --- |
| Nada | Developer |
| Alanoud | Developer |
| Shatha | Developer |
| Raseel | Developer |
| Hind | Designer |

---

<div align="center">
Built with care at the Apple Developer Academy, Riyadh.
</div>
