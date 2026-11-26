# Source Check: authorized file selection

## Objective and scope
Select an already authorized media summary in the native Source Check library and show an explicit selected, not analyzed state. No user music access, analysis, playback, synthetic attribution, mockup edits, commits, or remote operations. Preserve unrelated work.

## Task SC-SEL-1
- Route: direct executor, explicitly requested; strict TDD enabled by session instruction.
- [x] Add synthetic-fixture tests for authorized selection, invalid IDs, replacement, and explicit unanalysed state; observe RED.
- [x] Implement selection and accessible native row feedback; keep demo spectrum separate from selected media.
- [x] Run focused build, CTest, and `git diff --check`; record results.
- Acceptance: selected identity comes only from authorized summaries; no fabricated analysis is associated with it; no file is opened.
- Runner: `cmake --build build --config Debug --target AudioForgeSourceCheckTests` and `ctest --test-dir build -C Debug -R '^AudioForgeSourceCheckTests$' --output-on-failure`.

## Progress
RED: focused build failed because `selectedAuthorizedMedia` and `selectAuthorizedMedia` did not exist. GREEN: focused build passed. REFACTOR: simplified row formatting; focused build passed again and CTest passed 1/1. `git diff --check` passed. Selection survives search and is cleared if its ID is removed from the authorized summaries; the Spek demo is hidden while a real summary is selected. Only synthetic in-memory summaries were used in the new test. No user music was opened or processed. No GUI interaction test was run. No commit or remote operation was made.

## Task SC-META-1: selected file metadata
- Route: direct executor, explicitly requested; strict TDD enabled. No commit or network.
- Authorization is the folder and current regular file at its selected name; replacement is accepted without reauthorization.
- [x] Add synthetic temporary-file and security-scope tests; observed RED (missing metadata types/API).
- [x] Resolve selected ID and safely inspect metadata without audio reads, path exposure, or snapshot changes.
- [x] Run focused build, CTest, and diff check; record evidence.

- Verification: focused Debug build passed; focused CTest passed 1/1; `git diff --check` passed. Tests cover current regular replacement, missing file, symlink, access denied, traversal, unknown ID, stale state and balanced scope using synthetic temporary files and doubles.
- Scope: no audio content read; no real music modified; no snapshot contract changes; no commit or network operation. GUI and a real sandbox security-scoped bookmark were not tested.

## Task SC-FILE-1: individual file authorization
- Route: direct executor as requested; strict TDD; no commits or network.
- [x] Test single-file bookmarks, metadata, invalid selections, cancellation and scope balance using synthetic fixtures; observe RED.
- [x] Implement native single-file picker and separate file-scoped persistence without changing folder records; integrate selected metadata and honest status.
- [x] Run focused build, CTest and diff check; record evidence and limitations.
- Acceptance: no folder authorization, audio reads, real-user-file tests, or FLAC support claims.

- RED: focused build failed because the file-picker protocol did not exist. GREEN: focused build passed and CTest passed 1/1. REFACTOR: file bookmarks explicitly request read-only security scope; focused build and CTest passed again.
- Single-file records use separate storage, leaving legacy folder records unchanged; metadata uses only the selected file scope and rejects symlinks. Selection remains explicitly unanalysed. Supported extensions are AIF, AIFF, CAF, M4A, MP3 and WAV; FLAC is not supported.
- Tests use synthetic temporary files and bookmark doubles only. Real sandbox bookmarks, the native picker GUI and the full application build were not exercised. No user audio was read or modified; no commit or network operation.

## Task SC-FLAC-1: FLAC selection and folder enumeration
- Route: direct leaf executor explicitly requested; strict TDD; no commit or network.
- Scope: selection, authorization, and filesystem metadata only; no decoder or analysis claims, no user audio access.
- [x] Add synthetic FLAC tests covering picker type, individual and folder authorization, metadata, and symlink/unsupported rejection; observe RED.
- [x] Admit FLAC consistently without weakening authorization or regular-file checks.
- [x] Run focused build, CTest and diff check; document outcomes and limits.

