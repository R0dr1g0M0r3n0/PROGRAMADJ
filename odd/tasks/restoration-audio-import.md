# Restoration native audio import and channel overlay

## Handoff / ownership
Sole local Codex writer, no children. Parent owns runtime acceptance and operates the selected personal file. This worker never reads personal audio; only generated temporary fixtures. Preserve all existing dirty changes. No engine/config/global edits, commit, push, network, installs, Claude Code or Cloud. Explicit no-commit exception. RDD off global: no review launch.

## Authorized files
- App/RestorationWebHost.swift
- App/RestorationWebSession.swift
- App/RestorationWeb/bridge.js
- App/RestorationWeb/restoration.js
- App/RestorationWeb/studio.css
- Tests/Restoration/restoration_web.test.cjs
- Tests/Restoration/restoration_test.swift
- Tests/Restoration/test_workspace_wiring.py
- odd/tasks/restoration-audio-import.md

## Frozen acceptance
Native host-owned picker is authoritative: web sends only a parameterless importAudio intent, never a path. Cancel preserves session. Read failure preserves Original/history/transport and reports a useful error. Security-scoped access is balanced through existing loadBounded. Successful read-only bounded load resets history to new Original, stops prior playback, reports basename/format/rate/channels/loaded duration/limit, and refreshes spectrum. Maximum duration 60 seconds; loader remains unchanged. Verify FLAC locally with generated fixture and existing OS/tooling, no installs. Read/decode off main thread where practical. No automatic playback.

Transport actual separate native channel peak envelopes and overlay each on its STFT plot; no invented waveform or duplicated L/R. Offer an accessible overlay visibility control and preserve existing wheel/keyboard zoom. Preserve full complex native STFT, A/B/history/preview semantics. Invalid envelope payload rejected. Parent validates real picker/security permissions, chosen FLAC, layout, overlay alignment and interaction; writer tests do not establish GUI acceptance.

## Baseline
HEAD: 13aa4ed049fe75da24918d5f24b637482d0d7d46
```
 M App/AudioForgeApp.swift
 M App/RestorationHistory.swift
 M App/RestorationWorkspaceView.swift
 M CMakeLists.txt
 M Tests/Restoration/restoration_test.swift
?? App/RestorationWeb/
?? App/RestorationWebHost.swift
?? App/RestorationWebSession.swift
?? Tests/Restoration/restoration_web.test.cjs
?? odd/tasks/restoration-react-wkwebview.md
?? odd/tasks/restoration-spectrogram-loop.md
```
SHA-256 before edits:
- App/RestorationWebHost.swift: `1ca0581f342efddc0d64a01bf340706e831215be696217fe4860e5d5450cbb42`
- App/RestorationWebSession.swift: `d628f2e41cc1564d495a8ea9e0d31fb53f3d450281bb2e1d94d4cdb7d4bfbfc8`
- App/RestorationWeb/bridge.js: `ec8f05fda8a3ec25979f596da5b320fb57306a5aaf47f1541f54b41d3c407b40`
- App/RestorationWeb/restoration.js: `ad86fda745bc6080f7610aa71a40914153b20388aecb5d5f67bdc8a502bc2d49`
- App/RestorationWeb/studio.css: `4f29245924be5f2db7e41f2f18362017ecdc98f54a19aef61efcf923d57fda44`
- Tests/Restoration/restoration_web.test.cjs: `d7361e8cebc966893de538fc265875e9bfb7227167db2ea8e28c924092fec933`
- Tests/Restoration/restoration_test.swift: `cbcf3094e58d3565fe9af0d9853bdc70fe869c7b55c748a70bc5da95fc0d89ba`
- Tests/Restoration/test_workspace_wiring.py: `9b48b14adeeb678569909ef00632a17bab66bcd15d3c43f9b1b9397114c8fac9`

## Tasks / routes
Delegated-direct sole writer; parent assigned analytical multi-file changes. No further delegation. TDD enabled by explicit handoff; preserve existing tests and add frozen acceptance cases. Forecast approximately 400 lines; no delivery/commit authorized.
- [x] I1 Add JS/native/wiring tests, observe RED before source changes.
- [x] I2 Implement import and channel overlay, observe GREEN, minimal refactor.
- [x] I3 Run bounded checks and mirror evidence; hand back independent runtime acceptance.

