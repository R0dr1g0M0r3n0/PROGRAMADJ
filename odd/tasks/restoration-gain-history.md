# Restoration Gain + Non-Destructive History (RG-1)

## Objective
Deliver the first native Restoration vertical slice: one Utility module (Gain) applied through the Engine C ABI, a pure and testable non-destructive history (Original → approved steps, with undo/redo/discard of the pending preview), and in-memory audition that alternates between the original and the processed buffer with `AVAudioPCMBuffer` + `scheduleBuffer`.

## Problem and motivation
The read-only step-2 audit (2026-11-27) found Engine gain and sample-edit DSP, but no Bridge exposure for gain, no history/version model, and playback that only schedules segments of the source file, so processed audio cannot be heard. Every later Restoration module (de-click, de-hum, spectral work, advisor) depends on this step/history/preview contract.

## Scope
- Bridge: expose `audioforge_gain_apply` as an Objective-C class method that copies into a new buffer and never mutates the input.
- App (pure Swift, no Bridge dependency): `RestorationHistory` with Original, ordered approved steps, pending preview, undo, redo and discard. Current audio is re-derived deterministically from Original by replaying approved operations through an injected processor; no per-step snapshots.
- App (AVFoundation): bounded in-memory loader (first ≤60 s, read-only), `RestorationPreviewController` that schedules `AVAudioPCMBuffer`s and alternates Original/Processed at the same position.
- App UI: a minimal native Restoration workspace (Gain in a Utility group, History list, A/B preview transport) reachable from the existing window header.
- Tests: new `AudioForgeRestorationTests` CTest target; Bridge smoke test extended for gain.

## Out of scope
STFT, de-click, de-hum, de-noise, spectral selection/repair, advisor, module chain, measurements/meters, export/render to disk, project persistence of history, Draw integration into the history (kept separate to avoid scope growth), commits, pushes, network, and any user music.

## Constraints
- Original-design implementation: no third-party restoration code, binaries, presets, proprietary module names, or exact UI. Product references are capability context only.
- Strict TDD: observed RED → GREEN → REFACTOR only if needed.
- No source-file writes; tests use synthetic, temporary audio only.
- Preserve untracked `.atl/`, `.playwright-cli/`, `.vscode/`, `tmp/` and other tasks' records.

## Authorized files
- `odd/tasks/restoration-gain-history.md`
- `Bridge/include/AudioForgeBridge.h`, `Bridge/src/AudioForgeBridge.mm`
- `Tests/Bridge/bridge_smoke_test.mm`
- `App/RestorationHistory.swift` (new), `App/RestorationPreview.swift` (new), `App/RestorationWorkspaceView.swift` (new), `App/AudioForgeApp.swift` (workspace switch only)
- `Tests/Restoration/restoration_test.swift` (new)
- `CMakeLists.txt` (new sources and test target only)

## Checklist
- [x] RG-1.1 Baseline focused build/tests recorded.
- [x] RG-1.2 RED: Bridge gain test and Restoration tests written first; failure observed.
- [x] RG-1.3 GREEN: Bridge gain method.
- [x] RG-1.4 GREEN: `RestorationHistory` (Original/steps/pending/undo/redo/discard).
- [x] RG-1.5 GREEN: bounded loader + `RestorationPreviewController` (scheduleBuffer, A/B alternation).
- [x] RG-1.6 Native Restoration workspace UI wired; app target builds.
- [x] RG-1.7 Focused checks + `git diff --check` recorded; limitations listed.

## Acceptance criteria
1. Bridge gain returns `input × gain` in a new buffer, preserves the input, and rejects non-finite gain / malformed buffers with an error.
2. History: Original is never altered; preview creates a pending candidate without changing current; approve appends a step and clears redo; discard drops only the pending candidate; undo/redo move between approved states and reproduce exact samples; invalid gain is rejected without changing state.
3. Preview: scheduling uses in-memory `AVAudioPCMBuffer`s; Original and Processed differ in the scheduled samples; switching source while playing restarts at the same frame in the other buffer; stale completions do not stop newer playback.
4. Loader reads at most the bounded duration and leaves every source byte unchanged.
5. The `AudioForge` app target builds with the Restoration workspace.

## Checks
```sh
cmake -S . -B build -G Xcode -DCMAKE_OSX_ARCHITECTURES=arm64
cmake --build build --config Debug --target AudioForgeBridgeTests AudioForgeRestorationTests AudioForgePlaybackControllerTests AudioForgeDSPTests
ctest --test-dir build -C Debug --output-on-failure -R '^(AudioForgeBridgeTests|AudioForgeRestorationTests|AudioForgePlaybackControllerTests|AudioForgeDSPTests)$'
cmake --build build --config Debug --target AudioForge
git diff --check
```

