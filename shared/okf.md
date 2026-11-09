---
okf_version: "0.2"
---

# OKF workspace contract

`writing-goals` uses [OKF](https://okfn.org/) concepts for repository-owned Markdown while
keeping host-owned documents in their native schemas. This contract is deliberately small: it
defines routes and validation boundaries, not an execution engine or a second state system.

## Repository-owned documents

Repository-owned Markdown begins with a YAML-style frontmatter block and `okf_version: "0.2"`.
Goal and objective contracts additionally provide a stable `id` and `type`. The validator accepts
unknown OKF keys and unknown `type` values so compatible extensions do not require a validator
release. A `writing_goals` profile declaration, when present, must declare profile `0.1`; a goal
profile also carries its exact objective-binding manifest, required frozen state, and SHA-256
algorithm.

The ordinary validator route is for repository-owned Markdown. It rejects missing or unterminated
frontmatter and invalid identifiers, but it does not rewrite files or infer missing metadata.

## External private state and reserved routes

Resolve the target-bound external root with the installed `assets/state-path.sh`. New contracts,
plan revisions, and local review evidence live below the returned `GOAL_ROOT`; they are not written
inside the consuming checkout:

```text
${XDG_STATE_HOME:-$HOME/.local/state}/writing-goals/targets/<instance-key>/.writing-goals/
```

Only absolute `XDG_STATE_HOME` values without `.` or `..` path components are used; relative values
use `$HOME/.local/state`, while absolute values with dot components fail closed. Resolution is
read-only; call `state-path.sh ensure` before the first write. If the state root is unavailable or
target identity cannot be established, resolution fails without falling back to project-local storage.

The instance key binds the canonical target path, target filesystem identity, canonical per-worktree
Git directory identity, and the origin remote URL when one is configured. The remote value only
contributes to a digest and is never stored in the state path. Symlink aliases share one store;
separate worktrees remain separate.
A moved checkout, recreated checkout, changed origin URL, or changed `HOME`/`XDG_STATE_HOME` does
not silently inherit a store. Resume an active goal only after locating and explicitly importing its
prior state. The helper never scans guessed state roots.

The workspace below `GOAL_ROOT` keeps this identity form:

```text
<GOAL_ROOT>/<YYYYMMDD>-<six-uppercase-Crockford-Base32>--<slug>/
```

The slug is lower-case and at most 32 characters. Plan revisions are `pNN`; local receipt or
report revisions are `rNN`. There is no `latest` route. An activation names one exact frozen `pNN`
and its manifest digest.

`objective.md`, plan indexes, and revision indexes are reserved navigation routes. They may link
to the objective snapshot, manifest, declared node order, dependencies, and revision mapping, but
must not duplicate normative requirements or lifecycle policy.

Existing checkout-local `.writing-goals/` directories are read-only legacy input. Import them only
with `assets/state-path.sh migrate`; the helper validates and stages a complete external copy,
rejects symlinks and collisions, publishes atomically, and preserves the source. A known prior
external root may be supplied with `--source` when the checkout or state-home path changed. After an
interrupted hard kill, inspect the exact lock and `.migration.*` staging paths reported by the
helper before retrying; incomplete staging is never treated as active state. Migration and root
initialization share a per-target lock acquired before target-root creation, so `ensure` is refused
while import holds the lock. Run migration before `ensure` when possible; an empty destination may
be replaced under the lock, while non-empty conflicting state remains protected.

## Narrow owner-schema allowlist

The validator delegates only these paths to their externally owned schemas:

- `claude/SKILL.md`
- `codex/SKILL.md`
- `.github/PULL_REQUEST_TEMPLATE.md`
- `claude/agents/writing-goals-*.md`
- `assets/roles/writing-goals-*.md`

Every other Markdown file supplied to the validator is repository-owned. There is no catch-all
host exemption.

## Command

Run the non-mutating validator against one Markdown file or a directory:

```bash
bash assets/validate-markdown.sh path/to/document-or-directory
```

An exit status of zero means every routed document was structurally valid. A non-zero status names
the rejected path and reason. Validation is structural evidence only; it does not select work,
authorize activation, or create lifecycle state.
