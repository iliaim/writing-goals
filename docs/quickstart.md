---
okf_version: "0.2"
---

# Quick start

This guide gets the current source distribution installed and produces a first bounded goal
contract. It does not configure unattended execution automatically.

## Choose a platform

| Platform | Invoke | Install target |
|---|---|---|
| Claude Code | `/writing-goals` | `~/.claude/skills/writing-goals` and namespaced role files in `~/.claude/agents/` |
| Codex | `$writing-goals` or `/skills` | `${CODEX_HOME:-$HOME/.codex}/skills/writing-goals` and namespaced role files in `${CODEX_HOME:-$HOME/.codex}/agents/` |

The method is platform-neutral. The ready-to-use adapters in this repository support these two
platforms.

## Install

Requirements:

- Bash 3.2 or newer
- Git, for target-bound state identity
- `jq` when using a lifecycle gate
- `shasum` or `sha256sum` when using verification-surface hashing

Clone the source, build a portable bundle, and install one adapter from that bundle:

```bash
git clone https://github.com/iliaim/writing-goals.git
cd writing-goals

mkdir -p dist
bash scripts/build-bundles.sh dist/writing-goals
bash dist/writing-goals/install.sh codex
# or
bash dist/writing-goals/install.sh claude
```

Use `bash dist/writing-goals/install.sh all` to preflight and install both transactionally. The
bundle and installed targets are real, symlink-free copies, so installation does not depend on the
source checkout remaining available.

The installer refuses an occupied target unless it already contains an identical copy from that
bundle. It has no force-overwrite option: inspect and manually replace only the exact target if an
upgrade must replace user-owned content.

The user-level role files are available across that user's projects. The installer preserves
unrelated agent files. A relative `CODEX_HOME` is resolved from the directory where you run install
or refresh.

## Private goal state

Contracts, full-plan revisions, and review artifacts are stored outside the consuming checkout.
Resolve the path with the installed helper:

```bash
bash "${CODEX_HOME:-$HOME/.codex}/skills/writing-goals/assets/state-path.sh" resolve
# Claude Code:
bash "$HOME/.claude/skills/writing-goals/assets/state-path.sh" resolve
```

An absolute `XDG_STATE_HOME` without dot or dot-dot path components selects the state base;
relative values use `$HOME/.local/state`, and absolute values with dot components are rejected so
the resolved store cannot be redirected into the checkout. Call `ensure` before the first write. It
creates the target-bound root with private permissions. Resolution does not create state, and the
helper never falls back to writing inside the project.

Existing checkout-local `.writing-goals/` data is read-only legacy input. Import it explicitly with
`bash <installed-skill>/assets/state-path.sh migrate` before calling `ensure`; the original stays
in place. An empty external goal root may be replaced while migration holds the shared initialization
lock. For a moved
checkout or a changed `HOME`/`XDG_STATE_HOME`, provide the exact known old state root with
`--source <old-.writing-goals-path>`. An active goal must not resume from a newly empty store.

## Make a first request

In Codex:

```text
$writing-goals Turn the authentication migration into one bounded goal. Investigate this
repository for the exact acceptance command, keep existing CI green, record the observed exit
and pass signal, and escalate if the same check fails twice without progress.
```

In Claude Code:

```text
/writing-goals Turn the authentication migration into one bounded goal. Investigate this
repository for the exact acceptance command, keep existing CI green, record the observed exit
and pass signal, and escalate if the same check fails twice without progress.
```

Keep product scope, irreversible choices, and absolute targets grounded in your instructions; derive
repository paths and commands from investigation.

Clear, already-authorized interactive work can proceed without another approval round trip.
Ask for a decision when a material outcome, scope, acceptance, ownership, or risk is unresolved, when
you ask for review, or before an irreversible or external action.

For unattended execution or genuinely independent executable multi-slice work, use a full protected
plan. The challenger reviews the exact plan revision before the review packet is shown. A missing,
stale, or failed challenge returns the plan for revision.

## Check the result

For multi-turn interactive work, keep the contract concise and include what this request needs:
the outcome, useful proof, material limits, and the evidence that completes the work or requires a
human handoff. Add read-first sources, documentation impact, alternatives, and checkpoints when they
help someone make, review, or resume the work. Record the exact check and observed result when a
relevant check runs; explain when it cannot run. Given/When/Then and positive, negative, or edge
scenarios are optional formats for distinct acceptance conditions or risks, not required fields for
every goal. A direct one-shot edit that needs no coordination does not need a persisted contract.

Use the full protected plan only for unattended execution or genuinely independent executable
multi-slice work. Its approval, challenge, preflight, and host-control requirements remain in force.
For a full-plan review packet, use the installed `assets/render-planning-receipt.sh` to record the
separate challenger result, then run `assets/validate-review-packet.sh`. Do not present the packet
until that command exits 0 and reports the exact plan digest.

## Add full-tier verification

Interactive goal writing does not require a lifecycle hook. For unattended or genuinely independent executable multi-slice work:

1. read [`../shared/gates.md`](../shared/gates.md);
2. select a trusted, deterministic, non-mutating `GATE_CMD`;
3. make the complete `GATE_SURFACE` read-only to the maker before work;
4. protect gate state with sandbox permissions;
5. configure a positive `GOAL_GATE_CAP`, protected `GATE_AUTHORITY`, and its mode-0600
   `GATE_PREFLIGHT_RECORD`; and
6. install the platform-specific gate; use an OS-level sandbox for unattended execution.

The scripts do not create containment. Read the
[security model](security-model.md) before running an unattended permission mode.

## Update

Check the installed copies and the configured upstream first:

```bash
bash scripts/refresh-local.sh --status
bash scripts/refresh-local.sh --check-updates
```

`--status` is offline and reports the source, installed Claude/Codex version and revision, and
whether each installed role definition matches the checkout.
`--check-updates` explicitly contacts the configured Git upstream but never pulls or installs.
When it reports an update is available, run the explicit local refresh command:

```bash
git pull --ff-only
bash scripts/refresh-local.sh --install all
```

The update command is explicit; the refresh command refuses a dirty checkout, runs the contract
suite, builds a new bundle, and moves just the replaced writing-goals targets to
`.archive/writing-goals/` inside this repository. It requires the explicit `--install` flag, does not run on a
schedule, and does not change unrelated skills or agents. Restart Codex and Claude Code afterward.
Review changed hooks before trusting them again. Codex records hook trust against the hook
definition's hash; Claude projects should likewise review project hook changes.

## Uninstall

First inspect the exact installed copy:

```bash
for path in \
  "$HOME/.claude/skills/writing-goals" \
  "$HOME/.claude/agents"/writing-goals-*.md \
  "${CODEX_HOME:-$HOME/.codex}/skills/writing-goals" \
  "${CODEX_HOME:-$HOME/.codex}/agents"/writing-goals-*.toml; do
  if [ -e "$path" ] || [ -L "$path" ]; then ls -ld "$path"; fi
done
```

Then remove only the confirmed `writing-goals` skill directories and namespaced role files using
your normal file-management workflow. Do not recursively remove a parent skills or agents directory.

## Next

- Learn from the checked patterns in [Examples](examples.md).
- Read the platform-neutral [canonical method](../shared/method.md).
- Configure unattended work only after reading the [Security model](security-model.md).
