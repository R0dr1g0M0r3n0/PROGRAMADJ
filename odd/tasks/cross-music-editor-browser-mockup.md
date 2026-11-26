# Cross Music Editor Browser Mockup

## Objective
Give the user a navigable visual prototype of the proposed Cross Music Editor interface in a local browser, using the user's selected Helium Music Manager reference as the shared visual language across library, listening, playlists, and task-focused editing workspaces.

## Problem and motivation
Text descriptions and static concepts are insufficient for the user to judge screen hierarchy and workflow. They asked to see how the mockup would actually look.

## Scope
- Build an isolated, local-only browser prototype with the established dark visual direction and Cross Music Editor name.
- Show six proposed workspaces: Library, DJ Preparation, Restoration, Warp, Sample Repair, and Analysis.
- Include representative workflow layouts: multicolor waveform/cues/grid/phrases for DJ Preparation, single Arrangement/Clip Detail Warp view, and extreme-zoom sample pencil editing.
- Make navigation and key controls interactive enough to preview the modes.
- Use synthetic/demo content only; make no audio-engine claims.
- Apply one coherent, Helium-inspired visual system across all workspaces (content-first hierarchy, music-library/listening affordances, consistent surfaces, type, density, controls, and states), while keeping the dark studio palette and each editing workflow's specialized layout.
- Use Helium as inspiration, not a pixel-perfect copy; retain Cross Music Editor branding and original workflow semantics.
- The change must be perceptible in a same-size before/after comparison; small token/spacing adjustments alone do not satisfy the reference request.
- Current objective (UI-6): implement the user-narrowed large-desktop Source Check slice first. Keep the rest of the five-step per-track shell/navigation intact, but do not iterate the other stages in this slice. Source Check is read-only and Spek-inspired: a prominent synthetic time-frequency spectrogram, explicit current codec facts, a separate possible-lossy-provenance explanation, and a visual-only player. The complete five-step shell remains the broader UI-6 acceptance target and is not complete from this slice alone.
- The existing shell follows Antigravity/VS Code panel behavior; this Source Check slice preserves its activity bar, Explorer, editor tabs/breadcrumbs, canvas, optional Inspector, and status bar. No audio import, playback, processing, or backend behavior is allowed.

## Constraints
- This is a review prototype, not approval of final design or app architecture.
- Do not modify the native app, Jira, remote repositories, or audio-processing code.
- No external assets, runtime network calls, or user data. The user explicitly authorized a minimal local React/ReactDOM setup for UI-6 Source Check only: pin React 18.3.1 and ReactDOM 18.3.1 under `prototypes/ui-shell/`, load their local UMD builds, and keep the rest of the classic-script shell unchanged. Install with `npm ci --offline --prefix prototypes/ui-shell` when the npm cache is populated. Read-only consultation of user-linked skill references is allowed for design guidance; the prototype must be offline at runtime.
- Preserve existing untracked `.atl/` content.
- Preserve protected untracked `.vscode/` and `docs/design/cross-ui-mockup/` content and all unrelated dirty work; inspect existing prototype changes before any future implementation edit and do not reset or overwrite the baseline blindly.
- The current authorization is limited to the isolated local-browser prototype. Do not implement the native application, create/update Jira, perform remote operations, or add audio backend, playback, or processing behavior.
- This assignment remains handoff-only: no commit or push unless the parent explicitly authorizes it later.
- Strict TDD is enabled; require observed RED, GREEN, then REFACTOR.
- TDD source: user-provided AGENTS.md. Runner: Node built-in test runner (`node --test prototypes/ui-shell/*.test.mjs`).

## Authorized scope
- `prototypes/ui-shell/**`
- `odd/tasks/cross-music-editor-browser-mockup.md`
- Engram mirror `odd/cross-music-editor-browser-mockup/tasks`

## Route
- Task UI-1: delegated direct — the layout and interactions require multiple non-trivial files (HTML, CSS, JS and tests); writer trigger applies.
- Task UI-2: parent Chromium interaction and visual checks, with an independent read-only verifier for the unassessable/high candidate. No source correction needed after browser inspection.
- UI-1 and UI-2 share one local work-unit commit as requested. The candidate exceeds the advisory 400-line heuristic because it includes the existing uncommitted shell, the new studio stylesheet, tests, and documentation. No PR or push is in scope.
- Task UI-3: delegated direct — the shared style system spans rendering, CSS, and regression tests. One local work unit; no PR or push.

- Task UI-4: delegated direct — shell navigation, collection state/markup, CSS, and regressions span multiple non-trivial files. One local work-unit commit; no PR or push. The composition and its tests may exceed the advisory 400-line review heuristic.

- Task UI-5: delegated direct — apply a skill-guided, visibly perceptible professional UI pass across the existing shell and specialist workspaces; preparation spans multiple prototype files and should be done by the writer before changing code. Design contract: keep a dark-blue audio-workstation identity; use a focused track/waveform-led hierarchy and purposeful screen-specific layouts rather than generic SaaS cards; use deliberate type/data hierarchy and restrained, meaningful accents; keep interactions, audio semantics, and offline/local-only constraints. Use the user-provided Anthropic `frontend-design`, UI UX Pro Max, and Vercel `web-design-guidelines` references as guidance, not copyable templates. Do not commit or push under the user's handoff-only constraint.

- Task UI-6: delegated direct — use reviewable visual slices. The current implementation slice is only the desktop Source Check screen: isolate it in React/ReactDOM 18.3.1, preserve the existing classic-script shell for other stages, and add no runtime network dependency. Strict TDD (source: user-provided `AGENTS.md`; exact suite: `node --test prototypes/ui-shell/*.test.mjs`) requires observed RED → GREEN → REFACTOR. No commit or push.

## UI-6.SC-FTF delegated subtasks
- [x] UI-6.SC-FTF.1 — Source Check desktop layout: split the Fakin The Funk-inspired composition into bounded panel regions without changing native code. RED: added a structural layout test and observed the missing library rail (36/37 passed). GREEN: added the static synthetic library rail and Source Check desktop column sizing; suite passed (37/37). REFACTOR: tightened the desktop-column assertion and reran the full suite (37/37); `git diff --check` passed.
- [x] UI-6.SC-FTF.2 — Folder tree: synthetic folder navigation and current-path state.
- [x] UI-6.SC-FTF.3 — File table: synthetic file rows, search, sorting affordances, and selection.
- [x] UI-6.SC-FTF.4 — Quality states: demo-only status icons, labels, and evidence mapping.
- [x] UI-6.SC-FTF.5 — Preview pane: added synthetic album-art placeholder and selected-file metadata beside the file table; central selection updates the preview. RED: 41/42 tests passed; the preview assertion failed because the pane was missing. GREEN: 42/42 passed. REFACTOR: added desktop/narrow layout assertions; 42/42 passed and `git diff --check` passed.
- [x] UI-6.SC-FTF.6 — Bottom transport: visual transport and technical metadata strip.
- [x] UI-6.SC-FTF.7 — React integration: synchronize selected file, Source Check spectrogram facts, and breadcrumb.
- [x] UI-6.SC-FTF.8 — TDD and visual verification: RED → GREEN → REFACTOR, diff check, and desktop browser review.

## Acceptance criteria
- Local browser renders a polished dark Cross Music Editor shell.
- User can switch among six named workspace screens and see a distinct representative view for each.
- DJ Preparation has clearly differentiated waveform colors and cue/grid/phrase markers.
- Warp is focused on Arrangement/Clip Detail rather than Session View.
- Sample Repair shows a highly zoomed waveform with sample-level pencil editing affordance.
- Keyboard focus and semantic controls are usable; layouts adapt to a typical laptop viewport.
- Tests pass; mockup remains isolated from the native application.
- The listening/library/playlist surfaces and all six workspaces share a deliberate design system, while high-signal editing controls and waveform workspaces remain immediately scannable.
- The Library has a clearly recognizable music-manager composition for playlists and listening, not merely the previous workspace shell with small styling refinements.
- The UI has a visibly more intentional, product-specific visual identity than a palette-only reskin, with hierarchy and treatments appropriate to a professional audio workstation across all six workspaces.
- Existing user-facing interactions, semantic waveform/cue colors, keyboard access, contrast, and responsive behavior remain correct; no external assets/fonts, runtime network dependency, audio playback, or audio processing are introduced. The only allowed runtime packages are the pinned local React/ReactDOM used by the Source Check slice.
- The active UI-6 shell presents the ordered five-step per-track flow: Source Check, Restoration, Warp, Hot Cues / Grid Edit, and Tags. Source Check is explicitly read-only and precedes processing; all content is synthetic, with no processing or playback claims.
- Restoration visibly groups RX-style restoration modules and exposes an Audacity-style sample-pencil affordance; Warp presents an Ableton-style clip view; Hot Cues / Grid Edit presents a rekordbox-inspired cue/grid editor tied to the same authoritative warp/grid map; Tags edits and saves metadata for the selected final version.
- Users can navigate between the five workspaces and operate visible shell controls. Panels can be selected, moved left/right, resized, and collapsed/expanded with clear state feedback; layout choices persist independently per workspace and Reset Layout restores defaults.
- The shell remains local/offline, uses synthetic data, and makes no claims of audio playback, processing, or backend functionality. The prior six-workspace criteria remain historical context for UI-1 through UI-5, not the current UI-6 acceptance target.
- The desktop Source Check slice presents a large labeled time-frequency spectrogram; source facts distinguish WAV container, PCM codec, bit depth, sample rate, stereo channels, and bitrate; possible lossy provenance is explicitly indeterminate and not inferred from the current codec.
- The Source Check player is React state-driven and synthetic only: play/pause, seek/time, volume/mute, and visible status change; no audio media or sound output is used.
- Keyboard-operable semantic controls, visible focus, accessible names/state feedback, responsive layout, and reduced-motion behavior are retained or verified for the new shell.

## Checks
- RED: run `node --test prototypes/ui-shell/*.test.mjs` before UI implementation and record the failing assertion.
- GREEN/REFACTOR: run the same command after implementation and refactor.
- Parent spot-checks the final UI test command and opens the prototype in a local browser for visual inspection.
- UI-6 implementation must first run `node --test prototypes/ui-shell/*.test.mjs` and record a concrete failing assertion (RED), then make the smallest implementation that passes (GREEN), then refactor while rerunning the same suite (REFACTOR). The exact existing suite is preserved; the local package also offers `npm test --prefix prototypes/ui-shell`.
- UI-6 browser checks: verify ordered workspace navigation; source-check read-only state; visible feedback for panel selection/move/resize/collapse; independent per-workspace layout persistence and Reset Layout; selected-final-version tag edit/save state; and no audio/backend claims or external network requests.
- UI-6 accessibility/responsive checks: keyboard-only operation and visible focus, semantic names and expanded/selected states, narrow/laptop viewport behavior without page-wide horizontal overflow, and reduced-motion behavior. Record any manual screen-reader or cross-browser checks not performed.
- UI-6 change inspection must preserve the existing dirty prototype baseline and protected `.atl/`, `.vscode/`, and `docs/design/cross-ui-mockup/` content. Do not stage or commit in this assignment.

## Progress
- [x] UI-1: Finished the six interactive workspaces, dark waveform-first styling, continuous pencil strokes with undo, and offline preview instructions.
- [x] UI-2: Inspected the DJ Preparation, Warp, and Sample Repair layouts in Chromium and smoke-tested all six workspaces.
- [x] UI-3: Apply the user's Helium-inspired visual language consistently to the library/listening experience and all editing workspaces; preserve audio-specific hierarchy and dark mode.
- [x] UI-4: Reopened after the user's feedback and redesigned the Library/listening composition to be visibly distinct; retained specialist workflows and captured same-viewport before/after evidence.
- [x] UI-5: Applied a substantive, visibly perceptible design pass informed by the three user-linked skill repositories; preserved specialist layouts, signal semantics, offline behavior, and keyboard access.
- [ ] UI-6: Replace the older six-workspace direction with a navigable five-step per-track editor shell, movable/resizable/collapsible panels, per-workspace layout persistence and reset, and synthetic-only interaction feedback; keep implementation local/offline and do not add audio/backend behavior.

