# PD-30 — Bounded sample-edit operations

## Objective

Implement safe, bounded sample-level operations for channel-specific edits, interpolation, and smoothing, with exact affected intervals and no change to duration or sample rate.

## Problem and motivation

PD-29 provides playback and timeline navigation. Phase 5 needs deterministic DSP primitives beneath the later sample-zoom Draw interface so users can correct a small region without rewriting the original track or touching the Rekordbox library.

## Scope

- Jira PD-30 only, in required order: PD-87 tests first, then PD-88 implementation and numerical checks.
- Keep operations in the existing DSP/API boundary unless repository evidence requires otherwise.
- Use the user-approved sample-edit contract: zero-based frame coordinates, half-open range `[start_frame, end_frame)`, zero-based channel index within interleaved frames, and separate input/output buffers so the input/original remains unchanged.
- Working numerical defaults for the first implementation (synthetic tests only; user can revise before UI rollout): interpolation fills `[start_frame, end_frame)` linearly between unchanged neighboring samples at `start_frame - 1` and `end_frame`; smoothing uses a centered three-sample box average from the immutable input; both write only the requested channel/range to the separate output buffer. Interpolation ranges without both anchors are invalid. Smoothing at the outer buffer edge repeats the nearest edge sample for reads.
- Document invalid-input behavior in the public API; validate all parameters before writing output so a rejected call cannot partially process a buffer.
- No Draw UI, bridge, persistence, audio-file I/O, or Rekordbox-library changes in this task.

## Constraints

- Strict TDD is enabled by repository `AGENTS.md`: observe RED before implementation, then GREEN and REFACTOR.
- Preserve the source audio and imported Rekordbox library. Operate only on the explicitly supplied working sample buffer; no file writes.
- Preserve all pre-existing unrelated modified and untracked paths; stage only files in this task's authorized scope.
- Use Conventional Commits; no AI attribution. Do not push or create a PR.
- User wants to see the UI evolve and will provide feedback; this task is DSP/API groundwork, not the visible Draw interface.
- User-approved contract (2026-11-22): zero-based sample-frame coordinates; inclusive start/exclusive end (`[start_frame, end_frame)`); zero-based channel indexing; read source samples and write to a separate destination/working buffer. This protects the source at the cost of an additional destination buffer.

## Acceptance criteria

- Only the requested channel and exact requested sample interval are modified.
- Channel-specific operations do not alter other channels; frame count, duration, and sample rate remain unchanged.
- Interpolation and smoothing have deterministic, tested behavior and explicit bounds.
- Invalid requests fail safely without corrupting samples outside the requested region.
- PD-87/PD-88 have reproducible RED/GREEN evidence, exact commands/results/limitations, and source-preservation checks.

## Checklist

- [x] PD-87: Add focused failing tests for exact sample bounds, channel isolation, source preservation, and invalid bounds; observe RED before implementation. RED evidence is recorded below; PD-88 supplies the corresponding behavior implementation.
- [x] PD-88: Implement the smallest API/DSP change that satisfies those tests, preserving duration, sample rate, non-target samples/channels, and source files.
- [x] Verify focused DSP test, applicable harness/full checks, `git diff --check`, and synthetic-buffer preservation; record exact outcomes.
- [ ] Update Jira PD-87, PD-88, and PD-30 only when their evidence meets their acceptance criteria; do not advance to PD-31 until PD-30 is complete.

## Verification

- `cmake --build build --config Debug --target AudioForgeDSPTests`
- `ctest --test-dir build -C Debug --output-on-failure -R '^AudioForgeDSPTests$'`
- `python3 -m unittest discover -s Tests/Harness -p 'test_*.py'`
- `git diff --check`

## Execution tracking

