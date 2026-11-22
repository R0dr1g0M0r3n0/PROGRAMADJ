# PD-31 — Sample-zoom Draw interface

## Objective

Build a native macOS sample-zoom editing surface that displays actual PCM samples and maps viewport coordinates to sample frames accurately, then connects edits to the real DSP engine without modifying source audio or Rekordbox data.

## Problem and motivation

PD-30 provides bounded sample interpolation and smoothing, but the current SwiftUI waveform shows only a summarized peak envelope and cannot display individual PCM samples or apply Draw gestures to the engine. The user wants to review the evolving interface graphically and give iterative feedback.

## Scope

- Jira PD-31 only, in sequence: PD-89 viewport/sample rendering and hit testing, then PD-90 real edit gesture integration.
- Native macOS app is SwiftUI. Keep sample-coordinate logic testable independently of view rendering.
- Reuse the PD-30 interleaved sample-buffer contract: zero-based frame/channel indices, half-open ranges, immutable input and separate output.
- The sample view must use real decoded PCM samples and explicit viewport bounds; the existing 60-second analysis summary is not sample-level source data.
- Preserve original audio and Rekordbox library. No writes to source files; only explicit working buffers may change.
- Follow the existing dark/blue Cross Music Editor design direction and present a visible native build for user feedback as soon as a meaningful screen is available.
- Stereo Draw behavior for PD-90: edit only the explicitly selected channel; do not link left/right by default. The user approved this recommendation with “sigue” after it was presented; keep the target channel visible in the UI.
- Preserve all unrelated modified/untracked paths, including the existing prototype and design artifacts. Do not stage them.
- No push, PR, or remote operation.

## Constraints

- Strict TDD is enabled by repository `AGENTS.md`; exact runner for viewport mapping is the existing `AudioForgePlaybackTimelineTests` CMake target and CTest registration.
- Earlier gate PD-30 was verified `Listo` in Jira before starting this task.
- Any UI-only fake edit is unacceptable; visible sample rendering may be read-only until PD-90 connects real operations.
- Keep user-facing interface iterative; ask the user for feedback when the actual app screen can be viewed, not before unrelated groundwork.
- Delivery strategy: `ask-on-risk`; no PR action is authorized.

## Acceptance criteria

- The viewport can display individual actual PCM samples at supported zoom levels, not only peak summaries or synthetic placeholders.
- Pixel/sample-frame conversion is deterministic, bounded, and tested at viewport edges, zoom limits, and out-of-range coordinates.
- Rendering remains responsive and does not load the entire audio into a view model merely to show a bounded region.
- Editing gestures ultimately invoke real engine operations, preserve source/input samples, and leave non-target channels/frames unchanged.
- PD-89/PD-90 record exact checks/results/limitations; user can review a graphical native screen during development.

## Checklist

- [x] PD-89: Correct the verified requested-viewport/cache identity defects and stale asynchronous analysis completion race, add regression coverage, and revalidate the bounded actual-PCM sample view. Jira comment 10105 recorded evidence and PD-89 transitioned to `Listo`; corrective commits include `356f044` and `d6e7618`.
- [x] PD-90 implementation: Connect bounded Draw gestures through SwiftUI, native bridge, and DSP; only the explicitly selected channel is written into a separate in-memory working buffer. Focused DSP, Bridge, timeline mapping, engine API, and app build checks passed. Native gesture interaction in the running app remains pending because it was showing a user's already-loaded track and zooming/loading it would violate the no-user-media inspection constraint.
- [ ] PD-90 visual acceptance: Inspect the new channel selector and real PCM Draw gesture in the built app using an approved non-user fixture, with no playback or source-file writes.
- [ ] Close PD-31 only after both subtasks are `Listo`, evidence is recorded, and the app's visible Draw behavior is demonstrated without placeholder edits.

## Verification

- `cmake --build build --config Debug --target AudioForgePlaybackTimelineTests`
- `ctest --test-dir build -C Debug --output-on-failure -R '^AudioForgePlaybackTimelineTests$'`
- `cmake --build build --config Debug --target AudioForgeBridgeTests` (when PD-90 touches the bridge)
- `ctest --test-dir build -C Debug --output-on-failure -R '^AudioForgeBridgeTests$'` (when PD-90 touches the bridge)
- Native app build/run command to be confirmed from repository project configuration before use.
- `git diff --check`

## Execution tracking

