# PD-29 — Playback and timeline navigation

## Objective
Implement playback, pause, seeking, selection preview, and shared-project state synchronization, then verify navigation and failure handling in the order PD-85 → PD-86.

## Problem and motivation
PD-28 delivers analysis visualization but explicitly has no playback. The engine audio process is unsupported, the SwiftUI `selectedTime` is only an analysis/playhead position, and project persistence is not connected to the app. PD-29 must add audio output without confusing the bounded analysis buffer with a full-track playback source or modifying source audio/DJ-library data.

## Scope
- PD-85: bounded Core Audio playback controller, app transport controls, position/seek integration, selected-range preview, cancellation, and audio-device error reporting.
- PD-86: reproducible integration checks for transport, selection/position synchronization, cancellation, device failures, and navigation boundaries.
- Keep playback source/lifetime distinct from the existing 60-second analysis snapshot.
- Inspect whether selected-range state is project-backed; Jira does not define whether it must persist across closing/reopening. Do not add a persistence contract without evidence or a confirmed requirement.
- No destructive sample editing, waveform redesign, unsupported metadata claims, or unrelated mockup changes.

## Constraints
- Strict TDD is enabled by the repository `AGENTS.md`: RED → GREEN → REFACTOR. Show a failing relevant check before source changes.
- Preserve user audio, Rekordbox library data, and unrelated dirty/untracked paths.
- Follow Jira order: PD-85 first; PD-86 only after PD-85 is accepted/Done.
- Receipt-driven development was read-only checked on 2026-11-19 and is globally off; do not start review.
- Conventional commits only; no AI attribution. Do not push or create a PR.
- Rough feature forecast: initially ~450, now measured at approximately 665 authored changed lines for PD-85-owned files. Delivery strategy is `ask-on-risk`; user chose `stacked-to-main` on 2026-11-19. Keep each review slice within ~400 changed lines; no remote PR/push is authorized by that choice.

## Acceptance criteria
- Play/pause and frame/time seeking drive actual audio output from the complete supported source, not only the analysis snapshot.
- Previewing a selected timeline range maintains coherent selection and playback position with the active project.
- Cancellation and unavailable/changed audio-device conditions are surfaced and recoverable without losing project/source data.
- PD-85 and PD-86 have reproducible evidence; exact commands/results, failures, skips, and limitations are recorded.
- Source audio and imported DJ-library data remain unchanged.

## Checklist
- [x] PD-85: Define/implement the transport controller and app boundary from existing APIs; add failing tests first. The existing candidate provides an AVAudioEngine/AVAudioPlayerNode controller and app transport; this work added an invalid-seek regression test before correcting timeline source code.
- [x] PD-85: Verify RED → GREEN → REFACTOR for failed-source replacement, timeline EOF/viewport logic, required builds/tests; record evidence. Automated coverage is observed below; actual output, cancellation during playback, and device-loss behavior still need runtime verification.
- [x] PD-85: Update task progress and Engram mirror; user confirmed audible playback and accepted the corrected output-warning layout.
- [x] PD-85-S1: Add frame/time timeline policy and boundary tests; commit `de1adff` (`feat(audio): add frame-based playback timeline`, 158 lines).
- [x] PD-85-S2: Add Core Audio controller and lifecycle tests with CMake wiring; commit `76a7f19` (`feat(audio): add Core Audio playback controller`, 327 lines).
- [x] PD-85-S3: Integrate transport/warning into SwiftUI and commit task evidence as `7c3f0a9` (`feat(ui): connect playback controls and error banner`, 171 changed lines).
- [x] PD-85 follow-up: Keep the audio-device warning fully visible at minimum window size. After the banner moved above the analysis panel, the user re-triggered the output-device change and confirmed it is no longer clipped.
- [x] PD-86-T1: Verify exact scheduled frames for play, pause/resume, active seek, and selection audition; test playhead updates, cancellation and stale completions, EOF, and both output failure paths.
- [x] PD-86-T2: Compare the generated WAV fixture byte for byte before and after playback operations. No user audio or DJ-library files were accessed.
- [x] PD-86-T3: Run targeted playback tests and applicable full checks, record exact results and limitations, and create the local PD-86 work-unit commit.
- [x] PD-86 handoff: Reconcile the Engram task mirror and run manual hardware/UI acceptance. Manual device-change path completed; physical unplug was not performed.
- [x] Close PD-29 only after PD-85 and PD-86 are Done with observed evidence. PD-85 and PD-86 are now Listo in Jira; PD-86's automated and manual route-change evidence is recorded in the issue and above.