- Route: delegated direct. The PD-30 implementation map spans the public API, DSP implementation, existing DSP test harness, and CMake registration; a read-only delegated explorer completed the map before any source write.
- Strict TDD source: repository `AGENTS.md`; exact target `AudioForgeDSPTests` and CTest runner above. PD-87 RED was observed on 2026-11-22; PD-88 GREEN and REFACTOR are complete below.
- Jira initial state (2026-11-22): PD-6 was `Por hacer`; PD-30, PD-87, and PD-88 were `Por hacer`; predecessor PD-29 was `Listo`. Current reconciled state after PD-30 completion: PD-87 `Listo`, PD-88 `Listo`, PD-30 `Listo`; PD-31 is `En curso` as the next sequential task.
- Current implementation boundary: `API/audioforge/engine.h`, `Engine/src/engine.cpp`, and the focused DSP test source; `CMakeLists.txt` already registers `AudioForgeDSPTests`, so do not edit it without new evidence.
- Do not infer sample-edit behavior from the older half-open time-transform precedent; the user explicitly approved the contract above. The API must document it directly.
- Delegated PD-87 writer attempt (2026-11-22): blocked before inspection or edits; the worker reported “no usable delegation tools in its session.” No RED command ran and no source files changed. Do not implement PD-87 inline; resume only when a delegated writer has usable repository tools.
- PD-87 delegated writer follow-up (2026-11-22): access gate passed; requested skills were read; existing public API/test code was inspected. The repository exposes buffer import/export and gain only, with no bounded sample-edit declarations or interpolation/smoothing algorithm contract. The missing numerical behavior now has working defaults above so test-first work can proceed without blocking; these are synthetic-only starting assumptions and may be revised from user feedback before UI rollout. That writer added no source/test declarations and did not run the focused RED build.
- Delegation retrieval failure (2026-11-22): the follow-up worker reported that its runtime could not resolve the spawned agent ID after two attempts: `invalid agent id 01a2016b-47f6-79a0-b30f-0641a1a74a146: Error(ParseGroupLength { group: 4, len: 13, index: 25 })`. Parent `git status` confirmed there are no changes in the mapped PD-87 source/test paths. No RED command ran. Parent read-back confirmed the worker's documentation-only commit `6ddab9e` (`docs(pd-87): record blocked algorithm contract`); no source implementation commit exists.
- Unrelated worktree state at start: modified `odd/tasks/cross-music-editor-browser-mockup.md`, `prototypes/ui-shell/{app.js,index.html,studio.css,ui-shell.test.mjs}`; untracked `.atl/`, `.vscode/`, and `docs/design/cross-ui-mockup/`. Preserve all.
- Earlier blocked PD-87 follow-up changed only this tracker; it did not run RED. The later authorized PD-87 writer added the API contract and tests, then observed the expected unresolved-symbol RED without implementing behavior.
- User-authorized direct single-writer PD-87 execution (2026-11-22): repository access was proven by reading this tracker and checking `git status`; all three specifically requested skills were read. The user explicitly prohibited nested agents for this task, so the route is direct single-writer despite the ordinary multi-file delegation boundary. Added API declarations/docs in `API/audioforge/engine.h` and focused tests in `Tests/DSP/gain_quality_safety_test.cpp`; no DSP behavior or CMake changes were made. The tests cover interpolation's exact target frame and channel, source preservation, frame/channel/sample-rate metadata, smoothing's centered 3-sample average with clamped edges, empty/out-of-bounds ranges, invalid channel, and missing interpolation anchors. The interpolation fixture expects 30.0 at frame 2, linearly between source anchors 20.0 at frame 1 and 40.0 at frame 3.
- PD-87 strict-TDD RED (2026-11-22): ran only `cmake --build build --config Debug --target AudioForgeDSPTests`. It compiled the test and engine, then failed at link with exit code 65 because `_audioforge_sample_edit_interpolate` and `_audioforge_sample_edit_smooth` are declared/referenced but not yet implemented. An independent delegated spot-check reran the same command once and confirmed the same exit code and unresolved symbols; no source files changed during that check. This is the expected RED for PD-88; no test executable ran and no GREEN/REFACTOR or broader checks were attempted. Build log also reported the existing `ZERO_CHECK` script phase runs every build because dependency analysis is disabled; no CMake edits were made.
- PD-87 files changed: `API/audioforge/engine.h`, `Tests/DSP/gain_quality_safety_test.cpp`, and this tracker. Test/API work-unit commit: `41d12750db3a3d5e077de579b3872bb245d93f4a` (`test(dsp): define bounded sample edit contract`); evidence follow-up commit: `644c1d91f540de49df87a8915f11cd82755635bc` (`docs(pd-87): record work unit commit`). Preserve unrelated dirty paths listed above. No Jira update, push, or PR had been made at that point. That progress note was superseded by the PD-88 implementation and verification recorded below; Jira remains unchanged.
- PD-88 strict-TDD GREEN (2026-11-22): implemented both bounded operations in `Engine/src/engine.cpp`. Interpolation linearly fills only the requested channel/range between the immutable left/right anchors using double-precision intermediate arithmetic; smoothing computes a centered three-source-sample average and clamps edge reads. Both validate buffer structs, metadata, range, channel, capacity, pointer presence, and source/destination overlap before copying source to output; rejected requests leave sample storage and output metadata untouched. Added a synthetic overlap-rejection assertion to `Tests/DSP/gain_quality_safety_test.cpp`. The original input is read-only and no files/audio are read or written.
- PD-88 verification (2026-11-22): `cmake --build build --config Debug --target AudioForgeDSPTests` — exit 0, `** BUILD SUCCEEDED **`; `ctest --test-dir build -C Debug --output-on-failure -R '^AudioForgeDSPTests$'` — exit 0, 1/1 passed; `python3 -m unittest discover -s Tests/Harness -p 'test_*.py'` — exit 0, 16 tests passed; `git diff --check` — exit 0. Synthetic tests confirm exact range/channel values, unchanged metadata, immutable input, invalid-range no-write behavior, and rejection of aliased source/destination buffers. No real audio was used. REFACTOR consisted of shared validate/copy-preparation helpers to keep both operations' validation and source-copy behavior consistent; all four checks passed again after the added overlap test.
- PD-88 verification follow-up (2026-11-22): added focused synthetic assertions in `Tests/DSP/gain_quality_safety_test.cpp` for interpolation across three consecutive target frames in `[1,4)`, including expected anchor-linear values, unchanged channel/outside-range samples, immutable input, and unchanged frame/channel/sample-rate metadata. The pre-existing implementation passed this contract; no behavior fix was needed. `cmake --build build --config Debug --target AudioForgeDSPTests` — exit 0, `** BUILD SUCCEEDED **`; `ctest --test-dir build -C Debug --output-on-failure -R '^AudioForgeDSPTests$'` — exit 0, 1/1 passed; `git diff --check` — exit 0.
- PD-88 files changed: `Engine/src/engine.cpp`, `Tests/DSP/gain_quality_safety_test.cpp`, and this tracker. Work-unit commit: `8b2aaca` (`feat(dsp): implement bounded sample edits`). Limitations: defaults remain provisional synthetic DSP behavior; there is no Draw UI, file I/O, persistence, bridge, or Rekordbox integration in this task. Jira evidence was added to PD-88 comment 10103; PD-88 transitioned to `Listo`.
- PD-30 parent closure (2026-11-22): PD-87 comment 10102 recorded the RED evidence and PD-87 transitioned to `Listo`; PD-30 comment 10104 recorded both subtasks, test outcomes, commits, and limitations; PD-30 transitioned to `Listo`. PD-31 was then moved to `En curso`. Jira current statuses were returned directly by the transition operations.
- Independent PD-88 review found no contract mismatch. It identified missing explicit multi-frame interpolation coverage; added in `a3af682` (`test(dsp): cover multi-frame interpolation`). The new test verifies three consecutive interpolated frames, non-target samples/channels, immutable input, and metadata. The implementation passed without behavior changes. An independent CTest run and a parent spot-check each passed 1/1.
- RDD status during this work: off (global). The informational risk assessment was unassessable/high because unrelated untracked files existed; no native review lifecycle was started. Independent verification was performed instead. Unrelated paths remain untouched.
- Next: continue PD-31 after completing a read-only map of the actual native UI-to-engine sample editing path. The user wants to see the graphical interface evolve and give iterative feedback; no UI implementation has started in this task yet.

## Relevant files

- `API/audioforge/engine.h` — public C API and interleaved sample-buffer contract.
- `Engine/src/engine.cpp` — DSP operation implementations and buffer validation.
- `Tests/DSP/gain_quality_safety_test.cpp` — existing focused DSP test target precedent.
- `CMakeLists.txt` — existing `AudioForgeDSPTests` CTest registration.
- `docs/design/audioforge-studio-dark/README.md` — conceptual sample Draw and source-preservation intent.
