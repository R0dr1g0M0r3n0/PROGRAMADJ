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

## Route
- Delegated exploration if reference mapping requires multiple artifacts; single writer for the implementation; focused build/test verification.

## Tasks
- [x] FTF-01 Map the installed reference controls and columns. Evidence: reference resource strings and UI mapping captured for import, folder selection, search, status filtering, real bitrate/duration, and spectrum actions.
- [x] FTF-02 Replace the synthetic-only toolbar with working import/scan controls. Evidence: `SourceCheckFakinView` now exposes working file/folder authorization actions; authorized media scan facts are retained in `SourceCheckStateStore`.
- [x] FTF-03 Render authorized files with real metadata/status values. Evidence: authorized rows now render real file size/date and FLAC codec, duration, sample rate, bit depth, channels, channel mode, title, and scan status; unavailable fields remain explicit.
- [x] FTF-04 Add focused tests for the Fakin' The Funk workflow. Evidence: Source Check tests cover the 34-column contract and real authorized-media scan facts.
- [x] FTF-05 Build, test, and visually verify against the installed reference. Evidence: Debug build succeeded, `AudioForgeSourceCheckTests` passed 1/1, and the relaunched native app visibly exposes the expanded horizontally scrollable table.
- [ ] FTF-06 Expand the native metadata table to match the historical HTML mockup's 34-column contract in commit `40c989b`. The first attempt reached 34 identifiers but an independent check found mismatched fields/order, missing Frequency and Image count, and a filename incorrectly shown as a title. Correct the exact contract and tests before marking complete; derive only values supported by authorized facts and render unavailable metadata as `—`. Route: delegated direct correction; trigger: source, tests, and evidence span multiple files. TDD: strict; runner: `ctest --test-dir build -C Debug -R '^AudioForgeSourceCheckTests$' --output-on-failure`.

## Acceptance criteria
- Fakin' The Funk is useful with the same authorized files as Spek.
- No disabled placeholder actions remain for the primary workflow.
- The library shows real file facts and analysis status.
- Spek's spectrum remains unchanged.

## Checks
- `cmake --build build --config Debug --target AudioForgeSourceCheckTests AudioForge -j2`
- `ctest --test-dir build -C Debug -R '^AudioForgeSourceCheckTests$' --output-on-failure`
- `git diff --check`
