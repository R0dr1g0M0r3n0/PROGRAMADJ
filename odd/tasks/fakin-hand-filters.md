# Fakin hand status filters

## Objective
Add native hand-shaped status controls above the Fakin table while preserving honest status for actual files.

## Scope and constraints
Use existing single quality filter and search; no fabricated quality verdict. Real files without proven quality appear only in All and Unanalysed. Preserve Spek and user music, prior dirty changes, keyboard/VoiceOver, selection/hover feedback, and native app. Historical mockup maps red to deficient, yellow to review, green to correct, orange to all; this is not proof of reference semantics.

## Tasks
- [ ] HAND-01 Add accessible top-bar hand status filters, All and Unanalysed, tied to the existing quality/search state; cover mapping, selection and real-file invariant in tests. Route delegated direct: SwiftUI plus tests; strict TDD from session; run Debug app/test target and SourceCheck CTest. Estimated <400 lines; feature-branch-chain selected. No remote operations.

## Checks
`cmake --build build --config Debug --target AudioForgeSourceCheckTests AudioForge -j2`; `ctest --test-dir build -C Debug -R '^AudioForgeSourceCheckTests$' --output-on-failure`; `git diff --check`; native visual verification when safe.

## Progress and verification
- Added native hand status filters tied to existing filter state; corrected icons after visual observation: red thumbs-down, yellow pointing, green thumbs-up, orange raised hand. Separate Unanalysed control; real unclassified FLACs never receive invented quality. Corrected header to count visible authorized/demo rows consistently.
- Strict TDD observed missing-contract RED, icon mapping RED and filtered-count RED; Debug app/test builds and SourceCheck CTest passed. Independent code review found real-file invariant holds; earlier pre-existing Spek changes relative to HEAD cannot be attributed to this task, and were not reverted. No manual VoiceOver or keyboard test.
- Native app relaunched: filters appeared; clicking red filtered synthetic rows, then All restored them; corrected distinct icons visually observed. Only synthetic sample filter tested through UI; real verdict is not implemented. User music untouched. Changes remain uncommitted in overlapping dirty files; isolate before commit. No push.
