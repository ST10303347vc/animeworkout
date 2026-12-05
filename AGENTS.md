# Working on Limit Break

Read `README.md` and `docs/NATIVE-MIGRATION.md` before changing native scope or data handling.

- This repository owns Limit Break, independently of Goofy Mendeleev.
- The Expo/npm workspace is at the repository root: `apps/mobile/`, `apps/web/` and `packages/core/`, with one root package-lock.
- `native/apple/` owns the Swift/SwiftUI iPhone app (`iOS/LimitBreakNative.xcodeproj`, scheme `LimitBreakNative`) and `LimitBreakCore` Swift package.
- `native/android/` contains the separate native Android preview. `native/fixtures/` and `native/verify-existing-xp.cjs` verify existing mobile progression contracts.
- Preserve existing completion IDs, XP and saved reading history. Code moves do not authorize data migrations, app identity changes or synchronization.
- Native previews and legacy Expo identities use independent stores. Add explicit contracts and tested migrations before connecting them.
- Goofy Mendeleev desktop and iPhone code belongs in its own repository. Do not import Goofy points or desktop launchers into Limit Break.
- Preserve unrelated edits. Do not commit databases, credentials, build caches, device state or user-specific Xcode files.
- Build/test workflows are checks only. Only the established scheduled release system may deploy; do not add or manually run release/deployment actions.
