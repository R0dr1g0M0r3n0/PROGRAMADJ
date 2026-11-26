# Source Check visual fidelity

## Objective
Translate the Source Check mockup into native SwiftUI while preserving authorized selection and honest synthetic presentation. No user music, network or commits.

## Tasks
- [ ] SC-VIS-1: Add Spek source facts, provenance and disabled preview; strict TDD with focused SourceCheck test runner. Route: direct leaf executor as explicitly requested.
- [ ] SC-VIS-2: Align shell and Fakin controls, table and preview with the mockup without regressing native selection. Route: direct leaf executor.
- [ ] SC-VIS-3: Build app, run focused CTest and git diff check; document limitations.

TDD: enabled by session instruction. Runner: `cmake --build build --config Debug --target AudioForgeSourceCheckTests` followed by `ctest --test-dir build -C Debug -R '^AudioForgeSourceCheckTests$' --output-on-failure`. No commits as expressly requested. Existing dirty files must be preserved.

## Evidence and remaining work
- Added the Spek source facts, unknown-provenance note, synthetic spectrogram panel and disabled preview; selected authorized files never display the synthetic spectrum as their own.
- Added an explorer using the existing synthetic folder state and a labeled, static initial example/preview. Existing Fakin authorization and table remain in place.
- RED: SourceCheck test target failed on absent presentation properties. GREEN: focused test build and app build passed; focused CTest passed 1/1; `git diff --check` passed before the final text-only change.
- Incomplete: the initial table is one static example rather than the mockup's searchable/selectable table; Fakin and shell need further visual comparison and refinement. GUI visual validation and real sandbox picker testing were not performed. Playback and unsupported actions are disabled. No user music, network or commits.


## Follow-up — synthetic selection and search
- Initial library now lists the shared synthetic catalog, supports search and selection, and synchronizes the selected example with both preview areas and Fakin selection. Selecting authorized media clears the synthetic selection and vice versa; synthetic entries remain labeled demo and playback remains disabled.
- TDD RED: `AudioForgeSourceCheckTests` failed to compile for the absent synthetic search and selection API. GREEN: focused test target built, focused CTest passed 1/1, and the `AudioForge` app target built. A first build attempt used the nonexistent `AudioForgeStudio` target and failed; the actual `AudioForge` target passed.
- Visual fidelity is not certified: no native GUI comparison or sandbox picker test was performed. Shell/Fakin changes are an approximation; real media analysis and playback remain outside this increment. Existing dirty work preserved; no user music, network or commits.

## Follow-up — compact viewport (2026-11-26)
- Reduced the library and mode bar height, made the spectrum consume available vertical space rather than a fixed 300 points, and replaced the segmented mode control with explicitly contrasted, accessible selectable buttons. Synthetic/authorized selection and existing unsupported playback behavior remain unchanged.
- TDD: RED, focused target failed to compile before the compact layout constants existed; GREEN, focused target and `AudioForge` built, and focused CTest passed 1/1. `git diff --check` passed.
- Limitations: visual appearance and clipping at 900×650 have not been verified in the rebuilt app; an older app instance was already running and was not interrupted. The unit test checks layout constants, not rendered geometry or contrast. This is not a complete mockup translation: breadcrumb, bitrate, quality details, frequency legend, and other fidelity details remain; Fakin layout and authorized-selection metadata overflow also need native visual testing. Spectrum remains synthetic and playback unavailable. No music, commits, or remote operations.

## Follow-up — compact Source Check presentation (2026-11-26)
- Moved the Spek / Fakin' The Funk selector into the existing workbench header only for Source Check; removed its extra toolbar. Preserved the user's library/preview area and existing selection and authorization logic.
- Removed the provenance panel and oversized source card. A single compact facts line uses the selected synthetic track, or verified FLAC header fields; unavailable real values and zero-sample duration remain unknown. The separate spectrum is explicitly synthetic and its illustrative duration is not presented as the selected track's duration.
- TDD: the focused test target failed before `compactSourceFacts` existed; after implementation the target built and SourceCheck CTest passed 1/1. The `AudioForge` app target built. No user music, remote operations, or commits. Native rendered geometry and real permission flows were not tested in this increment.
