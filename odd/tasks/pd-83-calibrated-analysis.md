# PD-83 — Calibrated analysis data pipeline

## Objective
Implement the smallest deterministic, in-memory analysis pipeline that produces calibrated time-frame and frequency-bin data for known-tone fixtures without decoding files, touching source bytes, or introducing UI/worker behavior.

## Scope
- Add a versioned C ABI for synchronous spectral analysis over an existing borrowed AudioForgeAudioBuffer.
- Use explicit rectangular-window DFT settings: caller supplies FFT size and hop size; output bins are `0..fftSize/2`, frequency is `bin * sampleRate / fftSize`, and frame starts are `frameIndex * hopSize`.
- Use the selected interleaved channel only; output caller-owned frame-major magnitudes and coordinate arrays.
- Add known-tone assertions, invalid-parameter checks, and input immutability checks to the existing Engine smoke test.

## Constraints
- Maximum three implementation files: `API/audioforge/engine.h`, `Engine/src/engine.cpp`, `Tests/Engine/engine_api_smoke_test.c`.
- No decoder, persistence, Bridge, UI, worker, allocation, or source-file I/O.
- Strict TDD: RED → GREEN → REFACTOR.
- Conventional commit; no AI attribution.

## Acceptance criteria
- Known tone appears at the expected calibrated frequency bin and frame coordinates.
- Invalid FFT/hop/output capacity/channel inputs fail without writing samples or metadata beyond documented reset fields.
- Input audio remains byte-for-byte unchanged.
- Existing API smoke coverage remains green in Debug and Release.

## Checklist
- [x] Define analysis request/output ABI and calibration contract.
- [x] Retain the bounded synchronous DFT already present at the task baseline; harden its invalid-result reset contract.
- [x] Add known-tone, channel-selection, input-immutability, and invalid-request safety tests.
- [x] Run Debug/Release build and CTest plus harness checks.
- [x] Commit the implementation as `12fc9f0` (`fix(engine): preserve analysis metadata on invalid requests`).
- [ ] Update Jira PD-83; blocked by unverifiable prerequisite evidence as recorded below.

## Verification
- `cmake -S . -B build -G Xcode -DCMAKE_OSX_ARCHITECTURES=arm64`
- `cmake --build build --config Debug --target AudioForgeEngineTests`
- `ctest --test-dir build -C Debug --output-on-failure`
- `cmake --build build --config Release --target AudioForgeEngineTests`
- `ctest --test-dir build -C Release --output-on-failure`
- `python3 -m unittest discover -s Tests/Harness -p 'test_*.py'`
- `python3 Harness/run_checks.py --config Debug`
- `git diff --check`

## Execution tracking
- Route: delegated direct implementation. The task requires coordinated API, engine, and smoke-test changes with repository exploration and strict TDD.
- TDD: strict; RED → GREEN → REFACTOR. Source: repository `AGENTS.md` and this task contract.
- Authorized implementation files: the three files listed under Scope; no UI, decoder, worker, persistence, or source-file I/O.
- Status: implementation, verification, and work-unit commit complete; Jira remains `Por hacer` pending prerequisite evidence confirmation.
- Evidence: writer observed RED before the fix and GREEN afterward; Debug and Release builds succeeded; CTest passed 5/5 in both configurations; harness unit tests passed 16/16; `Harness/run_checks.py --config Debug` passed; parent spot-check `ctest --test-dir build -C Debug --output-on-failure` passed 5/5; `git diff --check` passed.
- Risk: medium (`executable_change`); review assessment says `under_budget`. Receipt-driven development is globally off, so no review lifecycle was started.
- Jira gate: PD-27 is `Listo`, but PD-27, PD-81, and PD-82 have no comments or attached evidence establishing that PD-27's acceptance evidence was reviewed/accepted. The task prompt requires that confirmation before work proceeds; PD-83 was not transitioned and no Jira comment was posted.
- Preserved state: pre-existing untracked `.atl/` was not staged or modified.