## Verification
Use these existing documented checks as applicable, plus focused tests introduced for playback:
- `cmake --build build --config Debug --target AudioForgeEngineTests AudioForgeBridgeTests AudioForgeDJLibraryTests`
- `ctest --test-dir build -C Debug --output-on-failure`
- `xcodebuild -project build/AudioForgeStudio.xcodeproj -scheme AudioForge -configuration Debug -sdk macosx CODE_SIGNING_ALLOWED=NO build`
- `python3 -m unittest discover -s Tests/Harness -p 'test_*.py'`
- `python3 Harness/run_checks.py --config Debug`

## Execution tracking
- Route: delegated direct. PD-29 mapping spanned 4+ files and was completed read-only by a delegated explorer.
- Implementation writer: one bounded delegated writer for PD-85; PD-86 mapping is complete via delegated read-only exploration, and PD-86 implementation is delegated direct because source/test/CMake preparation spans 4+ files and its test seam may touch multiple non-trivial files.
- Strict TDD source: supplied repository `AGENTS.md` instructions; focused timeline and controller tests use CMake/CTest plus AVFoundation. PD-86 RED was observed before controller changes and again for the EOF regression before its fix.
- Authorized scope: complete PD-29 in Jira order; preserve unrelated modified/untracked prototype and design paths. User selected `stacked-to-main` for delivery slicing; this does not authorize push or PR creation. RDD remains off.
- Current status: PD-85 implementation, automated checks, and user acceptance are complete. The user confirmed the test tone is audible and revalidated that the orange output-change warning is fully visible after moving it above the analysis panel. Timeline `de1adff`, controller `76a7f19`, and UI/docs `7c3f0a9` work units are committed. Jira PD-85 is Listo and PD-86 is En curso; proceed with PD-86 verification.
- PD-86 delegated exploration (read-only): existing timeline tests cover frame/time bounds, EOF stop decisions, and viewport behavior; existing controller coverage only verifies invalid-source replacement clears old state. No controller test covers transport, selection scheduling, cancellation/stale completion, device configuration failure, or external source-byte preservation. The device-change handler stops playback and shows an error, but auto-reconnect has not been specified; do not add new recovery behavior without evidence. Use generated temporary files for preservation checks. Audible output/device removal and SwiftUI visual synchronization need manual hardware/UI validation; do not claim them from pure tests.
- Findings/fixes: AVAudioPlayerNode completion now requests `.dataPlayedBack`; EOF seeks invalidate the scheduled generation and stop the player; the analysis viewport follows the full-track playhead and labels its first-window analysis coverage; failed replacement loads cancel playback, release the prior security scope, and clear the prior source/transport state. Analysis still contains at most 60 seconds; no full-track analysis was added. No device-loss claim is made because no reproducible device-loss test was run. Playback transport remains app-local and is not persisted to ProjectPersistence.
- Verification evidence (2026-11-19): RED — `cmake --build /tmp/pd85-xcode-build --config Debug --target AudioForgePlaybackControllerTests` followed by `/tmp/pd85-xcode-build/Debug/AudioForgePlaybackControllerTests` exited 133 with `Fatal error: failed replacement must not retain the previous source name`. GREEN — `cmake --build build --config Debug --target AudioForgePlaybackTimelineTests AudioForgePlaybackControllerTests` succeeded; `ctest --test-dir build -C Debug --output-on-failure -R 'AudioForgePlayback(Controller|Timeline)Tests'` passed 2/2. Timeline tests cover EOF scheduling decisions, full-source viewport positioning past 60 seconds, invalid/non-finite inputs, and bounds. Controller test loads generated valid PCM WAV, rejects an invalid replacement, and verifies old source/duration/time are cleared and playback is stopped. Parent spot-check after the corrections: `ctest --test-dir build -C Debug --output-on-failure` passed 7/7 and `git diff --check` passed.
- Full checks: `cmake -S . -B build` succeeded; `cmake --build build --config Debug` succeeded; `ctest --test-dir build -C Debug --output-on-failure` passed 7/7; `xcodebuild -project build/AudioForgeStudio.xcodeproj -scheme AudioForge -configuration Debug -sdk macosx CODE_SIGNING_ALLOWED=NO build` succeeded (Xcode emitted duplicate-library, skipped AppIntents metadata, and stale-signature-path warnings); `python3 -m unittest discover -s Tests/Harness -p 'test_*.py'` passed 16 tests; `python3 Harness/run_checks.py --config Debug` passed 7/7. All build outputs were generated under ignored build directories or `/tmp`; user audio was not opened or modified.
- Warning-layout follow-up checks: Xcode app build passed; focused playback tests 2/2; full CTest 7/7; Python harness 16/16; `Harness/run_checks.py` 7/7; `git diff --check` clean. Existing benign warnings: duplicate `-lc++`/`-lobjc` and skipped AppIntents metadata. The live error banner could not be visually captured after the fix without changing the active system output device again.
- Delivery chain selected by user: `stacked-to-main`. Local work-unit boundaries (all PD-85 scoped): (1) timeline model/tests/CMake — `de1adff` (158 lines); (2) controller/tests/CMake — `76a7f19` (327 lines); (3) `App/AudioForgeApp.swift` and this task record — `7c3f0a9` (171 lines). Existing branch is `feature/cross-music-editor-browser-mockup`; do not alter or publish unrelated branch history in this task.
- PD-86 work unit: `8d1426d3a329d8c3480d03401a86e52629f8715d` (`fix(audio): synchronize EOF restart and verify playback`).
- PD-86 RED: `cmake --build build --config Debug --target AudioForgePlaybackControllerTests` exited 65 with `cannot find type 'PlaybackOutput' in scope` before controller edits. With the test seam in place, focused CTest exited 8 (1/2 passed) on `pre-EOF completion must not stop a restart`: replay scheduled frame zero but left the playhead at duration. Successful scheduling now publishes the scheduled start immediately. The refactor pass retained existing generation-token handling and isolated AVFoundation calls behind one main-actor output adapter.
- PD-86 GREEN: `cmake --build build --config Debug --target AudioForgePlaybackControllerTests AudioForge` exited 0 (`** BUILD SUCCEEDED **`; duplicate `-lc++`/`-lobjc` and skipped AppIntents metadata warnings). `ctest --test-dir build -C Debug --output-on-failure -R 'AudioForgePlayback(Controller|Timeline)Tests'` exited 0 (2/2 passed). `ctest --test-dir build -C Debug --output-on-failure` exited 0 (7/7 passed). `git diff --check` exited 0 with no output.
- PD-86 manual/agent UI evidence: Using the CUA control API, selected IN `9.318s` and OUT `49.519s`, started Audition selection, and observed the position advance from the selection start to OUT before stopping; the user confirmed the audio was audible (“sí”). Also observed normal Play advancing `10.72s` to `11.02s`, active seek jumping to `25.89s`, Pause capturing `29.99s`, and Play after seeking to EOF (`402.007s`) restarting near `0.29s`. The current app was left paused. This validates rendered transport state/position behavior but not sound quality for every action. No app source/audio was modified.
- PD-86 manual device-change evidence (2026-11-22): used a generated 20-second 48 kHz mono PCM sine-wave fixture at `/tmp/pd86-device-change.wav`; no user audio or Rekordbox library was opened. In Cross Music Editor, playback advanced from 0.29s. System Settings > Sound changed output from `USB Audio CODEC` to `Altavoces del MacBook Pro`; the app displayed “Playback error: The audio device changed or became unavailable. Press Play to reconnect.”, switched back to Play, disabled Stop, and held position at 4.389s. Restoring `USB Audio CODEC` (62% output volume, unmuted) did not auto-resume and left the warning until explicit Play. Pressing Play cleared the warning and advanced position to 4.714s; the app was paused at 9.021s afterward. The built-in speaker route showed system output at 0%/muted; no loud tone was emitted over that route. This validates route-change/error, stop/no-auto-resume, and explicit recovery. A physical unplug/replug of the USB interface was not tested. Original audio and DJ-library files remained untouched. No auto-reconnect or persistence was added.
- Manual-device-test constraint: CUA could inspect the Sound pane and change the output route; no CoreAudio routing API was exposed in the available tool inventory. The first attempt to bind the app by bundle ID was ambiguous because multiple AudioForge builds share that ID; selecting the explicit `Cross Music Editor` display name resolved the correct app. No app source/audio was modified.
- Jira closure (2026-11-22): PD-86 and PD-29 transitioned to `Listo` after confirming PD-85 was already `Listo` and recording PD-86 verification evidence in Jira. The manual evidence covers an output-route change, not physical unplug/replug. Do not start PD-30 without explicit authorization. Do not push or create PRs.

## Relevant files
- `App/AudioForgeApp.swift` — analysis UI, bounded analysis read, and bindings to the playback controller transport.
- `App/PlaybackController.swift`, `Tests/Playback/playback_controller_test.swift` — output boundary, transport state, and generated-fixture lifecycle regression coverage.
- `Bridge/include/AudioForgeBridge.h`, `Bridge/src/AudioForgeBridge.mm` — analysis/cancellation/time-transform bridge, no output controller.
- `API/audioforge/engine.h`, `Engine/src/engine.cpp` — borrowed sample-buffer and cancellation/time mapping APIs; engine process is currently unsupported.
- `ProjectPersistence/src/project_store.cpp`, `docs/project-manifest-v1.schema.json`, `docs/project-schema.md` — separate manifest persistence and selection-region model.
- `Tests/Engine/engine_api_smoke_test.c`, `Tests/Bridge/bridge_smoke_test.mm` — existing buffer, cancellation, and time-transform tests; no playback tests.
- `CMakeLists.txt`, `docs/module-boundaries.md` — native test targets and documented verification commands.
