from pathlib import Path
import unittest


ROOT = Path(__file__).resolve().parents[2]
POLICY_PATH = ROOT / "docs" / "agent-handoff-policy.md"


class AgentHandoffPolicyTests(unittest.TestCase):
    def test_rea_specialist_defines_four_distinct_subagent_roles_and_guardrails(self):
        policy = POLICY_PATH.read_text(encoding="utf-8")
        rea_section = policy.split("### REA subagents", maxsplit=1)
        self.assertEqual(len(rea_section), 2, "REA specialist must define its subagent model")
        rea_section = rea_section[1].split("\n## ", maxsplit=1)[0]

        roles = (
            "Target reconnaissance and scope/format triage",
            "Static structure, metadata, dependencies, and call/data-flow analysis",
            "Dynamic/runtime behavior analysis",
            "Evidence correlation and validation",
        )
        for role in roles:
            with self.subTest(role=role):
                self.assertIn(role.lower(), rea_section.lower())
        self.assertEqual(rea_section.lower().count("**subagent"), 4)

        guardrails = (
            "explicit target and scope",
            "read-only",
            "never modify original or user artifacts",
            "dynamic work is only permitted when explicitly authorized and safe",
            "observations, inferences, confidence, and unknowns",
            "coordinator",
            "reports to claude",
        )
        for guardrail in guardrails:
            with self.subTest(guardrail=guardrail):
                self.assertIn(guardrail.lower(), rea_section.lower())

    def test_policy_declares_requested_orchestration_roster(self):
        policy = POLICY_PATH.read_text(encoding="utf-8")
        required_roster_details = (
            "Claude",
            "orchestration director",
            "ChatGPT",
            "native macOS frontend",
            "application backend",
            "audio engine",
            "database",
            "reverse engineering",
            "REA",
            "Mac applications",
        )
        for detail in required_roster_details:
            self.assertIn(detail.lower(), policy.lower())

        self.assertIn("not an Angular role", policy)
        self.assertIn("R-E-A", policy)

    def test_policy_defines_on_demand_cross_cutting_integration_qa_agent(self):
        policy = POLICY_PATH.read_text(encoding="utf-8").lower()
        required_details = (
            "on-demand integration and qa verifier",
            "not another permanent primary agent",
            "claude can invoke",
            "integrated or cross-block work",
            "contracts and end-to-end behavior",
            "native macos frontend",
            "backend",
            "audio engine",
            "data layer",
            "identify integration gaps",
            "report evidence",
            "defaults to read-only",
            "unless separately authorized",
            "scoped acceptance checks from its handoff",
        )
        for detail in required_details:
            with self.subTest(detail=detail):
                self.assertIn(detail, policy)

    def test_policy_enforces_single_writer_ownership_per_file_set(self):
        policy = POLICY_PATH.read_text(encoding="utf-8").lower()
        ownership_section = policy.split("## single-writer ownership", maxsplit=1)
        self.assertEqual(len(ownership_section), 2, "policy must define shared file ownership")
        ownership_section = ownership_section[1].split("\n## ", maxsplit=1)[0]

        required_controls = (
            "exact repository-relative file set",
            "one agent",
            "modify",
            "file set overlaps",
            "concurrent write",
            "review, analyze, and provide evidence only",
            "claude",
            "reassign",
            "before editing",
        )
        for control in required_controls:
            with self.subTest(control=control):
                self.assertIn(control, ownership_section)

    def test_policy_declares_required_handoff_controls(self):
        policy = POLICY_PATH.read_text(encoding="utf-8")
        required_sections = (
            "## Required handoff",
            "## Acceptance gate",
            "## Protected paths",
            "## Evidence record",
            "## Independent acceptance",
        )
        for section in required_sections:
            self.assertIn(section, policy)

        required_controls = (
            "authorized files",
            "inputs",
            "outputs",
            "acceptance criteria",
            "independent verification",
            "acceptance tests",
            "audio",
            "DJ library",
            "skipped checks",
            "immutable baseline",
            "reviewer boundary",
            "separate from implementation",
        )
        normalized = policy.lower()
        for control in required_controls:
            self.assertIn(control.lower(), normalized)

    def test_policy_blocks_acceptance_without_reproducible_proof(self):
        policy = POLICY_PATH.read_text(encoding="utf-8").lower()
        self.assertIn("unsafe or missing proof", policy)
        self.assertIn("must be rejected", policy)
        self.assertIn("cannot silently change", policy)

    def test_policy_requires_independent_acceptance_against_frozen_scope(self):
        policy = POLICY_PATH.read_text(encoding="utf-8").lower()
        self.assertIn("immutable baseline", policy)
        self.assertIn("reviewer boundary", policy)
        self.assertIn("separate from implementation", policy)
        self.assertIn("must not be accepted", policy)


if __name__ == "__main__":
    unittest.main()
