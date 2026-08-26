---
okf_version: "0.2"
---

# Changelog

All notable public changes to this project are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/). Product versioning
begins at `0.1.0`; `okf_version` remains a separate document-format version. Future tagged releases
will follow Semantic Versioning once the public compatibility surface is declared.

## [Unreleased]

### Added

- A six-part native-goal contract for Codex: separately testable Outcome, Verification surface,
  Constraints, Boundaries, Iteration policy, and Blocked stop condition, each with independent
  Given/When/Then criteria plus separate positive, negative, and edge scenarios. The contract
  defaults resources to the local repository, records evidence-led next actions, treats an enforced
  budget stop as incomplete, and requires a complete blocked handoff.
- Materially ambiguous native goals now require a plain-English understanding check before the goal
  is set; clear user intent proceeds without redundant confirmation. Research-design contracts now
  include a claim-evidence ledger with explicit support states.
- Native-goal quality fixtures covering measurable outcomes, research evidence, clear intent,
  generic requests, ambiguity, weak proxies, boundary expansion, blind retries, and blocked or
  budget stops. Each fixture is bound to its exact prompt and expected-property payload by a
  SHA-256 digest, so accidental vector edits fail deterministically before scoring.
- Product version and source-revision metadata in portable bundles and installed copies, plus
  explicit offline status and upstream update checks.
- Native-goal completion-contract formats for Codex and Claude Code with bounded scope,
  cumulative Given/When/Then criteria, exact automated evidence, and explicit manual proof where
  automation is insufficient. A single optional `Details` pointer aids navigation but never
  substitutes for parent-level acceptance or lifecycle authority.
- A protected, foreground Codex continuation controller with exact-session resume, pinned trusted
  tools, sandbox isolation, durable chained receipts, a single-flight lease, and an enforceable
  no-progress stop.
- A separately pinned, trusted core-state advance helper that validates a staged monotonic cursor
  before atomically making it live; a resumed Codex child cannot write protected authority.
- A local, profile-driven Codex benchmark harness with retained worktrees, ephemeral credential homes,
  JSON evidence, and scenario evaluators.
- Explicit local plugin refresh with source verification and timestamped backups.
- Public quick-start, worked-example, and security-model guides.
- MIT license and community policies for security, support, conduct, and contributions.
- Structured issue forms and a pull request evidence template.
- GitHub-native workflow diagram and public support matrix.
- Private vulnerability reporting and discoverable repository description and topics.
- Documentation contract binding the installer selections advertised in the README and the quick
  start to the selections `install.sh` actually accepts, checked in both directions so neither a
  stale duplicated command nor an undocumented new selection can merge.
- Documentation contract for the local refresh path, binding the selection the docs advertise to the
  selections `scripts/refresh-local.sh` accepts, and binding the documented explicit-flag safety to
  the script that enforces it.

### Fixed

- Bound both Stop-hook gates to a strict protected preflight receipt, rejecting caller-supplied,
  malformed, missing, and stale verification surfaces before acceptance commands run.
- Tightened full-plan linting so evidence commands, dependencies, alternative decisions, task-class
  routes, and maker/oracle path ownership are validated at their structural boundaries.
- Restored public guidance that a README restructure had silently dropped: independent confirmation,
  production changes, explicit authorization, and the coordination-versus-value test for skipping a
  goal.
- Corrected the gate section, which claimed three exhaustive Stop-hook outcomes and attributed a JSON
  payload to a path that emits none, and the installer note, which limited the compensated-rollback
  caveat to `all` when it applies to every selection.
- Raised badge and workflow-diagram contrast to WCAG 2.2 AA and gave the diagram an accessible name.

### Changed

- Aligned the Codex and Claude native-goal adapters on the same six independently evaluated
  sections. Successful completion now requires the Outcome, Verification surface, Constraints,
  Boundaries, and Iteration-policy evidence; a Blocked stop condition is explicitly a mutually
  exclusive non-success handoff. Public worked examples follow the same complete contract.
- Aligned lightweight and full-tier guidance around proportional verification, genuinely independent
  multi-slice work, and only host-enforceable time or cost limits.
- Reorganized the README around user outcomes, first use, proof, scope, and trust boundaries.
- Corrected Codex metadata to avoid Claude-only `/goal` terminology.
- Strengthened documentation contracts for public files, links, and adapter wording.
