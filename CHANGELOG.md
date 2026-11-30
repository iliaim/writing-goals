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

- A shared target-bound state resolver and explicit legacy import command. New contracts, plans, and
  review artifacts live under private per-user state outside project checkouts; import verifies and
  atomically publishes a copy while preserving the original.
- `/track-work` guidance for reusing or creating shared GitHub issue records without making issue
  state the authority for exact plans or protected lifecycle state.
- Materially ambiguous native goals now require a plain-English understanding check before the goal
  is set; clear user intent proceeds without redundant confirmation. Research-design contracts now
  include a claim-evidence ledger with explicit support states.
- Native-goal quality fixtures covering measurable outcomes, research evidence, clear intent,
  generic requests, ambiguity, weak proxies, boundary expansion, blind retries, and blocked or
  budget stops. Each fixture is bound to its exact prompt and expected-property payload by a
  SHA-256 digest, so accidental vector edits fail deterministically before scoring.
- Product version and source-revision metadata in portable bundles and installed copies, plus
  explicit offline status and upstream update checks.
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

- Resolve relative `CODEX_HOME` from the caller directory for both install and refresh. Reject
  incomplete or changed bundles and retain recovery files when installation rollback is incomplete.
- Ship the full-plan linter with both skills and allow external plan files with an explicit target
  checkout. Planning artifact writers now report failed output writes.
- Validate dependency cycles without repeatedly walking shared prerequisites. Give contributors
  the same ShellCheck command used by CI and avoid duplicate branch-push runs for pull requests.

- Installed the bundled Claude role definitions at their documented user-level agent location and
  included them in explicit refresh backups; full-tier Claude roles are available after installing
  the skill bundle.
- Rejected non-canonical write paths and maker/oracle ancestor overlaps in protected-plan linting.
- Applied the documented `shasum`/`sha256sum` portability fallback consistently across shipped
  hashing paths.
- Clarified that command-manifest preflight is advisory unless the host derives and binds it to the
  frozen plan, and documented the macOS-only Codex continuation boundary.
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
- Made incomplete base or current dependency graphs force full plan review, prevented full-review
  reports from claiming reused nodes, and bound scoped receipt base/scope fields to their impact report.
- Added passing and failing scoped review receipts as evidence-only records, with explicit tests for
  stale or tampered revision, scope, impact, and manifest bindings.
- Rejected dot-component state roots that could resolve into a checkout, and serialized state-root
  initialization with legacy import so concurrent initialization cannot redirect an imported tree;
  migration now detects late destination creation, avoids false success, and restores staging when
  it can identify the exact imported copy without disturbing concurrent state.

### Changed

- CI now runs on Ubuntu runners only; the macOS matrix entry was removed because macOS runner
  minutes cost about ten times as much. The macOS-only `sandbox-exec` proof runs in local macOS runs.
- Replaced the universal six-part, scenario-matrix goal contract with a concise outcome, useful proof,
  material limits, and completion or human-stop evidence for ordinary interactive work. Supporting
  context and scenario formats are conditional; protected plans remain required for unattended or
  genuinely independent executable multi-slice work.
- Aligned lightweight and full-tier guidance around proportional verification, genuinely independent
  multi-slice work, and only host-enforceable time or cost limits.
- Reorganized the README around user outcomes, first use, proof, scope, and trust boundaries.
- Corrected Codex metadata to avoid Claude-only `/goal` terminology.
- Strengthened documentation contracts for public files, links, and adapter wording.
- Clarified that draft plan revisions review the changed dependency closure, reuse evidence only from
  the immediately preceding reviewed baseline, and fall back to full review when that baseline is
  unproven. Whole-plan mechanical checks run per revision; one final integration challenge precedes
  approval of the exact plan revision. Challenger guidance now requires evidence for material findings,
  treats optional preferences as non-blocking, and allows a pass with no material findings.