### UI-6 Source Check visual slice
- [x] Build the large desktop Source Check canvas in the preserved VS Code/Antigravity-style shell; keep the remaining stage navigation intact.
- [x] Use isolated React/ReactDOM 18.3.1 with local UMD assets and React `useState`/`useEffect`; no CDN or runtime network.
- [x] Show synthetic Spek-inspired spectrogram, internally consistent source/codec facts, explicit indeterminate lossy provenance, and an audio-silent visual player.
- [x] Verify player state changes and keyboard focus in Chromium at 1440 × 1000; capture screenshots under `/tmp`.
- [ ] UI-6 overall remains open: remaining five-step shell behavior, specialized panels, layout persistence/reset, and the full acceptance set still need proof.

### UI-6 actionable checklist
- [ ] UI-6.1: Inspect and preserve the current dirty prototype baseline and protected/unrelated work before implementation; document which existing files are already modified without resetting or overwriting them.
- [ ] UI-6.2: Add regression tests for the five-step navigation, read-only Source Check, specialized Restoration/Warp/Hot Cues-Grid/Tags views, and selected-final-version metadata edit/save state; observe and record RED before implementation.
- [ ] UI-6.3: Implement the five-step shell and visible synthetic interaction states, including panel select/move/resize/collapse behavior, independent per-workspace layout persistence, and Reset Layout.
- [ ] UI-6.4: Verify GREEN then REFACTOR with `node --test prototypes/ui-shell/*.test.mjs`; perform local browser, keyboard/focus, responsive, persistence/reset, offline/no-audio-claims checks and record evidence and unperformed audits.
- [ ] UI-6.5: Read back the task document and Engram mirror, preserve the worktree and protected content, and return the completed local handoff for parent review; no commit or push absent explicit authorization.
- [x] UI-6.SC-LIBRARY: Add a synthetic Finder-like folder/library browser to the existing Source Check right inspector, with scoped track rows, illustrative health statuses/evidence, and selection-driven Source Check track details. Route: bounded single-writer retry. Objective: let the user inspect the synthetic tracks in a selected library folder while retaining the existing spectrogram and silent player. Acceptance: (1) the inspector offers clearly segmented Library/Health navigation; (2) a synthetic folder tree and current folder path scope the displayed file rows; (3) every row shows Healthy, Review, or Poor plus explicit demo-only evidence; (4) selecting a row updates the central Source Check filename, artist, and duration without editing `source-check.react.js`; (5) the central spectrogram and visual-only player remain intact, with no user media, sound, or external requests. Verification: `node --test prototypes/ui-shell/*.test.mjs` (strict RED → GREEN → REFACTOR), then `git diff --check`; browser automation was explicitly excluded.
- [x] UI-6.SC-SHELL-FIDELITY: Correct the Source Check shell toward the supplied VS Code/Antigravity hierarchy without changing product behavior. Kept the macOS window strip, compact command center, Explorer/Open Editors, editor tabs and breadcrumbs, canvas, bottom IDE panel, optional Inspector, and status bar; aligned surfaces to VS Code dark neutrals with blue active/focus/status accents, corrected the Explorer accessible name, and gave laptop widths more canvas by reducing sidebar/Inspector tracks and ellipsizing Open Editors. Preserved the synthetic library, Source Check, transport, and React behavior. TDD: baseline 47/47; focused RED 0/1 (Explorer identity assertion exposed `Library folders`); GREEN 48/48; REFACTOR 48/48 plus final full suite and `git diff --check` passing. Firefox headless visual checks at 1440×1000 and 1280×720; captures: `/tmp/cross-music-shell-final-1440.png`, `/tmp/cross-music-shell-final-1280.png`. No commit/push.

### UI-7 Ableton Clip View > Sample/Warp
- Objective: replace the Warp step's arrangement-centric screen with a focused Ableton Live Clip View > Sample/Warp screen for one selected synthetic track, while retaining the five-step route and shared Warp map.
- Authorized route: delegated direct, one bounded writer; required scope is `prototypes/ui-shell/app.js`, `studio.css`, `ui-shell.test.mjs`, `README.md`, and this record only. Do not change `model.js` unless strictly necessary. No native app, remote, Jira, audio backend, external asset, real playback or processing work; do not commit or push.
- Acceptance: one dominant synthetic stereo waveform; Clip View header; Sample/Warp tab or controls; Warp toggle/mode; Segment BPM distinguished from project BPM; grid/quantize settings; warp markers/anchors; explicit synthetic-only/read-only status; responsive and accessible controls; preserve the shared map consumed by Hot Cues and existing nudge/reset behavior; no Arrangement lanes, Session View, mixer, browser, MIDI conversion, or playback/processing.
- Evidence contract: Clip View is the target; Warp From Here (Straight) is initialization context; multi-select markers + Cmd+U; 1/4 grid; amount 100%; never imply project BPM equals source/segment BPM.
- [x] UI-7.1 RED: added focused Clip View assertions first; `node --test prototypes/ui-shell/*.test.mjs` failed because the Warp render lacked the expected Clip View heading/control structure.
- [x] UI-7.2 GREEN: replaced the arrangement lanes with the single-track Ableton-inspired Clip View, separate synthetic stereo channels, Sample/Warp tabs, Warp toggle/mode, separate 124 BPM Segment BPM and 128 BPM project tempo, 1/4 grid, 100% amount, anchors, and explicit synthetic/read-only status. Existing nudge/reset and shared Hot Cues map remain in use. Full suite: 108/108 passed.
- [x] UI-7.3 REFACTOR: extracted the deterministic stereo waveform renderer and applied focused responsive studio styling. `node --test prototypes/ui-shell/*.test.mjs`: 108/108 passed; `git diff --check`: passed.
- [x] UI-7.4 Browser rendering was not inspected; visual browser validation remains pending. Read back the task and preserve unrelated dirty work; no commit or push.

## Verification evidence
- UI-6.SC-FTF.8 leaf re-verification (2026-11-23): `node --test prototypes/ui-shell/*.test.mjs` exited 0 (45 passed, 0 failed, 0 skipped); `git diff --check` exited 0. Local Chromium/Playwright at `http://127.0.0.1:18766/prototypes/ui-shell/` confirmed folder selection (`Music` → `Music/House`), folder-scoped table/search (`signal` → one row), quality labels/evidence, selected-file preview and breadcrumb/React heading/duration/quality synchronization (`After the Signal.wav`, 04:04, Review), visual-only preview and demo transport state changes, zero audio/video elements, zero console warnings/errors, and seven localhost-only resource requests. Screenshots: `/tmp/ui6leaf-full.png`, `/tmp/ui6leaf-1280-top.png`, `/tmp/ui6leaf-final-1440.png`. **Blocked:** at 1440 × 1000, `.source-quality-fact` occupies 848 × 244 px starting y=727 while its text is at y=729, leaving a large blank band and pushing the 790 × 272 spectrogram to y=972 (below the viewport); the quality label and evidence render without separation (`ReviewDemo fixture...`). At 1280 × 720, the same fact collapses to zero height and its text starts at y=746, overlapping the spectrogram that starts at y=745. Layout/visual coherence is not verified despite passing structural tests. Semantic names and pressed states are present; manual screen-reader and cross-browser audits were not performed. No source files were changed by this verifier.
- UI-6 Source Check baseline: `node --test prototypes/ui-shell/*.test.mjs` exited 0 (32 passed, 0 failed, 0 skipped).
- UI-6 Source Check RED: same command exited 1 (32 passed, 2 failed of 34); first missing behavior was `react.production.min.js` not loaded, and the Source Check spectrogram/player component file did not exist.
- UI-6 Source Check GREEN: `node --test prototypes/ui-shell/*.test.mjs` exited 0 (34 passed, 0 failed, 0 skipped) after the isolated React component and local runtime setup.
- UI-6 Source Check data correction RED: an added regression assertion for PCM/WAV 24-bit, 44.1 kHz stereo bitrate failed because the initial illustrative bitrate was 1,411 kb/s; corrected it to 2,117 kb/s and separated the WAV container from PCM codec.
- UI-6 Source Check REFACTOR: `npm ci --offline --prefix prototypes/ui-shell` succeeded using the local npm cache (5 packages added; 0 vulnerabilities); then the exact existing suite exited 0 (34 passed, 0 failed, 0 skipped). `git diff --check` passed.
- UI-6 Source Check browser proof: Chromium via Playwright CLI over `http://127.0.0.1:18765/prototypes/ui-shell/` at 1440 × 1000. Verified IDE regions and five-step navigation, prominent spectrogram, source/codec/provenance facts, play→running and pause→paused status/time changes, seek and volume changes, mute state, and visible keyboard focus (2 px cyan outline). Console reported 0 errors and 0 warnings; browser resource list contained only localhost requests; zero audio/video elements.
- UI-6 Source Check screenshots: `/tmp/cross-music-editor-source-check-1440.png` (final paused state), `/tmp/cross-music-editor-source-check-playing-1440.png` (running timeline), `/tmp/cross-music-editor-source-check-controls-1440.png` (seek/volume/mute interaction state).
- UI-6 Source Check browser limitation: initial port 8765 was already bound by a local `Live` process and returned JSON-RPC (`ERR_INVALID_HTTP_RESPONSE`); switched the local HTTP server to port 18765 and verification succeeded. Only desktop 1440 × 1000 in one Chromium session was checked; no responsive, cross-browser, screen-reader, or physical-audio test was performed.
- UI-6.SC-LIBRARY bounded retry: baseline `node --test prototypes/ui-shell/*.test.mjs` exited 0 (36 passed, 0 failed) before the slice-specific regression assertion. RED: the same suite exited 1 (35 passed, 1 failed); assertion: `Expected the selected demo filename to update the editor breadcrumb`. GREEN: the suite exited 0 (36 passed, 0 failed) after selected-file updates also refreshed `#breadcrumb-file`. REFACTOR: the suite exited 0 (36 passed, 0 failed) after extracting the selected filename once for both the Source Check title and breadcrumb. Final `git diff --check` exited 0 with no whitespace errors. Browser automation was not run per instruction.
- Recovery baseline: the previous writer left four uncommitted prototype files. Chromium loaded `DJ Preparation` directly from `file://`, but reported the linked stylesheet missing.
- Delegated TDD with `node --test prototypes/ui-shell/*.test.mjs`: recovery baseline 8 passed / 0 failed; RED 8 passed / 3 failed; GREEN 11 passed / 0 failed; REFACTOR 11 passed / 0 failed. RED assertions: `Expected the linked studio.css to exist beside index.html`, `Expected a stroke operation that fills gaps between pointer events`, and `Expected a reversible pencil stroke operation`.
- Parent-observed RED, before styling: `node --test prototypes/ui-shell/*.test.mjs` exited 1 (11 tests: 10 passed, 1 failed). Assertion: `Expected the linked studio.css to exist beside index.html`.
- Parent spot check: `node --test prototypes/ui-shell/*.test.mjs` exited 0 (11 passed, 0 failed, 0 skipped). Chromium `file://` smoke passed: six workspaces, keyboard navigation and heading focus, DJ grid/zoom/cue/transport, Library search, Restoration review, Warp nudge/reset, Sample Repair keyboard/pointer/undo, and Analysis version switching. No horizontal page overflow at 320, 768, 1024, or 1440 px; no console/page errors or external requests. No manual screen reader or cross-browser check performed.
- Independent read-only verification: the same Node suite exited 0 (11 passed, 0 failed, 0 skipped); verified the adjacent assets and the pencil stroke/undo wiring. No blockers. Skill resolution: `paths-injected` for both delegated roles.
- RDD was off (global); read-only assessment reported high/unassessable because the worktree contained undeclared untracked paths. No native review was started.
- UI-1 and UI-2 work unit: `eb7c8a7` (`feat(ui): complete Cross Music Editor browser mockup`) on `feature/cross-music-editor-browser-mockup`.
- UI-3 design: shared source identity, compact metadata, dark surfaces, and control states across all six workspaces. The Library includes two demo playlists and a read-only listening-order preview. The active track feeds DJ Preparation; the other editors identify their own synthetic fixtures. No playback or processing was added.
- UI-3 RED: `node --test prototypes/ui-shell/*.test.mjs` exited 1 (11 passed, 3 failed, 0 skipped): missing shared source identity, labelled playlist browser, and shared source layout.
- UI-3 GREEN and REFACTOR: the same command exited 0 (14 passed, 0 failed, 0 skipped) on both runs. Parent spot check and independent verification also passed 14/14. Skill resolution for both delegated roles: `paths-injected`.
- UI-3 browser: inspected all six rendered workspaces in offline Chromium 151.0.7922.34 at 1440 × 1000 and 390 × 844. Verified playlist and track selection, order independence from search, DJ handoff, three-band waveform, editor controls, keyboard focus, and no horizontal page overflow, browser errors, or external requests. Additional layout checks passed at 320, 768, and 1024 px.
- UI-3 captures: `/tmp/cross-music-editor-ui3-1440-library.png`, `/tmp/cross-music-editor-ui3-1440-dj-preparation.png`, `/tmp/cross-music-editor-ui3-390-library.png`. No direct visual comparison to Helium screenshots, screen reader check, or cross-browser check.
- UI-3 RDD: off (global). Read-only risk assessment returned unassessable/high due to the protected untracked `.atl/` files; no native review started. An independent verifier found no blockers.
- UI-3 work-unit locator: `git log -1 --format=%H --grep='^feat(ui): unify Cross Music Editor workspace styling$' -- odd/tasks/cross-music-editor-browser-mockup.md`. Rollback boundary: `prototypes/ui-shell/{app.js,studio.css,ui-shell.test.mjs}` and this task record.
- UI-4 trigger: user reports the current result looks exactly the same. Inspection of the commit shows the overall workspace shell and Library composition were retained; the update was mostly shared headers/metadata and subtle styling refinements. The original visual direction therefore remains unaccepted.

