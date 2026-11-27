# Agent Handoff and Scope Policy

## Purpose

Every delegated AudioForge task must carry enough information for an independent reviewer to reproduce the result without trusting an unsupported completion claim. This policy applies to implementation, verification, and documentation agents.

## Orchestration roster

Claude is the orchestration director. The five primary specialist agents are in ChatGPT:

1. **Native macOS frontend** — an architect for Mac applications and an expert at analyzing other Mac applications; this is not an Angular role.
2. **Application backend**.
3. **Audio engine**.
4. **Database**.
5. **Reverse engineering** — a specialist and expert in R-E-A (REA).

No implementation stack or additional specialist charter is implied for the backend, audio engine, or database roles. Every assignment to a specialist remains subject to the handoff and acceptance controls below.

### REA subagents

The REA specialist is the coordinator for four complementary subagents, reconciles their evidence, and reports to Claude:

1. **Subagent 1 — Target reconnaissance and scope/format triage:** identify the authorized target, its observable format, and a bounded investigation scope; flag unknowns before deeper analysis.
2. **Subagent 2 — Static structure, metadata, dependencies, and call/data-flow analysis:** map artifacts and relationships from available static evidence without claiming runtime behavior.
3. **Subagent 3 — Dynamic/runtime behavior analysis:** observe behavior only within the explicit target and scope, and only when dynamic work is explicitly authorized and safe.
4. **Subagent 4 — Evidence correlation and validation:** compare findings, validate support and contradictions, and produce a concise report separating observations, inferences, confidence, and unknowns.

Every subagent receives an explicit target and scope and defaults to read-only. Subagents must never modify original or user artifacts or bypass protections. Dynamic work is only permitted when explicitly authorized and safe. The REA specialist remains accountable for coordination and the reconciled report; subagent findings are evidence, not independent authorization to expand scope.

### On-demand integration and QA verifier

This is a shared verifier Claude can invoke after integrated or cross-block work. It is not another permanent primary agent. Its assignment is to verify contracts and end-to-end behavior across the native macOS frontend, backend, audio engine, and data layer; identify integration gaps and report evidence. It defaults to read-only, makes no edits unless separately authorized, and runs only the scoped acceptance checks from its handoff.

## Single-writer ownership

Each implementation handoff assigns one agent as the sole writer for an exact repository-relative file set. Claude records that file set in the handoff before work begins. No other agent may edit those files or start a concurrent write whose file set overlaps; other agents may review, analyze, and provide evidence only. If an agent discovers that the scope or ownership must change, it must stop before editing and return the request to Claude, who explicitly reassigns the exact file set in an updated handoff. The new ownership takes effect only after reassignment, preventing parallel agents from modifying the same files.

## Required handoff

A handoff is valid only when it names all of the following:

- **Authorized files**: the exact repository-relative files and directories the agent may read or change.
- **Inputs**: issue key, prerequisite evidence, fixtures, configuration, and immutable baseline references.
- **Outputs**: expected files, artifacts, command results, and bounded side effects.
- **Acceptance criteria**: observable conditions that determine pass or failure; acceptance tests are not agent-editable evidence.
- **Resource limits**: maximum files, commands, runtime, and any protected external resources.
- **Independent verification**: a check performed outside the implementation step, with the command and result recorded.

An agent may report a limitation or request a scope decision, but may not silently expand authorized files, rewrite acceptance criteria, or claim completion without the required evidence.

## Acceptance gate

Unsafe or missing proof **must be rejected**. Acceptance requires reproducible evidence for every criterion: exact checks, outputs, failures, and skipped checks. A failed, unavailable, timed-out, or skipped check remains visible and cannot be converted into success by wording alone.

The implementing agent cannot silently change acceptance tests. Any change to an acceptance test, authorized file, input contract, or resource limit is a scope change and requires an explicit new handoff plus independent verification.

## Protected paths

Original audio files, DJ library files, Rekordbox databases, exports, credentials, and personal metadata are outside the authorized repository scope. Agents must not copy, modify, stage, or use them as test fixtures. Synthetic fixtures and repository-local evidence must remain free of personal media paths.

## Evidence record

The closure record must include:

1. Handoff scope and the files actually changed.
2. Inputs and outputs, including exact commands and exit codes.
3. Acceptance criteria and the evidence for each one.
4. Failed, unavailable, timed-out, and skipped checks, if any.
5. Independent verification command, result, and reviewer boundary.
6. Any limitation, unresolved risk, or requested follow-up.

Only after this record is complete may the task be marked accepted.

## Independent acceptance

Independent acceptance is separate from implementation. The reviewer receives the immutable baseline, the frozen authorized-file list, and the acceptance tests before inspecting the result. The reviewer must compare the candidate against that immutable baseline and record a reviewer boundary; a moving worktree or an agent-authored acceptance-test change must not be accepted.

The reviewer must reject a candidate when the implementation changes acceptance tests, omits required evidence, or claims success from a failed, unavailable, timed-out, or skipped check. The reviewer may report the exact limitation, but may not rewrite the acceptance contract to make the candidate pass.
