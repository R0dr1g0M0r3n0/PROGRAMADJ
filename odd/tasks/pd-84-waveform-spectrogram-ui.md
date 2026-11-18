# PD-84 — Integrate waveform/spectrogram UI and visual checks

## Objective
Render calibrated analysis and waveform data in the native SwiftUI editor, with navigable time/frequency coordinates and responsive UI, reusing the completed import path (PD-27) and calibrated Engine analysis (PD-83).

## Problem and motivation
PD-83 exposes deterministic calibrated DFT data, but the SwiftUI shell is still a placeholder and the Objective-C++ bridge does not expose analysis. The UI therefore cannot visualize imported audio. PD-84 closes that integration gap without starting playback or editing behavior (PD-29).

## Scope
- Connect imported audio data through the Bridge to SwiftUI with explicit ownership/lifetime and bounded analysis parameters.
- Render a waveform summary and calibrated spectrogram with time/frequency scales, zoom, and selection/navigation feedback.
- Keep DFT/downsampling and large data preparation off the main/UI thread; surface empty, loading, and failure states honestly.
- Add focused integration/visual verification using deterministic fixtures; do not add playback, destructive processing, new import semantics, or proprietary application parity claims.

## Constraints
- Strict TDD: RED → GREEN → REFACTOR; implementation worker must show the failing check before code changes.
- Preserve original source audio, DJ library files, and unrelated worktree state.
- Existing analysis API is synchronous and bounded; respect its FFT/work limits. It returns frequency-bin magnitudes and coordinates, not a waveform envelope.
- No UI test target currently exists; add the smallest useful test seam only if it fits current build architecture. Do not claim screenshot/visual validation without actually launching and observing the app.
- Receipt-driven development is globally off (read-only status confirmed 2026-11-19); do not start a review lifecycle.
- Conventional commit only; no AI attribution.

## Acceptance criteria
- Imported known-tone fixture reaches the presentation path and appears at the expected calibrated frequency/time coordinates.
- Waveform representation is derived from actual samples and does not reuse spectral magnitudes as amplitude data.
- Zoom/navigation remains responsive while analysis is prepared off the UI thread.
- Empty, loading, and engine/bridge failure states are visible and do not masquerade as successful analysis.
- Original fixture bytes remain unchanged.
- Applicable CMake/CTest, Xcode app-build, and harness checks pass; exact failures/skips and visual evidence limitations are recorded.

## Checklist
- [x] Add failing integration/contract checks for the analysis presentation path and waveform data distinction.
- [x] Implement bounded Bridge-to-SwiftUI data flow and sample-derived waveform summary.
- [x] Render calibrated waveform/spectrogram coordinates and navigation states.
- [x] Verify empty/error states, responsive navigation, and source immutability with available checks.
- [x] Record exact automated and visual verification results; parent review passed.
- [x] Correct waveform time mapping to use exact source-bucket centers; add non-divisible 4096-frame/30-bucket regression coverage.

## Verification
- `cmake --build build --config Debug --target AudioForgeEngineTests AudioForgeBridgeTests AudioForgeDJLibraryTests`
- `ctest --test-dir build -C Debug --output-on-failure`
- `xcodebuild -project build/AudioForgeStudio.xcodeproj -scheme AudioForge -configuration Debug -sdk macosx CODE_SIGNING_ALLOWED=NO build`
- `python3 Harness/run_checks.py --config Debug`
- Also run any focused test target introduced by the writer and record its exact command/result.
- Correction verification: `cmake --build build --config Debug --target AudioForgeBridgeTests`; `ctest --test-dir build -C Debug -R '^AudioForgeBridgeTests$' --output-on-failure`; `xcodebuild -project build/AudioForgeStudio.xcodeproj -scheme AudioForge -configuration Debug -sdk macosx CODE_SIGNING_ALLOWED=NO build`.

