---
okf_version: "0.2"
---

# writing-goals — as-built record

This file records the implemented design as of 2026-11-09. It is a decision and compatibility
record, not a promise of future work and not a replacement for the executable contracts in
`tests/`.

## Intent

The repository supplies one platform-neutral method for writing bounded, verifiable goals, plus
small Claude Code and Codex adapters. It deliberately improves verification and resumability
without becoming an orchestration framework.

The ordinary interactive flow is:

1. triage whether a goal is useful;
2. investigate the real repository and classify MUST-ASK versus derivable facts;
3. author a concise outcome with useful proof, material limits, and a completion or human-stop
   condition;
4. verify proportionately and record the observed result.

Use the full protected-plan workflow only for unattended execution or genuinely independent
executable slices. It retains deterministic lifecycle gates, approval, protected state, and fresh
verification.

`shared/method.md` owns that policy. Platform adapters own only invocation, trust, and hook
mechanics.

## As-built decisions

- Native Codex and Claude goals use a concise lightweight contract for ordinary interactive work:
  outcome, useful proof, material limits, completion and stop, relevant context, and observed result.
  Scenario formats and planning details are included only when they clarify distinct acceptance
  conditions, risk, review, or resumption. Full protected plans remain limited to unattended work or
  genuinely independent executable slices.
- Goal authoring resolves material ambiguity in plain English before a goal is set, but does not
  re-ask when user intent and the investigated repository context already make the contract clear.
  Static contract checks and protected quality fixtures cover the prompt shape; live model behavior
  remains observational evidence rather than deterministic proof.
- External state roots reject `.` and `..` components in absolute `XDG_STATE_HOME` values. Root
  initialization and explicit legacy import acquire a shared per-target lock before creating the
  target store. Imports may replace an empty initialized root under that lock, and restore staged
  data when a destination appears during publication and the exact imported copy can be identified
  without disturbing concurrent state.

| Decision | Implemented choice | Reason |
|---|---|---|
| Source layout | Canonical `shared/` method with thin adapters | Avoids divergent Claude/Codex policy |
| Installation | Deterministic, symlink-free bundles installed as local copies; explicit refresh backs up only replaced targets | Keeps installed skills independent of the source checkout while making routine updates recoverable |
| Goal artifacts | Target-bound private store under absolute `XDG_STATE_HOME` without dot components or `$HOME/.local/state`; explicit verified import for legacy `.writing-goals/`, serialized with root initialization | Keeps project folders free of new private state while separating worktrees and requiring explicit recovery after target or state-home changes |
| Shared tracking | Reuse/create issues through `/track-work` when user or repository policy needs shared tracking; issues do not own exact plan revisions or protected lifecycle state | Avoids a second issue workflow and prevents duplicated or divergent plan authority |
| Collision handling | Refuse non-identical occupied targets; no force-overwrite mode | Preserves user-owned skill content |
| Verification | Trusted command Stop hook with explicit cap and surface | Gives the maker an independent, bounded checker |
| Gate state | Session-keyed, mode-0600 state and failure log | Avoids model-facing command output and cross-session counters |
| Surface protection | Read-only-to-maker surface before work, then a session-keyed digest | A first untrusted digest or writable state is not protection |
| Retry outcome | `decision:block` below the configured cap | Requests another bounded iteration |
| Terminal outcome | `continue:false` with a needs-human reason | Stops invalid, corrupt, or exhausted loops |
| Safety policy | Deny-list as defense in depth inside an OS sandbox | Shell matching cannot provide containment |
| Chaining | Protected host-owned sequential workflow | Checkpointed slices continue only in frozen order |
| Dependencies | Bash, `jq`, and a SHA-256 utility | Keeps the implementation portable and auditable |
| Public documentation | Outcome-led README with focused quick-start, example, and security guides | Gives users a first result without duplicating canonical policy |
| Goal contract | Ordinary interactive contracts record the outcome, useful proof, material limits, and completion or human-stop evidence; supporting context and checkpoints are conditional | Keeps the normal contract concise while preserving protected controls for the full tier |
| Maintainer evaluation | Unshipped profile-driven benchmark harness with a Codex adapter | Enables repeatable local comparisons without making the plugin an orchestration runtime |
| License | MIT, copyright 2026 iliaim | Enables broad reuse with a short, standard notice obligation |
| Community health | Repository-specific security, support, conduct, contribution, issue, and PR policies | Makes reporting and review expectations explicit |

## Compatibility matrix

| Surface | Claude Code | Codex | Repository contract |
|---|---|---|---|
| Skill invocation | `/writing-goals` | `$writing-goals`, `/skills`, or description match | Adapter-specific |
| Install target | `~/.claude/skills/writing-goals` | `${CODEX_HOME:-$HOME/.codex}/skills/writing-goals` | Bundle-local `install.sh all` preflights both and compensates handled failures |
| Installed shape | Symlink-free skill copy plus namespaced role files in `~/.claude/agents/` | Symlink-free copy tree plus namespaced role files | Re-running an identical bundle layout is idempotent; unrelated agents are preserved |
| Project hook file | `.claude/settings.json` | `.codex/hooks.json` or platform-supported config | User reviews and trusts hook source |
| Repository root | `CLAUDE_PROJECT_DIR` | Hook input `cwd` | Missing or invalid root fails closed |
| Retry signal | `{"decision":"block","reason":"..."}` | Same | Clean exit with no JSON is green |
| Terminal signal | `{"continue":false,"stopReason":"..."}` | Same | Configuration/state/cap failures need human |
| Pre-use matching | Platform command-hook coverage | `Bash`, `apply_patch`, MCP, and most local tools; documented exceptions | `deny-list.sh` handles its supported shell input |
| Platform bound | Default eight consecutive no-progress Stop blocks | No repository-assumed implicit bound | Set explicit `GOAL_GATE_CAP`; keep Claude limits compatible |

