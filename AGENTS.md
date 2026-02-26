# AGENTS.md

This file defines mandatory working rules for human and AI agents in this repository.

## 1) Repository Scope And Architecture
- Primary product scope is `/Users/maxmannstein/Coding/PrettyShot/PrettyShot`.
- Secondary folders (`SUSketch`, `iossimplepaintapp`) are out of scope unless explicitly requested.
- Architecture boundaries:
1. `PrettyShotCore`: business logic, models, services, pure utilities, testable coordinate math.
2. `PrettyShotUI`: shared SwiftUI components and cross-platform editor surface.
3. `PrettyShotApp`: iOS app + share extension integration.
4. `PrettyShotMac`: macOS app shell, hotkeys, macOS-specific commands/settings.

## Tech Stack
- Language: Swift 5.9.
- UI: SwiftUI.
- Build/Test: Swift Package Manager + Make targets.
- Platforms: iOS and macOS (shared core modules).

## 2) Required Build/Test/Run Commands
- Run all commands from `/Users/maxmannstein/Coding/PrettyShot/PrettyShot`.
- Mandatory command surface:
1. `make bootstrap`
2. `make gen`
3. `make test`
4. `make dev-mac`
5. `make dev-ios-sim`
6. `make dev-ios-device`
7. `make doctor`
- `swift test` is the required fast gate for core correctness and must stay green.

## 3) Editing And Git Rules
- Do not use destructive git commands (`git reset --hard`, `git checkout --`, force pushes) unless explicitly instructed.
- Do not silently revert unrelated user changes.
- Keep edits minimal and scoped to the task.
- Keep code ASCII unless an existing file already requires Unicode.
- Prefer deterministic, testable logic over view-local ad-hoc math.
- Do not introduce hidden side effects in tooling commands.

## 4) Platform Parity Rules (iOS/macOS)
- Goal: maximum functional parity for core editor workflows:
1. import/open/share
2. annotations + styling
3. undo/redo
4. export
- Allowed platform-specific differences:
1. macOS global hotkeys
2. macOS app menu commands/settings window behavior
3. iOS share-sheet and mobile picker UX
- Do not let parity work regress existing platform-native behavior.

## 5) QA And Review Policy
- Any bug fix must include:
1. reproducible scenario
2. code-level fix
3. regression test when technically possible
- Coordinate/mapping bugs must be covered by pure unit tests in `PrettyShotCore`.
- If an end-to-end test is not feasible, add deterministic unit coverage around the transformed logic.

## 6) Ownership By Folder
- `PrettyShotCore/Sources/PrettyShotCore/Models`: data contracts and semantic defaults.
- `PrettyShotCore/Sources/PrettyShotCore/Services`: rendering/OCR/export/frame behavior.
- `PrettyShotCore/Sources/PrettyShotCore/Utilities`: reusable pure helpers (including coordinate mapping and URL parsing).
- `PrettyShotUI/Sources/PrettyShotUI/Components`: visual controls; avoid embedding business logic.
- `PrettyShotUI/Sources/PrettyShotUI/Screens`: orchestration of components and user flows.
- `PrettyShotApp/*`: iOS app lifecycle, deep-link/share integration.
- `PrettyShotMac/*`: macOS lifecycle and desktop-specific interactions.

## 7) Do / Don’t Checklist For Agents
- Do:
1. run `make test` before declaring completion (or report why not possible).
2. keep iOS and macOS behavior aligned for shared features.
3. centralize coordinate transforms in testable Core code.
4. document assumptions and residual risks in final summaries.
- Don’t:
1. patch only UI symptoms when root cause is shared coordinate/math logic.
2. add project-file drift manually when `project.yml` is source-of-truth.
3. leave share/deeplink flows partially wired.
4. skip tests for high-risk rendering/path-conversion changes.