- RED: focused build failed because the picker did not expose its allowed content types. GREEN: focused build passed; focused CTest passed 1/1. `git diff --check` passed.
- FLAC extension matching is shared by picker and both authorization paths. Local UTType lookup resolved `org.xiph.flac`, a registered audio type. Synthetic temporary fixtures covered uppercase extension, file/folder metadata, scoped access, unsupported selection, and symlink rejection.
- Acceptance is extension-based and does not validate FLAC contents, decode audio, or implement analysis. Native picker GUI, real security-scoped sandbox bookmarks, and full application build were not tested. No user audio touched, no commit or network.

## Task SC-FLAC-2: bounded FLAC stream information
- Route: direct leaf executor requested; strict TDD; no commit or remote operation.
- [x] Test real synthetic FLAC STREAMINFO and rejection/security cases; observed RED (missing API).
- [x] Read only the authorized descriptor, validate the FLAC header and expose bounded stream information.
- [x] Run focused tests, application build and diff checks; record limitations.
- Scope: incremental metadata only; decoding, UI integration and spectrogram remain separate work.

- Evidence: synthetic 0.1 s 8 kHz mono 16-bit FLAC generated from a sine-wave WAV with the local FLAC encoder; fixture lives at `TestFixtures/SourceCheck/synthetic-tone.flac`. Focused Debug build and CTest passed (1/1); full `AudioForge` Debug build passed; `git diff --check` passed. The first app build exposed a pre-existing bookmark initializer optionality incompatibility; compatible optional binding fixed it and both targets were rebuilt.
- Reads are limited to 42 bytes, while the resolved file or folder security scope is active, via read-only no-follow descriptors and regular-file verification; folder and file access, truncation, unknown ID and symlink replacement were tested with temporary synthetic files and bookmark doubles.
- Limitations: STREAMINFO is header data, not decoded audio or full FLAC integrity validation; metadata is not yet integrated into the UI. No actual spectrum, playback, real sandbox-bookmark test, native picker GUI test, real music access, commit or remote operation.

## Task SC-FLAC-3: selected FLAC header presentation
- Route: direct leaf executor as explicitly requested; strict TDD; no commit or network.
- [x] Add state tests for selected results, errors, changed selection and removed authorization; observe RED.
- [x] Connect bounded authorized STREAMINFO reads to both file selection paths and distinguish header data from analyzed audio and the demo.
- [x] Build the application and run focused tests and diff check.
- [ ] Implement a real selected-file spectrogram with bounded decoding and descriptor-scoped authorization.

RED: focused build failed on the missing presentation state API. GREEN: focused Debug build and CTest passed 1/1. REFACTOR: added a synthetic FLAC-to-presentation assertion; focused build and CTest passed again (1/1). Full AudioForge Debug build passed; `git diff --check` passed. Header data is not proof of decoded audio or FLAC integrity. Invalid/non-FLAC headers and access failures are shown without demo attribution. Selection changes clear old data; results for another selected ID are discarded. Reads remain limited to 42 header bytes.

Spectrogram remains unimplemented: the existing AVAudioFile analysis path opens a URL and allocates decoded/interleaved buffers, whereas the authorized Source Check flow validates and reads a no-follow descriptor within security scope. Reopening by URL would lose that descriptor identity guarantee; safely bridging bounded decoding and resource limits needs further work and tests. GUI and real sandbox bookmarks were not tested; no user music, network or commits.

## Task SC-FLAC-4: bounded authorized decoder input (partial)
- Route: direct leaf executor explicitly requested; strict TDD; no commit or network.
- [x] RED: focused build failed on missing `boundedFLACInput` API.
- [x] Extract shared scoped no-follow regular-file descriptor opening and add bounded, cancellable compressed-byte acquisition (hard cap 16 MiB), without reopening a URL.
- [x] GREEN/REFACTOR: focused Debug build and CTest passed (1/1), full AudioForge Debug build passed, and `git diff --check` passed.
- [ ] Integrate a distributable, descriptor/byte-input FLAC decoder with strict decoded-resource limits and integrity/error handling; calculate and render an actual spectrogram off the main actor with cancellation and generation-based selection invalidation.