- Route: delegated direct. PD-31 mapping crosses SwiftUI, PCM loading, timeline coordinates, bridge/API, and test wiring (4+ files); a delegated read-only explorer completed the architecture map before any source write.
- Strict TDD source: repository `AGENTS.md`; PD-89 focused CMake/CTest target listed above. Confirm command availability and project build wiring before implementation.
- Jira at start (2026-11-22): PD-30 `Listo`, PD-31 `En curso`, PD-89 and PD-90 `Por hacer`. Current reconciled state: PD-89 `Listo` (comment 10105), PD-90 `En curso`, PD-31 `En curso`.
- Architecture map: `App/AudioForgeApp.swift` (`AnalysisWorkbench`, `waveformCanvas`, `visibleRange`) renders a peak-envelope Canvas; `prepareAnalysis(from:)` retains analysis summaries after reading up to 60 seconds; `PlaybackController` owns an `AVAudioFile` but not an editable PCM buffer. `App/PlaybackTimeline.swift` maps seconds to frames, not pixels to frames. `Bridge/include/AudioForgeBridge.h` and `Bridge/src/AudioForgeBridge.mm` expose analysis only. PD-30 engine operations are in `API/audioforge/engine.h` and `Engine/src/engine.cpp`.
- PD-89 boundary: actual bounded PCM sample window, visible sample-level viewport, viewport/pixel/frame hit testing, with pure logic and tests. PD-90 boundary: gesture-to-real-engine connection through the bridge and source-preservation/integration evidence.
- Product decision resolved for PD-90 (2026-11-22): the assistant recommended editing only the explicitly selected channel to avoid accidental changes to the opposite side; the user replied “sigue” to that recommendation. Implement selected-channel-only behavior, expose the target clearly, and never apply stereo-linked edits implicitly.
- PD-90 execution authorized (2026-11-22): route is delegated direct to the assigned single writer; scope includes the smallest real bounded sample-replacement/draw contract across DSP/API, bridge, SwiftUI, and tests. Strict TDD is enabled by `AGENTS.md`: write focused failing tests first (RED), implement (GREEN), refactor, verify, and commit only PD-90 files. Do not touch media, persistence, playback, undo/redo, Jira, prototypes, or unrelated dirty paths. Preserve immutable source and use a separate output buffer; target the visible selected channel only.
- PD-90 strict TDD RED (2026-11-22): after adding tests only, `cmake --build build --config Debug --target AudioForgeDSPTests` failed at link with undefined `_audioforge_sample_edit_draw`; `cmake --build build --config Debug --target AudioForgePlaybackTimelineTests` failed because `SampleDrawStroke` and `SampleDrawSegment` were not defined; `ctest --test-dir build -C Debug --output-on-failure -R '^AudioForgeBridgeTests$'` aborted with `+[AudioForgeBridge drawSamples:frameCount:channelCount:sampleRate:channelIndex:startFrame:drawnSamples:error:]: unrecognized selector`. These are the expected missing-implementation failures.
- PD-90 implementation: added `audioforge_sample_edit_draw`, which validates a half-open range, one channel, exact stroke length, finite normalized amplitudes, output format/capacity, and separate non-overlapping buffers before copying the complete input and replacing only selected-channel samples. The bridge exposes this operation for interleaved PCM. SwiftUI reads a bounded all-channel PCM window, displays a visible Left/Right or channel selector, maps vertical drag amplitude and horizontal sample coordinates to a contiguous stroke, calls the bridge, and stores only the returned in-memory working buffer; it does not write the source file or persist edits. Inter-sample gaps in pointer events are filled linearly; no interpolation/smoothing engine operation is misused as Draw.
- PD-90 strict TDD GREEN: `cmake --build build --config Debug --target AudioForgeDSPTests` — passed; `ctest --test-dir build -C Debug --output-on-failure -R '^AudioForgeDSPTests$'` — 1/1 passed (selected channel/span only, opposite channel/outside samples unchanged, immutable input, invalid bounds/channel/count/NaN/out-of-range/null samples preserve output samples and metadata). `cmake --build build --config Debug --target AudioForgePlaybackTimelineTests` — passed; `ctest --test-dir build -C Debug --output-on-failure -R '^AudioForgePlaybackTimelineTests$'` — 1/1 passed (pixel/frame mapping, normalized amplitude, skipped-frame filling, clamping, invalid geometry). `cmake --build build --config Debug --target AudioForgeBridgeTests` — passed; `ctest --test-dir build -C Debug --output-on-failure -R '^AudioForgeBridgeTests$'` — 1/1 passed (stereo selected-channel bridge and invalid non-finite stroke). `cmake --build build --config Debug --target AudioForgeEngineTests` — passed; combined CTest `ctest --test-dir build -C Debug --output-on-failure -R '^(AudioForgeEngineTests|AudioForgeDSPTests|AudioForgeBridgeTests|AudioForgePlaybackTimelineTests|AudioForgePlaybackControllerTests)$'` — 5/5 passed. `cmake --build build --config Debug --target AudioForge` — passed; `git diff --check` — passed.
- PD-90 GUI validation limitation: the running native app was inspected via accessibility tree and screenshot; it showed the existing track “Celeda - The Underground (Addictive Trip Mix)” at peak-envelope zoom, before the newly built binary was relaunched. No UI controls were used, no audio played, and no user media was opened or modified. The Draw channel selector/gesture was therefore not visually exercised. Rollback boundary: only the PD-90 hunks in `API/audioforge/engine.h`, `Engine/src/engine.cpp`, `Bridge/include/AudioForgeBridge.h`, `Bridge/src/AudioForgeBridge.mm`, `App/PlaybackTimeline.swift`, `App/AudioForgeApp.swift`, the three corresponding tests, and this tracker.
- PD-90 implementation work-unit commit: `36a123197f8383fb659d61ccecb11754f52ec2cd` (`feat(draw): connect bounded sample drawing`); only the nine PD-90 source/test files and this task tracker were included. Unrelated dirty/untracked worktree paths remain unstaged and untouched.
- Visible prototype `prototypes/ui-shell/` contains synthetic Sample Repair data and is not evidence of real editing. Prefer a native app build for user visual review.
- Initial unrelated dirty/untracked paths to preserve: `odd/tasks/cross-music-editor-browser-mockup.md`, `prototypes/ui-shell/{app.js,index.html,studio.css,ui-shell.test.mjs}`, `.atl/`, `.vscode/`, and `docs/design/cross-ui-mockup/`.
- PD-89 implementation: `SampleViewport` maps pointer x-coordinates to bounded zero-based frames and frames to pixel-cell centers; the SwiftUI waveform now reads at most 8,192 real mono PCM frames from the source file at high zoom, draws those samples, and reports the hovered source frame. Reads happen through a separate `AVAudioFile` reader and never modify or audition the source. Zoomed-out view retains the existing peak envelope; PD-90 gestures and channel selection remain deferred.
- PD-89 strict TDD evidence: RED — `cmake --build build --config Debug --target AudioForgePlaybackTimelineTests` failed as expected because the newly added tests could not find `SampleViewport`; GREEN — the same build succeeded and `ctest --test-dir build -C Debug --output-on-failure -R '^AudioForgePlaybackTimelineTests$'` passed 1/1. The playback-controller regression test also passed 1/1. The native app built successfully with `cmake --build build --config Debug --target AudioForge` and was launched from `build/Debug/Cross Music Editor.app`; no audio was played. User visual feedback and validation with an explicitly selected real source remain pending.
- PD-89 work-unit commit: `75360e40ed765585444c2e37b15ad87278a231e8` (`feat(ui): add bounded sample viewport inspection`).
- PD-89 corrective work was reopened after independent verification of commit `75360e40ed765585444c2e37b15ad87278a231e8`: (1) `loadSampleWindow` returned when a requested range was contained by cached PCM, while `visibleRange` continued using the cached bounds, so zoom/pan showed the wrong requested interval; (2) `load(_:)` did not invalidate the prior PCM window on a source URL change, allowing stale samples to be reused/rendered when bounds matched. Existing timeline tests covered coordinate arithmetic only, not these state transitions. Both findings were resolved by the corrective commit below.
- PD-89 corrective TDD: tracker reopened before correction; added regression tests first. RED — `cmake --build build --config Debug --target AudioForgePlaybackTimelineTests` failed with exit 65 because `SampleWindowViewportState` did not exist (the initial draft also lacked `Foundation` import for `URL`; adding the import isolated the intended missing-type RED). GREEN — the same target build passed, followed by `ctest --test-dir build -C Debug --output-on-failure -R '^AudioForgePlaybackTimelineTests$'` passing 1/1. The new tests prove an in-cache viewport request updates the requested bounds while reusing PCM and a different source URL cannot render/reuse the old cache.
- PD-89 corrective implementation: added a small testable `SampleWindowViewportState` that separates requested bounds/source identity from cached PCM bounds/source identity. Rendering, time range, and hover mapping now use requested bounds; cache reuse is allowed only for matching source URLs whose cached range contains the request. Loading a new URL clears the PCM and invalidates in-flight requests before analysis starts. Source reads remain bounded to 8,192 frames and read-only; no editing gestures or user media were used.
- PD-89 corrective verification: `cmake --build build --config Debug --target AudioForgePlaybackTimelineTests` — passed; `ctest --test-dir build -C Debug --output-on-failure -R '^AudioForgePlaybackTimelineTests$'` — 1/1 passed; `ctest --test-dir build -C Debug --output-on-failure -R '^AudioForgePlaybackControllerTests$'` — 1/1 passed; `cmake --build build --config Debug --target AudioForge` — passed (only existing duplicate-library and skipped-AppIntents-metadata warnings); `git diff --check` — passed. No playback or source file selection occurred.
- PD-89 corrective work-unit commit: `356f044` (`fix(ui): keep sample viewport aligned with source cache`), containing only `App/AudioForgeApp.swift`, `App/PlaybackTimeline.swift`, `Tests/Playback/playback_timeline_test.swift`, and this tracker.
- PD-89 was reopened after independent verification found that `prepareAnalysis(from:)` could finish after a different source was selected and still publish stale presentation/error state or request a PCM window for the old URL. The tracker was reopened before code changes.
- PD-89 async-race strict TDD: added `testStaleAnalysisCompletionIsRejectedAfterNewerRequest` first. RED — `cmake --build build --config Debug --target AudioForgePlaybackTimelineTests` failed with exit 65 because `AnalysisRequestGeneration` was not defined (expected missing-policy failure). GREEN — after adding the request-generation policy, the same build passed and focused CTest passed 1/1. The deterministic synthetic test starts requests for track A then B, rejects A's late completion token, and accepts B's token. No audio file was opened or played.
- PD-89 async-race implementation: `AnalysisWorkbench.load(_:)` now issues a fresh request UUID for each selected source and checks it after detached analysis returns and before publishing either result or error. Stale completions exit before changing presentation, error, loading state, or requesting the sample window. The small `AnalysisRequestGeneration` policy lives in `App/PlaybackTimeline.swift` so the ordering rule is tested without real audio or UI timing.
- PD-89 async-race verification: `cmake --build build --config Debug --target AudioForgePlaybackTimelineTests` — passed; `ctest --test-dir build -C Debug --output-on-failure -R '^AudioForgePlaybackTimelineTests$'` — 1/1 passed; `ctest --test-dir build -C Debug --output-on-failure -R '^AudioForgePlaybackControllerTests$'` — 1/1 passed; `cmake --build build --config Debug --target AudioForge` — passed (existing warning: AppIntents metadata extraction skipped because the framework is not linked); `git diff --check` — passed. No audio playback, user files, Jira, or prototypes were used.
- PD-89 async-race limitation: the regression exercises the source-request acceptance policy deterministically, not an end-to-end delayed AVAudioFile analysis task; app compilation confirms the UI completion guard is wired to that policy.
- PD-89 async-race work-unit commit: `d6e7618fb3996453d59a7a9d3e7b51454d4a3bd9` (`fix(ui): reject stale sample analysis results`).
- PD-89 final independent verification (2026-11-22): verified source-request UUID guard rejects stale success/error completions before publishing UI state or requesting old-source PCM. Focused CTest passed 1/1 and a parent spot-check passed 1/1. The reviewer confirmed the limitation above: synthetic generation-policy test, not a delayed AVAudioFile end-to-end race. Jira comment 10105 and transition response confirmed PD-89 `Listo`.
- RDD remained globally off. Informational risk assessment was unassessable/high due pre-existing unrelated untracked files; no native review lifecycle was started. Independent verification and focused checks were used. No unrelated paths were staged.
- Next: obtain an approved non-user PCM fixture for visual verification of the new channel selector and Draw gesture, then record user-visible evidence before transitioning PD-90 or closing PD-31. The current UI build succeeds, but GUI gesture validation remains pending.

## Relevant files

- `App/AudioForgeApp.swift` — SwiftUI workbench and current waveform view.
- `App/PlaybackTimeline.swift` — frame/seconds mapping, candidate home for viewport arithmetic.
- `Tests/Playback/playback_timeline_test.swift` — focused timeline tests.
- `Bridge/include/AudioForgeBridge.h`, `Bridge/src/AudioForgeBridge.mm` — native engine bridge, currently analysis-focused.
- `API/audioforge/engine.h`, `Engine/src/engine.cpp` — PD-30 bounded DSP API/implementation.
- `CMakeLists.txt` — current native test targets.
