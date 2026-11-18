# Cross Music Editor Browser Mockup

## Objective
Give the user a navigable visual prototype of the proposed Cross Music Editor interface in a local browser, for design feedback before accepting the UI roadmap.

## Problem and motivation
Text descriptions and static concepts are insufficient for the user to judge screen hierarchy and workflow. They asked to see how the mockup would actually look.

## Scope
- Build an isolated, local-only browser prototype with the established dark visual direction and Cross Music Editor name.
- Show six proposed workspaces: Library, DJ Preparation, Restoration, Warp, Sample Repair, and Analysis.
- Include representative workflow layouts: multicolor waveform/cues/grid/phrases for DJ Preparation, single Arrangement/Clip Detail Warp view, and extreme-zoom sample pencil editing.
- Make navigation and key controls interactive enough to preview the modes.
- Use synthetic/demo content only; make no audio-engine claims.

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

## Acceptance criteria
- Local browser renders a polished dark Cross Music Editor shell.
- User can switch among six named workspace screens and see a distinct representative view for each.
- DJ Preparation has clearly differentiated waveform colors and cue/grid/phrase markers.
- Warp is focused on Arrangement/Clip Detail rather than Session View.
- Sample Repair shows a highly zoomed waveform with sample-level pencil editing affordance.
- Keyboard focus and semantic controls are usable; layouts adapt to a typical laptop viewport.
- Tests pass; mockup remains isolated from the native application.

## Checks
- RED: run `node --test prototypes/ui-shell/*.test.mjs` before UI implementation and record the failing assertion.
- GREEN/REFACTOR: run the same command after implementation and refactor.
- Parent spot-checks the final UI test command and opens the prototype in a local browser for visual inspection.

## Progress
- [x] UI-1: Finished the six interactive workspaces, dark waveform-first styling, continuous pencil strokes with undo, and offline preview instructions.
- [x] UI-2: Inspected the DJ Preparation, Warp, and Sample Repair layouts in Chromium and smoke-tested all six workspaces.

## Verification evidence
- Recovery baseline: the previous writer left four uncommitted prototype files. Chromium loaded `DJ Preparation` directly from `file://`, but reported the linked stylesheet missing.
- Delegated TDD with `node --test prototypes/ui-shell/*.test.mjs`: recovery baseline 8 passed / 0 failed; RED 8 passed / 3 failed; GREEN 11 passed / 0 failed; REFACTOR 11 passed / 0 failed. RED assertions: `Expected the linked studio.css to exist beside index.html`, `Expected a stroke operation that fills gaps between pointer events`, and `Expected a reversible pencil stroke operation`.
- Parent-observed RED, before styling: `node --test prototypes/ui-shell/*.test.mjs` exited 1 (11 tests: 10 passed, 1 failed). Assertion: `Expected the linked studio.css to exist beside index.html`.
- Parent spot check: `node --test prototypes/ui-shell/*.test.mjs` exited 0 (11 passed, 0 failed, 0 skipped). Chromium `file://` smoke passed: six workspaces, keyboard navigation and heading focus, DJ grid/zoom/cue/transport, Library search, Restoration review, Warp nudge/reset, Sample Repair keyboard/pointer/undo, and Analysis version switching. No horizontal page overflow at 320, 768, 1024, or 1440 px; no console/page errors or external requests. No manual screen reader or cross-browser check performed.
- Independent read-only verification: the same Node suite exited 0 (11 passed, 0 failed, 0 skipped); verified the adjacent assets and the pencil stroke/undo wiring. No blockers. Skill resolution: `paths-injected` for both delegated roles.
- RDD was off (global); read-only assessment reported high/unassessable because the worktree contained undeclared untracked paths. No native review was started.
- Work-unit locator: `feat(ui): complete Cross Music Editor browser mockup` on `feature/cross-music-editor-browser-mockup`. Resolve the containing commit with `git log -1 --format=%H -- odd/tasks/cross-music-editor-browser-mockup.md`. Rollback boundary: `prototypes/ui-shell/**` and this task record.

## Next step
Open `prototypes/ui-shell/index.html` in a local browser and review the workflow before deciding whether to proceed with native integration. The mockup does not play or process audio.
