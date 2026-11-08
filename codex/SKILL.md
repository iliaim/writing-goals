---
name: writing-goals
description: Write and follow an outcome-focused goal for multi-turn or unattended work. Use when success needs observable proof; skip direct one-shot edits with no useful verification boundary.
---

# Writing goals for Codex

Follow `shared/method.md` completely. It is the canonical method. Load its linked shared
references as the task requires; this adapter adds only Codex-native integration instructions.

Before creating or resuming a persisted contract, resolve the target-bound root with the installed
`assets/state-path.sh`; call `ensure` only when a write is needed. Keep contracts and plans below
that external root. For legacy `.writing-goals/` data, use the helper's explicit `migrate` command
and preserve the source. If the target identity changes or an active goal is missing, stop and
require an explicit import from a known prior root before resuming.

## Invoke and trust

- Invoke as `$writing-goals`, select it from `/skills`, or allow its description to trigger it.
- Use the installed `assets/codex-continuation.sh` as the foreground host-native continuation
  non-interactive entrypoint for the sequential workflow in `shared/workflow.md`. It invokes
  `codex exec resume` only from protected authority and must run outside the maker sandbox.
- A trusted host, never the resumed child, may use the separately pinned
  `assets/core-state-advance.sh` to install a freshly checked, monotonic protected cursor.
- Skill frontmatter contains only `name` and `description`; UI and invocation metadata belong in
  `agents/openai.yaml`.
- Project hooks live in `.codex/hooks.json` or `.codex/config.toml`. Non-managed command hooks
  must be reviewed and trusted; `/hooks` shows their sources and trust state. A changed hook hash
  requires review again.
- Stop and PreToolUse hooks are cooperative backstops, not a security boundary or containment.
  Run unattended work in an OS-level sandbox (for example, a `sandbox-exec` profile where
  available) with only the intended writable source paths.
- Use an independent challenge when it can resolve material scope, acceptance, or risk uncertainty.
  Exact-plan receipt validation is required for full protected plans only; it is not a routine
  lightweight gate. A receipt checks shape and freshness, not reviewer identity.
- When revising an already reviewed plan, classify the exact semantic impact with
  `assets/review-impact.sh` against the immediately preceding reviewed baseline. If its identity or
  review status is unknown, use full review. Reuse presentation-only evidence, review changed nodes
  plus their reverse dependency closure, and use the full protected path for global, incomplete, or
  ambiguous impact. Scoped receipts are evidence only and never replace the protected validator.

## Current Codex platform facts

- Stop hooks receive JSON on stdin and can run deterministic verification. A clean exit 0 with no
  block allows the turn to stop; the repository adapter is `assets/gate.codex.sh`.
- This adapter validates only `Bash` (including the documented unified execution payload) and
  `apply_patch`; do not infer coverage for any other tool or payload shape. A supported call can
  be denied using `permissionDecision:"deny"` or exit 2 with the reason on stderr.

## Native Codex goal

See the current [Codex hook documentation](https://learn.chatgpt.com/docs/hooks) and [slash command reference](https://learn.chatgpt.com/docs/reference/slash-commands).

For a run that warrants a native Codex goal, bind one native Codex goal to the complete objective/run
only when `/goal` is available in the active Codex surface. Start it with `/goal <objective>`; use
`/goal` to inspect it and the goal progress controls above the composer to pause or resume the goal,
edit the goal text, or clear the goal. If `/goal` is unavailable, use `$writing-goals` and the
repository's custom continuation workflow instead. Native goal tracking is convenience state; the
protected host-owned workflow remains lifecycle authority for full-tier work.

Put a concise, user-legible completion contract in the native `objective` field:

If asked to set the goal yourself, inspect the current session, repository guidance, working tree,
tests, and exact verification surface first. If a material outcome, proof, preservation constraint,
boundary, iteration rule, or blocked stop remains ambiguous, restate the proposed understanding in
plain English and obtain the user's approval before setting the goal. Ask only for the unresolved
decision. When those material facts are clear from the request and investigation, do not ask again:
write the contract directly.

When monitoring a running goal, make each status check one concise sentence stating the current
activity, whether the run remains on track, and the next gate.

Use this shorthand only to compose the contract; retain every section below rather than merging
them into one sentence:

`/goal <desired end state> verified by <specific evidence> while preserving <constraints>. Use <allowed boundaries>. If blocked, <blocked report and unlock>.`

```text
Objective: <one complete parent outcome>
Read first: <exact repository files, issue, specification, or decision record>

## Outcome

- **Desired end state:** <one observable result the user needs>
- **Acceptance and proof:** <cumulative measurable result, exact command, and pass signal>
- **Constraints:** <material preservation requirements and allowed boundaries>
- **Stop:** <finish when the result and proof pass; otherwise name the blocker or decision needed>
- **Details (optional):** <stable path to supporting contract or plan; navigation only>

`Details` is navigation only; it cannot replace acceptance or become lifecycle authority.

Use one native Codex goal for the complete outcome when the work benefits from ongoing tracking.
Do not create one for a direct one-shot edit with no useful verification boundary. Keep its text
outcome-focused; do not prescribe implementation steps unless sequence is a genuine dependency,
safety rule, or user requirement. For a full plan, derive parent acceptance from the frozen `objective_acceptance`.
Child completion cannot complete the parent. The persisted contract holds
material detail that does not fit the native goal. Native goal tracking is not lifecycle authority.

If asked to author a goal, inspect the session, repository guidance, working tree, and verification
surface first. Ask only when a material outcome, proof, preservation requirement, boundary, or stop
condition remains unclear. If intent is clear from the request and repository, do not ask again.
Surface exact commands, exits, and relevant output because a native goal evaluator does not run
verification. For coordinated work, record checkpoints only when they help review or resumption; a
status update names current activity, whether work remains on track, and the next meaningful gate.

Use literal paths and commands. Do not delete, skip, weaken, narrow, or rewrite verification to pass;
do not refactor unrelated code or add dependencies unless the authorized outcome requires it. Do not
create a new ADR or decision record without approval. Ask before a product decision, absolute target,
irreversible/external action, new dependency/ADR, or objective change.
