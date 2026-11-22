# PD-30 — Bounded sample-edit operations

## Objective

Implement safe, bounded sample-level operations for channel-specific edits, interpolation, and smoothing, with exact affected intervals and no change to duration or sample rate.

## Problem and motivation

PD-29 provides playback and timeline navigation. Phase 5 needs deterministic DSP primitives beneath the later sample-zoom Draw interface so users can correct a small region without rewriting the original track or touching the Rekordbox library.

## Scope

- Jira PD-30 only, in required order: PD-87 tests first, then PD-88 implementation and numerical checks.
- Keep operations in the existing DSP/API boundary unless repository evidence requires otherwise.
- Use the user-approved sample-edit contract: zero-based frame coordinates, half-open range `[start_frame, end_frame)`, zero-based channel index within interleaved frames, and separate input/output buffers so the input/original remains unchanged.
- Make interpolation/smoothing algorithms and invalid-input behavior deterministic and explicit in the implementation/API; keep them bounded to the requested region.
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

- [ ] PD-87: Add focused failing tests for exact sample bounds, channel isolation, interpolation, smoothing, and invalid inputs; observe RED before implementation.
- [ ] PD-88: Implement the smallest API/DSP change that satisfies those tests, preserving duration, sample rate, non-target samples/channels, and source files.
- [ ] Verify focused DSP test, applicable harness/full checks, `git diff --check`, and synthetic-buffer preservation; record exact outcomes.
- [ ] Update Jira PD-87, PD-88, and PD-30 only when their evidence meets their acceptance criteria; do not advance to PD-31 until PD-30 is complete.

## Verification

- `cmake --build build --config Debug --target AudioForgeDSPTests`
- `ctest --test-dir build -C Debug --output-on-failure -R '^AudioForgeDSPTests$'`
- `python3 -m unittest discover -s Tests/Harness -p 'test_*.py'`
- `git diff --check`

## Execution tracking

- Route: delegated direct. The PD-30 implementation map spans the public API, DSP implementation, existing DSP test harness, and CMake registration; a read-only delegated explorer completed the map before any source write.
- Strict TDD source: repository `AGENTS.md`; exact target `AudioForgeDSPTests` and CTest runner above. RED has not yet been run.
- Jira at start (2026-11-22): PD-6 is `Por hacer`; PD-30, PD-87, and PD-88 are `Por hacer`; predecessor PD-29 is `Listo`.
- Current implementation boundary: `API/audioforge/engine.h`, `Engine/src/engine.cpp`, and the focused DSP test source; `CMakeLists.txt` already registers `AudioForgeDSPTests`, so do not edit it without new evidence.
- Do not infer sample-edit behavior from the older half-open time-transform precedent; the user explicitly approved the contract above. The API must document it directly.
- Delegated PD-87 writer attempt (2026-11-22): blocked before inspection or edits; the worker reported “no usable delegation tools in its session.” No RED command ran and no source files changed. Do not implement PD-87 inline; resume only when a delegated writer has usable repository tools.
- PD-87 delegated writer follow-up (2026-11-22): access gate passed; requested skills were read; existing public API/test code was inspected. The repository exposes buffer import/export and gain only, with no bounded sample-edit declarations or interpolation/smoothing algorithm contract. A correct expected-output test is blocked by unspecified interpolation definition (what is interpolated and endpoint/sample-position rules) and smoothing definition (kernel/window, edge handling, and blend behavior). No source/test declarations were added and the focused RED build was not run because doing so would require inventing semantics. PD-87 remains blocked pending those algorithm details.
- Delegation retrieval failure (2026-11-22): the follow-up worker reported that its runtime could not resolve the spawned agent ID after two attempts: `invalid agent id 01a2016b-47f6-79a0-b30f-0641a1a74a146: Error(ParseGroupLength { group: 4, len: 13, index: 25 })`. Parent `git status` confirmed there are no changes in the mapped PD-87 source/test paths. No RED command ran. Parent read-back confirmed the worker's documentation-only commit `6ddab9e` (`docs(pd-87): record blocked algorithm contract`); no source implementation commit exists.
- Unrelated worktree state at start: modified `odd/tasks/cross-music-editor-browser-mockup.md`, `prototypes/ui-shell/{app.js,index.html,studio.css,ui-shell.test.mjs}`; untracked `.atl/`, `.vscode/`, and `docs/design/cross-ui-mockup/`. Preserve all.
- This PD-87 follow-up changed only this tracker; no source/test changes, builds, Jira transitions, pushes, or PRs were made. The tracker update records the unresolved algorithm contract and that RED was not run.

## Relevant files

- `API/audioforge/engine.h` — public C API and interleaved sample-buffer contract.
- `Engine/src/engine.cpp` — DSP operation implementations and buffer validation.
- `Tests/DSP/gain_quality_safety_test.cpp` — existing focused DSP test target precedent.
- `CMakeLists.txt` — existing `AudioForgeDSPTests` CTest registration.
- `docs/design/audioforge-studio-dark/README.md` — conceptual sample Draw and source-preservation intent.
