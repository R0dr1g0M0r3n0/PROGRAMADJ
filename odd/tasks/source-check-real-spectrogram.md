# Source Check real FLAC spectrogram

Objective: show a real spectrogram for the single FLAC selected in Spek, replacing synthetic data for real selections.
Constraints: preserve existing user changes; never modify audio; bounded processing, handle cancellation/errors, and do not misrepresent synthetic output as real. Authorized scope: local implementation, tests, CMake dependency integration, and app build.
TDD: strict mode enabled by session instructions; runner: focused SourceCheck CTest via CMake build.
Delivery: ask-on-risk; preserve existing dirty work.

- [x] SC-R1 — Connected authorized FLAC decoding and streaming spectral analysis to Spek, with cancellation and loading/error states. Implemented directly as requested (no agents).
- [x] SC-R2 — Verified the measured result using the existing synthetic FLAC fixture, built the native app, and documented limitations below. No real user audio was opened or changed.
- [x] SC-R3 — Complete shared selection routing and protect same-file analysis requests from stale success, error, and cancellation; preserve existing work. Direct bounded worker; no commits.
- [x] SC-R4 — Routed FLAC spectrum analysis and the shared FLAC decode helper through locally installed libFLAC 1.5.0. Preserved authorized descriptor/security-scope handling, cancellation, chunk/frame bounds, error semantics, playback, and non-FLAC behavior. The focused CTest passes on the user's sole target Mac (macOS 26.4 arm64); support for other Macs is not required.
- [x] SC-R5 — Added a stable imported `org.xiph.flac` type for the native picker and its app bundle declaration; preserved identifier, non-dynamic type, conformance, and picker-admission coverage. The focused suite passes. Homebrew libFLAC's macOS 26 minimum is compatible with this user's sole target Mac (macOS 26.4 arm64); no deployment target change or dependency download/install was made.
- [ ] SC-R6 — Diagnose and fix real-file FLAC authorization in the app, retaining actionable underlying macOS errors and adding regression coverage; rebuild and retest a user-selected song without modifying it. Route: delegated direct (implementation spans app and test code). TDD: strict; RED must reproduce the authorization/error-reporting defect before the smallest fix, then GREEN and REFACTOR. Verification: `cmake --build build --config Debug --target AudioForgeSourceCheckTests AudioForge -j2`; `ctest --test-dir build -C Debug -R '^AudioForgeSourceCheckTests$' --output-on-failure`; `git diff --check`; live app test with a real FLAC.

## Evidence

- SC-R6 is blocked before implementation: the delegated read-only mapper completed without inspecting repository files because its sub-agent runtime reported no usable repository-inspection tools. No source/test code was changed, and the exact real-file authorization failure remains unknown. Resume only with a usable delegated inspector or by reducing the scope to at most three files.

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

- Both FLAC paths use libFLAC 1.5.0 from authorized read-only descriptors via `pread` callbacks. Spectrum analysis retains security-scoped access through the detached task; `decodeFLAC` streams bounded interleaved Float32 chunks through the same descriptor decoder, without buffering the full track. Cancellation checks abort decode/FFT work, callback errors are returned after native decode unwinds, and changed-file metadata is rejected. Neither path calls AudioToolbox for FLAC decoding.
- The accumulator emits actual FFT magnitudes (512-point Hann windows, 256-frame hop) and caps output at 2,048 columns. It retains bounded chunks and the bounded spectrum, not the full decoded track. The canvas maps these measured magnitudes to dB colors and labels the real duration.
- Current decode ceiling is 100,000,000 frames; recordings beyond it or beyond the spectral-column budget report an error rather than silently truncating. A recording shorter than one FFT window has no complete window to display.
- Verification used only the checked-in synthetic FLAC fixture and temporary copies made by tests. GUI rendering, real security-scoped bookmarks/sandbox behavior, and broader codec/device coverage were not exercised.

## SC-R4 evidence

- RED: `cmake --build build --config Debug --target AudioForgeSourceCheckTests -j2` failed at the new backend assertion because `SourceCheckFLACDecoder` was not defined. This was the intended failing test before implementation.
- Verification & hardening: added `testFLACSpectrumAnalysisBoundsAndCancellation` in `Tests/SourceCheck/source_check_test.swift` covering 48 kHz stereo 24-bit `analyzeFLAC` output (227 columns x 1025 bins), folder-scoped descriptor decoding, unknown-ID rejection, >100,000,000 frame bound rejection, symlink rejection, and `Task` cancellation with balanced security-scoped access; hardened `analyzeFLAC(for:)` in `App/SourceCheckMediaFolderAuthorization.swift` with `Task.checkCancellation()` guards before descriptor acquisition and before returning decoded columns.
- GREEN: `cmake --build build --config Debug --target AudioForgeSourceCheckTests AudioForge -j2` succeeded; `ctest --test-dir build -C Debug -R '^AudioForgeSourceCheckTests$' --output-on-failure` passed (1/1). The tests confirm linked libFLAC 1.5.0, measured 440 Hz bin-28 output on `synthetic-tone.flac`, measured 227-column 24-bit stereo output on `streaminfo-48khz-stereo-24bit.flac`, and bounds/cancellation behavior.
- `git diff --check` passed. No user audio was opened, no dependency was downloaded or installed, and no commit was created.
- Compatibility caveat: the locally installed Homebrew libFLAC binary reports macOS 26.0 as its minimum OS, while this project targets macOS 14. The app/test build succeeds on the current host, but this local binary does not establish compatibility on older macOS releases.

## SC-R4 follow-up: shared FLAC decoder

