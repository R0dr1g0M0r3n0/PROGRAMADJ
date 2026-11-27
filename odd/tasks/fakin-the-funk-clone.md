# Fakin' The Funk clone

## Objective
Clone the native Fakin' The Funk workflow inside Source Check with the same fidelity as the completed Spek view.

## Problem
The current Fakin' The Funk mode is a synthetic demonstration table with disabled actions and placeholder metadata; it does not yet behave like the installed reference application.

## Scope
- Keep the existing Spek mode and calibrated spectrogram unchanged.
- Recreate the Fakin' The Funk import/scan/library workflow in the native Mac app.
- Use real authorized audio metadata and analysis status instead of demo-only placeholders.
- Preserve the current Spanish UI and native-app-only constraint.

## Authorized scope
- `App/SourceCheckView.swift`
- `App/SourceCheckMediaFolderAuthorization.swift`
- `Tests/SourceCheck/source_check_test.swift`
- `odd/tasks/fakin-the-funk-clone.md`

## Route
- Delegated exploration if reference mapping requires multiple artifacts; single writer for the implementation; focused build/test verification.

## Tasks
- [x] FTF-01 Map the installed reference controls and columns. Evidence: reference resource strings and UI mapping captured for import, folder selection, search, status filtering, real bitrate/duration, and spectrum actions.
- [x] FTF-02 Replace the synthetic-only toolbar with working import/scan controls. Evidence: `SourceCheckFakinView` now exposes working file/folder authorization actions; authorized media scan facts are retained in `SourceCheckStateStore`.
- [x] FTF-03 Render authorized files with real metadata/status values. Evidence: authorized rows render real file size/date and supported FLAC stream facts; tags without a parser, including title, remain unavailable as `—`, and scan status is explicit.
- [x] FTF-04 Add focused tests for the Fakin' The Funk workflow. Evidence: Source Check tests cover the 34-column contract and real authorized-media scan facts.
- [x] FTF-05 Build, test, and visually verify against the installed reference. Evidence: Debug build succeeded, `AudioForgeSourceCheckTests` passed 1/1, and the relaunched native app visibly exposes the expanded horizontally scrollable table.
- [x] FTF-06 Expand the native metadata table to the historical HTML mockup's 34-column display contract. Supported authorized facts remain real; unavailable tags and analysis fields render as `—`. Strict TDD: focused assertions covered the new presentation facts; the Debug build and `AudioForgeSourceCheckTests` passed. Authorized scans retain only the parent folder name and real file extension for presentation; title remains `—` without a tag parser, and presentation facts stay outside snapshots/status. Route: delegated direct correction; trigger: source, tests, and evidence span multiple files.
- [x] FTF-07 Read optional common audio tags from AVAsset metadata for authorized media only. The bookmark scope remains active while common metadata is read; populate title, artist, album, genre, year, track number, album artist, composer, BPM, and vendor when present. Missing/unreadable fields remain nil and render as `—`; snapshots/status continue excluding display facts and paths. Strict TDD: existing synthetic fixture verifies nil-tag behavior and balanced authorization scope; Debug build and SourceCheckTests pass.
- [x] FTF-08 Confirm replacement when importing an already-authorized canonical file with the same extension. The Spanish duplicate alert explains that replacement loses changes and analysis; Cancel leaves the current row/selection unchanged, while Continue clears cached analysis and replaces in place with the same stable ID. Same-basename files in other directories remain distinct, and repeated folder scans retain their existing deduplication behavior. Strict TDD: the focused test first failed to compile because duplicate confirmation/replacement APIs did not exist; after implementation, `build/Debug/AudioForgeSourceCheckTests --duplicate-file-import-only` passed. Full verification: `cmake --build build --config Debug --target AudioForgeSourceCheckTests AudioForge -j2` succeeded; `ctest --test-dir build -C Debug -R '^AudioForgeSourceCheckTests$' --output-on-failure` passed 1/1; `git diff --check` passed. Route: delegated direct; mapping spans the service, UI, and tests. TDD mode: enabled; runner: CMake `AudioForgeSourceCheckTests` and its focused CTest registration.
- [x] FTF-09 Strengthen native hover, persistent selection, and pressed feedback in the Fakin library table and controls. Hover is distinct from selection, cyan accents reused, keyboard focus stays visible, and Spek is unchanged. Added a focused contract assertion. Debug build for `AudioForgeSourceCheckTests` and `AudioForge` succeeded; CTest passed 1/1; `git diff --check` passed. Route: delegated direct with a one-line mechanical syntax correction during verification. TDD mode: enabled; runner: CMake `AudioForgeSourceCheckTests` and its focused CTest registration.
- [x] FTF-10 Make row hover continuous and clearly visible. Expanded each row's hit shape to its full rectangle and replaced the no-animation state jump with a noticeable cyan highlight animated smoothly over 180 ms; selection remains stronger than hover. Press feedback remains at 40 ms. Debug app and test targets built successfully; CTest launched but failed at the existing library-selection assertion (`library selection must publish measured FLAC spectra`, line 1261). `git diff --check` passed. The failure is recorded, not attributed to hover without further isolation.

## Acceptance criteria
- Fakin' The Funk is useful with the same authorized files as Spek.
- No disabled placeholder actions remain for the primary workflow.
- The library shows real file facts and analysis status.
- Spek's spectrum remains unchanged.

## Checks
- `cmake --build build --config Debug --target AudioForgeSourceCheckTests AudioForge -j2`
- `ctest --test-dir build -C Debug -R '^AudioForgeSourceCheckTests$' --output-on-failure`
- `git diff --check`