## Progress
- 2026-11-27: task record created before implementation.
- Baseline: `cmake --build build --config Debug --target AudioForgeBridgeTests AudioForgePlaybackControllerTests AudioForgeDSPTests` → BUILD SUCCEEDED; `ctest … -R '^(AudioForgeBridgeTests|AudioForgePlaybackControllerTests|AudioForgeDSPTests)$'` → 3/3 passed.
- RED (Bridge): added gain cases to `Tests/Bridge/bridge_smoke_test.mm` only. Build succeeded with `-Wobjc-method-access` warnings; `ctest -R '^AudioForgeBridgeTests$'` → Subprocess aborted, `NSInvalidArgumentException: +[AudioForgeBridge applyGainToSamples:…]: unrecognized selector`.
- RED (Restoration): added `Tests/Restoration/restoration_test.swift` and a CMake target containing only that file. `cmake --build build --config Debug --target AudioForgeRestorationTests` → BUILD FAILED, exit 65 (`cannot find type 'RestorationAudio' / 'RestorationProcessor' / 'RestorationHistoryError' / 'RestorationPreviewOutput' in scope`).
- GREEN (Bridge): added `+applyGainToSamples:frameCount:channelCount:sampleRate:gain:error:` wrapping `audioforge_gain_apply`; `ctest -R '^AudioForgeBridgeTests$'` → 1/1 passed.
- GREEN (Restoration): added `App/RestorationHistory.swift` and `App/RestorationPreview.swift` to the test target. The first build failed (exit 65) on a test-harness compile defect: `try` inside the non-throwing `expect` autoclosure (loader byte check). It was fixed by reading the bytes into a local before the same assertion; no assertion was weakened. Rebuild → BUILD SUCCEEDED; `ctest -R '^AudioForgeRestorationTests$'` → 1/1 passed.
- UI: added `App/RestorationWorkspaceView.swift` (Gain under Utility, History with Undo/Redo, Preview/Approve/Discard, Original/Processed segmented A/B, cached peak readout) and a Source Check | Restoration workspace picker in `App/AudioForgeApp.swift`. `cmake --build build --config Debug --target AudioForge` → BUILD SUCCEEDED.
- REFACTOR: reindented the existing Source Check mode block inside the new `if workspace == .sourceCheck`; moved peak computation out of `body` into cached state (computed on load/history change) to avoid scanning samples on every 40 ms position refresh.
- Final focused checks: `ctest --test-dir build -C Debug --output-on-failure -R '^(AudioForgeBridgeTests|AudioForgeRestorationTests|AudioForgePlaybackControllerTests|AudioForgeDSPTests|AudioForgeEngineTests)$'` → 5/5 passed; app build → BUILD SUCCEEDED; `git diff --check` → exit 0.
- Not run: full `ctest` suite (Agent Control/signed relay targets; `AudioForgeAgentControlLaunchConfigurationTests` already appeared in a pre-existing `LastTestsFailed.log`), Release config, `Harness/run_checks.py`, and `AudioForgeSourceCheckTests` (it does not compile `AudioForgeApp.swift`).
- Not verified: the app was not launched; no audible playback, GUI rendering, or real-device `scheduleBuffer` behavior was observed. `AVFoundationRestorationPreviewOutput` (reconnecting the player with the buffer format) is only compiled, not exercised by tests; the tests use a recording fake output.
- Limitations: at most the first 60 s are loaded; Gain processing and Bridge copies run synchronously on the main actor; no limiter, so positive gain can exceed 0 dBFS (the UI flags "satura"); history is not persisted or exported; Draw edits remain in the separate in-memory `SampleDrawPatchStore` and are not history steps (integration deferred as scope growth). No commit or push.

---

# RG-2 Restoration STFT/OLA foundation

## Objective
Build our own testable Engine foundation for spectral restoration: a Hann-windowed short-time Fourier transform (STFT) with weighted overlap-add (OLA) resynthesis. With no spectral operation, it must reproduce the input. De-hum, de-click and any other spectral module are explicitly out of scope.