Tests use the existing real synthetic FLAC and temporary copies; they cover file and folder authorization, unknown IDs, symlink replacement, size limits, cancellation before publication, observed concurrent modification, and balanced security scopes. Input checks detect ordinary changes via size and timestamps but are not an atomic filesystem snapshot or a FLAC integrity check. The new API is synchronous and not connected to the UI; it must not be used on the main actor for large reads. The 16 MiB compressed cap excludes larger files, and no decoded-audio or authenticity claims are made. A locally installed FLAC library is not a bundled application dependency; using it without a distribution and safety design would not establish a deployable decoder. Spectrogram, decoder, selection-generation cancellation, GUI and real sandbox bookmark validation remain pending. No user audio was accessed or modified.

## Task SC-FLAC-5: real FLAC spectrogram
- Route: direct leaf executor; strict TDD; no commits or network; synthetic fixtures only.
- [ ] RED: synthetic tests for descriptor-backed streaming decoding, spectral results, cancellation and errors.
- [ ] GREEN: decode through AudioToolbox callbacks on the authorized descriptor, bound resources and compute real FFT spectra off the main actor.
- [ ] Integrate selection-safe UI and validate focused tests, full app build and diff checks.

Attempt: RED observed: the focused build failed because `flacSpectrogram` does not exist. The exploratory test was removed afterwards to leave the existing test target buildable; no production implementation was added. The prior callback probe only proves short fixture decoding, not safe full-track streaming, cancellation, bounded FFT or UI concurrency. Those remain unverified and the task is incomplete.

### SC-FLAC-5 decoder increment (2026-11-26)
- RED: focused test-target build failed on missing `decodeFLAC` API. GREEN: synthetic tone decodes to 800 non-silent mono Float32 frames at 8 kHz; focused CTest passed 1/1. Full `AudioForge` Debug build passed.
- AudioToolbox reads via `pread` callbacks on the existing scoped, no-follow regular-file descriptor; neither the path nor a complete compressed file is reopened or loaded. Interleaved output is delivered in chunks of at most 8192 frames and 8 channels, with a hard ceiling of 100 million decoded frames; the caller can choose lower limits. Cancellation is checked in reads and between chunks. Unknown selection, invalid limits, truncated files, symlink substitution, cancellation and folder/file scope are covered with synthetic fixtures. File metadata is checked for ordinary changes after decoding.
- This synchronous API must not be called on the main thread for long files. It can deliver partial chunks before throwing; consumers must discard those results on any error or cancellation. The existing service is main-actor isolated, so a safe background ownership/refactoring design is still required before UI integration. Frame count is required and bounded; unknown-length FLACs are rejected. Metadata checks are not an atomic snapshot and AudioToolbox success is not a complete integrity/MD5 guarantee.
- FFT, selection-generation invalidation, UI integration, real sandbox bookmarks, malformed-stream stress testing, and whole-track resource/performance measurements remain pending. No user music, commit, or network operation.

### SC-FLAC-5 FFT increment (in progress)
- Route: direct leaf executor; no delegation, commits, network, or user music. Strict TDD; runner: `cmake --build build --config Debug --target AudioForgeSourceCheckTests` and focused CTest.
- [x] Test bounded streaming FFT with synthetic audio and cancellation (RED).
- [ ] Complete safe background/selection UI integration; bounded streaming FFT implemented and tested.
- [x] Build app, run focused CTest and diff check; document evidence and limits.

Evidence: RED focused build failed because `SourceCheckStreamingSpectrum` was missing. GREEN: focused build and CTest passed 1/1. REFACTOR: added a real synthetic FLAC decode-to-FFT comparison across different chunk sizes; focused build and CTest passed 1/1, full AudioForge Debug build passed, and `git diff --check` passed. Tests include a generated 1 kHz sine at 8 kHz (FFT bin 32), overlap across chunks, resource-limit rejection, cancellation, and the existing synthetic FLAC fixture. No user audio, network, or commits.

The single-owner radix-2 Hann-window accumulator bounds FFT size, channels, input chunk and output columns; it rejects over-limit streams rather than silently truncating. Cancellation or any error invalidates the accumulator: the caller must discard it and all partial columns. Channels are averaged, so antiphase stereo can cancel; the final incomplete window is omitted. The values are linear relative magnitudes, not calibrated dB or a source-quality verdict. This is a DSP component only: service decoding remains synchronous and main-actor isolated. Safe background descriptor/security-scope ownership, task cancellation across selection changes (including A→B→A generation tracking), final-only publication, real UI rendering, GUI/sandbox tests, malformed FLAC stress testing and whole-track performance are NOT implemented or validated. Existing real-file UI remains explicitly unanalysed; no synthetic data is attributed to selected audio. Task remains open.

