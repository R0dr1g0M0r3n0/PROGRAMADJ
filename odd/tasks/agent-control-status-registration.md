# Agent Control Status Registration

## Objective
Publish the app's status-only Agent Control endpoint from the shared Source Check state owner, using the app lifecycle and the listener endpoint's required XPC interface configuration.

## Scope and constraints
- Authorized paths: `AgentControl/`, `App/AudioForgeApp.swift`, `Tests/AgentControlStatusRelay/`, `CMakeLists.txt`, and this task record.
- Keep the endpoint read-only and status-only; do not introduce playback, media, or window dependencies.
- Do not claim signed launchd lifecycle or five-case lifecycle coverage based on stubbed `launchctl` tests.
- Strict TDD is enabled by the user: observe RED, then GREEN, then REFACTOR.
- Route: delegated direct, single writer; no child agents per explicit user instruction.

## Acceptance criteria
- `AudioForgeApp` retains and starts `AgentControlStatusRegistration` with a dispatcher backed by the same `SourceCheckStateOwner` used by the UI.
- App-level owner starts registration once and stops it when the app-owned lifecycle object is released; individual window events do not control the endpoint.
- The registration client interface allows `NSXPCListenerEndpoint` for `registerAppEndpoint:withReply:`.
- Focused tests cover construction, exact request forwarding to the dispatcher, and the configured XPC argument class.
- Focused app/test build, CTest, and `git diff --check` results are recorded accurately.

## Tasks
- [x] AC-SR.1 Add a multi-window ownership regression and observe RED because the app-lifecycle owner type does not yet exist.
- [x] AC-SR.2 Keep one registration/dispatcher backed by the shared Source Check owner; remove per-window start/stop hooks and retain registration in app-owned state.
- [x] AC-SR.3 Refactor the lifecycle holder and timeout assertion; focused builds, direct test, CTest, and whitespace check passed.
- [x] AC-SR.4 Commit only authorized scoped changes with a Conventional Commit; preserve all unrelated worktree changes.

## Verification
- Configure/build the existing CMake tree for the `AudioForge` app and `AudioForgeAgentControlLaunchConfigurationTests` targets.
- Run `ctest --test-dir build --output-on-failure`.
- Run `git diff --check` and inspect staged paths before commit.

## Implementation and verification (2026-11-24)
- RED — `cmake --build build --config Debug --target AudioForgeAgentControlLaunchConfigurationTests` exited 65. The new lifetime regression failed to compile because `AgentControlStatusRegistering` / `AgentControlStatusRegistrationOwner` did not exist yet.
- GREEN — added the registration protocol and app-lifecycle owner; the focused test target built successfully. Its first direct execution reached the new ownership checks, then exposed an existing incorrect test expectation that `media.authorize_folder` used a 2-second timeout (the implementation intentionally assigns it 120 seconds).
- REFACTOR — changed that test to assert the 2-second timeout for the status request itself. `cmake --build build --config Debug --target AudioForgeAgentControlLaunchConfigurationTests` exited 0; `./build/Debug/AudioForgeAgentControlLaunchConfigurationTests` exited 0 (`configuration and in-process checks passed; launchctl invocation was stubbed`).
- Final app build: `cmake --build build --config Debug --target AudioForge` exited 0.
- Final CTest: `ctest --test-dir build -C Debug --output-on-failure` exited 0 (9/9 passed).
- Final whitespace validation: `git diff --check` — exit 0.
- Coverage boundary: the launchctl invocation remains stubbed. No signed launchd registration or five-case real XPC lifecycle coverage is claimed.
- Implementation: `AudioForgeApp` stores one `AgentControlStatusRegistrationOwner` in app-level `@StateObject`; that owner starts registration once and stops it on release. Window appearance/disappearance no longer controls the app-wide endpoint. The registration dispatcher still uses the same `SourceCheckStateOwner` provided to the UI.

## Progress
- Initial evidence: the app target and endpoint/registration sources were already wired, with the dispatcher using the UI's shared state owner and the XPC endpoint argument allowed. Registration start/stop was incorrectly attached to each WindowGroup view; the launchctl test remains stubbed.
- Existing launchctl bootstrap coverage is stubbed and is not evidence of signed launchd lifecycle behavior.
- Final state: focused regression/build, app build, CTest, and diff check all pass. Scoped commit remains pending.

## Final verification rerun (2026-11-24)
- `cmake --build build --config Debug --target AudioForgeAgentControlLaunchConfigurationTests` — exit 0 (`BUILD SUCCEEDED`).
- `./build/Debug/AudioForgeAgentControlLaunchConfigurationTests` — exit 0; output: `configuration and in-process checks passed; launchctl invocation was stubbed`.
- `cmake --build build --config Debug --target AudioForge` — exit 0 (`BUILD SUCCEEDED`).
- `ctest --test-dir build -C Debug --output-on-failure` — exit 0; 9/9 passed.
- `git diff --check` — exit 0.
- `gentle-ai review mode status` — `off (decided by global)`; no native review lifecycle was started and delivery remains unmanaged.
- RED/GREEN/REFACTOR evidence is the sequence above: regression failed before the owner existed; implementation made the app-owned lifecycle possible; refactor corrected the unrelated timeout expectation and all checks passed. The launchctl stub remains the explicit signed-lifecycle blocker.
- Commit: `feat(agent-control): add app-owned status registration`; only the 19 authorized paths were staged and committed. Unrelated prototype/design changes remain unstaged and uncommitted.

## Launchd bootstrap cleanup recovery (2026-11-24)
- Coverage distinction: the earlier direct test result above used a `launchctl` stub and remains historical evidence for the app-registration tests only. The current focused CTest also performs real `/bin/launchctl` bootstrap/print/bootout with UUID-isolated labels; its failure-path helper alone injects a shell `launchctl` to deterministically model failures. This does not cover the separate five-case signed XPC lifecycle.
- RED: focused CTest failed at `failed bootout must preserve the plist and ownership marker for retry`. The fixture allowed bootout attempt 4 to succeed during the first explicit recovery call, so unbootstrap removed owned files before the test asserted they were still available.
- GREEN: retained the second real bootstrap's handle before calling launchctl, and adjusted the failure fixture to fail through bootout attempt 4. The assertions now check the second label and recovery files immediately after automatic cleanup fails, then consume the successful recovery on attempt 5. `cmake --build build --config Debug --target AudioForgeAgentControlLaunchConfigurationTests` succeeded; focused serial CTest passed 1/1.
- Ownership boundary: failed bootout attempts preserve the plist/owner marker; files are removed only after a successful bootout. Deferred cleanup continues through every owned job. UUID isolation and real launchctl calls remain in place.
- Commit: `b0881a3 fix(agent-control): preserve failed launchd cleanup handles`.