## Scope and decisions
- New C ABI in `API/audioforge/stft.h`: `audioforge_stft_process(const AudioForgeSTFTRequest*)` and the `AUDIOFORGE_STFT_REQUEST_INIT` initializer. The optional `AudioForgeSTFTSpectrumCallback` exposes the real bins 0..N/2 of each frame (true, unnormalized DFT values). It exists so tests can prove the processing really runs in the frequency domain and so later modules have a hook. No module uses it in this slice.
- C++ implementation in `Engine/src/stft.cpp` uses Accelerate/vDSP (`vDSP_create_fftsetup`, `vDSP_ctoz`, `vDSP_fft_zrip`, `vDSP_ztoc`). The REA evidence served only as a reference that the installed product uses Accelerate/vDSP. No code, binaries or presets were copied or consulted.
- Framing: periodic Hann window applied at both analysis and synthesis; normalization by the constant sum of the squared window (3R/8, R = N/hop). The buffer is padded on the left by N − hop, and frames continue while their start < frame_count, so every sample gets full overlap and the output has exactly frame_count frames. Each channel is processed independently over the interleaved buffer.
- Limits: N must be a power of two in [16, 16384]. The overlap R = N/hop must be a power of two in [4, 16]; R=2 is rejected because squared Hann is not constant-overlap-add (COLA) at R=2. Total work is capped at (frames × channels × N) ≤ 2^31 transform points, checked before reading any sample, and the overflow-safe computation pre-checks the frame count against the cap. Scratch is O(N) and is allocated before the output is written; a `bad_alloc` or a failed FFT setup returns `OUT_OF_MEMORY`.
- Errors: invalid parameters, non-finite input, input and output overlap, a channel/rate/capacity mismatch, or work over the budget return `INVALID_ARGUMENT` without writing samples, and the output's `frame_count` is reset to 0. A NULL or undersized request record is rejected without touching anything, in line with the `engine.h` convention. A callback that produces non-finite bins or output leaves the written output zeroed.
- **Source Check FFT not moved:** `SourceCheckStreamingSpectrum` (`App/SourceCheckMediaFolderAuthorization.swift`) uses a *symmetric* Hann window (N−1) for analysis only, and `SourceCheckBandPower` depends on that exact window (`windowPower = 3(N−1)/(8N)`). Its tests do not link the Engine. STFT/OLA needs a periodic window. Moving it would change Source Check measurements without any need, so the architecture did not require the move, and Source Check is unchanged.

## Authorized/changed files (RG-2)
- `API/audioforge/stft.h` (new), `Engine/src/stft.cpp` (new), `Tests/DSP/stft_ola_test.cpp` (new).
- `CMakeLists.txt`: `Engine/src/stft.cpp` added to `AudioForgeEngine`, which now links `-framework Accelerate` (PUBLIC); new `AudioForgeSTFTTests` target and CTest test.
- This task.

## Checklist (RG-2)
- [x] RG-2.1 Baseline recorded.
- [x] RG-2.2 RED observed (test + target first; API absent).
- [x] RG-2.3 GREEN: `audioforge_stft_process` STFT/OLA identity + callback, limits and errors.
- [x] RG-2.4 Focused regression, app build, `git diff --check`.

## Progress and evidence (2026-11-27)
- Baseline: `cmake --build build --config Debug --target AudioForgeDSPTests AudioForgeEngineTests AudioForgeBridgeTests AudioForgeSourceCheckTests` → BUILD SUCCEEDED; `ctest --test-dir build -C Debug --output-on-failure -R '^(AudioForgeDSPTests|AudioForgeEngineTests|AudioForgeBridgeTests|AudioForgeSourceCheckTests)$'` → 4/4 passed.
- RED: added only `Tests/DSP/stft_ola_test.cpp` and the `AudioForgeSTFTTests` target. `cmake -S . -B build -G Xcode -DCMAKE_OSX_ARCHITECTURES=arm64` → OK; `cmake --build build --config Debug --target AudioForgeSTFTTests` → BUILD FAILED, exit 65: `stft_ola_test.cpp:1:10: fatal error: 'audioforge/stft.h' file not found`.
- GREEN, first run: added `API/audioforge/stft.h` and `Engine/src/stft.cpp`, plus Accelerate linkage. Build → SUCCEEDED; `ctest -R '^AudioForgeSTFTTests$'` → **Failed** with two assertions:
  1. `zeroed high bins remove only the 6 kHz tone`: residual 0.0614. A diagnostic probe in the scratchpad (outside the repo) measured edge error 0.0614 and interior error 8.94e-8. The error comes from Gibbs ringing: the tone starts and stops abruptly at the buffer edges, and cutting the high frequencies of that step rings. This is a test-design defect. The assertion now measures interior frames [N, F−N) with the same 1e-3 threshold.
  2. `rejected request reports zero output frames` in the "short request struct" case. The implementation does not trust an undersized request, which matches the `engine.h` convention for undersized records. The test was wrong: for that case it now expects `frame_count` unchanged, and the header documents this. All other invalid cases still require `frame_count == 0` and untouched samples.