The adapters cite the current official platform documentation for facts that can change. The
portable contract suite verifies repository behavior; it does not claim compatibility with every
past or future platform release.

## Delivered architecture

```text
shared/method.md
  ├── investigate.md
  ├── author-goal.md
  ├── gates.md
  ├── chaining.md
  ├── autonomy.md
  └── modes.md

claude/SKILL.md ── loads canonical method + Claude mechanics
codex/SKILL.md  ── loads canonical method + Codex mechanics
assets/         ── gate adapters, deny-list, goal template, external state resolver/importer
tests/          ── portable installer, gate, deny-list, and documentation contracts
docs/           ── public quick start, checked examples, and threat-model summary
.github/        ── CI, structured issue forms, and pull-request evidence template
```

The shared method contains no platform commands or lifecycle quirks. The adapters do not restate
the method. Gate implementations remain separate because their repository-root inputs and
platform constraints differ.

## Audit remediation history

- Added a dependency-free Bash contract harness covering installer, gates, deny-list, and docs.
- Made installation preflighted, idempotent only for the canonical layout, and non-destructive by
  default.
- Made gate configuration explicit; bounded and validated counter state; protected state writes;
  persisted failure output; and failed closed on configuration, state, hashing, and surface errors.
- Expanded the deny-list's ordinary-footgun parsing while keeping it explicitly best effort.
- Established `shared/method.md` as the policy source and reconciled both platform adapters.
- Added operational documentation and lightweight macOS/Linux CI.
- Reworked the public front page around outcomes, proof, first use, scope, and safety boundaries.
- Added an MIT license and actionable security, support, conduct, contribution, issue, and pull
  request policies.
- Added focused public guides while keeping `shared/method.md` and its linked references canonical.
- Reconciled the agent-facing goal contract across the shared method, authoring template, native
  adapters, public examples, and documentation tests; native Codex `/goal` is conditional on
  active-surface availability and remains separate from protected lifecycle authority.
- Added conservative incremental-review evidence: explicit manifest impact classification, argv-only
  command preflight, and scoped receipts that preserve unaffected evidence while escalating global
  or ambiguous changes to the existing protected exact-plan gate.
- Tightened incremental review so incomplete dependency graphs force full review, full-review reports
  claim no reused nodes, and scoped pass/fail receipts bind the base, scope, impact, and plan digests.
  Draft revisions reuse evidence only from the immediately preceding reviewed baseline; unknown
  provenance escalates to full review. One final integration challenge covers the current full plan
  before exact-revision approval, while challenger guidance requires evidence for material findings
  and permits a pass with no material findings.

Git history and tracked tests are the durable evidence for this work. Temporary task reports and
local audit workspaces are intentionally ignored and are not evidence artifacts.

- Bundle installation checks the manifest inventory and checksums before changing targets. Failed
  rollback preserves recovery copies and reports their paths. Refresh and install use the caller's
  working directory to resolve a relative `CODEX_HOME`.
- Both installed skills include the structural plan linter. External navigation indices supply
  `--repo` so repository-relative ownership checks use the consuming checkout.

## Boundaries and residual risk

- The host-owned workflow is the only v1 continuation path; no separate scheduler or tracker
  integration is part of the product.
- The hooks do not contain a hostile or prompt-injected process. OS isolation and restricted
  credentials remain mandatory for unattended execution.
- `GATE_CMD` is trusted shell code and must never be populated from untrusted text.
- `GATE_SURFACE` uses ordinary shell word splitting and glob expansion; whitespace in filenames
  is unsupported.
- A surface digest is meaningful only after a trusted baseline. The supported setup makes the
  surface read-only before maker work; ordinary manual or pre-session priming is not reliable
  because state is session-keyed. Sandbox permissions must protect both surface and gate state.
- Platform hook contracts can change. Update the adapter, its official source link, and contract
  tests together.
- The shipped Codex protected foreground continuation currently requires macOS `sandbox-exec`;
  Linux hosts need an independently verified supervisor and OS sandbox for that workflow.
- The command preflight helper validates an argv manifest but does not compare it to a frozen plan.
  A host must derive and bind that manifest before treating preflight as a hard gate.
- Native goal commands and availability can change. Treat them as optional adapter capabilities;
  re-check the official source and preserve the custom protected workflow as the fallback and
  lifecycle authority.
- The benchmark harness is maintainer tooling, not an installed plugin feature or a containment
  boundary. It supports Codex only until another host adapter and its deterministic contracts are
  added.

## Verification and change policy

The acceptance command is:

```bash
bash tests/run.sh
```

CI runs it on Ubuntu for pull requests and pushes to `main`, because macOS runner minutes cost about ten times as much. The
macOS-only `sandbox-exec` host-isolation proof therefore runs only in local macOS runs. CI also
runs the same ShellCheck command documented in [CONTRIBUTING.md](CONTRIBUTING.md). Changes to a public environment variable, hook
JSON contract, install target, goal schema, or trust model require corresponding tests and an
update to this record.
