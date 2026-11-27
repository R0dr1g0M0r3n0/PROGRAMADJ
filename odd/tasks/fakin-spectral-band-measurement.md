# Fakin spectral band measurement

## Objective
Provide a tested measurement-only foundation for FLAC source analysis without claiming audio provenance.

## Scope and constraints
Preserve user audio, current Spek colors, existing worktree changes and the native app. Do not infer lossy/lossless verdicts from unvalidated thresholds. Existing modified files are user work and must not be included wholesale in commits.

## Tasks
- [ ] BAND-01 Implement frequency-band power measurements with explicit sample-rate/Nyquist handling and tests for silence, known synthetic signals and invalid inputs. Route: delegated direct; analysis and tests span multiple files. Strict TDD enabled by session instructions: RED, GREEN, REFACTOR. Runner: focused SourceCheck test command as determined by worker and CMake SourceCheck tests where applicable.
- [ ] BAND-02 Exercise measurements against the controlled FLAC examples, record observed results and limitations; no quality verdict.

## Acceptance and checks
Measurements are finite or explicitly unavailable for silence and unsupported bands, never fabricate classification; existing spectrogram remains unchanged. Record exact test commands and results. Delivery strategy: ask-on-risk; initial forecast under 400 authored lines. Preserve dirty state; do not stage unrelated changes.

## Progress
- BAND-01 implementation exists in `App/SourceCheckMediaFolderAuthorization.swift` with synthetic tests in `Tests/SourceCheck/source_check_test.swift`. RED observed before implementation; both Debug targets built and SourceCheck CTest passed 1/1. Independent verification confirmed normalization but identified that two invalid-input tests must use otherwise valid column dimensions. Fix those tests before marking BAND-01 complete. Hann correction is a window-weighted estimate, not exact unwindowed transient power.
- BAND-02 remains pending. No integration into a quality verdict or Spek color changes. Existing pre-task modifications overlap the edited files, so no commit has been made; isolate only this work before committing.

## Latest verification
- BAND-01: corrected invalid-input tests (NaN, negative magnitude and mismatched columns use otherwise-valid dimensions); mutation check removing validation failed these tests. Debug app and test builds passed; SourceCheck CTest passed 1/1. Build warned libFLAC targets macOS 26.0 while project deployment target is 14.0. Independent spot-check: CTest passed 1/1 and `git diff --check` passed.
- BAND-02: a headless probe using production spectrum/band-power functions measured five controlled FLAC files via FFmpeg decoding, first channel, 4096-point Hann and 322 windows. At 19–20 kHz the dBFS values were direct −50.87, 128k −84.21, 192k −87.09, 256k −55.84, 320k −50.54. Matched input hashes unchanged. This is not UI/decoder end-to-end proof or a validated classification rule.
- Functional work observed for both tasks; checkboxes remain open until work-unit commits can isolate these changes from pre-existing overlapping edits. No commits made and no verdict added.

## Next task
- [ ] BAND-03 Integrate a selected-file band measurement into the Fakin view, clearly identifying sampled windows, channel, units and limitations; no source-quality verdict. Ensure sample rate is tied to the decoded spectrum; handle loading, stale selections, silence and unavailable bands. Route delegated direct: state, UI and tests require coordinated changes. Strict TDD: SourceCheck CMake test target and CTest. Preserve Spek visual output and pre-existing dirty changes. Forecast additional under 400 lines; no PR or push.

## BAND-03 implementation evidence
- The selected authorized FLAC shows 19–20 kHz estimated power, sample count, channel, decoded sample rate, units and limitations; no provenance verdict. The decoder publishes sample rate with the spectrum; request/selection guards prevent stale results. Silence and unavailable/loading cases are handled. Spek palette unchanged.
- RED observed before new APIs; Debug app/test build succeeded; SourceCheck CTest passed 1/1 and `git diff --check` passed. Independent verifier found no blocker; parent spot-check CTest passed 1/1. Manual visual/keyboard/VoiceOver checks are pending. Existing libFLAC deployment-version warning remains.
- No work-unit commit: overlapping pre-existing modifications prevent staging whole files safely. Isolate this feature before committing. Checkbox remains open until commit and manual validation; no unsupported quality verdict.