- GREEN: rebuild → SUCCEEDED; `ctest --test-dir build -C Debug --output-on-failure -V -R '^AudioForgeSTFTTests$'` → passed. Measured max |error| for identity: mono 48 000 frames N=1024 hop=256 → 1.79e-7; stereo 12 345 frames N=512 hop=64 (R=8) → 1.79e-7; 100 frames < N=2048 → 5.96e-8; 3 channels N=16 hop=1 (R=16) → 1.19e-7 (tolerance 2e-5). Low-pass via callback, interior residual: 8.94e-8.
- Tests cover: frame count, channel count and sample rate preserved; input unchanged; nothing written beyond frame_count; no leakage between channels (silent channel against an impulse train); zero frames; callback runs once per frame and channel (19×2), with bin_count N/2+1, zero imaginary part at DC/Nyquist, and identity when the callback only observes; real spectral domain (zeroing >2 kHz removes the 6 kHz tone and keeps 375 Hz); non-finite callback output is rejected and the output zeroed; and 23 invalid requests (NULL, short struct, API major, reserved, NULL in/out, N=0/8/32768/768, hop 0/N/2/N/32/non-divisor, 0 channels, rate, channel/rate mismatch, capacity, NULL samples, output reserved/short, overlapping storage, 2^40 frames over budget, Inf input).
- REFACTOR: not needed.
- Strict warnings: `clang++ -std=c++20 -Wall -Wextra -Wpedantic -Wconversion -fsyntax-only -IAPI Engine/src/stft.cpp Tests/DSP/stft_ola_test.cpp` → 0 warnings.
- Focused regression: `cmake --build build --config Debug --target AudioForgeSTFTTests AudioForgeDSPTests AudioForgeEngineTests AudioForgeBridgeTests AudioForgeRestorationTests AudioForgePlaybackControllerTests AudioForgeSourceCheckTests` → BUILD SUCCEEDED; `ctest --test-dir build -C Debug --output-on-failure -R '^(AudioForgeSTFTTests|AudioForgeDSPTests|AudioForgeEngineTests|AudioForgeBridgeTests|AudioForgeRestorationTests|AudioForgePlaybackControllerTests|AudioForgeSourceCheckTests)$'` → 7/7 passed (Source Check unchanged).
- App: `cmake --build build --config Debug --target AudioForge` → BUILD SUCCEEDED (links Accelerate transitively through Engine/Bridge).
- `git diff --check` → exit 0. The new untracked files were checked separately with `grep -nE "[[:space:]]+$"` → no matches.
- Not run: the full `ctest` suite (Agent Control/signed targets), Release config, `Harness/run_checks.py`, performance benchmarks (the cost cap is checked but time is not measured).
- Limitations: no Bridge or UI exposure; the callback is synchronous and has no cancellation or progress reporting; scratch and the FFT setup are rebuilt on every call; the whole buffer is processed in memory (not streaming); the `vDSP_fft_zrip` result is only reproducible within tolerance, not bit-exact across machines. No de-hum, de-click, network, user music, commits or pushes.

---

# RG-3 STFT in the Bridge + Restoration history

## Objective
Expose Engine STFT/OLA through the Bridge with explicit `fftSize`/`overlap`, connect it to the non-destructive Restoration history as a replayable operation, propagate typed errors, and leave the spectral per-frame operation ready without any module UI. Out of scope: de-hum, de-click, streaming, module UI, network, user music, commit/push.

## Decisions
- **Engine (small RG-2 API change, not yet published):** `AudioForgeSTFTSpectrumCallback` now returns `int32_t`. 0 continues; nonzero aborts immediately (no more callbacks), zeroes the written output and returns `INVALID_ARGUMENT`. Without this, an error inside a spectral operation could not stop processing or be propagated.
- **Bridge:** `+processSTFTSamples:frameCount:channelCount:sampleRate:fftSize:overlap:spectrumBlock:error:` (hop = fftSize/overlap; rejects overlap 0 or one that does not divide fftSize before reaching the Engine). Block type `AudioForgeBridgeSpectrumBlock` (`NS_NOESCAPE`, returns NO to abort), connected through a C trampoline. New error codes: `OutOfMemory = 7` (Engine `OUT_OF_MEMORY` or a failed `NSMutableData` allocation) and `SpectralOperationFailed = 8` (Engine failure after at least one callback ran; parameters and input are validated before the first callback, so that failure can only come from the spectral operation). Everything else maps to `InvalidArgument`. It always returns a new copy; the input is neither modified nor retained.
- **Swift:**
  - `RestorationSTFTSettings` (failable; mirrors the Engine limits: N power of two in 16…16384, overlap ∈ {4, 8, 16}).
  - `RestorationOperation.stft(settings)` (identity, title "STFT identidad N × R") and `isValid`.
  - `RestorationEngineError(code, message)` and `RestorationHistoryError.engine(_)`: the history now keeps the engine error code instead of collapsing it into `processingFailed`.
  - `RestorationEngineProcessor` moved out of `RestorationWorkspaceView.swift` into `App/RestorationEngineProcessor.swift` so it can be tested against the real Bridge.
  - Prepared hook: `processSTFT(_:settings:spectrum:)` with `RestorationSpectrumHandler` / `RestorationSpectrumFrame` (real/imag buffers of N/2+1 bins, channel, frame). No history operation uses a handler yet, and there is no UI.
