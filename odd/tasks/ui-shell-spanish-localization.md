# UI Shell Spanish Localization

## Objective
Localize all user-visible menus and labels in `prototypes/ui-shell` to consistent professional Spanish without changing implementation identifiers, internal state values, or supported audio-format/product names.

## Problem and motivation
The UI shell currently mixes English labels with Spanish interface content. The user requested complete Spanish localization across the visible interface, including accessibility names and tooltips.

## Scope and constraints
- Authorized source scope: `prototypes/ui-shell/index.html`, `app.js`, `source-check.react.js`, and `ui-shell.test.mjs`.
- Preserve all existing uncommitted work; do not reset or rewrite unrelated changes.
- Translate menus, tabs, Explorer/Inspector, breadcrumbs, navigation, panel titles, buttons, placeholders, visible messages, and ARIA/title labels.
- Keep WAV, BPM, MP3, FLAC, MIDI, Spek, proper names, CSS/data attributes, internal keys, and logic state values unchanged.
- Strict TDD: add regression assertions first and observe RED before translating; then GREEN.
- Required final checks: `node --test ui-shell.test.mjs` from `prototypes/ui-shell`; `git diff --check` from repository root.
- No commit or push (explicit user constraint).

## TDD configuration
- Mode: strict TDD enabled by current session instructions.
- Source: workspace/session instructions.
- Runner: `node --test ui-shell.test.mjs` in `prototypes/ui-shell`.

## Route
- Task LOC-1: delegated direct implementation. Trigger: understanding and editing four specified files; the test-first implementation is a coordinated change across the listed files. Preserve existing dirty work.

## Acceptance criteria and checklist
- [ ] LOC-1 Add tests asserting Spanish visible UI strings and unchanged protected technical terms/identifiers where appropriate; run targeted test and record RED.
- [ ] LOC-1 Translate all in-scope visible UI copy, including ARIA/title text, without altering internal logic values or protected terms.
- [ ] LOC-1 Run `node --test ui-shell.test.mjs` and `git diff --check`; record exact outcomes and any deliberately retained English.

## Progress and evidence
- Initial worktree contains user changes in `odd/tasks/cross-music-editor-browser-mockup.md`, `prototypes/ui-shell/README.md`, `app.js`, `index.html`, `studio.css`, and untracked prototype/build files; all are preserved and outside the authorized write set unless listed above.
- Previously attempted localization delegation did not inspect or modify source; this task resumes with a fresh delegated writer.

## Next step
Delegate LOC-1 with the exact skill paths, have the agent inspect the four authorized files, establish the test RED before implementation, and report verification evidence. No commit or push.

## Relevant files
- `prototypes/ui-shell/index.html` — primary shell markup and visible labels.
- `prototypes/ui-shell/app.js` — shell interactions and dynamic UI copy.
- `prototypes/ui-shell/source-check.react.js` — React Source Check view and copy.
- `prototypes/ui-shell/ui-shell.test.mjs` — regression tests.