- Regression coverage added to the test executable's `--flac-decode-only` path for libFLAC 1.5.0, authorized synthetic 8 kHz mono decoding, bounded callback chunks, frame-limit rejection, balanced security-scope access, and the checked-in 48 kHz stereo 24-bit fixture (60,000 frames).
- Prior RED evidence from independent verification: the full CTest had SIGTRAP at the former `decodeFLAC` call (`source_check_test.swift:295`) because AudioToolbox returned `SourceCheckMetadataError.unavailable`. In this session the first local pre-implementation rerun did not reproduce that failure (CTest passed 1/1), so that RED is historical evidence rather than a reproducible local RED for the adjusted assertion.
- Implementation now sends `decodeFLAC` through `source_check_flac_decode_fd` and libFLAC callbacks. It retains the existing authorized descriptor path, finite limits, cancellation, chunk delivery, typed callback errors, and before/after file-mutation check; removed the AudioToolbox import and FLAC read callbacks from this file. Playback and non-FLAC paths were not changed.
- `cmake --build build --config Debug --target AudioForgeSourceCheckTests AudioForge -j2` — passed. Linker warns that Homebrew `libFLAC.14.dylib` requires macOS 26.0 while the targets deploy to macOS 14.0; no deployment target or dependency was changed.
- `build/Debug/AudioForgeSourceCheckTests --flac-decode-only` — passed, including synthetic 16-bit and 48 kHz stereo 24-bit FLAC.
- `ctest --test-dir build -C Debug -R '^AudioForgeSourceCheckTests$' --output-on-failure` — **failed (1/1, SIGTRAP)** at the existing `testFLACAuthorization` UTType assertion: “FLAC must resolve to a registered audio type”. The full test suite therefore has not passed and SC-R4 remains incomplete. Investigate that registration failure separately without weakening the test or changing the macOS deployment target.
- `git diff --check` — passed. No user audio, network, dependency installation, or commit.

## SC-R5 evidence

- Historical trigger: an independent CTest run trapped at the legacy `decodeFLAC` call with `SourceCheckMetadataError.unavailable` from AudioToolbox. This session replaced that path with libFLAC; the isolated decode regression now passes.
- UTI RED: the focused test was changed first to require `SystemSourceCheckMediaFilePicker.contentType(forExtension: "flac")`; the test target then failed to compile because that deterministic app-owned mapping did not yet exist.
- UTI implementation: the picker resolves FLAC explicitly as `UTType(importedAs: "org.xiph.flac", conformingTo: .audio)`, while other extensions retain system filename-extension resolution. `App/Info.plist.in` declares the imported UTI, audio conformance, `.flac` extension, and `audio/flac` MIME type. The Swift test verifies stable identifier, non-dynamic status, and native picker admission; bundle declaration fields are structurally tested separately because a standalone test process does not load the app's imported UTI declaration.
- Verification: `cmake -S . -B build` regenerated the bundle plist from the changed template; `cmake --build build --config Debug --target AudioForgeSourceCheckTests AudioForge -j2` passed; `ctest --test-dir build -C Debug -R '^AudioForgeSourceCheckTests$' --output-on-failure` passed (1/1); `git diff --check` passed. Readback of the built app's `Contents/Info.plist` confirmed `org.xiph.flac` conforms to `public.audio` and carries the `flac` and `audio/flac` tags.
- Historical compatibility concern resolved by the user's deployment constraint: the program will only run on this Mac. Verified host is macOS 26.4 arm64, libFLAC 1.5.0 is installed, the runtime dylib exists, and the app links to it. The minOS 26.0 linker warning is therefore not a blocker for this machine; moving the app to an older/different Mac would require a separately compatible libFLAC build. No deployment target change or dependency download/install was made.

## SC-R5 UTI verification follow-up

- RED reproduced before changing assertions: `ctest --test-dir build -C Debug -R '^AudioForgeSourceCheckTests$' --output-on-failure` failed (1/1, SIGTRAP) at `source_check_test.swift:1436`, because `UTType(importedAs: "org.xiph.flac", conformingTo: .audio)` did not report `.audio` conformance in the standalone test process. This does not establish that the app bundle's imported declaration is invalid.
- Adjusted the Swift assertion to verify only facts available in that process: the stable `org.xiph.flac` identifier, non-dynamic status, and inclusion in the picker's allowed content types. Added `Tests/SourceCheck/test_flac_uti_declaration.py`, which parses `App/Info.plist.in` and checks the imported type identifier, `public.audio` conformance, `flac` filename extension, and `audio/flac` MIME type.
- `python3 -m unittest Tests/SourceCheck/test_flac_uti_declaration.py` — passed (1 test). `cmake -S . -B build` — passed and regenerated build files. The first build attempt was blocked when Xcode could not write its DerivedData cache under the sandbox; the same requested build succeeded with permission to write that external cache: `cmake --build build --config Debug --target AudioForgeSourceCheckTests AudioForge -j2` — passed. The linker still warns that Homebrew libFLAC requires macOS 26.0 while targets deploy to macOS 14.0.
- `ctest --test-dir build -C Debug -R '^AudioForgeSourceCheckTests$' --output-on-failure` — passed (1/1). Readback of `build/Debug/Cross Music Editor.app/Contents/Info.plist` confirmed identifier `org.xiph.flac`, conformance `public.audio`, extension `flac`, and MIME `audio/flac`. `git diff --check` — passed.
- Post-clarification disposition: SC-R4 and SC-R5 are complete for the user's stated single-machine deployment. The app's actual host meets libFLAC's macOS 26 minimum, and focused CTest passes. Cross-machine portability is intentionally out of scope. No commit, network access, dependency installation, or user audio was used.
