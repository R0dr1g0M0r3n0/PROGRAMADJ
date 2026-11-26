# Source Check real FLAC spectrogram

Objective: show a real spectrogram for the single FLAC selected in Spek, replacing synthetic data for real selections.
Constraints: preserve existing user changes; never modify audio; bounded processing, handle cancellation/errors, and do not misrepresent synthetic output as real. Authorized scope: local implementation, tests and app build.
TDD: strict mode enabled by session instructions; runner: focused SourceCheck CTest via CMake build.
Delivery: ask-on-risk; preserve existing dirty work.

- [x] SC-R1 — Connected authorized FLAC decoding and streaming spectral analysis to Spek, with cancellation and loading/error states. Implemented directly as requested (no agents).
- [x] SC-R2 — Verified the measured result using the existing synthetic FLAC fixture, built the native app, and documented limitations below. No real user audio was opened or changed.
- [x] SC-R3 — Complete shared selection routing and protect same-file analysis requests from stale success, error, and cancellation; preserve existing work. Direct bounded worker; no commits.

## Evidence

- Continuation RED: `cmake --build build --target AudioForgeSourceCheckTests` failed after adding the synthetic-FLAC library-selection test because `SourceCheckFakinView(stateOwner:)` was not available. The interrupted tree also initially failed to compile because Fakin referenced an out-of-scope `stateOwner`; this was a separate pre-existing compilation failure, not a runtime regression test.
- Continuation GREEN: the same build succeeded; `ctest --test-dir build -C Debug -R AudioForgeSourceCheckTests --output-on-failure` passed 1/1. The new test selects the synthetic fixture through the library's shared-owner path and observes loading and measured columns. Existing request-isolation tests cover stale same-file success, error, cancellation and duplicate completion.
- `cmake --build build --target AudioForge` succeeded; `git diff --check` passed. Running-app GUI and sandbox picker were not exercised in this continuation. No user audio, remote access, or commits.
- The sidebar had already been partially rewired in the interrupted changes; the Fakin library row still bypassed the analysis owner. Both now route selection to the owner. Request UUIDs in the interrupted changes gate asynchronous results independently of media ID.

- RED: after adding state/result assertions, `cmake --build build --target AudioForgeSourceCheckTests` failed because `SourceCheckStateStore` did not yet provide `recordSpectrum` or `selectedSpectrumColumns`.
- GREEN: `cmake --build build --target AudioForgeSourceCheckTests` succeeded; `ctest --test-dir build -C Debug -R AudioForgeSourceCheckTests --output-on-failure` passed (1/1).
- The synthetic 8 kHz FLAC fixture produced two complete 512-sample FFT windows; the first measured peak was bin 28 (about 438 Hz), consistent with the fixture's 440 Hz tone.
- Native app: `cmake --build build --target AudioForge` succeeded.
- Hygiene: `git diff --check` succeeded.

## Design and limitations

- AudioToolbox decodes from the authorized read-only descriptor on a detached user-initiated task. The task retains security-scoped access for the decode lifetime and closes the descriptor afterward; cancellation checks stop decode/FFT work and discard incomplete output.
- The accumulator emits actual FFT magnitudes (512-point Hann windows, 256-frame hop) and caps output at 2,048 columns. It retains bounded chunks and the bounded spectrum, not the full decoded track. The canvas maps these measured magnitudes to dB colors and labels the real duration.
- Current decode ceiling is 100,000,000 frames; recordings beyond it or beyond the spectral-column budget report an error rather than silently truncating. A recording shorter than one FFT window has no complete window to display.
- Verification used only the checked-in synthetic FLAC fixture and temporary copies made by tests. GUI rendering, real security-scoped bookmarks/sandbox behavior, and broader codec/device coverage were not exercised.
