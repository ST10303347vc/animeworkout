# Limit Break

Limit Break's Expo mobile/web workspace and native Swift/Android implementations live in this repository. Goofy Mendeleev is a separate product maintained in its own repository. Neither product depends on a sibling checkout or shares an automatic data store.

| Component | Location |
| --- | --- |
| Expo mobile | `apps/mobile/` |
| Web app | `apps/web/` |
| Shared TypeScript domain | `packages/core/` |
| Native Swift iPhone app and package | `native/apple/` |
| Native Android preview | `native/android/` |
| Shared mobile XP examples | `native/fixtures/` |

## Expo and web

From this repository root:

```sh
npm ci
npm run mobile:tasks
npm run mobile:challenge
npm run mobile:workout
npm run dev:web
npm run build:web
npm run check:core
npm run check:xp
```

`npm run mobile` defaults to Tasks. The launcher sets `EXPO_APP_TARGET` and forwards Expo arguments, for example `npm run mobile:tasks -- --clear`. The Workout target remains a legacy placeholder, not a separate complete application. The npm workspace and lockfile are at this root, so no nested install prefix is needed.

## Native checks

```sh
swift test --package-path native/apple
xcodebuild -project native/apple/iOS/LimitBreakNative.xcodeproj \
  -scheme LimitBreakNative -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
cd native/android
bash ./gradlew :app:assembleDebug :app:testDebugUnitTest :core:test
```

See [native Apple](native/apple/README.md), [native Android](native/android/README.md) and [migration boundaries](docs/NATIVE-MIGRATION.md) for requirements, known gaps and data handling. CI performs domain, simulator, Android and TypeScript/XP checks; it does not deploy. Local proof, device acceptance and a scheduled production release are distinct outcomes.

The native Apple app includes personal 15-day opening chapters, a dated recap, continuing paths and gentler alternatives. Reading history remains in a read-only archive. Existing app identities, user stores, IDs and earned XP remain independent of source location. No automatic Expo-to-native migration or cross-device sync is implemented by this repository separation.
