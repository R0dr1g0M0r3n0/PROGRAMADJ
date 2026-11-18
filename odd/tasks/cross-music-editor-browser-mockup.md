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

## Constraints
- This is a review prototype, not approval of final design or app architecture.
- Do not modify the native app, Jira, remote repositories, or audio-processing code.
- No dependencies, external assets, network calls, or user data.
- Preserve existing untracked `.atl/` content.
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

## Checks
- RED: run `node --test prototypes/ui-shell/*.test.mjs` before UI implementation and record the failing assertion.
- GREEN/REFACTOR: run the same command after implementation and refactor.
- Parent spot-checks the final UI test command and opens the prototype in a local browser for visual inspection.

## Progress
- [x] UI-1: Finished the six interactive workspaces, dark waveform-first styling, continuous pencil strokes with undo, and offline preview instructions.
- [x] UI-2: Inspected the DJ Preparation, Warp, and Sample Repair layouts in Chromium and smoke-tested all six workspaces.
- [x] UI-3: Apply the user's Helium-inspired visual language consistently to the library/listening experience and all editing workspaces; preserve audio-specific hierarchy and dark mode.
- [x] UI-4: Reopened after the user's feedback and redesigned the Library/listening composition to be visibly distinct; retained specialist workflows and captured same-viewport before/after evidence.

## Verification evidence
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

## Next step
Collect the user's visual feedback before deciding on native integration. The mockup does not play or process audio.