- UI-4 baseline: unmodified prototype at `f7190dd`, Library route, Chrome 157.0.8103.79, 1440 × 1000, captured before any UI-4 edit at `/tmp/cross-music-editor-ui4-before.png`.
- UI-4 RED: `node --test prototypes/ui-shell/*.test.mjs` on Node v25.9.0, before implementation: exit 1, 17 tests (12 passed, 5 failed, 0 skipped). Assertions: `Expected Library to be the default workspace link`; `Expected dedicated Library collection navigation`; `Expected unrecognized or empty hash to open Library`; album filter still matched `/Night Transit|Glass Recall/`; `Expected the default demo queue to follow collection order`. Full log: `/tmp/cross-music-editor-ui4-red.log`.
- UI-4 GREEN/REFACTOR and parent spot-check: `node --test prototypes/ui-shell/*.test.mjs` exit 0; 19 passed, 0 failed, skipped, cancelled, or todo.
- UI-4 visual comparison: before and after at 1440 × 1000 in offline Chromium, plus narrow captures. The before used the old left workspace rail, playlist tabs embedded above one track table, and side listening card. The after uses top workspace navigation, a dedicated collection/playlist rail, album-art-led release shelf, track table, and a separate Now Playing/demo queue panel. This changes the page composition at a glance, not just tokens.
- UI-4 browser verification: all six workspaces inspected at desktop and narrow widths; viewport checks 320–1440 px had no horizontal page overflow at default text size, no console errors or external requests. Verified navigation, focus, playlist/track selection, queue, and track handoff. Play only advances a synthetic demo timeline; no audio playback/processing.
- UI-4 screenshots: `/tmp/cross-music-editor-ui4-before.png`, `/tmp/cross-music-editor-ui4-after.png`, `/tmp/cross-music-editor-ui4-390.png`, and contact sheets under `/tmp/cross-music-editor-ui4-modes/`.
- UI-4 independent verifier: no blockers; low follow-ups are 2× text scaling causing 344 px page width at 320 px viewport (contain overflow within the table) and the queue live announcement omitting the “selected track outside queue” explanation. No screen-reader/cross-browser audit.
- UI-4 work-unit commit: `b02e886db24e8980063f24a3205ee00b6c3f7bd9` (`feat(ui): redesign Cross Music Editor library layout`), local only; no push.
- Current local preview was opened in Chrome and AppleScript confirmed the exact `file://` URL is loaded in the visible frontmost window.

- UI-5 TDD: RED at 22 passed / 3 failed; first structural checkpoint at 24 / 1; GREEN and REFACTOR at 25 / 0; corrective RED at 24 / 3; corrective GREEN and REFACTOR at 27 / 0. Parent spot-check and independent verifier each passed `node --test prototypes/ui-shell/*.test.mjs` at 27 / 0. `git diff --check` passed.
- UI-5 composition: Library now leads with a searchable track register and distinct deterministic demo-waveform silhouettes; albums are secondary. DJ Preparation moves transport above the timeline; Restoration pairs its event map and selected-event context around the signal; Warp groups arrangement, clip detail, and anchors; Sample Repair gives the pencil canvas priority with controls docked below; Analysis places version readings beside the spectrum.
- UI-5 skill application: Anthropic `frontend-design` informed the waveform-led, product-specific feature and rejection of generic ornament; UI UX Pro Max informed dark, dense media-workstation fit and semantic token hierarchy (its generic light/landing result was rejected as mismatched); Vercel web-interface guidelines informed the named track-register region, tabular numerals, dark-theme metadata, reduced motion, contrast, labels, and visible focus.
- UI-5 verification: independent Chromium review compared all six workspaces before/after at 1440×1000 and 390×844. No page-wide overflow was observed at ten widths from 320–1440 px; keyboard/ARIA smoke checks, reduced-motion suppression, offline local-only requests, and no-console-error checks passed. Frequency bands, cues, and signal palettes remain distinct. No screen-reader test or 2× text-size test was performed.
- UI-5 follow-up: CSS still contains a few late rules that override earlier declarations, and the mobile Playlists heading has an obsolete `.eyebrow` selector; the independent verifier found no blocking visual issue. Revisit if further mobile polish is requested.
- UI-5 captures: `/tmp/cross-music-editor-ui5/{before,final}/{1440,390}-{library,dj-preparation,restoration,warp,sample-repair,analysis}.png`.
- UI-5 RDD: globally off. Risk assessment was high/unassessable because existing `.atl/` is untracked; no native review was started. Changes remain uncommitted and unpushed under the user's handoff-only constraint.

## Next step
Parent reviews the Source Check visual slice; collect design feedback before continuing the remaining UI-6 criteria in another bounded slice. Do not transfer to the native app without separate authorization. The mockup does not play or process audio.

## UI-6.SC-FTF completion evidence (2026-11-23)
- All eight delegated subtasks completed sequentially with strict TDD evidence; the final suite is 46/46 passing and `git diff --check` passes.
- Delegated Chromium verification confirmed folder navigation, scoped search/table selection, quality states, selected-file preview, visual-only transport, React synchronization, semantic names/pressed states, zero console errors/warnings, zero audio/video elements, and localhost-only requests.
- Two visual corrections were delegated after verification found desktop collisions. Final Chromium checks at 1280x720 and 1440x1000 show separated quality/evidence text and no spectrogram overlap; remaining frequency legend content is below the 1440x1000 viewport and the page remains scrollable.
- Manual screen-reader and cross-browser audits were not performed. No commit or push was made.

### UI-6.SC-SPEK-CANVAS simplification (2026-11-23)
- Scope: bounded CSS presentation plus one regression test; preserved the Antigravity/VS Code shell, library table, Inspector, and synthetic/offline behavior. No React runtime logic or source audio was changed.
- Baseline: `node --test prototypes/ui-shell/*.test.mjs` — 48 passed, 0 failed.
- RED: focused Spek canvas contract test — 0 passed, 1 failed; missing right-side dB scale assertion.
- GREEN: focused contract test — 1 passed; full suite — 49 passed, 0 failed.
- REFACTOR: placed bottom time labels explicitly in the second grid row; full suite — 49 passed, 0 failed; `git diff --check` passed.
- Firefox visual check (existing local tab): compact selected path and one codec-facts line above a large black synthetic spectrogram; frequency labels on the left, dB labels on the right, time labels along the bottom, and blue/purple/green intensity colors. No extra analysis heading, quality badge, explanatory caption, or player controls in the canvas. Scrolling reveals the complete lower frequency/time edge. Shell, central file table, and Inspector remain present.
- Remaining gap: visual check was desktop-only; no responsive, accessibility-tree, screen-reader, or cross-browser audit was performed. No commit or push.


### UI-6.SC-SHELL-FIDELITY verification (2026-11-23)
- Baseline: `node --test prototypes/ui-shell/*.test.mjs` — 47 passed, 0 failed.
- Focused RED: `node --test --test-name-pattern='blue-accented VS Code workspace' prototypes/ui-shell/ui-shell.test.mjs` — 0 passed, 1 failed; the regression exposed an Explorer landmark named `Library folders` instead of `Explorer`.
- GREEN: full suite — 48 passed, 0 failed after the Explorer accessible name and shell styling/layout correction.
- REFACTOR: full suite — 48 passed, 0 failed; `git diff --check` passed.
- Visual browser: Firefox 149.0.2 headless (installed at `/Applications/Firefox.app/Contents/MacOS/firefox`), not the existing Chrome session. Screenshots: `/tmp/cross-music-shell-final-1440.png` (1440×1000), `/tmp/cross-music-shell-final-1280.png` (1280×720). At 1440×1000, the window/title strip, centered command bar, activity rail, Explorer, tabs/breadcrumb, editor canvas, Inspector, bottom panel, and blue status bar are distinct; the source analysis and silent visual transport remain in the canvas. At 1280×720, panel widths yield more room to the editor and Open Editors no longer crowds its secondary label; content and Inspector scroll within their regions while the bottom IDE panel remains visible. The selected file's lower codec facts are below the fold at 720 px and require scrolling. Firefox printed non-fatal headless telemetry/shutdown warnings; screenshots were produced at both requested sizes.
- Browser limitation: screenshot-only visual inspection; no Firefox keyboard/interaction, accessibility tree, screen-reader, or network audit was performed.

### UI-6.SC-SPEK-VISUAL-CORRECTION (2026-11-23)
- Scope: reconstructed the Spek visual surface within the existing Source Check editor shell; only `prototypes/ui-shell/app.js`, `prototypes/ui-shell/studio.css`, `prototypes/ui-shell/ui-shell.test.mjs`, and this task record were changed. No native assets, user audio, APIs, playback, network calls, or external assets were added.
- Baseline: `node --test prototypes/ui-shell/*.test.mjs` — 49 passed, 0 failed.
- Focused RED: `node --test --test-name-pattern='Spek reconstruction uses a native-style toolbar' prototypes/ui-shell/ui-shell.test.mjs` — 0 passed, 1 failed; missing native-style Spek toolbar.
- GREEN: focused regression — 1 passed, 0 failed. The mock now has a light gray toolbar with Open/Save/Help and centered Spek title; selected path and compact codec facts on black; a full-width black analysis field with left frequency labels, right dB scale and bottom time labels. CSS softens the dense synthetic cells into continuous blue/purple/cyan/green/yellow intensity bands; source artwork/preview cards and in-canvas transport/explanatory ornament are suppressed while the outer IDE shell and Inspector remain.
- REFACTOR/verification: Firefox 149 responsive viewport at 1440×1000 visually confirmed the toolbar, filename/codec lines, dominant continuous spectrogram, and frequency/dB/time scales. Screenshot: `/tmp/cross-music-editor-spek-final-1440x1000.png` (verified 1440×1000 pixels). Final full suite: `node --test prototypes/ui-shell/*.test.mjs` — 50 passed, 0 failed; `git diff --check` passed.
- Remaining gaps: spectrogram is a synthetic CSS-smoothed illustration, not audio-derived; the small Open/Save/Help buttons are visual-only; no responsive, screen-reader, or cross-browser audit was performed. No commit or push.

### UI-6.SC-FTF-MODE (authorized next slice)
- Objective: add a right-aligned Spek / Fakin' The Funk mode switch in the Source Check toolbar and implement a central Fakin' The Funk-inspired library view.
- Scope: `prototypes/ui-shell/app.js`, `prototypes/ui-shell/studio.css`, `prototypes/ui-shell/ui-shell.test.mjs`; synthetic/local data only.
- Explicit exclusions: no right artwork/cover aside, no bottom player, no audio playback or processing, no user-file paths.
- Evidence: native Fakin' The Funk visual inspection shows folder tree, search, quality/status toolbar, metadata table, and metadata fields; REA `open_binary` succeeded but `observe_native_ui` is unavailable for `native-macos`.
- Route: delegated direct writer with strict TDD because implementation spans multiple non-trivial files.
- Checklist:
  - [x] Add accessible right-side mode switch and stateful Spek/Fakin' The Funk toggle.
  - [x] Add central Fakin' The Funk-inspired folder/search/quality/metadata surface without cover/player.
  - [x] Add focused RED → GREEN → REFACTOR tests and run focused verification.
  - [x] Record final verification and next step.

