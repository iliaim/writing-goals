---
okf_version: "0.2"
---

# writing-goals

**Give Claude Code and Codex a finish line they can prove.**

[![CI](https://github.com/iliaim/writing-goals/actions/workflows/ci.yml/badge.svg)](https://github.com/iliaim/writing-goals/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-1d4ed8.svg)](LICENSE)
[![Platforms: Claude Code and Codex](https://img.shields.io/badge/platforms-Claude%20Code%20%2B%20Codex-4f46e5.svg)](#platform-support)
[![Bash 3.2+](https://img.shields.io/badge/bash-3.2%2B-555.svg)](#build-and-install)

`writing-goals` turns open-ended agent work into verifiable contracts: a lightweight persisted
contract for normal interactive work, and a protected plan only for unattended or genuinely independent multi-slice
work. The platform-neutral core method currently ships tested Claude Code and Codex adapters.

> [!IMPORTANT]
> **The maker does not certify its own completion.** Every contract records an exact command and
> observed result; full-tier work additionally requires a fresh checker to rerun it.

**New here?** [Install guide](docs/quickstart.md) · [Worked example](#worked-example) ·
[Security model](docs/security-model.md)

## How it works

A lightweight contract for ordinary work; a protected host workflow for unattended or genuinely
independently executable multi-slice work.

```mermaid
flowchart TD
    accTitle: Goal execution loop
    accDescr {
      Resolve the intended outcome and choose the lightest useful assurance.
      Normal interactive work records proof; unattended and independent multi-slice work keeps protected controls.
    }
    A(["User request + session context"]) --> B["Resolve outcome and proof"]
    B --> C{"Choose the lightest useful tier"}

    subgraph lightweight ["NORMAL INTERACTIVE WORK"]
        D["Concise outcome, proof, and material limits"]
        E["Complete work and record observed result"]
        D --> E
    end

    subgraph protected ["UNATTENDED OR INDEPENDENT MULTI-SLICE WORK"]
        F["Approved plan, green preflight, and sandbox"]
        G["Host-owned lifecycle and bounded execution"]
        H{"Fresh acceptance check"}
        F --> G --> H
    end

    C --> D
    C --> F
    E --> I(["Outcome and evidence recorded"])
    H -->|pass| I
    H -->|"red, retry remains"| G
    H -->|"decision or protected gate needed"| J(["Human decision"])

    style lightweight stroke:#6366f1,stroke-width:2px
    style protected stroke:#b45309,stroke-width:2px
    classDef entry fill:#f1f5f9,stroke:#94a3b8,color:#0f172a
    classDef step fill:#eef2ff,stroke:#818cf8,color:#312e81
    classDef check fill:#fef3c7,stroke:#f59e0b,color:#78350f
    classDef done fill:#dcfce7,stroke:#22c55e,color:#14532d
    classDef halt fill:#fee2e2,stroke:#ef4444,color:#7f1d1d
    class A entry
    class B,D,E,F,G step
    class C,H check
    class I done
    class J halt
```

In text: define the outcome and proof, then use the least coordination that protects it. Ordinary
interactive work needs a concise contract and observed verification result. Unattended or genuinely
independent multi-slice work adds explicit approval, preflight, sandboxing, host-owned lifecycle, and
fresh acceptance verification. Report a human decision only for material ambiguity or a protected
gate failure.

When a reviewed plan changes, compare it with the immediately preceding reviewed baseline; if that
baseline cannot be established, use full review. The shipped impact tools preserve unaffected
evidence: presentation-only edits reuse substantive review, a local change reviews its reverse
dependency closure, and global, incomplete, or ambiguous impact falls back to full review. Run cheap
mechanical checks against the whole current plan per revision, then make one final integration
challenge before exact-revision human approval. A scoped record is evidence, never lifecycle
authority.

## Why it exists

Ordinary prompts describe work, but they rarely define a trustworthy end state:

| Ordinary agent task | `writing-goals` contract |
|---|---|
| Completion is subjective | The acceptance command is chosen before implementation |
| The maker can announce that it is done | Exact observed evidence is recorded; full tier reruns it independently |
| Retries can stop early or continue indefinitely | Full-tier hosts enforce an iteration cap; normal work escalates repeated red |
| A green build may be treated as proof of behavior | Verification surfaces are ranked and weak proxies are named |
| A hook may be mistaken for containment | Trust boundaries and OS isolation remain explicit |

## Worked example

A useful goal states the result and the evidence that proves it. Keep it that short when extra
structure would not add clarity:

```text
Outcome: expired sessions are rejected.
Proof: `bash tests/auth/run.sh` exits 0 and reports "ok: expired session rejected".
Constraint: preserve the existing session format and regression tests.
```

[Examples](docs/examples.md) contains complete contracts for work that needs more context.

## Quick start

Build a portable bundle from a source checkout, then run its local copy installer:

```bash
git clone https://github.com/iliaim/writing-goals.git
cd writing-goals

mkdir -p dist
bash scripts/build-bundles.sh dist/writing-goals
bash dist/writing-goals/install.sh codex
# or
bash dist/writing-goals/install.sh claude
```

Then invoke it in either host:

| Host | Invoke |
|---|---|
| Claude Code | `/writing-goals Turn this migration into a bounded, verifiable goal.` |
| Codex | `$writing-goals Turn this migration into a bounded, verifiable goal.` |

The Codex `/skills` picker and description-based invocation are also supported. Start with the
[Quick start](docs/quickstart.md) for installation, updating, uninstalling, and a first real
request.

## When to use it

| Use a goal when | Skip it when |
|---|---|
| Work is multi-turn or will run unattended | A small one-shot edit is one where a goal adds more coordination than value |
| Completion has an observable end state worth enforcing | The desired outcome is still unknown and the work is exploratory |
| A migration, refactor, or feature splits into verifiable slices | There is no meaningful verification surface |
| Another agent or deterministic process must independently confirm the result | An irreversible decision, production change, or external send lacks explicit human authorization |

> [!WARNING]
> This repository is not a sandbox, general scheduler, autonomous DAG runner, or substitute for
> product decisions. Its Codex adapter includes one bounded foreground continuation supervisor for
> an already-approved protected run; it does not install a daemon, cron service, or recovery
> service. That shipped supervisor currently requires macOS `sandbox-exec`; Linux hosts need their
> own verified continuation supervisor and OS sandbox. The host remains responsible for the
> sandbox, protected authority, and restart handling. See the [security model](docs/security-model.md).

## The delivery path

A goal centers on the end result, proof, and material constraints. Leave the implementation approach
open unless order is a real dependency or safety requirement. Use a coordination plan only when it
helps manage dependencies, safety boundaries, integration, or delivery.

Ask for a decision only when outcome, scope, acceptance, ownership, or risk is materially unresolved,
when the user asks for review, or before an irreversible or external action. Clear, already-authorized work can proceed without another plan-approval round trip. Full protected plans retain their explicit approval, preflight, sandbox, host-owned lifecycle, and fresh verification requirements.

[`shared/method.md`](shared/method.md) is the canonical policy. The README and guides summarize
reader journeys and link to it; they do not replace it.

## Execution and state boundaries

Execution follows the canonical [Workflow contract](shared/workflow.md): each protected
checkpoint is verified before checkpoint-then-continue proceeds to the recorded successor.
There is no parallel continuation path.

| Boundary | What is true today |
|---|---|
| Commits | Approved execution may make **automatic local commits** |
| Durability | all v1 state remains local in a private per-user state store outside the checkout; this accepts single-machine risk |
| External actions | One post-G13 human external gate is the sole gate for external push, pull request, merge, release, or deploy; it is not a mid-plan pause |
| Collaboration | Use `/track-work` to reuse or create a GitHub issue when shared tracking is needed or repository policy requires it; issues own shared outcome, ownership, status, and relationships, not protected plan or lifecycle state |

Resolve the target-bound artifact root with the installed `assets/state-path.sh`. An absolute
`XDG_STATE_HOME` with no `.` or `..` path components selects the external writing-goals store;
relative values use `$HOME/.local/state`, and absolute values with dot components fail closed. The store distinguishes
checkout instances and worktrees, incorporates the origin URL when configured, shares state across
symlink aliases, and fails without falling back to project-local writes. A moved checkout, changed
origin URL, or changed home/state root requires an explicit import before resuming an active goal. Existing `.writing-goals/` directories are read-only legacy
input; `state-path.sh migrate` verifies an external copy and preserves its source.

The Goal Ledger domain contains immutable Goal definitions and protected lifecycle records. External
plan and evidence artifacts are untrusted and cannot become lifecycle authority. GitHub issues do not duplicate the detailed plan or act as the lifecycle source of truth.

## Platform support

| Capability | Claude Code | Codex |
|---|---|---|
| Skill invocation | `/writing-goals` | `$writing-goals`, `/skills`, or description match |
| Non-interactive entrypoint | `claude -p` | `codex exec` |
| Project Stop-hook location | `.claude/settings.json` | `.codex/hooks.json` or `.codex/config.toml` |
| Repository root supplied by | `CLAUDE_PROJECT_DIR` | Hook input `cwd` |
| Protected foreground continuation | Not shipped | macOS only (`sandbox-exec`) |
| Shipped adapter | [`claude/SKILL.md`](claude/SKILL.md) | [`codex/SKILL.md`](codex/SKILL.md) |

Platform hook contracts change over time. Adapter-specific claims cite current official
documentation and are covered by repository documentation contracts.

## Build and install

Requirements: Bash 3.2 or newer for the installer, gates, and contract tests; `jq` for either
lifecycle gate; and `shasum` or `sha256sum` for verification-surface hashing. No language package
manager is required.

The bundle builder creates a deterministic, self-contained, symlink-free copy. Build it into an
otherwise absent output directory, then run the installer shipped inside that bundle:

```bash
mkdir -p dist
bash scripts/build-bundles.sh dist/writing-goals
bash dist/writing-goals/install.sh claude
bash dist/writing-goals/install.sh codex
# or preflight and install both transactionally:
bash dist/writing-goals/install.sh all
```

Installation uses compensated rollback, not crash-safe storage: `SIGKILL`, power loss, and
unsupported concurrent changes remain outside the installer contract. This applies to every
selection, not only `all`.

<details>
<summary><b>Install targets, collision rules, update, and local refresh</b></summary>

Claude installs its skill under `~/.claude/skills/writing-goals` and namespaced role files under
`~/.claude/agents/`; Codex installs its skill under `${CODEX_HOME:-$HOME/.codex}/skills/writing-goals`
and role files under `${CODEX_HOME:-$HOME/.codex}/agents/`. A normal install refuses an occupied
target unless it is an identical, symlink-free copy from that bundle; it never provides a
force-overwrite mode. `all` preflights every target before changing any of them and restores prior
states if a handled installation command fails.

For a routine local refresh of both platforms, run:

```bash
git pull --ff-only
bash scripts/refresh-local.sh --install all
```

Check before updating with:

```bash
bash scripts/refresh-local.sh --status
bash scripts/refresh-local.sh --check-updates
```

`--status` is offline and shows the source, installed Claude/Codex version and revision, and
whether each installed role definition matches the checkout.
`--check-updates` explicitly contacts the configured Git upstream and reports whether the source is
behind, ahead, current, or diverged; it never pulls or installs. The update command remains an
explicit human-controlled Git action. The refresh command then runs the
contract suite, builds a new bundle, and saves only the replaced writing-goals targets under
`.archive/writing-goals/` inside this repository before installing. Restart Codex and Claude Code afterward. The
explicit `--install` flag is required; the command never updates in the background or touches
unrelated skills and agents.

</details>

## Deterministic gate

The gate is optional for interactive goal writing and required for every full-tier run. It turns
the acceptance command into a Stop-hook decision with three normal outcomes:

| Gate result | The hook emits | What happens next |
|---|---|---|
| Green | nothing, and exits `0` | The agent may stop; attempt state is cleared |
| Red, below the cap | `{"decision":"block","reason":...}` | One more bounded iteration is requested |
| Red at the cap, or invalid configuration or state | `{"continue":false,"stopReason":...}` | Terminal needs-human outcome |

Before those three, the adapter fails closed on its own preconditions: a missing `jq` or unparseable
hook input exits `2` with a message on standard error and no JSON, because the terminal payload is
itself built with `jq`.

Failing command output is stored in a session-keyed, mode-0600 state log rather than returned to
the model.

Copy the platform script into the target repository, make it executable, and configure all five
inputs in the environment that launches the agent:

```bash
export GATE_CMD='bash tests/run.sh'       # trusted, deterministic, non-mutating
export GOAL_GATE_CAP=6                    # explicit positive base-10 integer
export GATE_SURFACE='tests/*.sh'          # mandatory repo-relative shell glob/list
export GATE_AUTHORITY='/protected/goal-authority'
export GATE_PREFLIGHT_RECORD="$GATE_AUTHORITY/preflight.env"
```

`GATE_CMD` is evaluated as shell code, so it is a trusted configuration boundary, not untrusted
input. `GATE_SURFACE` uses whitespace-separated shell words and cannot represent filenames
containing whitespace. Every expansion must resolve to a regular file.

> [!WARNING]
> A full-tier host establishes and protects the green preflight receipt before maker work. The gate
> requires a mode-0600 `GATE_PREFLIGHT_RECORD` inside `GATE_AUTHORITY`, validates its bound digest,
> and rejects a missing or mismatched surface. The gate never accepts a first post-edit invocation as
> a baseline. Keeping gate state outside the repository is not sufficient by itself; sandbox
> permissions must prevent the maker from altering it.

<details>
<summary><b>Register the Stop hook in Claude Code</b></summary>

```bash
mkdir -p .claude/hooks
cp /path/to/writing-goals/assets/gate.claude.sh .claude/hooks/
chmod +x .claude/hooks/gate.claude.sh
```

Register the project Stop hook in `.claude/settings.json`:

```json
{
  "hooks": {
    "Stop": [{
      "hooks": [{
        "type": "command",
        "command": "$CLAUDE_PROJECT_DIR/.claude/hooks/gate.claude.sh"
      }]
    }]
  }
}
```

Claude normally overrides a Stop hook after eight consecutive blocks without progress, so keep
`GOAL_GATE_CAP <= 8` unless `CLAUDE_CODE_STOP_HOOK_BLOCK_CAP` is deliberately raised to at least
the same value.

</details>

<details>
<summary><b>Register the Stop hook in Codex</b></summary>

```bash
mkdir -p .codex/hooks
cp /path/to/writing-goals/assets/gate.codex.sh .codex/hooks/
chmod +x .codex/hooks/gate.codex.sh
```

Register it with an absolute path in `.codex/hooks.json`, then review and trust the hook:

```json
{
  "hooks": {
    "Stop": [{
      "hooks": [{
        "type": "command",
        "command": "/absolute/path/to/repo/.codex/hooks/gate.codex.sh"
      }]
    }]
  }
}
```

</details>

Read [`shared/gates.md`](shared/gates.md) before using the lifecycle gate.

## Safety boundary

> [!CAUTION]
> The Stop hook and [`assets/deny-list.sh`](assets/deny-list.sh) are defense in depth for a
> cooperative agent's mistakes. They are **not a security boundary** and do not contain a hostile
> or prompt-injected process.

Unattended work requires an OS-level sandbox, least privilege, read-only mounts outside the
workspace, restricted egress, explicit authorized scope (and enforceable limits when available),
protected gate state, and a kill path. See the
[Security model](docs/security-model.md) and [`shared/autonomy.md`](shared/autonomy.md).

## Maintainer benchmark harness

> [!NOTE]
> This section is for maintainers of this repository. The harness under `benchmarks/` is local and
> unshipped; installing an adapter neither installs nor runs it.

<details>
<summary><b>Cohort ledger, execution, and aggregation</b></summary>

The repository includes a local, unshipped benchmark harness under `benchmarks/`. It compares a
frozen scenario across profiles while retaining separate worktrees, temporary homes, JSON event
logs, an immutable run manifest, and an independently executed scenario evaluator. Codex is the
only implemented adapter today; the profile schema separates `host`, `model`, and `workflow` so a
Claude adapter or an alternative workflow can be added without changing scenario or evaluator
contracts.

Before any run, prepare one explicit, tab-separated 12-row cohort ledger outside tracked content
(normally under `.archive/`). It freezes the cohort ID, base commit, profile/prompt/evaluator/adapter
hashes, three scenario IDs, both arms, two repetitions, the interleaved order `1` through `12`, a
per-run timeout from 1 to 3,600 seconds, and one operator-action code: `none`, `operator-aborted`, or
`environment-repaired`. A ledger is deliberately not generated automatically: its purpose is to
make the planned inputs and order reviewable before either arm starts.

Start with a safe dry run against one row in that ledger:

```bash
bash benchmarks/run.sh \
  --ledger .archive/benchmarks/cohort.tsv \
  --profile benchmarks/profiles/codex-control.conf \
  --scenario benchmarks/scenarios/refresh-status \
  --run-id control-smoke \
  --dry-run
```

`--execute` creates a retained local benchmark worktree beneath `.archive/benchmarks/` and invokes
`codex exec` with the profile's declared model. It requires a clean source checkout and stops an
agent that exceeds its ledger timeout; the retained result records a fixed disposition, acceptance,
stage, exit detail, and elapsed milliseconds. Runs are unattended (`approval_policy=never`) but
fixed to Codex's `workspace-write` sandbox: the harness does not expose a bypass or full-access
option. A worktree is not a security boundary, so use an OS-level sandbox for stronger containment.
Credentials are never retained in benchmark evidence; a caller may supply a regular
`WG_CODEX_AUTH_SOURCE` file, which is copied only to an ephemeral Codex home and deleted when the
run ends. Sensitive values from that JSON file are checked against the retained logs and worktree;
any match discards the entire run rather than retaining secret-bearing evidence.

After all 12 declared rows have terminal evidence, aggregate only that exact ledger and run root:

```bash
bash benchmarks/aggregate.sh \
  --ledger .archive/benchmarks/cohort.tsv \
  --run-root .archive/benchmarks
```

Aggregation rejects missing, duplicate, or mismatched evidence rather than guessing from the latest
directory. It reports independently verified acceptance, elapsed time, operator-action code,
paired outcome, and two-repeat consistency. Twelve runs are descriptive feasibility evidence, not
a statistically reliable claim that one workflow is better. The evaluators are separate post-agent
processes, but are not hidden from the candidate; the results are therefore not a protected
held-out evaluation.

The initial cohort uses only deterministic hard gates. A future scenario may add a task-specific
qualitative rubric only after its hard gate passes and a separately approved human calibration; it
cannot turn a failed run into a pass. An invalid pair, non-pass, or discordant paired acceptance is
an RCA trigger: retain one short evidence-linked note in `.archive/`, do not retry or change results
automatically, and seek separate authorization for any one-hypothesis follow-up.

</details>

## Verify this checkout

Run the same portable contract suite used by CI on Ubuntu (it also runs on macOS locally):

```bash
bash tests/run.sh
```

CI also runs ShellCheck on Ubuntu.

## Documentation

| Guide | Read it for |
|---|---|
| [Quick start](docs/quickstart.md) | Install, invoke, update, and remove the source distribution |
| [Examples](docs/examples.md) | Well-formed contracts, anti-patterns, and evidence |
| [Security model](docs/security-model.md) | Threat model, boundaries, and operational controls |
| [Canonical method](shared/method.md) | The platform-neutral contract |
| [Goal authoring](shared/author-goal.md) | Anatomy and templates |
| [Deterministic gates](shared/gates.md) | Lifecycle verification |
| [Goal chaining](shared/chaining.md) | Shallow persisted DAGs |
| [Autonomy policy](shared/autonomy.md) | Action classes and unattended controls |
| [Workflow contract](shared/workflow.md) | Protected sequential activation and continuation |
| [Publication](shared/publication.md) | Local commits and the final external-action boundary |
| [As-built record](PLAN.md) | Architecture, compatibility, and design decisions |

<details>
<summary><b>Repository map</b></summary>

| Path | Purpose |
|---|---|
| [`shared/method.md`](shared/method.md) | Canonical platform-neutral method |
| [`shared/`](shared/) | Focused investigation, authoring, gate, chaining, autonomy, and mode references |
| [`claude/SKILL.md`](claude/SKILL.md) | Claude Code adapter |
| [`codex/SKILL.md`](codex/SKILL.md) | Codex adapter and metadata |
| [`assets/`](assets/) | Gate adapters, pre-use policy, and goal template |
| [`tests/`](tests/) | Portable installer, gate, policy, and documentation contracts |
| [`scripts/build-bundles.sh`](scripts/build-bundles.sh) | Deterministic portable bundle builder |
| [`scripts/refresh-local.sh`](scripts/refresh-local.sh) | Explicit, tested local refresh with backups |
| [`benchmarks/`](benchmarks/) | Maintainer-only reusable, provider-neutral benchmark harness |
| [`install.sh`](install.sh) | Bundle-local copy installer |

</details>

## Project policies

[Contributing](CONTRIBUTING.md) · [Security](SECURITY.md) · [Support](SUPPORT.md) ·
[Code of Conduct](CODE_OF_CONDUCT.md) · [Changelog](CHANGELOG.md) · [MIT License](LICENSE)

Maintained by [iliaim](https://github.com/iliaim). Use the structured
[issue forms](https://github.com/iliaim/writing-goals/issues/new/choose) for public documentation,
compatibility, bug, and feature reports. Follow the [Code of Conduct](CODE_OF_CONDUCT.md) and
GitHub's [private abuse-reporting route](https://docs.github.com/en/communities/maintaining-your-safety-on-github/reporting-abuse-or-spam)
for abusive GitHub content that requires private handling. Report security vulnerabilities through
[GitHub private vulnerability reporting](https://github.com/iliaim/writing-goals/security/advisories/new).