- History stays non-destructive: Original is immutable, every state is re-derived by replaying operations (STFT included) through the injected processor, and everything runs on in-memory copies. The source file is never written.

## Files (RG-3)
- `API/audioforge/stft.h`, `Engine/src/stft.cpp`: abortable callback.
- `Bridge/include/AudioForgeBridge.h`, `Bridge/src/AudioForgeBridge.mm`: STFT method, block and error codes 7/8.
- `App/RestorationHistory.swift`: settings, `.stft`, `isValid`, engine errors.
- `App/RestorationEngineProcessor.swift` (new): Gain + STFT processor, spectral hook, NSError → `RestorationEngineError` mapping.
- `App/RestorationWorkspaceView.swift`: only the processor block was removed (moved). No UI change.
- `Tests/DSP/stft_ola_test.cpp`, `Tests/Bridge/bridge_smoke_test.mm`, `Tests/Restoration/restoration_test.swift`; `Tests/Restoration/Restoration-Bridging-Header.h` (new, imports only `AudioForgeBridge.h`).
- `CMakeLists.txt`: `App/RestorationEngineProcessor.swift` added to `AudioForge` and `AudioForgeRestorationTests`; that test target now links `AudioForgeBridge` and uses the test bridging header.

## Checklist (RG-3)
- [x] RG-3.1 Baseline recorded.
- [x] RG-3.2 RED observed in Engine, Bridge and Restoration.
- [x] RG-3.3 GREEN Engine (abortable callback).
- [x] RG-3.4 GREEN Bridge (STFT, block, errors).
- [x] RG-3.5 GREEN Restoration (settings, `.stft` operation, processor, typed errors).
- [x] RG-3.6 Focused regression, app build, `git diff --check`, limitations.

## Progress and evidence (2026-11-27)
- Baseline: `cmake --build build --config Debug --target AudioForgeSTFTTests AudioForgeDSPTests AudioForgeEngineTests AudioForgeBridgeTests AudioForgeRestorationTests AudioForgePlaybackControllerTests AudioForgeSourceCheckTests` → BUILD SUCCEEDED; `ctest --test-dir build -C Debug --output-on-failure -R '^(AudioForgeSTFTTests|AudioForgeDSPTests|AudioForgeEngineTests|AudioForgeBridgeTests|AudioForgeRestorationTests|AudioForgePlaybackControllerTests|AudioForgeSourceCheckTests)$'` → 7/7 passed.
- RED, tests only plus test infrastructure: the test bridging header, and linking `AudioForgeBridge` into the Restoration target. `cmake -S . -B build -G Xcode -DCMAKE_OSX_ARCHITECTURES=arm64` → OK. Then:
  - `cmake --build build --config Debug --target AudioForgeSTFTTests` → BUILD FAILED: `stft_ola_test.cpp:207:33: error: assigning to 'AudioForgeSTFTSpectrumCallback' (aka 'void (*)(…)') from incompatible type 'int32_t (…)': different return type ('void' vs 'int32_t')` (plus lines 257, 300, 322).
  - `… --target AudioForgeBridgeTests` → BUILD FAILED: `bridge_smoke_test.mm:367:31: error: use of undeclared identifier 'AudioForgeBridgeErrorCodeSpectralOperationFailed'`, along with `warning: class method '+processSTFTSamples:frameCount:channelCount:sampleRate:fftSize:overlap:spectrumBlock:error:' not found`.
  - `… --target AudioForgeRestorationTests` → BUILD FAILED: `restoration_test.swift:238:21: error: cannot find 'RestorationSTFTSettings' in scope`, `type 'RestorationOperation' has no member 'stft'`, `value of type 'RestorationOperation' has no member 'isValid'`.