#### UI-6.SC-FTF-MODE verification
- Existing worktree implementation verified by a fresh read-only delegated verifier: the mode switch is right-aligned, exposes `aria-pressed`, and toggles a central Fakin' The Funk surface with folders, search, quality filtering, and the requested metadata columns.
- Focused test command: `node --test --test-name-pattern='Fakin|fakin|Source Check mode|Spek.*Fakin|Fakin.*The.*Funk' prototypes/ui-shell/ui-shell.test.mjs` — 3 passed, 0 failed, exit 0.
- `git diff --check` — exit 0.

- The right cover/artwork aside and bottom player are excluded from the Fakin view; no user audio was used and no browser visual verification was performed in this bounded check.

### UI-6.SC-FTF-COLUMNS (authorized next slice)
- Objective: adapt Fakin' The Funk metadata column widths and make each column user-resizable instead of fixed.
- Constraints: preserve synthetic/local-only data, Spanish UI, no cover/player, no audio processing, and no page-wide overflow; resizing may use the table's own horizontal region.
- Route: delegated direct writer with strict TDD because behavior spans rendering, interaction state, CSS, and tests.
- Checklist:
  - [x] Adapt sensible initial widths for all 14 metadata columns; artist, title, filename, path, and comments begin wider than compact technical/status columns.
  - [x] Add individually focusable, keyboard- and pointer-resizable column separators with in-session CSS-variable width state; keep horizontal scrolling inside the table region.
  - [x] Preserve the Spek/Fakin switch, central-only Fakin view, Spanish metadata, synthetic/local-only data, and existing search/selection behavior.
  - [x] Add focused regression coverage for width balance, resize affordances, isolated width changes, and contained scrolling.
- TDD evidence (exact command: `node --test --test-name-pattern='Fakin|fakin|column|Column|resize|Resize|Source Check' prototypes/ui-shell/ui-shell.test.mjs`): RED exited 1 (17 passed, 7 failed of 24); the three new column tests failed as expected, alongside four pre-existing Source Check failures. GREEN exited 1 (22 passed, 3 failed of 25); all column-slice tests passed, while the pre-existing Source Check desktop preview, React component, and preview transport assertions remained failing. REFACTOR exited 1 (22 passed, 3 failed of 25) with the same three unrelated Source Check failures; all Fakin slice tests remained passing.
- Slice-only regression selector: `node --test --test-name-pattern='Fakin|fakin|column|Column|resize|Resize' prototypes/ui-shell/ui-shell.test.mjs` exited 0 (9 passed, 0 failed).
- `git diff --check` exited 0; the requested command's unrelated failures were left untouched.
- Changed paths: `prototypes/ui-shell/app.js`, `prototypes/ui-shell/studio.css`, `prototypes/ui-shell/ui-shell.test.mjs`, and this task record. No other paths were staged or changed for this slice.

### NATIVE-SOURCE-CHECK-FTF (authorized native transfer)
- Objective: move the validated Source Check Spek/Fakin' The Funk interface into the native SwiftUI application as the first vertical slice.
- Confirmed architecture map: `App/AudioForgeApp.swift` owns `AnalysisWorkbench`; playback remains in `PlaybackController.swift`; CMake generates the Xcode project and must register new Swift sources.
- Scope for first slice: native SwiftUI shell/state with Spek/Fakin mode switch, central Fakin table, folder/search/filter affordances, and per-column resizing; synthetic UI fixtures only. Do not claim synthetic quality as measured audio facts.
- Exclusions: no native audio processing, no user-file ingestion beyond existing app flow, no cover aside/player port in Fakin view, no hand-editing generated `project.pbxproj`.
- Route: delegated direct writer; strict TDD is enabled by the user-provided `AGENTS.md`. Exploration confirmed CMake is authoritative for app/test source registration and native tests use standalone Swift executable harnesses.
- Authorized files: `App/AudioForgeApp.swift`, `App/SourceCheckView.swift`, one focused native test under `Tests/`, `CMakeLists.txt`, and this task record. Preserve all unrelated dirty/untracked paths; do not inspect or edit browser prototype files.
- Verification: capture an observed RED for mode state, 14-column metadata, and bounded/isolated width state; then GREEN and REFACTOR with the focused native suite. Run `cmake --build build --config Debug --target AudioForgePlaybackTimelineTests AudioForgePlaybackControllerTests` and `ctest --test-dir build -C Debug -R 'AudioForgePlayback(Controller|Timeline)Tests' --output-on-failure`; include the new focused target in native build/test verification and regenerate the Xcode project through CMake.
- Delivery: one Conventional Commit for this native work unit; no push. Receipt-driven development is explicitly disabled globally, so no native review transaction is started.
- Implementation status: complete. Single delegated writer route; no additional mapper. Strict TDD source: user-provided `AGENTS.md`; runner: CMake/CTest native Swift executable targets. Scope stayed within the five authorized paths; unrelated dirty and untracked work was preserved.
- RED observed before implementation: after adding workbench navigation and two-way mode-selection assertions to `Tests/SourceCheck/source_check_test.swift`, `cmake --build build --config Debug --target AudioForgeSourceCheckTests` exited 65 with compiler errors that `AnalysisWorkbenchNavigationState` and `SourceCheckModeSelection` were not yet defined; this is the expected failing contract.
- GREEN: CMake configure/generate completed; the focused Source Check build and CTest passed after integration. The full requested build of `AudioForge`, `AudioForgeSourceCheckTests`, `AudioForgePlaybackTimelineTests`, and `AudioForgePlaybackControllerTests` succeeded; focused CTest passed all 3/3 Source Check/playback tests.
- REFACTOR: replaced an unnecessary mutable test binding, reran the full requested build and focused CTest (3/3 passed), and `git diff --check` passed. Build emitted only non-fatal duplicate-library and missing-AppIntents metadata warnings. No app runtime or visual UI automation was performed.
- Local Conventional Commit: `feat(source-check): integrate native Spek and Fakin views`; its final hash is reported in the completion handoff; not pushed.
- Checklist:
  - [x] Add focused RED coverage for workbench navigation, Spek/Fakin mode switching, the 14-column metadata contract, and bounded/isolated width state; record the observed failing assertion before implementation.
  - [x] Implement the synthetic SwiftUI Source Check view with accessible Spanish Spek/Fakin controls and a central-only Fakin library (folder tree, search, status filter, and 14 bounded independently resizable columns); no artwork aside, player, audio, or network.
  - [x] Expose Source Check from `AnalysisWorkbench` and register app/test sources through CMake only; do not edit generated `project.pbxproj`.
  - [x] Record GREEN/REFACTOR, requested CMake/build/CTest/diff-check results, and the local commit identity.

### NATIVE-SOURCE-CHECK-SIDEBAR (authorized native polish)
- Objective: make the native Fakin' The Funk folder/library sidebar reliably visible and test its selection behavior.
- Scope: `App/SourceCheckView.swift`, `Tests/SourceCheck/source_check_test.swift`, and this task record; inspect `App/AudioForgeApp.swift` and `CMakeLists.txt` only to verify wiring. Do not modify generated project files or browser prototypes.
- Constraints: synthetic/local demo folders only, Spanish labels, clear persistent selection, sidebar to the left of the central Fakin table, preserve top Spek/Fakin switch, search/filter, 14 resizable columns and local horizontal scroll; no artwork aside, bottom player, real media, or page-wide overflow.
- Route: direct native Swift implementation with strict TDD; user explicitly directed repository access through `exec_command` and prohibited a mapper.
- Checks: `cmake -S . -B build -G Xcode -DCMAKE_OSX_ARCHITECTURES=arm64`; build `AudioForge` and `AudioForgeSourceCheckTests`; run `ctest --test-dir build -C Debug -R '^AudioForgeSourceCheckTests$' --output-on-failure`; `git diff --check`.
- Checklist:
  - [x] Add focused folder-navigation/sidebar contract tests and observe RED before implementation.
  - [x] Implement explicit folder navigation state, Spanish demo-folder labels, accessible selected state, and stable left-side layout.
  - [x] Verify GREEN and REFACTOR with requested CMake configure/build/CTest; preserve unrelated work.
  - [x] Record exact outcomes and a local Conventional Commit; do not push.
- TDD: RED exited 65 as expected because `SourceCheckFolder` and `SourceCheckFolderNavigation` were not yet defined in the native view. GREEN and REFACTOR both compiled `AudioForge` and `AudioForgeSourceCheckTests` successfully; focused CTest passed 1/1.
- Visual verification: relaunched the freshly built app, opened Source Check → Fakin' The Funk, confirmed the left sidebar is visibly separated from the central table and has a clear selected marker. Selecting House changed the listing from five demo tracks to two House tracks and updated AX selection state. No artwork aside or bottom player is present; horizontal scrolling stays in the table region.
- CMake configure/generate: `cmake -S . -B build -G Xcode -DCMAKE_OSX_ARCHITECTURES=arm64` — exit 0.
- Build: `cmake --build build --config Debug --target AudioForge AudioForgeSourceCheckTests` — exit 0, `BUILD SUCCEEDED`.
- CTest: `ctest --test-dir build -C Debug -R '^AudioForgeSourceCheckTests$' --output-on-failure` — exit 0, 1/1 passed.
- `git diff --check` — exit 0. `CMakeLists.txt` required no changes; generated project files were not edited.
- RDD: off globally; no native review transaction was started.
- Work-unit commit: `41ea6939613eec7606a8be9cad7db835ef019d03` (`feat(source-check): add visible library sidebar`); local only, not pushed.

### NATIVE-SOURCE-CHECK-API-BRIDGE (authorized integration)
- Objective: connect the native Source Check/Fakin' The Funk interface to the existing Agent Control API without replacing the UI with mock-only actions.
- Scope: map existing command/state API capabilities to Source Check navigation, folder selection, search/filter, table selection, column sizing, and mode switching; preserve synthetic fixtures until real media commands are explicitly wired.
- Constraints: reuse the existing API contract, keep authorization/timeouts/errors visible, no inline multi-file implementation, no user audio or remote actions.
- Route: delegated read-only API mapping followed by delegated writer.
- Checklist:
  - [x] Map existing API commands/state to UI actions and identify gaps.
  - [x] Add a versioned native bridge/adapter seam and focused tests for the existing folder-authorization command.
  - [ ] Connect the seam to the real Agent Control/XPC transport and verify an authorization round-trip in-app.
  - [x] Verify request version/shape, the API's 120-second timeout handoff, typed response-status handling, transport-error propagation, and synthetic-state isolation.

#### NATIVE-SOURCE-CHECK-API-BRIDGE implementation record (2026-11-23)
- Branch relationship: UI worktree is `feature/cross-music-editor-browser-mockup` at `bdcc8cb`; API source is `feature/agent-control-api-pd194` at `56c304c`; merge base `ad57c1f`; left/right divergence is 73/105 commits. A wholesale merge is rejected as unnecessarily broad.
- Initial integration hypothesis (not yet implemented): selectively transplant the API's production AgentControl/XPC/LaunchAgent/application source and relevant tests/CMake wiring, then add a narrow shared Source Check state bridge. Keep existing UI `AudioForgeApp.swift`, playback, SourceCheck view, CMake settings, and unrelated dirty files; do not import unrelated branch history or replace current UI/playback implementation. Do not hand-edit generated Xcode project files.
- Verified routing constraint: repository mapping used `exec_command` and a read-only delegated mapper. Strict TDD is enabled by workspace `AGENTS.md`. Do not invent `source_check.*` endpoints until their semantics are supported by an agreed API contract. Current Source Check folders/rows remain synthetic; no real analysis/audio or remote requests.
- API documented focused checks to execute exactly: `cmake --build build/pd194 --config Debug --target AudioForgeAgentControlCommandTests`; `ctest --test-dir build/pd194 -C Debug --output-on-failure --no-tests=error -R '^AudioForgeAgentControlCommandTests$'`; `git diff --check`.
- Checklist:
  - [x] Inspect branch relationship, current task record, API command/dispatcher/lifecycle, UI Source Check state, and exact API test commands.
  - [ ] Selectively integrate only required Agent Control runtime and CMake/tests; preserve dirty worktree changes.
  - [ ] Add strict RED tests for versioned Source Check commands, state snapshot, invalid inputs, and shared UI state.
  - [ ] Implement shared bridge for mode, demo folder, search/filter, selected row, and column widths; propagate typed API failures and retain synthetic fallback.
  - [ ] GREEN/REFACTOR; run exact API focused tests plus Source Check, requested CMake configure/build and CTest; record all outcomes and gaps.
  - [ ] Commit only scoped API/UI bridge paths with a Conventional Commit; do not push.