### SC-FLAC-5 background integration follow-up (2026-11-26)
- Baseline only: `cmake --build build --config Debug --target AudioForgeSourceCheckTests AudioForge` succeeded; `ctest --test-dir build -C Debug -R '^AudioForgeSourceCheckTests$' --output-on-failure` passed 1/1; `git diff --check` passed before this documentation update.
- No implementation or new TDD tests were added in this follow-up. The requested background integration remains incomplete. The descriptor and security scope currently belong to synchronous `withAuthorizedDescriptor`; moving work off the main actor requires lifetime-safe ownership until decoding finishes, plus generation-based invalidation (including A→B→A), cooperative cancellation and final-only publication on successful decode. The existing Spek view still shows its unanalysed placeholder for selected files.
- Remaining validation: synthetic selection/cancellation/error and stale-result tests, app and focused builds, CTest, diff check, and GUI/security-scope checks. No real music, network or commits.

## Task SC-VISUAL-1: native Source Check mockup composition
- Route: direct leaf executor explicitly requested; strict TDD per session; runner: focused SourceCheck target and CTest. No commits, remote operations or user music.
- Scope: match Spek and Fakin visual composition, filters, table, preview and controls; retain native selection/authorization; clearly distinguish synthetic data and disable unimplemented playback/analysis.
- [ ] RED: focused presentation-state tests for demo versus selected authorized media.
- [ ] Implement native Spek and Fakin composition without attributing demonstration data to selected audio.
- [ ] Build focused tests and app, run CTest and diff check; inspect UI if possible and record limitations.
- Acceptance: authorized media remains selectable; mock spectrum never represents real audio; controls without behavior are disabled.

### SC-VISUAL-1 evidence (partial)
- RED: focused test build failed because `SourceCheckVisualPresentation` was absent. GREEN: `cmake --build build --config Debug --target AudioForgeSourceCheckTests AudioForge` succeeded; focused CTest passed 1/1; `git diff --check` passed.
- Added compact mode toolbar, synthetic Spek labels and axis footer, Fakin command strip and disabled preview transport. Presentation-state tests prevent attributing the synthetic spectrum to a selected authorized file. Existing authorization, selection and table/filter behavior retained. Unimplemented save/help/analysis/export/transport controls disabled.
- Partial visual translation only: the mockup's full Spek axes, spectral rendering and detailed Fakin preview/toolbar/composition are not yet reproduced. No visual GUI comparison performed; no real-file picker or real music was used. Full CTest suite not run; only the focused Source Check test. No commits or remote operations. Existing dirty changes preserved.
- Next: compare both modes visually at representative window sizes, complete mockup fidelity and accessibility checks, then rerun focused/full applicable tests.

## Task SC-LAYOUT-1: sidebar library and single-file Spek action
- Route: direct leaf executor, explicitly requested; strict TDD; no commit, network, or real music.
- Scope: move the file library into the existing left sidebar, remove preview/transport, and expose the existing single-file authorization in Spek; retain modes and honest unanalysed state.
- [x] Add focused tests and observe RED (missing sidebar width and shared selection API).
- [x] Implement sidebar and shared individual selection; preserve folder authorization and unrelated changes.
- [x] Build app and SourceCheck tests, run focused CTest and diff check; document limitations.

Evidence: RED focused build failed on new API assertions; GREEN Debug builds of AudioForgeSourceCheckTests and AudioForge succeeded, focused CTest passed 1/1, and `git diff --check` passed. Tests use temporary synthetic bytes and bookmark doubles; single-file authorization does not write folder records. The existing picker supports FLAC as well as other audio types and authorizes one file. Header metadata may be read via the existing scoped flow, but no decoding, playback, processing, or real spectrogram is initiated. The demo spectrum remains explicitly labeled and disappears for authorized selection. GUI layout, native picker interaction, and real sandbox security-scoped bookmarks were not tested. Existing dirty changes were retained; no real music, commits, or network.