- GREEN Engine: `int32_t` callback with abort → `ctest -R '^AudioForgeSTFTTests$'` → 1/1 passed (new test: abort on the 4th call → INVALID_ARGUMENT, exactly 4 calls, output zeroed, frame_count 0).
- GREEN Bridge: `ctest -R '^AudioForgeBridgeTests$'` → 1/1 passed. Covers:
  - stereo identity, 3000 frames, N=1024 ×4: error ≤ 2e-5, same length, input bit-identical;
  - 8 invalid parameter sets (N 1000/8/32768, overlap 0/2/3/32, frameCount not matching the data length), each yielding `InvalidArgument` in `AudioForgeBridgeErrorDomain`;
  - NaN input → `InvalidArgument`;
  - low-pass block with 513 bins: residuals ≤ 1e-3 in the interior;
  - block returning NO on the 3rd call: exactly 3 calls, then `SpectralOperationFailed`;
  - block writing an Inf bin → `SpectralOperationFailed`;
  - input intact after failures;
  - `OutOfMemory` has its own description.
- GREEN Restoration: after `cmake -S . -B build …`, `cmake --build build --config Debug --target AudioForgeRestorationTests` → BUILD SUCCEEDED on the first try; `ctest -R '^AudioForgeRestorationTests$'` → 1/1 passed. Covers:
  - settings validation (8 invalid combinations; hop = N/R);
  - `.stft` identity through the real processor (Swift → Bridge → Engine): format preserved, error ≤ 2e-5, preview does not change the approved state;
  - STFT + Gain approved; undo/redo replay to bit-identical samples; Original unchanged;
  - Swift spectral handler (low-pass) through to the Engine: 375 Hz kept, 6 kHz removed, residuals ≤ 1e-3, input unchanged;
  - an aborting handler → `RestorationEngineError.code == AudioForgeBridgeErrorCode.spectralOperationFailed.rawValue` with a message, and in the history `RestorationHistoryError.engine` with the same code and the history (pending, current, Original) unchanged.
- REFACTOR: not needed. Known duplication: `processSTFT` calls the Bridge in two branches, with and without a block, because a nullable `NS_NOESCAPE` block cannot receive a non-escaping Swift closure as an Optional.
- Strict warnings: `clang++ -std=c++20 -Wall -Wextra -Wpedantic -Wconversion -fsyntax-only -IAPI Engine/src/stft.cpp Tests/DSP/stft_ola_test.cpp` → 0 warnings.
- Final focused regression: same build command as the baseline → BUILD SUCCEEDED; same `ctest` → 7/7 passed (SourceCheck, PlaybackController, Restoration, Engine, DSP, STFT, Bridge).
- App: `cmake --build build --config Debug --target AudioForge` → BUILD SUCCEEDED.
- `git diff --check` → exit 0. Separately, `grep -nE "[[:space:]]+$"` over the new or untracked files → no matches.

## Limitations (RG-3)
- No UI to choose or preview `.stft` or spectral modules. The view still only offers Gain, so `.stft` is reachable from code and tests only. History errors appear in the UI as the enum's `String(describing:)`, without a localized message.
- STFT runs synchronously on the caller's thread (the view uses the main actor), with no cancellation or progress. The cost is bounded only by the Engine cap (2^31 transform points) and the 60 s loader. Undo replays every operation from Original, so cost grows with the number of STFT steps.
- The spectral handler is not persisted in the history: `.stft` is always identity. The future spectral operation will need its own replayable, serializable parameters.
- `SpectralOperationFailed` is inferred from "the callback was invoked + the Engine failed"; it does not distinguish an explicit abort from non-finite bins. `OutOfMemory` is not exercised by a real allocation failure, only through the code→description mapping.
- Not run: the full `ctest` suite (Agent Control/signed targets), Release, `Harness/run_checks.py`, real playback/GUI (the app was not launched). No de-hum, de-click, streaming, network, user music, commit or push.

---

# RG-4 Replayable spectral low-pass

## Handoff

The sole writer is this Codex task. The immutable input is `a15069a0ae965feda614b23dd5a5025b9c8ae385` on `feature/cross-music-editor-browser-mockup`, including RG-3's STFT callback, Bridge error mapping and in-memory replay model. Fixtures are generated constants and tones. The output is one typed, serializable low-pass operation and its focused tests and evidence.

### Authorized files

- `odd/tasks/restoration-gain-history.md` (RG-4 record only)
- `Engine/include/audioforge/spectral_low_pass.hpp` (new internal bin mask)
- `Bridge/include/AudioForgeBridge.h`, `Bridge/src/AudioForgeBridge.mm` (low-pass wrapper over existing STFT)
- `App/RestorationHistory.swift`, `App/RestorationEngineProcessor.swift` (parameters, coding and processor dispatch)
- `Tests/DSP/spectral_low_pass_test.cpp` (new), `Tests/Restoration/restoration_test.swift` (new cases only)
- `CMakeLists.txt` (private include and focused test registration)