#### Bounded adapter slice (2026-11-23)
- The native branch does not contain the Agent Control/XPC transport. The API branch is 105 commits ahead and has overlapping `App/AudioForgeApp.swift`, bridging-header, and CMake wiring, so importing its live runtime is not a safe one-slice transplant.
- The existing protocol v1 command `media.authorize_folder` opens a folder picker and returns opaque per-file `{id,name}` summaries; it does not expose folder IDs or a folder-tree/selection API. `media.load` is playback and is not used for Source Check selection.
- Added an injectable transport seam that sends the exact existing v1 authorization request, passes the existing 120-second timeout, decodes only the API's media summaries, preserves remote statuses and thrown transport errors, and rejects unsupported/malformed versions. Added a Codable v1 bridge-state contract that keeps synthetic folder selection/data provenance separate from authorized-media summaries. No UI control invokes the seam yet; the app remains synthetic-only and no user folder/audio was opened.
- Strict TDD: RED — `cmake --build build --config Debug --target AudioForgeSourceCheckTests` failed because the bridge contract/adapter symbols were absent. GREEN/REFACTOR — same target build succeeded; `ctest --test-dir build -C Debug -R '^AudioForgeSourceCheckTests$' --output-on-failure` passed 1/1; `cmake --build build --config Debug --target AudioForge` succeeded; `git diff --check` passed.
- API-branch verification unavailable from this worktree: `cmake --build build/pd194 --config Debug --target AudioForgeAgentControlMediaTests AudioForgeAgentControlCommandTests` exited 65 because `AudioForgeStudio.xcodeproj` has no `AudioForgeAgentControlMediaTests` target; `ctest --test-dir build/pd194 -C Debug --output-on-failure --no-tests=error -R '^(AudioForgeAgentControlMediaTests|AudioForgeAgentControlCommandTests)$'` exited 8 with “No tests were found!!!”.
- Remaining: selectively integrate the actual API/XPC runtime, expose a folder identity/selection contract (or consciously keep folder selection local), wire the Source Check UI to that runtime, and verify a real authorization round-trip. This slice is the tested seam, not a claim that the app is already live-linked to XPC.

#### Safe Source Check API follow-up (2026-11-24)
- Removed the uncommitted direct-`NSXPCConnection` candidate from `App/AudioForgeApp.swift`, `App/SourceCheckView.swift`, and `Tests/SourceCheck/source_check_test.swift`; these files now match the committed safe adapter state at `5b286c0`. The committed adapter contract was preserved.
- Exact integration blocker: the API-branch `AgentControlCommandDispatcher` is not a self-contained Source Check dependency. It requires `AgentControlCommand`, `PlaybackController`, `AgentControlWindowControlling`/`AgentControlRect`, and `MediaAuthorizationService`; the latter also requires `SecurityScopeLease`. The current Source Check test target only compiles `SourceCheckView.swift` and its test, while the current app's playback implementation differs from the API branch (`PlaybackController.swift` differs by 133 lines and `PlaybackTimeline.swift` by 209 lines). Importing the API playback/runtime to make the test work would exceed this bounded slice and risk replacing current playback behavior. No XPC identity/trust change or fake authorization was introduced.
- The implementation branch had no usable delegated-agent surface for this session, so the multi-file dispatcher integration was not attempted inline. Safe outcome: retain the already-committed adapter and defer real in-process dispatcher wiring until its dependencies can be integrated and verified as a separately scoped change.
- Verification for this cleanup: `cmake --build build --config Debug --target AudioForgeSourceCheckTests` — exit 0, `BUILD SUCCEEDED`; `ctest --test-dir build -C Debug -R '^AudioForgeSourceCheckTests$' --output-on-failure` — exit 0, 1/1 passed; `git diff --check` — exit 0.

#### Minimal in-process folder authorization seam (2026-11-24)
- Objective: define a narrow Source Check folder-authorization protocol that can be implemented in-process without depending on playback or window-control types.
- Scope: `App/SourceCheckView.swift`, `Tests/SourceCheck/source_check_test.swift`, and this task record; no dispatcher transplant, direct XPC, bundle-ID or trust change, user media, or prototype edits.
- API dependency finding: `AgentControlCommandDispatcher` couples `media.authorize_folder` to `PlaybackController`, `AgentControlCommand`, `AgentControlWindowControlling`/`AgentControlRect`, and `MediaAuthorizationService`; that service also includes media loading into playback and uses `SecurityScopeLease`. The bounded extraction is therefore an interface-only seam, not a claim that the current UI is already linked to the local API implementation.
- Route: direct single-writer; strict TDD, with the existing focused Source Check CMake/CTest target.
- Checklist:
  - [x] Add an executable contract test through a folder-authorization protocol existential and observe RED.
  - [x] Extract the minimal protocol and make the existing versioned Source Check client conform without changing transport or API behavior.
  - [x] Verify GREEN/REFACTOR with focused Source Check build/CTest and `git diff --check`; commit only this scoped slice if clean.

#### Source Check `app.get_status` snapshot attempt (2026-11-24)
- Authorized objective: expose truthful Source Check state through the existing Agent Control `app.get_status` response; do not add a command, call XPC from the app, or change signing/trust. User explicitly requested one direct writer and no subagent calls.
- Inspection result on `feature/cross-music-editor-browser-mockup` at `404f7b3`: the current branch contains no `app.get_status`, `AgentControlCommand`, or `AgentControlCommandDispatcher` implementation and its `AudioForge` target has no Agent Control runtime wiring. Therefore there is no existing status route in this branch to extend.
- API branch blocker: `feature/agent-control-api-pd194` has the app status dispatcher, but it is coupled to `PlaybackController`, `MediaAuthorizationService`, and window-control types; its CMake app target also includes the Agent Control service/lifecycle and supporting sources absent here. Its `app.get_status` currently returns the playback snapshot, not Source Check state. Selectively adding a truthful Source Check field requires an explicit cross-branch integration of the dispatcher/runtime plus shared state ownership, not an isolated adapter file.
- Source Check state blocker: current UI state (destination, mode, search, folder navigation) is held in view-local SwiftUI state; the Codable bridge state is not the live owner of all those values. Serializing it as if it were the app's current UI state would be misleading. The API branch's dispatcher cannot observe this UI state without a shared owner wired into both.
- TDD disposition: no synthetic “app.get_status” test or response was added because no such route exists on the target branch; doing so would falsely imply external API compatibility. The requested slice is left unimplemented and the repository remains on the last safe commit. Proceed only after choosing a bounded integration of the API runtime and a shared Source Check state owner, preserving current playback and peer trust.
- Strict TDD: RED — `cmake --build build --config Debug --target AudioForgeSourceCheckTests` exited 65 with `cannot find type 'SourceCheckFolderAuthorizing' in scope` at the new existential assertion. GREEN — the same build exited 0; `ctest --test-dir build -C Debug -R '^AudioForgeSourceCheckTests$' --output-on-failure` exited 0 (1/1 passed). REFACTOR/final check — reran the focused CTest and `git diff --check`; both passed. Existing transport format, 120-second timeout, and statuses are unchanged.
- The extracted protocol has one operation, returns only authorized-media summaries, and has no `PlaybackController`, `AgentControlCommand`, window, XPC, or security-scope types in its signature. `SourceCheckAgentControlClient` conforms, and the regression exercises it through an existential. No CMake source registration was needed because the protocol lives in the already-registered `App/SourceCheckView.swift`.
- Remaining integration gap: no production in-process implementation is wired into `SourceCheckView`; this contract does not make the folder picker or API live from the UI. The API's current `MediaAuthorizationService` is not imported, and its dispatcher/playback/window coupling is unchanged.

#### Shared Source Check state owner (authorized preparatory slice, 2026-11-24)
- Objective: make the live Source Check UI state available as a shared, bounded, serializable value for a future Agent Control dispatcher.
- Scope: `App/SourceCheckView.swift`, `Tests/SourceCheck/source_check_test.swift`, and this task record only. Keep the existing media-authorizer path and synthetic fallback.
- Constraints: no `app.get_status`, API dispatcher import, XPC, bundle-ID/trust change, audio processing, user-file access during tests, or `prototypes/ui-shell` edits.
- Route: direct sole writer explicitly requested; strict TDD; focused CMake/CTest and app build.
- Checklist:
  - [x] Add RED coverage for mode, selected synthetic folder, search query, authorized summaries, provenance, versioned Codable round-trip, and snapshot bounds.
  - [x] Replace duplicated view-local mode/folder/search/authorization state with the shared store while preserving current UI behavior and the synthetic fallback.
  - [x] Run Source Check build/CTest, app build, and `git diff --check`; record exact results and commit one scoped Conventional Commit if safe.
- TDD evidence: RED — `cmake --build build --config Debug --target AudioForgeSourceCheckTests` failed with missing `SourceCheckStateStore`, `SourceCheckStateSnapshot`, and provenance symbols. GREEN — the focused target built successfully and CTest passed 1/1. REFACTOR — the store became the source of truth for the SwiftUI mode, folder, search, and authorized-media state; the app target built successfully and `git diff --check` passed.
- Implementation: `SourceCheckStateStore` now owns the shared UI/API-facing values; `SourceCheckStateSnapshot` is versioned `Codable`, validates provenance and field bounds, and rejects payloads above 256 KiB. The existing synthetic demo rows and media-only authorizer remain unchanged in behavior. No `app.get_status`, API dispatcher, XPC, bundle-ID, trust, or browser-prototype changes were introduced.
- Commit: local Conventional Commit `refactor(source-check): extract shared Source Check state owner`; no push.

#### `app.get_status` Source Check snapshot adapter (authorized next slice, 2026-11-24)
- Objective: extend the existing Agent Control v1 successful `app.get_status` response with the live shared Source Check snapshot, preserving the established playback snapshot contract.
- Scope: `App/SourceCheckView.swift`, `Tests/SourceCheck/source_check_test.swift`, and this task record only. Do not add an endpoint/command or dispatcher, and do not touch `prototypes/ui-shell` or unrelated dirty/untracked files.
- Constraint/evidence: this UI branch has no Agent Control runtime or `app.get_status` dispatcher. The API branch’s existing response is `{version:1,status:"completed",snapshot:{loaded,mediaName,transport,positionSeconds,durationSeconds,selection,errorCode}}`; its dispatcher is coupled to playback/media authorization/window control. Therefore implement only a tested response adapter that decorates an already-produced compatible response; explicitly do not claim the route is wired or the companion/XPC round-trip is live.
- Security: keep bundle IDs, signing, peer trust, playback and window-control behavior unchanged; expose only the existing snapshot’s authorized `{id,name}` summaries and provenance, never media paths/bookmarks.
- Route: direct sole writer, explicitly requested; strict TDD RED → GREEN → REFACTOR. Trigger evidence: user explicitly prohibited subagent tools; one existing Swift source/test pair plus task record, API runtime absent on this branch.
- Checklist:
  - [x] Add RED tests for compatibility with the existing v1 `app.get_status` response and nested Source Check snapshot, bounded output, and no path/bookmark leakage.
  - [x] Implement the smallest shared adapter boundary without fabricating a route or dispatcher.
  - [x] Run focused native tests, app build, and `git diff --check`; record the exact remaining live runtime/companion gap.
  - [x] Commit one scoped Conventional Commit if checks pass; do not push.
- TDD evidence: RED — `cmake --build build --config Debug --target AudioForgeSourceCheckTests` failed with `cannot find type 'SourceCheckStatusResponseAdapter' in scope` at the new adapter assertions. GREEN — the same target built successfully; focused CTest passed 1/1. REFACTOR — the adapter validates the existing v1 response envelope, preserves all existing playback fields, adds only `snapshot.sourceCheck`, enforces the 256 KiB response bound, and rejects incompatible status/version or oversized state. `cmake --build build --config Debug --target AudioForge` succeeded and `git diff --check` passed.
- Implementation: `SourceCheckStatusResponseAdapter` in `App/SourceCheckView.swift` decorates an already-produced compatible Agent Control status response with the versioned `SourceCheckStateSnapshot`. It exposes only `{id,name}` authorized summaries and provenance; it does not serialize paths/bookmarks and does not add `app.get_status`, a dispatcher, XPC, or a companion route.
- Commit evidence: local Conventional Commit `feat(source-check): adapt status response with shared snapshot` (not pushed).
- Remaining gap: this branch still has no Agent Control runtime, dispatcher, signed companion, or production relay, so this adapter is not a live API/XPC connection. A later bounded integration must supply that route without changing bundle IDs, signing, peer trust, playback, or window-control behavior.

