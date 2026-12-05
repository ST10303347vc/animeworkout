# Limit Break native migration

## Scope and ownership

The canonical Expo workspace is at the repository root: mobile in `apps/mobile/`, web in `apps/web/`, and shared domain in `packages/core/`. The Swift iPhone application is `native/apple/iOS/LimitBreakNative.xcodeproj`, backed by `native/apple/Package.swift`. The native Android preview is `native/android/`. Shared task/habit progression examples are in `native/fixtures/`.

Goofy Mendeleev lives in its own repository with independent points, identities and stores. This repository has no Goofy desktop backend or desktop application target.

## Progression checks

From this repository root after `npm ci`:

```sh
npm run check:core
node native/verify-existing-xp.cjs
swift test --package-path native/apple
```

The verification script reads `packages/core/src/types/index.ts` and loads TypeScript from this root workspace. Swift and Android fixture tests retain their native-relative fixture paths. Android app and core tests run from `native/android` with `bash ./gradlew :app:assembleDebug :app:testDebugUnitTest :core:test`. See each platform README for SDK requirements.

## Existing behavior and data

Preserve established task, habit, workout, challenge and chapter completion IDs and earned XP. The native Apple chapter recap derives only dated daily core quests in the first 15 UTC chapter days, rather than inferring activity from lifetime XP or undated main-task progress. New starts record local-calendar campaign branding while scoring keeps its existing UTC boundary. Continuing paths preserve history.

Expo Tasks and Challenge have distinct existing identities and containers. Native implementations use independent local stores. Source separation neither changes those identities nor imports, resets or synchronizes installed user data. The Android preview is not full feature parity. Refer to native READMEs for the scope actually implemented.

## Required before a user-data migration or release

1. Inventory shipped identities, schemas and feature gaps on actual devices.
2. Agree on versioned field meanings, date boundaries, offline/idempotency rules and scoring contracts.
3. Design an explicit import/restore process using copies of existing databases. Preserve IDs, dates, notes and earned values.
4. Test backup, upgrade, interruption, rollback, recovery and repeated import on representative data.
5. Design source of truth, authentication, retries, conflicts and deletion before synchronization.
6. Verify accessibility, offline behavior, clean install, restart and upgrade on real devices.

CI performs checks only. Simulator/Gradle/domain success does not establish device acceptance, signing or submission readiness. Only the established scheduled release system may deploy; this move adds no deployment workflow or authorization.