Read scope includes the handoff policy, this task and the existing Git, STFT, Bridge, Restoration and test/build contracts. Limit edits to the nine paths above. Use focused local commands with at most four build jobs and a two-minute timeout per validation command. Keep generated files under temporary or ignored build paths. No network, proprietary assets or reference code, user audio, source audio writes, UI, project persistence, de-hum, de-click, streaming, commits, pushes or PRs.

### Acceptance criteria recorded before implementation

1. Explicit cutoff in Hz, FFT size and overlap round-trip with the operation. Invalid cutoff or framing is rejected, including invalid serialized settings. Cutoff must be finite, greater than zero and strictly below the input Nyquist frequency.
2. Keep complex bins at or below cutoff, including DC. Zero both components above cutoff, including Nyquist. A synthetic stereo test through the Bridge keeps a 375 Hz tone and suppresses a 6 kHz tone with a 2 kHz cutoff, within 0.001 peak error in the interior. Output format and length match Original.
3. Preview and discard preserve approved state and Original. Approval stores the parameters. An approved spectral step and an additional gain step replay bit-identically through undo/redo. Compare sample bit patterns, including Original.
4. Invalid or failed processing surfaces the existing error and leaves the history unchanged, including a prior pending candidate.
5. Record observable RED before production edits, then GREEN and any minimal refactor, followed by focused checks. Native Bridge, Restoration and app checks require macOS/Xcode. Keep unavailable checks visible and leave independent acceptance to a separate read-only reviewer.

### RED

With only the new tests and this handoff in the working tree, the following command exited 1 because `audioforge/spectral_low_pass.hpp` did not exist. The Swift acceptance cases were added at the same stage.

```sh
timeout 120s c++ -std=c++20 -Wall -Wextra -Wpedantic -Wconversion -Werror -IAPI -IEngine/include Tests/DSP/spectral_low_pass_test.cpp -o /tmp/programadj-rg4-low-pass
```

### GREEN

The RED compile command then exited 0 with the implementation in place. `timeout 120s /tmp/programadj-rg4-low-pass` exited 0 and printed `Spectral low-pass bin checks passed`. This exercises the production bin mask and cutoff validation on Linux.

### REFACTOR and final Linux evidence

The refactor replaces the per-bin loop with two contiguous fills. The Objective-C++ target explicitly requests C++20 for the internal header. All commands below ran from the repository root. The low-pass tests printed `Spectral low-pass bin checks passed` in both runs, both Engine regressions exited 0, and the tracked diff and new files passed the whitespace checks.

```sh
timeout 120s c++ -std=c++20 -Wall -Wextra -Wpedantic -Wconversion -Werror -IAPI -IEngine/include Tests/DSP/spectral_low_pass_test.cpp -o /tmp/programadj-rg4-low-pass
timeout 120s /tmp/programadj-rg4-low-pass
timeout 120s c++ -std=c++20 -O2 -Wall -Wextra -Wpedantic -Wconversion -Werror -fsanitize=undefined -fno-sanitize-recover=all -IAPI -IEngine/include Tests/DSP/spectral_low_pass_test.cpp -o /tmp/programadj-rg4-low-pass-ubsan
timeout 120s /tmp/programadj-rg4-low-pass-ubsan
timeout 120s cc -std=c11 -IAPI -c Tests/Engine/engine_api_smoke_test.c -o /tmp/programadj-rg4-engine-test.o
timeout 120s c++ -std=c++20 -IAPI Engine/src/engine.cpp /tmp/programadj-rg4-engine-test.o -o /tmp/programadj-rg4-engine-smoke
timeout 120s /tmp/programadj-rg4-engine-smoke
timeout 120s c++ -std=c++20 -IAPI Engine/src/engine.cpp Tests/DSP/gain_quality_safety_test.cpp -o /tmp/programadj-rg4-gain-test
timeout 120s /tmp/programadj-rg4-gain-test
git diff --check
rg -n '[[:blank:]]+$' Engine/include/audioforge/spectral_low_pass.hpp Tests/DSP/spectral_low_pass_test.cpp
git status --short --untracked-files=all
git rev-parse HEAD
```

`git diff --check` exited 0. `rg` exited 1 with no trailing whitespace matches. Git listed exactly the nine handoff files, and HEAD remained the immutable baseline. Linux directly verifies the cutoff bounds, bin boundary and rate conversion, the two-component mask, and existing Engine and Gain behavior. The Swift acceptance cases cover the JSON operation, stereo filtering through the Bridge, format, preview/discard, approval, bit-identical replay and typed error propagation. Those cases still require a native run.

### Native validation and independent acceptance