## Native application check
- Relaunched `build/Debug/Cross Music Editor.app`, selected Fakin and imported `/private/tmp/fakin-controlled-bitrates-2026/fakin-192k.flac` through the native file dialog. The real UI first displayed an analysis-in-progress state and then `-85.9 dBFS · 645 ventanas · canal 1 · 44.100 Hz`, with the explicit limitation that this does not determine lossless provenance. This verifies one end-to-end case using the application decoder; it is not a classifier validation. Manual VoiceOver and keyboard validation remain pending.
- No commit yet: the relevant tracked files have overlapping pre-existing changes that have not been isolated from this feature.

## Isolated BAND-01 commit
- Commit `6587fd6` (`feat(source-check): measure spectral band power`) contains only the independently buildable measurement primitive and synthetic tests (66 insertions, two files), isolated from unrelated dirty work. In a clean HEAD export: stub RED followed by production GREEN, Debug app/test builds passed and CTest 1/1 passed. Existing deprecation/duplicate library warnings; runtime UI N/A for this primitive. Rollback boundary: the added `SourceCheckBandPower` primitive and its synthetic tests.
- UI/rate propagation and existing libFLAC prerequisite remain uncommitted in the dirty tree; they were NOT included in this commit. No push.

## Isolated libFLAC prerequisite candidate
- Prepared and validated `/private/tmp/fakin-flac-candidate.K7o6Zc/libflac-prerequisite.patch` against commit 6587fd6 without changing worktree/index: 488 additions, 146 deletions across Swift service, CMake, tests. Preserves existing channel downmix and excludes UI and sample-rate propagation. App/test Debug builds, SourceCheck CTest 1/1 and focused mono/24-bit-stereo decoder tests passed; RED observed at compile time for missing symbol. Absolute local Homebrew libFLAC targets macOS 26 while deployment target is 14; this Mac was requested as sole target and portability remains unverified.
- Delivery strategy ask-on-risk applies: candidate exceeds approximately 400 authored lines; parent must ask user whether chained PRs should go in sequence to main or through an accumulating feature branch before the next commit. Candidate is not yet committed; unrelated dirty work remains untouched.

## Delivery choice and libFLAC candidate review
- User chose feature-branch-chain (an accumulating feature branch), rather than successive changes directly to main. Current feature branch remains the accumulator; no push/PR/merge authorized.
- Reviewed candidate `/private/tmp/fakin-flac-candidate.K7o6Zc/libflac-reviewed.patch` adds known-value stereo-channel tests. Deliberately swapped channels produced RED; restored implementation passed focused decoder and SourceCheck CTest 1/1.
- Full Debug build exposed a real linker failure in `AudioForgeAgentControlStatusEndpointFixture` (missing two FLAC helper symbols); signing-required targets also block normal full build without a development team. Unsigned full CTest: 8/9 pass, 1 not run because launch-test executable not built. Do not commit/integrate this candidate until fixture linkage is fixed and checks rerun. Async cancellation/descriptor lifetime still lacks deterministic test. Local libFLAC dynamically depends on Homebrew path.

## libFLAC fixture linkage correction
- Corrected isolated candidate by linking `AudioForgeFLACDecoder` into both AgentControl targets that compile FLAC-dependent Swift. Patch `/private/tmp/fakin-flac-candidate.K7o6Zc/libflac-final.patch` SHA-256 `6be74baab77b926b800451b77e3be003ae2f0f1bc75ca7340964658aa7688787`. Full unsigned Debug build passed; full CTest 8/9 (unsigned XPC fixture signing-identity check fails), focused SourceCheck CTest passes 1/1 including independent spot check. The XPC test needs signed environment; async descriptor lifetime remains unproven. Candidate correction exists only in isolated copy, not yet integrated into worktree or committed. Next integrate carefully without overwriting overlapping user changes, then validate and commit on accumulating branch.

## Integrated and committed libFLAC
- Integrated the two CMake fixture links and distinct-channel 24-bit tests into the working tree without overwriting unrelated changes. Full unsigned Debug build passed; SourceCheck CTest 1/1 passed (including parent spot-check); full CTest 8/9, unsigned XPC signing-identity test failed. `git diff --check` passed. Async descriptor-lifetime test remains pending.
- Committed the independently tested isolated libFLAC unit on accumulator branch as `fc5b368` (`fix(audio): decode FLAC using libFLAC`), after `6587fd6`; only three candidate files staged. Its original semantics average channels; current worktree's selected-measurement changes including first-channel behavior remain separate/uncommitted. No push/PR. Existing Homebrew dylib dependency targets this Mac and is not self-contained.

