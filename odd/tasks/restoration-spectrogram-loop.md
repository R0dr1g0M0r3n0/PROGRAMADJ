# Restoration spectrogram interaction slice

## Ownership and authorization
Sole writer: assigned local Codex frontend worker; no child agents. Parent owns independent runtime acceptance. Authorized writes ONLY:
- App/RestorationWeb/restoration.js
- App/RestorationWeb/studio.css
- Tests/Restoration/restoration_web.test.cjs
- odd/tasks/restoration-spectrogram-loop.md

No Swift/engine changes, Cloud, Claude Code, network, personal audio, dependency fetch, global configuration, commit or push. Explicit no-commit exception overrides ordinary work-unit commits. Preserve every preexisting dirty edit. Technical documentation English; extend existing Spanish UI in neutral Spanish.

## Objective and frozen acceptance
Preserve native STFT samples/bytes and Original/history/preview semantics. Normalize finite wheel deltaMode values: up zooms in, down out, stable bounds 1..8. Axis and formatted readout derive from actual visible bins. Provide keyboard +/-/reset, named buttons and visible focus. Contain narrow/short layouts with reachable content. Label the actual channel-relative spectral color scale truthfully. Remove fake de-click/bypass affordances. Do not manufacture spectral density or copy proprietary assets. Behavioral VM tests cover wheel modes/bounds/nonfinite, bin geometry, distinct L/R pixels, unchanged bytes/no process dispatch on zoom, keyboard/reset. Cover native errors/stale replies if feasible in JS. Runtime appearance, real wheel cancellation, accessibility and native interaction remain parent-owned; tests do not establish visual similarity.

## Baseline
HEAD: `13aa4ed049fe75da24918d5f24b637482d0d7d46`. Existing status before any writes:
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
```
Initial authorized file SHA-256:
- `App/RestorationWeb/restoration.js`: `acb2039a89925768527d59983cafdc5bc214ce4a2fa94ff3fa2ab365f8e0a600`
- `App/RestorationWeb/studio.css`: `5821fa27ea149d171bbbd90ba6c41a593143ae58e4c8de259a2751015d1307f2`
- `Tests/Restoration/restoration_web.test.cjs`: `aff1a0f6e43741e27ec587c019a962f63465f8a843b0d7143c018ead3ef76ab9`

## Tasks and routing
TDD enabled explicitly by user; runner `node --test Tests/Restoration/restoration_web.test.cjs`.
Route: delegated direct, this sole writer executes; parent already delegated multi-file analytical changes. No nested delegation.
- [x] S1 Add behavioral tests and observe RED before changing source.
- [x] S2 Implement bounded zoom, bin geometry, truthful UI and responsive containment; observe GREEN; minimal refactor only.
- [x] S3 Run exact bounded checks, record evidence and hand back runtime acceptance.
Forecast: approximately 350 authored changed lines, no PR/commit authorized.

## Exact checks
Each command is independently bounded to 120 seconds; build uses at most four jobs. Existing local build only, no configure/fetch.
```sh
node --check App/RestorationWeb/restoration.js
node --test Tests/Restoration/restoration_web.test.cjs
python3 -B -m unittest discover -s Tests/Restoration -p 'test_workspace_wiring.py'
cmake --build build/restoration-web --config Debug --parallel 4 --target AudioForge AudioForgeRestorationTests
ctest --test-dir build/restoration-web -C Debug --no-tests=error --output-on-failure -R '^AudioForgeRestorationTests$'
git diff --check
```

## Evidence and next step
Task record created before test/source edits. Mirror topic `odd/restoration-spectrogram-loop/tasks`, project `programa dj`, no session_id. Initial mirror saved as #14944 and full file/observation read back. RED observed before source edits: Node exited 1, 6/10 passed, four failures (wheel units, focus/keyboard, rounded axis, truthful scale). GREEN: initial 10/10 passed, then 13/13 passed with listener cleanup, native error/stale reply and structural CSS coverage. Shared visibleBins is the minimal geometry refactor; native data/DSP/history untouched. All six exact bounded checks passed. Next: parent-owned postbuild runtime acceptance. Independent acceptance pending; do not mark accepted on writer tests alone.


### Implementation evidence
- Pixel/line/page deltas normalized (16 px/line, plot height/page), nonfinite and unknown modes ignored, browser Ctrl/Meta zoom preserved; multiplication bounded to avoid overflow.
- Renderer/canvas/axis share visible bins; 48 kHz FFT1024 at 8x ends at bin63 = 2953.125 Hz, formatted 2.95 kHz, not ideal 3 kHz. Small FFTs no longer force eight visible bins.
- Named +/-/1:1 buttons and focusable channel regions accept +/=, -, 0. Native non-passive listener cancels wheel scrolling and cleans up on spectrum replacement.
- Caption describes -84..0 dB relative to each channel peak; palette legend uses the same discrete colors/power thresholds. Removed display color filter, bogus amplitude axis labels, simulated selection highlight, fake de-click strip and inert bypass/remove/grip affordances.
- Short/narrow layouts scroll rather than hide controls; all six editor rows remain defined. Actual layout, focus and WKWebView wheel behavior await parent inspection.
- Existing five tests preserved; eight additional tests use synthetic complex buffers/VM seams or structural CSS checks. No personal audio or proprietary assets accessed.
- Parent-reported wheel observation (1.59 -> 2.15 -> 1.59) is prebuild baseline only, NOT post-change evidence.


### Final check results (120-second bound per command)
All commands executed from the repository root using Python subprocess timeout=120; no timeout or dependency/configure step occurred.

| Exact command | Observed result |
| --- | --- |
| `node --check App/RestorationWeb/restoration.js` | Exit 0, 0.08 s |
| `node --test Tests/Restoration/restoration_web.test.cjs` | Exit 0, 13/13 passed, 0.18 s |
| `python3 -B -m unittest discover -s Tests/Restoration -p 'test_workspace_wiring.py'` | Exit 0, 3/3 passed, 0.07 s |
| `cmake --build build/restoration-web --config Debug --parallel 4 --target AudioForge AudioForgeRestorationTests` | Exit 0, BUILD SUCCEEDED, 2.36 s |
| `ctest --test-dir build/restoration-web -C Debug --no-tests=error --output-on-failure -R '^AudioForgeRestorationTests$'` | Exit 0, 1/1 passed, 0.83 s |
| `git diff --check` | Exit 0, 0.02 s; tracked diff only (web slice is preexisting untracked) |

Extra read-only comparison: bundled restoration.js and studio.css match source bytes exactly in `build/restoration-web/Debug/Cross Music Editor.app/Contents/Resources/RestorationWeb`.

### Remaining acceptance / limitations
Writer implementation and specified automated checks complete; independent acceptance is NOT complete. Parent must relaunch/reload the built exact app (an existing PID may still hold old resources), inspect L/R wheel and keyboard/reset/focus, narrow/short windows and 200% zoom, screen reader labels, actual color legend, and native Original/Processed/Preview/Approve/Discard/Undo/Redo. VM tests are deterministic seams, not DOM/layout or real WKWebView proof. No postbuild screenshot, listening check or similarity percentage claimed. Existing transport meter placeholders are outside this bounded spectral slice and remain unchanged. Full test suite and Release checks not requested/run. No commit/push; only four authorized source/doc files changed by this writer. Task mirror #14944 is updated with this full document and read back before handoff.

skill_resolution: paths-injected. Loaded both assigned SKILL.md files and professional-audio-ui reference; preserved existing Spanish UI language. No proprietary reference pixels/assets copied.
