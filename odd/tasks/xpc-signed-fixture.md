# Signed XPC fixture identity

## Objective
Restore the signed local AgentControl XPC integration test without weakening identity checks or affecting production services.

## Scope and constraints
Keep test-only identity aligned with the actual app identity. Preserve existing dirty work, user audio, credentials and production launchd jobs. Use the user's authorized Apple Development Personal Team locally; no provisioning updates or network. Test-specific jobs may be created and must be cleaned up. No private key export.

## Tasks
- [ ] XPC-01 Correct the test fixture signed identity, add a regression check, and validate the signed XPC round trip with focused tests. Route: delegated direct; CMake, test assertions and signed integration verification require coordinated work. Strict TDD: enabled by session instruction; runner signed `AudioForgeAgentControlLaunchConfigurationTests` CTest. Record RED and GREEN, cleanup and non-applicable checks.

## Acceptance
Signed fixture retains the same strict same-team and app-identifier peer checks; local test passes and leaves no test job. Existing unrelated work stays untouched. RDD off. Delivery feature-branch-chain; forecast below 400 lines.

## Verification evidence
- Correct signed bundle identifier `com.audioforge.studio` is already in HEAD CMake. An earlier diagnosis mistook a different standalone artifact for the bundled fixture; no production identity change was required.
- Added regression against the actual signed identifier using Security.framework. RED observed for mismatched fixture; signed XPC CTest passed 1/1 and independent parent rerun passed 1/1. Same-team and Apple-anchor production checks remain unchanged. Full unsigned build passed; SourceCheck CTest passed. Before/after test-specific launchd job lists matched.
- RDD disabled/unmanaged. Rollback boundary: only the new signed-identifier assertion in `Tests/AgentControlStatusRelay/agent_control_launch_configuration_test.swift`. Runtime verification: signed XPC CTest exercises launchd, fixture, authenticated connection, status reply and cleanup. No push or PR.