#### Source Check media-only authorizer (2026-11-24)
- Objective: wire the Source Check “Autorizar carpeta” control to a production, in-process media-folder authorization service while excluding playback, window control, direct XPC, and trust changes.
- Scope: `App/SourceCheckMediaFolderAuthorization.swift`, `App/SourceCheckView.swift`, `Tests/SourceCheck/source_check_test.swift`, `CMakeLists.txt`, and this task record only.
- Constraints: preserve Agent Control's v1 persisted-media schema and storage key; use actual NSOpenPanel/security-scoped bookmark authorization in production; use injected temporary fixtures in tests; do not scan user media, invoke the picker, load/play media, or claim that authorization is media analysis.
- Route: direct single writer as explicitly requested; strict TDD, focused Source Check build/CTest.
- Checklist:
  - [x] Add RED tests for the real in-process media-folder authorization boundary, API-compatible persisted authorization records, and typed cancel/authorization/unavailable failures.
  - [x] Implement the media-only authorizer without playback/window/XPC dependencies and wire the Source Check control to it with explicit status feedback.
  - [x] Run focused SourceCheck build/CTest and `git diff --check`; document the remaining integration limitations and commit the safe slice.
- Strict TDD: RED — `cmake --build build --config Debug --target AudioForgeSourceCheckTests` failed with missing `SourceCheckMediaFolderPicking`, `SourceCheckMediaBookmarkAccessing`, and `SourceCheckMediaAuthorizationError` types. GREEN — the focused target built successfully after adding the implementation. REFACTOR/final checks — focused CTest passed 1/1, the app target built successfully, and `git diff --check` passed.
- Implementation: `App/SourceCheckMediaFolderAuthorization.swift` provides the AppKit folder picker, security-scoped bookmark access, supported-audio filtering, and API-compatible persisted records under `com.audioforge.studio.agent-control.authorized-media.v1`. The Source Check Fakin view exposes `Autorizar carpeta` and reports typed cancellation, invalid-folder, authorization, unavailable, and success states.
- Safety boundary: the implementation has no `PlaybackController`, `AgentControlCommand`, window-control, direct XPC, bundle-ID, or trust dependency. It only authorizes and summarizes media; it does not load or play audio. Browser prototype files remain untouched.
- Commit: `c23b16c feat(source-check): authorize media folders in process` (local only, not pushed).

#### Authorized media in the native Fakin library (2026-11-24)
- Objective: display media summaries returned by the existing folder-authorization service in the Fakin library while retaining the synthetic demo rows as fallback/examples.
- Scope: `App/SourceCheckView.swift`, `Tests/SourceCheck/source_check_test.swift`, and this task record only; no service schema changes, XPC, playback, or analysis.
- Strict TDD: RED — added assertions for case-insensitive authorized-media search; `cmake --build build --config Debug --target AudioForgeSourceCheckTests` failed because `SourceCheckBridgeState.visibleAuthorizedMedia(matching:)` did not exist. GREEN/REFACTOR — added the filtered bridge-state read, propagated successful authorization results into view state, and rendered them as rows labeled “Autorizado · sin analizar”; the demo rows and their explicitly synthetic quality values remain unchanged.
- Verification: `cmake --build build --config Debug --target AudioForgeSourceCheckTests` — passed; `ctest --test-dir build -C Debug -R '^AudioForgeSourceCheckTests$' --output-on-failure` — passed 1/1; `cmake --build build --config Debug --target AudioForge` — passed; `git diff --check` — passed.
- The rows show only the authorized filename summary, neutral placeholders for unavailable metadata, and an explicit not-analyzed status. They are searched with the library query, but are not filtered by synthetic demo quality. An empty authorization leaves the synthetic library visible.
- This slice displays the output of the current in-process folder authorization; it does not complete an Agent Control/XPC transport round-trip. No user folder was opened during verification.
- Commit evidence: local work-unit commit `feat(source-check): render authorized media summaries in Fakin library` (not pushed).

#### Minimal Agent Control status-dispatch boundary investigation (2026-11-24)
- Objective: determine whether the existing `app.get_status` request can be routed to `SourceCheckStatusResponseAdapter` through a real, minimal status-dispatch boundary in this branch without playback side effects.
- Scope: current native Agent Control status types/dispatch only, the focused Source Check test target, and this task record. Do not touch `prototypes/ui-shell` or unrelated dirty/untracked files; do not add playback, window control, media loading, XPC, companion, signing, or trust changes.
- Route: direct sole writer as explicitly requested; strict TDD. First add and run a RED contract against the real `app.get_status` decoding/dispatch boundary. Extract only runtime types if the production boundary can be hosted without faking a disconnected dispatcher or importing coupled runtime dependencies. If not, remove the temporary failing test, keep implementation code unchanged, and record the exact dependency blocker.
- Verification if a safe extraction exists: focused Source Check build/CTest, app build, and `git diff --check`. If blocked, preserve the observed RED output and report the unavailable integration checks honestly.
- Checklist:
  - [x] Add and observe the RED test: `cmake --build build --config Debug --target AudioForgeSourceCheckTests` failed with `cannot find 'AgentControlCommandDispatcher' in scope` in `Tests/SourceCheck/source_check_test.swift`.
  - [x] Remove the temporary failing test and leave all implementation files unchanged; document why no truthful production boundary can be extracted in this branch.
  - [x] Rebuild the unchanged Source Check and app targets, run focused CTest, and check whitespace; commit only this blocker/evidence update.
- Exact dependency blocker: this branch's app and Source Check test target do not contain or register `AgentControlCommand`, `AgentControlCommandDispatcher`, an Agent Control command endpoint, or the signed companion/relay runtime. On `feature/agent-control-api-pd194`, `AgentControlCommandDispatcher` owns the actual `handle(Data)` route, but its initializer requires `PlaybackController` and `MediaAuthorizationService` and optionally window control; its `app.get_status` response helper always builds the playback snapshot from `PlaybackController`. The current Source Check adapter only accepts an already-produced response and decorates it. Importing a fake status-only dispatcher or synthetic playback provider here would not test the production dispatch path; transplanting the real one would import the coupled runtime explicitly excluded by this slice. No implementation extraction is safe under the stated constraints.
- TDD disposition: RED observed as above; GREEN was not attempted because no production-compatible minimal boundary exists in this branch without bringing in the coupled dispatcher/runtime. The temporary test was removed, leaving `App/SourceCheckView.swift`, `Tests/SourceCheck/source_check_test.swift`, and `CMakeLists.txt` unchanged.
- Baseline verification after removing the temporary test: `cmake --build build --config Debug --target AudioForgeSourceCheckTests` — exit 0; `ctest --test-dir build -C Debug -R '^AudioForgeSourceCheckTests$' --output-on-failure` — exit 0, 1/1 passed; `cmake --build build --config Debug --target AudioForge` — exit 0; `git diff --check` — exit 0. These verify the existing safe adapter/app only; they do not verify a dispatch boundary or XPC round-trip.

#### Pure in-process Agent Control v1 status dispatcher (authorized slice, 2026-11-24)
- Baseline: branch `feature/cross-music-editor-browser-mockup`, HEAD `978ad67`; unrelated dirty/untracked prototype and design files must remain untouched.
- Objective: extract a pure, in-process dispatcher for the existing v1 `app.get_status` request and response envelope. Inject a `SourceCheckStateSnapshot` provider; validate request version/command and response size; preserve synthetic/authorized provenance; never serialize filesystem paths or security-scoped bookmarks.
- Scope: one new Foundation-only dispatcher source, Source Check native tests, CMake target registration, and this task record. Do not edit `prototypes/ui-shell` or unrelated files.
- Explicit exclusions: no `PlaybackController`, window control, media loading, XPC, bundle identifiers, signing, trust changes, external API route, or production companion/relay claim.
- Route: direct sole writer as explicitly requested; strict TDD RED → GREEN → REFACTOR. Existing v1 playback snapshot fields may be supplied as an inert JSON dictionary provider so the dispatcher can decorate the contract without importing playback types; allow only the current v1 fields and never expose path/bookmark keys.
- Checklist:
  - [x] Add failing focused tests for valid `app.get_status`, v1 envelope/`snapshot.sourceCheck`, invalid/oversized requests, incompatible snapshots, response bounds, provenance, and path/bookmark non-disclosure.
  - [x] Implement the pure dispatcher with injected snapshot providers and no runtime/UI/XPC dependencies.
  - [x] Run Source Check build/CTest, app build, and `git diff --check`; record exact checks and the remaining signed companion/relay gap.
  - [x] Commit only the scoped dispatcher, test, CMake, and task-record changes with one Conventional Commit; do not push.
- Strict TDD evidence: RED — `cmake --build build --config Debug --target AudioForgeSourceCheckTests` failed because `AgentControlStatusDispatcher` was not defined; the new assertions also could not infer the snapshot enum members until the production type existed. GREEN — the same focused build succeeded and `ctest --test-dir build -C Debug -R '^AudioForgeSourceCheckTests$' --output-on-failure` passed 1/1. REFACTOR — request classification now distinguishes malformed/oversized input, unsupported versions/commands, and extra fields; the dispatcher rejects forbidden path/bookmark fields in both existing and Source Check snapshots, bounds success/failure responses, and the app build plus `git diff --check` passed.
- Implementation: `App/AgentControlStatusDispatcher.swift` accepts only v1 `app.get_status`, injects a typed `SourceCheckStateSnapshot` provider plus an inert existing-snapshot provider, preserves the existing response envelope, and returns typed wire statuses without importing playback, window, media, XPC, signing, bundle-ID, or trust code.
- Verification: `cmake --build build --config Debug --target AudioForgeSourceCheckTests` — exit 0; `ctest --test-dir build -C Debug -R '^AudioForgeSourceCheckTests$' --output-on-failure` — exit 0, 1/1 passed; `cmake --build build --config Debug --target AudioForge` — exit 0; `git diff --check` — exit 0.
- Commit evidence: local Conventional Commit `c211101 feat(source-check): add pure status dispatcher`; no push.
- Remaining gap: this is an in-process pure seam only. The signed Agent Control companion, production relay, peer authorization, and real XPC round-trip are still absent and must be integrated separately without changing bundle IDs or trust.

#### App-lifecycle-owned Source Check state (authorized next slice, 2026-11-24)
- Baseline: branch `feature/cross-music-editor-browser-mockup`, HEAD `c211101`.
- Objective: lift the existing `SourceCheckStateStore` into one app-lifecycle-owned observable reference shared by SwiftUI Source Check and the pure `AgentControlStatusDispatcher`.
- Scope: `App/SourceCheckView.swift`, `App/AudioForgeApp.swift`, `App/AgentControlStatusDispatcher.swift`, `Tests/SourceCheck/source_check_test.swift`, and this task record only. Preserve unrelated dirty/untracked files and do not touch `prototypes/ui-shell`.
- Exclusions: no XPC, companion, plist, signing, trust, playback/window/media runtime imports, or changes to synthetic/authorized provenance.
- Route: direct sole writer explicitly requested; strict TDD RED → GREEN → REFACTOR. Source Check test target and app build are the required verification commands.
- Checklist:
  - [x] Add a RED test proving one lifecycle state owner can be passed to both `SourceCheckView` and `AgentControlStatusDispatcher`, and updated snapshots are visible through both paths.
  - [x] Add the smallest SwiftUI-compatible observable reference owner, construct it at app lifecycle scope, and inject the same instance into the view and dispatcher boundary.
  - [x] Preserve Source Check interactions and synthetic/authorized provenance; keep forbidden runtime/security integrations absent.
  - [x] Run focused Source Check build/CTest, app build, and `git diff --check`; record exact outcomes and the still-pending companion/relay gap.
  - [x] Commit one scoped Conventional Commit only if checks pass; never stage unrelated prototype changes.
- Strict TDD evidence: RED — the focused build failed as expected with unresolved `SourceCheckStateOwner`, the missing `SourceCheckView(stateOwner:)` initializer, and missing dispatcher owner initializer. GREEN — `cmake --build build --config Debug --target AudioForgeSourceCheckTests` passed; `ctest --test-dir build -C Debug -R '^AudioForgeSourceCheckTests$' --output-on-failure` passed 1/1. REFACTOR/final — `cmake --build build --config Debug --target AudioForge` passed and `git diff --check` passed.
- Implementation: `AudioForgeApp` owns one `@StateObject SourceCheckStateOwner` and injects it into `AnalysisWorkbench`/`SourceCheckView`; the observable reference publishes updates to the value-type `SourceCheckStateStore`. `AgentControlStatusDispatcher(stateOwner:)` reads snapshots from that same owner, and the regression proves identity plus latest mode/folder/search/authorized-media values through both paths.
- Limits: no XPC, companion, plist, signing, trust, playback/window/media runtime, or browser-prototype changes. The app-lifecycle owner is in place, but no production companion/relay constructs the dispatcher yet; external API round-trip remains pending.
- Commit evidence: local Conventional Commit `7fb7309 refactor(source-check): share app-lifecycle state owner`; no push.

