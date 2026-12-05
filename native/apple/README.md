# Limit Break Native iOS (Swift / SwiftUI)

`iOS/LimitBreakNative.xcodeproj` is the unified native iPhone application (iOS 16+) backed by the local `LimitBreakCore` Swift package. It combines both the **15-Day Challenge** and **Full 4-Pillar Limit Break** experiences into a single Swift/SwiftUI app.

## Architecture

- **`Sources/LimitBreakCore/`**: Pure Swift domain, progression math, catalog data, atomic JSON snapshot persistence (`limitbreak-state-v2.json`), and read-only legacy `SQLite3` importer (`LegacySQLiteImporter`) alongside the preserved `Offline*` fixture stores.
- **`Tests/LimitBreakCoreTests/`**: XCTest suites covering XP/leveling/aura parity, store persistence/rollback, saved reading archive preservation, and legacy SQLite import.
- **`iOS/`**: Native SwiftUI views (`OnboardingViews`, `HubAndProfileViews`, `PillarScreensView`, `WorkoutViews`, `ChallengeViews`, `ComponentsView`), haptics, and `Assets.xcassets` (app icon, 16 original evolution avatars).

## Running & Testing on Your MacBook

1. Work from the animeworkout repository root. Install the Expo workspace separately with `npm ci` when running TypeScript parity checks.
2. Run the Swift domain & importer unit tests:
   ```sh
   swift test --package-path native/apple
   ```
3. Build the iOS Simulator target from the command line:
   ```sh
   xcodebuild -project native/apple/iOS/LimitBreakNative.xcodeproj \
     -scheme LimitBreakNative -sdk iphonesimulator \
     -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
   ```
4. Open `native/apple/iOS/LimitBreakNative.xcodeproj` in a current supported Xcode release:
   - Choose the `LimitBreakNative` scheme and an iPhone Simulator (or your physical iPhone).
   - For a physical iPhone, select your Apple Development Team under **Signing & Capabilities**.
   - Press **Run (Cmd + R)**.

## Personal opening chapter and continuing path

Every challenge starts at personal day 1, including late arrivals. The January 2027 opening label is captured from the device's local start date for new starts; existing profiles without that optional stamp use their saved UTC start date. Other starts use the evergreen chapter label. Chapter days and daily quests continue to use the established midnight UTC boundary. Missed days advance the calendar without erasing history or requiring catch-up. The first-15-day recap becomes available as a live recap on day 15 and is final from day 16 and counts only dated daily core quests in those 15 UTC days, deduplicated by quest and day, with saved quest XP. It does not present lifetime XP or undated main-task progress as first-chapter activity.

Balanced and focused paths use the existing profile settings; changing path keeps the original start, XP, tasks and completion history. Original or unknown legacy mentor IDs resolve to a neutral display without rewriting saved IDs. New profiles prefer gentler quest wording; older profiles keep their existing presentation until changed. Both versions use the same completion IDs and established XP. Alternatives include seated movement, reflection and planning; no mandatory volume, exertion to failure, cold exposure or dietary restriction is prescribed.

For App Store submission, use a stable supported Xcode/SDK satisfying [Apple's current submission requirements](https://developer.apple.com/app-store/submitting/) and recheck them before uploading. As checked on 5 December 2026, Apple's [minimum SDK notice](https://developer.apple.com/support/upcoming-requirements/requirement-20260428a) requires Xcode 26 or later with the iOS 26 SDK or later for uploads since 28 April 2026. Apple's current submission page also states that uploads from April 2027 require the iOS/iPadOS 27 SDK or later and an iOS 15 or later deployment target. Plan submission builds with stable Xcode 27 or later. The SDK build requirement is separate from the app's iOS 16 deployment target; local simulator build success does not establish submission readiness. Only the existing scheduled release system may deploy.