## Execution tracking
- Route: delegated direct; understanding spans 4+ files and implementation crosses Bridge/API/UI/tests.
- Delegation trigger: ODD mapping and writer triggers; the parent delegated read-only mapping before creating this plan, and will use one bounded writer for implementation.
- TDD: strict; source is the active user-provided AGENTS instructions. Exact repository test/build commands are listed above.
- Authorized scope: PD-84 only; worker may modify the smallest justified set of Bridge/App/test/build files, but must list them and leave unrelated UI prototype and `.atl/` data untouched.
- Status: implementation and bounded timing correction are complete; the parent spot-check passed. RDD was globally off and no review lifecycle was started. Work-unit commit is the remaining task closure action.
- Evidence: PD-83 is Listo; user confirmed PD-27/PD-81/PD-82 acceptance. The Bridge now returns calibrated DFT coordinates/magnitudes plus a separately sample-derived peak envelope. Each DFT window is individually bounded and the aggregate window count is capped by the engine operation budget. SwiftUI reads up to 60 seconds of float PCM and performs file reading, interleaving, DFT, and downsampling in a detached task. Strict TDD RED was observed before implementation: the focused Bridge build failed on missing `AudioForgeBridgeAnalysis`; GREEN: the Bridge test then built and passed with a 512 Hz tone at the expected bin, sample-frame coordinates, sample-derived waveform amplitude, and invalid-FFT error handling.
- Verification from delegated workers: multi-target CMake build passed; full CTest passed 5/5; `python3 Harness/run_checks.py --config Debug` exited 0 (`regression=false`, `skipped=false`); Xcode app build passed. An independent verifier confirmed full CTest and harness after the correction. The parent independently reran the focused Bridge CTest (1/1) and `git diff --check` passed.
- Correction / root cause: Bridge partitions `frameCount` into integer sample ranges, but SwiftUI previously inferred times from evenly spaced peak indices. Integer division makes bucket sizes/ranges nonuniform when the frame count is not divisible by the bucket count; interpolating over peak indices can therefore shift the plotted time. Bridge now publishes each bucket center as `((begin + end) / 2) / sampleRate`; SwiftUI plots each unchanged sample-derived peak at that supplied time. The deterministic 4096-frame / 30-bucket test asserts first, second, and last centers. Strict TDD RED: focused Bridge build failed because `waveformTimesSeconds` did not yet exist. GREEN: focused Bridge test passed after adding the coordinate property and integration.
- Correction verification: `cmake --build build --config Debug --target AudioForgeBridgeTests` passed; `ctest --test-dir build -C Debug -R '^AudioForgeBridgeTests$' --output-on-failure` passed 1/1; `xcodebuild -project build/AudioForgeStudio.xcodeproj -scheme AudioForge -configuration Debug -sdk macosx CODE_SIGNING_ALLOWED=NO build` passed.
- Manual visual spot-check: launched `build/Debug/Cross Music Editor.app`, opened the deterministic 512 Hz tone fixture at `/tmp/pd84-visual-tone.wav`, and observed the waveform panel, calibrated time/frequency axes, spectral windows at the tone's expected low-frequency position, and position slider. Clicking Zoom In changed the displayed time range from 00:00.00–00:01.33 to 00:00.00–00:00.89. The test waveform is a steady sine and therefore renders as a nearly constant peak envelope. No dedicated SwiftUI UI-test target, automated accessibility audit, or sustained large-file responsiveness measurement exists. The displayed summary is intentionally bounded and uses sampled DFT windows, not a full-resolution spectrogram. No playback or application-parity claim is made.
- Parent spot-check passed; unrelated modified/untracked prototype and `.atl/` paths were preserved. No source changes were needed after the checks.
- Next step: commit only the five PD-84-owned paths, then record the evidence in Jira and transition PD-84 if Jira acceptance is satisfied.

## Relevant files
- `App/AudioForgeApp.swift` — native audio picker, background analysis, waveform/spectrogram, calibrated axes, zoom/navigation, and empty/loading/error states.
- `Bridge/include/AudioForgeBridge.h`, `Bridge/src/AudioForgeBridge.mm` — immutable UI-facing analysis snapshot; bounded DFT windows and sample-derived waveform peak buckets.
- `Tests/Bridge/bridge_smoke_test.mm` — deterministic 512 Hz tone and invalid-request coverage for calibrated bridge output and sample/spectrum separation.
- `API/audioforge/engine.h`, `Engine/src/engine.cpp` — calibrated bounded DFT API and implementation from PD-83.
- `Tests/Engine/engine_api_smoke_test.c` — calibrated DFT fixture coverage.
- `CMakeLists.txt` — registered Engine tests; no UI-specific target observed.