## Exact checks
120 seconds maximum per command; four build jobs. No configure/fetch.
```sh
node --check App/RestorationWeb/bridge.js
node --check App/RestorationWeb/restoration.js
node --test Tests/Restoration/restoration_web.test.cjs
python3 -B -m unittest discover -s Tests/Restoration -p test_workspace_wiring.py
cmake --build build/restoration-web --config Debug --parallel 4 --target AudioForge AudioForgeRestorationTests
ctest --test-dir build/restoration-web -C Debug --no-tests=error --output-on-failure -R '^AudioForgeRestorationTests$'
git diff --check
```

## Evidence
Created before source/test changes. Full mirror #14950 created and read back at odd/restoration-audio-import/tasks, project programa dj, omit session_id. Runtime acceptance pending. Skills loaded: dj-mastering-product-frontend and accessibility-inclusive-design at parent-supplied exact paths.

RED observed before source changes: Node exit1 (13/16, import/decoder/overlay absent); Python exit1 (3/4, picker absent); native build exit65 (new import/envelope API absent). Parent confirms selected file exceeds60s, so UI explicitly labels first60s and actual full duration. No personal path recorded here. Local afconvert format inventory lacks FLAC output; fixture encoder uses already-installed flac via env (no install); native AVAudioFile remains the decoder under test. Initial document and mirror #14950 read back.


## Implementation / final evidence
- Host owns a single-file NSOpenPanel sheet restricted to audio. Only parameterless importAudio is accepted; native decoder rejects unknown keys (including path/url). Duplicate actions blocked during picker/load, teardown cancels picker and invalidates in-flight load result.
- Native read/decode runs in Task.detached. Existing loadBounded is unchanged. Metadata read has balanced security access, and shared loader balances its nested access. Successful import resets history and playback to Original; nil selection changes nothing; failure retains history/audio and returns a safe useful error without exposing paths.
- Snapshot reports basename, extension format label, sample rate, channels, source duration, loaded duration and60s cap. Visible editor copy and picker explicitly disclose first60s. Guard rejects allocations above12 million interleaved samples before shared loader allocation; no engine change.
- Native peak envelopes are collected separately for every channel from the selected Original/Processed samples. Aggregate overview remains. Per-channel overlay uses STFT padded-center time geometry, amplitude (not frequency) for vertical waveform, opacity.65 and a named aria-pressed visibility control; no audio dispatch. Existing zoom preserved.
- Legacy payloads without per-channel envelopes remain accepted without fabricated overlays; supplied malformed envelopes fail validation.

### Exact bounded verification
Each command ran with subprocess timeout120s; all final exits0, no timeout/configure/install/network.
| Command | Result |
| --- | --- |
| `node --check App/RestorationWeb/bridge.js` | Exit0 |
| `node --check App/RestorationWeb/restoration.js` | Exit0 |
| `node --test Tests/Restoration/restoration_web.test.cjs` | Exit0,16/16 |
| `python3 -B -m unittest discover -s Tests/Restoration -p test_workspace_wiring.py` | Exit0,4/4 |
| `cmake --build build/restoration-web --config Debug --parallel 4 --target AudioForge AudioForgeRestorationTests` | Exit0,BUILD SUCCEEDED |
| `ctest --test-dir build/restoration-web -C Debug --no-tests=error --output-on-failure -R '^AudioForgeRestorationTests$'` | Exit0,1/1,3.51s |
| `git diff --check` | Exit0; tracked diff only |

Native suite generates61s constant WAV, verifies60s limit and61s source duration, cancel/failure state preservation, success resets history/source/playback, unchanged source bytes; uses installed `flac --silent --force -o <temporary.flac> <temporary.wav>` to encode synthetic data and verifies native AVAudioFile FLAC decoding bit-exact and read-only. Separate synthetic stereo envelope test verifies0.5 vs0.125 channel peaks. No user audio read. Existing tests retained, only additive tests plus async test entry point. Local afconvert inventory probe was not a decode test and required no install.

### Warnings / remaining acceptance
Build warnings: duplicate -lc++/-lobjc; existing linked libFLAC built for macOS26.0 while target is14.0; AppIntents metadata skipped (no framework dependency). Build passed on current host, NOT proof of macOS14 compatibility. No changes to dependencies/config.
Parent must relaunch exact built app, use native picker for selected FLAC, verify60s/total-duration disclosure, cancel/error recovery, actual L/R waveform overlay/alignment/visibility/zoom, preview/history/A-B and keyboard/accessibility. No GUI acceptance claimed. Read/decode is off-main; spectrum capture/JSON encoding and existing DSP actions remain synchronous and may briefly stall for60s buffers. Full suite/Release and long-track UI performance not run. Extension format label is filename-derived, while rate/channels/durations are decoded-native metadata. No commits/push/review. Independent acceptance pending.

skill_resolution: paths-injected. Full document mirror updated and read back before handoff.