#### LaunchAgent/relay integration feasibility (2026-11-24)
- Objective: selectively connect the existing pure `AgentControlStatusDispatcher` to the Agent Control LaunchAgent/relay path so a future signed companion can request Source Check status.
- Scope checked: current UI-branch `CMakeLists.txt`, app lifecycle/dispatcher registration, and the API-branch LaunchAgent, relay, XPC protocol, plist, peer-identity bridge, and signed-fixture test wiring. No production source or test fixture was copied.
- Constraints: preserve bundle IDs, Team ID derivation and peer requirements; do not import playback, window control, media loading, or the full API branch; use existing signed fixtures only; do not claim a production companion or external round-trip exists; leave `prototypes/ui-shell` and unrelated dirty/untracked files untouched.
- Route: direct sole writer as explicitly requested. No source edit was safe under this slice's test and dependency constraints, so this is a documentation-only work-unit.
- Exact blocker: the API branch's production LaunchAgent and relay are separable, but the current UI app has no app-command XPC endpoint, registration lifecycle, or LaunchAgent target/plist wiring. The available signed app-endpoint fixture is built around `PlaybackController`, `AgentControlCommandDispatcher`, and `MediaAuthorizationService`; using it to prove this route would import the very playback/media dependencies excluded by the request. The available command relay fixture validates the signed companion-to-relay boundary, but does not host the current UI branch's pure `AgentControlStatusDispatcher` or prove app endpoint registration. The production companion is absent; that absence alone is not treated as a blocker because the goal is a future companion, but without a status-only signed endpoint fixture the requested end-to-end protocol test cannot be done using existing fixtures without violating scope. Copying only the relay/plist would create an inert or unverified path, not a safe integration.
- TDD disposition: no RED test was added or run. The only existing signed endpoint fixture that reaches an app status dispatcher is coupled to playback/media loading, while the other relay fixture has no app status dispatcher. A failing test against a fabricated endpoint or a new signing identity would not be valid evidence and would violate the fixture-only constraint.
- Verification: repository and branch/source registration inspection only; no implementation tests/builds were run because production code remained unchanged. `git diff --check` is required for this documentation-only commit.
- Next safe prerequisite: provide an existing signed fixture path that hosts the pure status dispatcher without playback/media dependencies, or explicitly authorize a status-only test fixture using the existing app/companion bundle identities and Team ID rules. Until then, do not add an app endpoint/LaunchAgent route or claim the external API is connected.

#### Signed Source Check status relay fixture review (2026-11-24)
- Outcome: removed the uncommitted fixture and its CMake registration instead of retaining incomplete or overstated test evidence. Production bundle IDs, signing, trust, plists, and `prototypes/ui-shell` were not changed.
- Exact blockers found by reading the fixture sources: the “absent endpoint” case never sends a command through the relay because the fake rendezvous broker returns no relay endpoint and the companion exits first; the “malformed response” case passes malformed bytes through the relay and explicitly treats receiving invalid JSON as success, so it does not test relay rejection. The rendezvous fixture also substitutes a local unauthenticated endpoint registry for the production LaunchAgent rendezvous lifecycle.
- Snapshot provenance is incomplete: the copied relay, peer-identity, request-timeout, and XPC files match API-branch sources, but the task's claim that every snapshot is byte-identical and that the malformed/absent cases exercise production relay behavior is not supported. Some protocol files are sourced from different API-branch locations and need explicit provenance before reuse.
- Verification disposition: no fixture tests are claimed or run as passing after this review. The previous task-entry pass claims were removed because the assertions do not prove the named behaviors. `git diff --check` is the cleanup check.
- Remaining requirement: design a test harness that runs the actual signed LaunchAgent rendezvous registration/peer policy and asserts unavailable/malformed relay handling without introducing production changes or playback/media dependencies. Until then, there is no valid signed round-trip fixture for Source Check.

#### Status-only signed LaunchAgent fixture feasibility (2026-11-24)
- Baseline: `feature/cross-music-editor-browser-mockup` at `70d7c49`; the only pre-existing worktree changes are unrelated prototype/design files and remain untouched.
- Objective: add a truthful test-only signed endpoint fixture around the committed pure `AgentControlStatusDispatcher`, using the real API-branch LaunchAgent, relay, rendezvous, and peer policy; strictly cover authorized peer, wrong peer, absent endpoint, malformed response rejection, and timeout.
- Inspected API branch: `feature/agent-control-api-pd194` at `56c304cf52280b95e340926d2b9b66b5db0761ad`. The production relay (`AgentControl/AgentControlCommandRelay.swift`) and LaunchAgent (`AgentControl/AgentControlLaunchAgent.swift`) are separable from playback, but the production LaunchAgent is `@main`, hard-codes the two production Mach service names, and is not parameterized for an isolated test service.
- Exact missing dependency: API-branch signed XPC CTest fixtures (`Tests/AgentControl/playback_app_endpoint_fixture.swift`, `playback_launch_agent_relay_fixture.swift`, `PD209EndpointRendezvous.mm`, and `peer_auth_playback_test.py`) do not provide a reusable status-only endpoint through the production LaunchAgent lifecycle. The app fixture imports `PlaybackController`, `AgentControlCommandDispatcher`, and `MediaAuthorizationService`; the relay fixture constructs `AgentControlCommandRelay` itself and obtains endpoints through the fixture rendezvous, so it does not execute `AgentControlLaunchAgent` registration. The API branch's current production app endpoint lifecycle also requires `PlaybackController` and wires the coupled dispatcher. Consequently there is no existing test-only route that both runs the actual LaunchAgent's fixed-name registration/rendezvous and hosts the pure Source Check dispatcher while excluding playback/media dependencies.
- TDD disposition: no RED fixture tests were created or run. Without the missing isolated, status-only signed endpoint host/lifecycle, such tests would either exercise the fixture relay rather than the real LaunchAgent, collide with production Mach services, or pull in the explicitly excluded playback/media dependencies. This does not establish that the five requested behaviors pass.
- Scope and cleanup: no production files, signing, identities, trust, plists, `ui-shell`, or temporary fixture files were changed or created. No test/build was run. `git diff --check` is the only applicable check for this documentation-only blocker update. No commit is made because the requested fixture could not be implemented truthfully.
- Required prerequisite: a test-only LaunchAgent entry point that invokes the exact production LaunchAgent/relay/peer-policy code with per-run isolated Mach service names, plus a signed status-only app endpoint fixture that dispatches to `AgentControlStatusDispatcher` without playback/media imports. Only after that seam exists can RED tests traverse actual registration and relay lifecycle for the requested negative and positive cases.

#### Isolated signed status-relay seam re-check (2026-11-24)
- Reconciled the current worktree before inspection: branch `feature/cross-music-editor-browser-mockup`, HEAD `a2041723093efe0cb635453fb9ef7b386cd6a3e3`; the task record is already modified. Other dirty/untracked paths are `prototypes/ui-shell/{README.md,index.html,source-check.react.js}`, `prototypes/ui-shell/{package.json,package-lock.json,node_modules/}`, `.atl/`, `.playwright-cli/`, `.vscode/`, `docs/design/cross-ui-mockup/`, and `odd/tasks/ui-shell-spanish-localization.md`. None were modified.
- Rechecked the API source worktree at `/private/tmp/agent-control-api-pd194`, HEAD `56c304cf52280b95e340926d2b9b66b5db0761ad`. `AgentControl/AgentControlLaunchAgent.swift` still has `@main`, fixed private registration/command Mach names, and directly creates `NSXPCListener(machServiceName:)` from them. `AgentControl/LaunchAgentInfo.plist.in` independently hard-codes the production LaunchAgent label and both production MachServices. The relay's only direct endpoint installation method is `installFixtureEndpoint(_:)`; using it would bypass real launchd registration and recreate the prohibited fixture rendezvous shortcut. The relay's peer requirement also requires its running code-signing identifier to equal the fixed production LaunchAgent identifier before deriving the trusted app requirement. No test-only configurable service-name/lifecycle entry point exists in these inspected sources or the API CMake target.
- Host evidence: `uname -a` reports Darwin arm64; `security find-identity -v -p codesigning` found one valid Apple Development identity; `launchctl version` succeeded and `launchctl print gui/501` returned an active login domain. Signing and launchd are available, but neither supplies the absent isolated-name production seam. No fixture, CMake registration, build, or test harness was created or run.
- Strict-TDD disposition: no RED test was created/run. Given the verified missing seam, any test constrained to this task's test-only files would either use the relay's direct fixture endpoint (not real LaunchAgent registration), collide with production Mach services, alter the production signing/trust identity requirements, or introduce an unsupported copy/fake registry. None would be a truthful RED for the requested lifecycle.
- Status: implementation remains blocked at the stated prerequisite; all five lifecycle cases remain untested and are not claimed as covered. A future authorized change must provide a test-only entry point that preserves the actual production peer-policy and relay code while parameterizing isolated launchd names, and a status-only endpoint host backed by `AgentControlStatusDispatcher`. This update is evidence-only; no code/build/test harness was touched.

#### Isolated signed status-relay test seam (authorized implementation, 2026-11-24)
- Objective: provide a test-only signed LaunchAgent lifecycle that exercises the real API-branch relay, peer-identity requirement, request timeout, and XPC protocols with an isolated status-only endpoint backed by this branch's pure `AgentControlStatusDispatcher`.
- Scope: new test-only files under `Tests/AgentControl/StatusRelayFixture/`, its CMake registration, and this task record. Preserve the production API branch sources and this branch's app, signing IDs, Team ID derivation, production Mach names/plists/trust, playback/media/window code, `prototypes/ui-shell`, and unrelated worktree changes.
- Provenance: relay `AgentControl/AgentControlCommandRelay.swift`, peer identity `AgentControl/AgentControlPeerIdentity.mm`, timeout `AgentControl/AgentControlRequestTimeout.swift`, and protocol `AgentControl/AgentControlXPC.h`, all from `feature/agent-control-api-pd194` at `56c304cf52280b95e340926d2b9b66b5db0761ad`. Any source copy must remain byte-identical unless an explicitly documented test-only seam is required; record original paths and blob IDs.
- Route: direct sole writer, explicitly requested; strict TDD RED → GREEN → REFACTOR. Read required architecture/coding skills first. Never stage/commit unrelated files.
- Acceptance: an isolated launchd-registered test-only agent uses unique per-run service labels and unchanged production signing identities/peer requirements; a signed status endpoint imports only Source Check state/dispatcher and required Foundation/SwiftUI libraries, with no playback, media authorization, window control, direct app-to-XPC, or fake local endpoint registry.
- Checklist:
  - [ ] Add focused RED integration assertions for authorized peer status response, wrong peer rejection, absent endpoint, malformed response rejection at the caller boundary, and relay timeout through the isolated launchd lifecycle.
  - [ ] Add test-only LaunchAgent and signed status endpoint/companion fixture entry points reusing exact API-branch relay, peer identity, timeout and XPC protocol logic where possible; isolate run-specific names without changing production assets.
  - [ ] Verify signed fixture targets and all five cases on this Mac; if signing identities are unavailable, report signing execution blocked and do not claim round-trip success.
  - [ ] Run existing Source Check build/CTest and `git diff --check`; preserve any unavailable/failed check precisely.
  - [ ] Update this record with source provenance, RED/GREEN/REFACTOR evidence, signing availability and production-companion gap; commit only scoped files with a Conventional Commit, no push.