## Channel isolation correction
- [ ] BAND-04 Preserve HEAD Spek stereo downmix while implementing an independent first-channel measurement path for Fakin, with decoded rate association and identity guards. Previous dirty BAND-03 shares spectrum processing and switches it to channel 1, affecting Spek; do not transplant it unchanged. Route delegated direct; multiple audio/state/UI/test changes. Strict TDD; protect calibrated Spek output, user files and pre-existing dirty work. Build and SourceCheck CTest, compare synthetic stereo channels and cancellation/stale requests. Existing first-channel UI evidence applies to dirty candidate, not fixed design. Feature-branch-chain remains selected.

## BAND-04 progress
- Restored HEAD's channel averaging for Spek while computing an independent channel-1 spectrum for Fakin using the same decoded stream and decoded sample rate; request token and cancellation guards retained. RED: missing new channel selection API. GREEN: Debug app/test build succeeded, SourceCheck CTest 1/1 including independent parent rerun, synthetic anti-phase and distinct-channel tests and stale request tests, `git diff --check` passed. Independent read-only verification found no confirmed correctness blocker.
- Follow-up before closing: profile Fakin UI evaluation, which can revalidate up to 2.1 million magnitudes per render; two spectra double memory. In-flight decoder cancellation and descriptor lifetime lack deterministic tests. No visual/VoiceOver validation of revised design yet. Changes are uncommitted and overlap earlier user work; isolate before commit.

## BAND-05: Avoid repeated UI band scans
- [ ] Calculate and validate band power once off the UI path per completed selected FLAC analysis; retain only the result for rendering with request/selection/cancellation guards, preserving unavailable/silence and Spek downmix. Delegated direct: state, analysis, UI and tests; strict TDD enabled. Benchmark actual max 2048×1025 in standalone harness: median 103 ms `-Onone`, 1.0 ms `-O` per call; actual UI frame impact not measured. Tests must verify no recomputation on redraw, stale selection/cancel clearing and numeric equivalence. Build app and SourceCheck CTest.

## BAND-05 progress
- The production FLAC worker now calculates band power once off the UI thread, and the view reads its guarded cached value. It retains the downmixed spectrum for Spek but not the first-channel spectrum after calculation. Compile-time RED for missing API, Debug app/test builds pass, SourceCheck CTest 1/1 and independent parent rerun pass, git diff --check passes. Independent inspection found no confirmed blocker.
- Profiling was a synthetic standalone benchmark, not a measured UX speedup. Runtime UI/VoiceOver and deterministic in-flight cancellation/descriptor lifetime remain unverified. Final band scan is bounded but cannot be interrupted during the scan; test for repeated presentation is not a real SwiftUI redraw test. Changes remain uncommitted amid overlapping prior work.

## BAND-06: Localize Fakin hover updates
- [ ] Move hover tracking from table parent into row-local state, preserving distinct selection priority, full hit area, focus, accessibility, and feedback for authorized and demo rows. No Spek/audio changes. Delegated direct; UI and tests. Strict TDD with SourceCheck CMake target/CTest. Parent invalidation is code-observed but actual user-facing impact remains unmeasured. Before/after Instruments profiling optional if available; manual hover/selection checks required where possible.

## BAND-06 progress and today's close
- Fakin hover is localized per row in current working tree, preserving animation and selection. Debug app/test builds passed; full CTest 9/9 and independent SourceCheck CTest 1/1 passed. Independent review found no confirmed regression but manual pointer, keyboard focus, VoiceOver, reduced motion and real SwiftUI performance measurement remain pending.
- Independently buildable HEAD-based hover slice committed as `59ba53c` (`perf(source-check): isolate row hover updates`), 48 insertions/2 deletions; isolated Debug app/test builds and SourceCheck CTest passed. HEAD-based hover opacity differs from current dirty UI, so current worktree retains its own changes. BAND-04/05 UI and measurement integration remain uncommitted in overlapping dirty files and must be isolated later; no push/PR. No actual user-perceived FPS gain measured.