The following probe exited 1 with `Could not create named generator Xcode`. The Linux instance also has no `swiftc` or `xcodebuild` on PATH. The native test targets and app build were not reached.

```sh
timeout 120s build/cloud-linux/venv/bin/cmake -S . -B /tmp/programadj-rg4-xcode -G Xcode -DCMAKE_OSX_ARCHITECTURES=arm64
```

A separate read-only reviewer should compare the worktree with `a15069a0ae965feda614b23dd5a5025b9c8ae385` against the frozen file list and acceptance criteria above, then run the following with macOS, Xcode and the local repository dependencies. The local Linux checks were conducted by the sole writer. Independent acceptance remains pending.

```sh
git diff --check a15069a0ae965feda614b23dd5a5025b9c8ae385
git status --short --untracked-files=all
cmake -S . -B /tmp/programadj-rg4-xcode -G Xcode -DCMAKE_OSX_ARCHITECTURES=arm64
cmake --build /tmp/programadj-rg4-xcode --config Debug --parallel 4 --target AudioForgeSpectralLowPassTests AudioForgeSTFTTests AudioForgeBridgeTests AudioForgeRestorationTests AudioForgeDSPTests AudioForgeEngineTests
ctest --test-dir /tmp/programadj-rg4-xcode -C Debug --output-on-failure -R '^(AudioForgeSpectralLowPassTests|AudioForgeSTFTTests|AudioForgeBridgeTests|AudioForgeRestorationTests|AudioForgeDSPTests|AudioForgeEngineTests)$'
cmake --build /tmp/programadj-rg4-xcode --config Debug --parallel 4 --target AudioForge
```

The cutoff is hard and quantized to FFT bins. Finite buffers can ring near their ends. Processing stays synchronous under the existing STFT work cap. Serialization covers operation parameters. History remains in-memory, and the operation is available through the Restoration processor and history APIs.

### Same-writer verification follow-up

The sole writer re-read the nine-file diff and the handoff against the same immutable baseline. This follow-up changed only this evidence record. The existing tests and acceptance criteria remain frozen. The commands below are the focused validation scope for this pass, with the original four-job and two-minute limits. No source changes were needed.

```sh
timeout 120s build/cloud-linux/venv/bin/cmake --build build/cloud-linux/Debug --parallel 4 --target AudioForgeEngineTests
timeout 120s build/cloud-linux/venv/bin/ctest --test-dir build/cloud-linux/Debug -C Debug --no-tests=error --output-on-failure -R '^AudioForgeEngineTests$'
timeout 120s c++ -std=c++20 -Wall -Wextra -Wpedantic -Wconversion -Werror -IAPI -IEngine/include Tests/DSP/spectral_low_pass_test.cpp -o /tmp/programadj-rg4-low-pass
timeout 120s /tmp/programadj-rg4-low-pass
timeout 120s c++ -std=c++20 -O2 -Wall -Wextra -Wpedantic -Wconversion -Werror -fsanitize=undefined -fno-sanitize-recover=all -IAPI -IEngine/include Tests/DSP/spectral_low_pass_test.cpp -o /tmp/programadj-rg4-low-pass-ubsan
timeout 120s /tmp/programadj-rg4-low-pass-ubsan
timeout 120s c++ -std=c++20 -IAPI Engine/src/engine.cpp Tests/DSP/gain_quality_safety_test.cpp -o /tmp/programadj-rg4-gain-test
timeout 120s /tmp/programadj-rg4-gain-test
git diff --check
git diff --check a15069a0ae965feda614b23dd5a5025b9c8ae385
git status --short --untracked-files=all
```

Every command above exited 0. The rebuilt Engine C ABI CTest passed 1/1, both low-pass runs printed `Spectral low-pass bin checks passed`, and the Gain DSP regression exited 0. Git reported the same nine files and no whitespace errors in the tracked diff.

The native capability probes were:

```sh
uname -s
command -v swiftc
command -v xcodebuild
command -v xcrun
timeout 120s build/cloud-linux/venv/bin/cmake -S . -B /tmp/programadj-rg4-xcode -G Xcode -DCMAKE_OSX_ARCHITECTURES=arm64
timeout 120s c++ -std=c++20 -IAPI -fsyntax-only Engine/src/stft.cpp
```

The host identified as Linux. Swift and Xcode tools were absent from PATH. CMake exited 1 with `Could not create named generator Xcode`, and the STFT compile probe exited 1 because `Accelerate/Accelerate.h` was missing. Native serialization, bit-identical undo/redo, Bridge error propagation, STFT/OLA, and the app build remain unrun. The macOS commands above are still the acceptance procedure, and independent review remains pending.
