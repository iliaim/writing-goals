---
name: writing-goals
description: Write and follow an outcome-focused goal for multi-turn or unattended work. Use when success needs observable proof; skip direct one-shot edits with no useful verification boundary.
---

# Writing goals for Claude Code

Follow `shared/method.md` completely. It is the canonical method. Load its linked shared
references as the task requires; this adapter adds only Claude-native integration instructions.

Before creating or resuming a persisted contract, resolve the target-bound root with the installed
`assets/state-path.sh`; call `ensure` only when a write is needed. Keep contracts and plans below
that external root. For legacy `.writing-goals/` data, use the helper's explicit `migrate` command
and preserve the source. If the target identity changes or an active goal is missing, stop and
require an explicit import from a known prior root before resuming.

## Invoke and trust

- Invoke as `/writing-goals`; use `/goal <condition>` for Claude's session-scoped goal.
- For non-interactive execution, invoke `claude -p "/goal <condition>"`. The
  `--dangerously-skip-permissions` flag disables interactive approvals; use it only inside the
  sandbox required by `shared/autonomy.md`.
- `/goal` requires a trusted workspace and the hooks system. Managed `disableAllHooks` makes it
  unavailable.
- Project hooks live in `.claude/settings.json`. Review hook source before trusting it; unattended
  permission modes do not turn a hook into containment. Stop and PreToolUse hooks are cooperative
  backstops, not a security boundary. Run unattended work in an OS-level sandbox (for example,
  a `sandbox-exec` profile where available) with only the intended writable source paths.
- Use an independent challenge when it can resolve material scope, acceptance, or risk uncertainty.
  Exact-plan receipt validation is required for full protected plans only; it is not a routine
  lightweight gate. A receipt checks shape and freshness, not reviewer identity.
- See the current [Claude Code documentation](https://code.claude.com/docs/).

## Current Claude platform facts

- A `/goal` condition is limited to **4,000 characters**. Its evaluator reads the conversation
  rather than running tools, so require surfaced evidence or use a deterministic command Stop
  hook.
- Stop-hook input includes `stop_hook_active`, which is true when Claude is already continuing
  because a Stop hook blocked. By default, Claude overrides the hook after **eight consecutive blocks without progress**. Keep `GOAL_GATE_CAP <= 8`, unless
  `CLAUDE_CODE_STOP_HOOK_BLOCK_CAP` is deliberately raised to at least the chosen repository cap.
- A command Stop hook blocks with exit 0 and
  `{"decision":"block","reason":"..."}` on stdout (or exit 2 plus stderr); clean exit 0 with no
  block allows stopping. Use `assets/gate.claude.sh`.
- A reported Claude Code bug can bypass pre-use policies after some background-task completions;
  this is another reason the sandbox, not the hook, is the boundary.

## Native Claude goal

For ongoing work that benefits from native tracking, use one `/goal` for the complete user outcome.
Skip it for direct one-shot edits with no useful verification boundary. Keep the condition below the
platform's 4,000-character limit and make the desired end state and proof easy to read:

```text
Objective: <observable result the user needs>
Acceptance: <cumulative measurable result and exact proof command/pass signal>
Constraints: <material preservation requirements and allowed boundaries>
Stop: <finish when the result and proof pass; otherwise name the blocker or decision needed>
Details (optional): <stable path to supporting contract or plan>
```

Do not prescribe implementation steps unless sequence is a real dependency, safety rule, or user
requirement. `Details` is navigation only; it cannot replace acceptance criteria or become lifecycle
authority. For a full plan, derive parent acceptance from the frozen `objective_acceptance`.
A child slice cannot complete the parent. Claude reads the conversation rather than rerunning tools, so surface
the exact command, exit status, relevant output, and manual observations needed to prove completion.
The native goal is not independent execution evidence.

When asked to author a goal, inspect the session, repository guidance, working tree, and verification
surface first. Ask only when a material outcome, proof, preservation requirement, boundary, or stop
condition remains unclear. If the request and repository make those clear, write the contract without
re-confirming it. For coordinated work, checkpoint only when useful to review or resume; a status
update names current activity, whether work remains on track, and the next gate.

Before setting `/goal`, measure the proposed condition with `wc -m` to respect the 4,000-character
limit. If the acceptance cannot fit clearly, keep the durable contract in the repository and use the
native goal as a concise pointer without dropping a criterion from the persisted contract.

Use literal paths and commands. Never weaken verification to obtain a pass. Do not create a new ADR
or decision record without human approval. Ask before a product decision, absolute target,
irreversible/external action, new dependency/ADR, or objective change.