#### Status-relay fixture correction (2026-11-24)
- Outcome: B — removed the incomplete fixture files and their CMake test registration; no fixture harness remains.
- Exact source-level blocker: `Tests/AgentControl/StatusRelayFixture/status_relay_integration_test.swift` called `StatusRelayFixtureRunner.runAll()` at line 6, but no fixture source defined that runner. The only relay implementation offered `installFixtureEndpoint(_:)` at its former `AgentControlCommandRelay.swift:33`, which bypasses actual launchd registration and is explicitly disallowed. The relay also defaulted to fixed production identifiers (former lines 10–12 and 93–98), so this fixture did not provide per-run isolated service names. Its alleged cases were assertions over a missing runner, not executed XPC/launchd lifecycle evidence.
- RED: `swiftc -typecheck Tests/AgentControl/StatusRelayFixture/StatusRelaySnapshotSupport.swift Tests/AgentControl/StatusRelayFixture/AgentControlCommandRelay.swift Tests/AgentControl/StatusRelayFixture/AgentControlRequestTimeout.swift Tests/AgentControl/StatusRelayFixture/status_relay_integration_test.swift` exited 1. Diagnostics included unresolved `AFLaunchAgentCommandProtocol`, `AFAppCommandEndpointProtocol`, `AFVerifiedPeerRequirementForSelfIdentifier`, and `AgentControlWireResponse`; this confirms the fixture sources were not a self-contained compilable test. The command did not reach runtime assertions and is not a lifecycle RED test.
- TDD/verification: A truthful RED→GREEN→REFACTOR sequence was not possible within the authorized test-only scope: implementing it requires an isolated-name entry point through the production LaunchAgent/relay registration and a signed status-only endpoint, while modifying the production signing/trust or identity path is explicitly excluded. No signing or launchd availability/result is claimed. No build or CTest was run. The invalid fixture registration was removed from `CMakeLists.txt` and all files under `Tests/AgentControl/StatusRelayFixture/` were removed. Scoped `git diff --check` passed; the fixture directory inventory is empty and no fixture-registration references remain in `CMakeLists.txt`.
- Next prerequisite: this prerequisite is superseded by the explicit production-seam authorization below.

#### Production-isolated Agent Control status relay (authorized implementation, 2026-11-24)
- Objective: add the smallest production LaunchAgent/relay seam and status-only XPC endpoint, then exercise the real launchd/XPC lifecycle for authorized peer, wrong peer, absent endpoint, malformed caller response, and timeout.
- Authorization/scope update: the user explicitly authorizes production Agent Control seam changes on `feature/cross-music-editor-browser-mockup`; this supersedes the earlier test-only restriction. Scope is limited to Agent Control production files, test/CMake/signing files needed for the five scenarios, and this task record. Do not touch `prototypes/ui-shell` or unrelated dirty paths. Do not edit the API worktree.
- Baseline/source: inspect API implementation at `/private/tmp/agent-control-api-pd194`, commit `56c304cf52280b95e340926d2b9b66b5db0761ad`. Preserve production Mach names, bundle identifiers, Team ID derivation, and peer authorization as defaults/behavior. Per-run Mach names may be injected only for test launches. Reuse `AgentControlStatusDispatcher`; status path must not call playback, media, or window code.
- Route: sole writer, no child agents; strict TDD RED → GREEN → REFACTOR. Test runner: existing CMake/Xcode + CTest. No local endpoint registry and no `installFixtureEndpoint` bypass.
- Checklist:
  - [ ] Add a failing focused test for injectable LaunchAgent Mach-name configuration and status-only endpoint contract.
  - [ ] Implement the smallest production LaunchAgent/relay seam with unchanged production defaults and unchanged signing/peer identity derivation.
  - [ ] Add real launchd/XPC lifecycle tests for all five requested outcomes; malformed response must be rejected by the caller.
  - [ ] Run focused builds/tests, signing and launchd checks where available, existing Source Check tests, and `git diff --check`.
  - [ ] Record exact RED/GREEN/REFACTOR, signing/launchd results, source provenance, and commit only scoped truthful changes with a Conventional Commit.
- Work-unit route: delegated direct was overridden by the user's explicit sole-writer/no-child-agent instruction; implementation is performed by the current writer. TDD source is the user's session contract; verification runner is existing CMake/Xcode + CTest.

#### Launchd bootstrap cleanup recovery (2026-11-24)
- Scope: only the remaining test-bootstrap cleanup recovery defect in `Tests/AgentControlStatusRelay/`; no XPC five-case work, production behavior, `prototypes/ui-shell`, or unrelated paths.
- RED — `cmake --build build --config Debug --target AudioForgeAgentControlLaunchConfigurationTests` succeeded; focused serial CTest failed with `failed bootout must preserve the plist and ownership marker for retry`. The fixture's fourth bootout succeeded during the first recovery attempt, so its state assertion was too late.
- GREEN — the second real bootstrap now captures its ownership handle before invoking launchctl. The injected failure fixture fails bootout attempts 1–4 (automatic cleanup and first recovery), verifies the second label and owned recovery files are still present, then retries successfully on attempt 5. Deferred cleanup still iterates all retained labels; UUID isolation, real `/bin/launchctl` lifecycle calls, and missing-plist label bootout remain.
- REFACTOR/focused verification — `cmake --build build --config Debug --target AudioForgeAgentControlLaunchConfigurationTests` — exit 0; `ctest --test-dir build -C Debug --output-on-failure -R '^AudioForgeAgentControlLaunchConfigurationTests$' --parallel 1` — exit 0, 1/1 passed. `git diff --check` is required before commit.
- Evidence distinction: prior test records saying `launchctl invocation was stubbed` describe earlier tests and remain accurate for those runs only. The current CTest performs real `/bin/launchctl` bootstrap/print/bootout; only deterministic failure injection uses a stub executable. No signed XPC five-case results are claimed.
- Commit: `b0881a3 fix(agent-control): preserve failed launchd cleanup handles`; only CMake, the two launchd test-support files, and the two relevant task records were committed. Existing `prototypes/ui-shell` and unrelated untracked changes remain untouched.

### Agent Control status-registration app lifetime (authorized bounded follow-up, 2026-11-24)
- Scope: `AgentControl/`, `App/AudioForgeApp.swift`, `Tests/AgentControlStatusRelay/`, `CMakeLists.txt`, and the two task records. Preserve all unrelated paths. One writer; no child agents.
- RED — `cmake --build build --config Debug --target AudioForgeAgentControlLaunchConfigurationTests` exited 65 with the expected missing lifecycle-owner protocol/type in the new regression.
- GREEN — implemented the app-owned registration holder, but first direct test execution then failed on an existing contradictory timeout assertion for `media.authorize_folder` (the production timeout helper intentionally returns 120 seconds for that command).
- REFACTOR — narrowed that assertion to status requests. Exact final results: `cmake --build build --config Debug --target AudioForgeAgentControlLaunchConfigurationTests` — exit 0; `./build/Debug/AudioForgeAgentControlLaunchConfigurationTests` — exit 0, output says launchctl invocation was stubbed; `cmake --build build --config Debug --target AudioForge` — exit 0; `ctest --test-dir build -C Debug --output-on-failure` — exit 0, 9/9 passed; `git diff --check` — exit 0.
- Lifecycle implementation: one app-owned `@StateObject` retains the single registration and shared dispatcher; initialization starts it, owner release stops it. Window appearance/disappearance no longer stops the endpoint when a window closes.
- Limitation: no signed launchd/XPC five-case lifecycle coverage is claimed; the launchctl test is stubbed. No app or service was launched for that coverage.
- Verification rerun (2026-11-24): `cmake --build build --config Debug --target AudioForgeAgentControlLaunchConfigurationTests` — exit 0; `./build/Debug/AudioForgeAgentControlLaunchConfigurationTests` — exit 0 (`configuration and in-process checks passed; launchctl invocation was stubbed`); `cmake --build build --config Debug --target AudioForge` — exit 0; `ctest --test-dir build -C Debug --output-on-failure` — exit 0 (9/9); `git diff --check` — exit 0. RED/GREEN/REFACTOR evidence is recorded in `odd/tasks/agent-control-status-registration.md`.
- `gentle-ai review mode status` reported globally off; no native review lifecycle was started, and delivery remains unmanaged.
- Commit: `feat(agent-control): add app-owned status registration`; 19 authorized paths only. Unrelated worktree paths remain untouched and uncommitted.

### UI-6.SC-SPEK-NATIVE-PALETTE (bounded follow-up, 2026-11-24)
- Scope: only `prototypes/ui-shell/source-check.react.js`, `prototypes/ui-shell/studio.css`, `prototypes/ui-shell/ui-shell.test.mjs`, and this task record were authorized. The React component already contained the black-canvas override and native purple/blue/cyan/green/yellow palette, so it needed no edit. Removed the remaining `saturate(1.12)` adjustment so the CSS no longer shifts the explicit intensity colors; retained blur-only spatial smoothing, VS Code shell, Fakin' toggle, synthetic/offline behavior, accessibility, and no-audio behavior.
- Baseline — `node --test prototypes/ui-shell/*.test.mjs` — failed on five existing tests: visible shell/editor copy localization; Source Check region separation; IDE-region layout; isolated React Source Check; and preview mock transport/metadata. The final run reports the same five failures; this palette change introduced none.
- RED — added a focused palette regression, then ran `node --test --test-name-pattern='Spek intensity keeps its native palette' prototypes/ui-shell/ui-shell.test.mjs`: 0 passed, 1 failed because the spectrogram intensity rule still applied `saturate(1.12)`.
- GREEN — removed that saturation filter while retaining `blur(3px)`; focused regression passed (1 passed, 0 failed).
- REFACTOR — scoped the transform assertion to the spectrogram intensity rule; focused regression passed again (1 passed, 0 failed).
- Full verification — `node --test prototypes/ui-shell/*.test.mjs`: 63 tests, 58 passed, 5 failed (the same pre-existing failures listed above), exit 1. `git diff --check`: exit 0.
- Visual caveat: browser access host was unavailable, so no browser screenshot or rendered visual inspection was possible. No commit or push.

### Warp Clip View refinement (2026-11-25)
- Scope: `prototypes/ui-shell/app.js`, `studio.css`, `ui-shell.test.mjs`, and this task record only; existing dirty changes preserved. No commit or remote operation.
- Baseline: `node --test prototypes/ui-shell/*.test.mjs` exited 0: 108 tests passed, 0 failed. Earlier historical failures in this record were not reproduced in this baseline.
- RED: added `Warp presents compact Clip and Sample tools beside a dominant sample editor`; `node --test --test-name-pattern='Warp presents compact' prototypes/ui-shell/ui-shell.test.mjs` exited 1: 0 passed, 1 failed on the missing compact layout.
- GREEN: rearranged the Warp view into a compact left Clip/Sample sidebar and adjacent sample editor with file header, loop ruler, stereo waveform and interpolated beat indicators alongside the four editable anchors. The existing shared Warp offsets and Hot Cues map remain in use. The focused command exited 0: 1 passed, 0 failed.
- REFACTOR: extracted the interpolated marker rendering helper. `node --test prototypes/ui-shell/*.test.mjs` exited 0: 109 passed, 0 failed. `git diff --check` exited 0 before this record update; rerun after this update.
- Limitations: this is a synthetic mockup; interpolated beat indicators are not additional editable Warp anchors. BPM ÷2/×2 are disabled illustrations; gain and pitch are illustrative values, and no audio is played or processed. Browser inspection was attempted against a local-only server, but the browser access host was unavailable; no rendered visual verification is claimed.
- Skill resolution: loaded `dj-mastering-product-frontend/SKILL.md`, its `references/professional-audio-ui.md`, and `ui-visual-composition/SKILL.md` directly; bounded writer performed the work without delegation.

### Warp visual correction (2026-11-25)
- Scope: `prototypes/ui-shell/` mockup and this task record only; preserve existing edits, shell and synthetic/no-audio behavior. No commits.
- TDD: strict, explicitly requested; runner: `node --test prototypes/ui-shell/*.test.mjs`.
- [x] WVC-1: Add and observe a failing focused visual-contract test.
- [x] WVC-2: Implement compact Clip/Audio/Transform sidebar, neutral tall stereo editor, fine lines and small orange markers.
- [x] WVC-3: Run full tests and inspect the browser rendering if available; document evidence and limitations.
- RED: `node --test --test-name-pattern='Warp uses a neutral tall stereo canvas' prototypes/ui-shell/ui-shell.test.mjs` failed on the missing Clip/Audio/Transform structure before implementation.
- GREEN: the focused test passed; `node --test prototypes/ui-shell/*.test.mjs` passed 110/110. `git diff --check` passed before this record update.
- Visual verification: local server started, but the browser access host was unavailable; actual rendering, readability at narrow widths, and visual proportions remain unverified. The 6% sidebar has a 6rem minimum to protect controls; labels may still wrap.
- Skill resolution: user-specified DJ frontend skill, professional audio reference, visual composition, and frontend engineering skills read directly; no subagents. No audio or commits.
