---
okf_version: "0.2"
---

# Research note: precise native Codex Goals

This is an evidence note for maintainers, not a replacement for the canonical method. It reviews
OpenAI's primary Cookbook guide as retrieved on 2026-08-26, pinned to
[`51c7695`](https://github.com/openai/openai-cookbook/blob/51c769595490f7513d4bd7c6e7700a7ab8dedbd4/examples/codex/using_goals_in_codex.ipynb).

## Source-derived practices

1. Use a native Goal only for a durable objective with a clear, evidence-based finish line whose
   route may require several investigation turns. Use a normal prompt for a one-off request, and
   do not activate a Goal with a vague endpoint. [Notebook lines
   601–611](https://github.com/openai/openai-cookbook/blob/51c769595490f7513d4bd7c6e7700a7ab8dedbd4/examples/codex/using_goals_in_codex.ipynb#L601-L611)
2. Make the completed outcome measurable and name the concrete verification surface—an exact
   test, benchmark, report, artifact, command output, or source material. Completion must be
   checked against that evidence, not a model judgment. [Notebook lines
   217–223](https://github.com/openai/openai-cookbook/blob/51c769595490f7513d4bd7c6e7700a7ab8dedbd4/examples/codex/using_goals_in_codex.ipynb#L217-L223), [261–270](https://github.com/openai/openai-cookbook/blob/51c769595490f7513d4bd7c6e7700a7ab8dedbd4/examples/codex/using_goals_in_codex.ipynb#L261-L270)
3. State constraints as preservation requirements, not aspirations: identify the behavior,
   checks, or compatibility that may not regress. Use boundaries to specify the permitted files,
   tools, data, repositories, and other resources. [Notebook lines
   217–229](https://github.com/openai/openai-cookbook/blob/51c769595490f7513d4bd7c6e7700a7ab8dedbd4/examples/codex/using_goals_in_codex.ipynb#L217-L229)
4. Keep the Goal narrow enough to audit but broad enough for discovery. Name the result and proof
   without precommitting to a diagnosis or implementation path. [Notebook lines
   425–451](https://github.com/openai/openai-cookbook/blob/51c769595490f7513d4bd7c6e7700a7ab8dedbd4/examples/codex/using_goals_in_codex.ipynb#L425-L451)
5. Include an iteration policy: after each attempt, retain what changed and what the evidence
   showed, then choose the next best experiment from that evidence. Do not encode an unbounded
   “keep trying” instruction. [Notebook lines
   225–240](https://github.com/openai/openai-cookbook/blob/51c769595490f7513d4bd7c6e7700a7ab8dedbd4/examples/codex/using_goals_in_codex.ipynb#L225-L240)
6. Define a blocked stop before work starts. If no defensible path remains, report attempted
   paths, evidence, the blocker, and the specific missing input or access that would unlock
   progress. A budget limit likewise means stop substantive work and summarize progress, blockers,
   and the next useful step; it is not completion. [Notebook lines
   225–240](https://github.com/openai/openai-cookbook/blob/51c769595490f7513d4bd7c6e7700a7ab8dedbd4/examples/codex/using_goals_in_codex.ipynb#L225-L240), [324–334](https://github.com/openai/openai-cookbook/blob/51c769595490f7513d4bd7c6e7700a7ab8dedbd4/examples/codex/using_goals_in_codex.ipynb#L324-L334)
7. For research, fix the evidence standard in advance. Build a claim inventory, map each claim to
   evidence, distinguish exact reproduction from approximate or proxy support, and finish with an
   audit that labels confirmed, support-only, blocked, and uncertain claims. [Notebook lines
   447–451](https://github.com/openai/openai-cookbook/blob/51c769595490f7513d4bd7c6e7700a7ab8dedbd4/examples/codex/using_goals_in_codex.ipynb#L447-L451)

## Comparison with this repository

The existing contract is already strong on observable outcome, cumulative acceptance, exact proof,
constraints, checkpoints, and terminal stops: see `shared/method.md`,
`shared/author-goal.md`, `assets/goal.md.tmpl`, and `codex/SKILL.md`.

The review identified these focused opportunities, which the current contract now addresses:

1. **Explicit native-Goal resource boundaries.** The template now requires allowed and forbidden
   files, tools, data, repositories, and external resources, defaulting to repository-local
   resources unless the contract records approval to widen the boundary.
2. **Evidence-led iteration selection.** The template now records the hypothesis/action and result
   after each attempt, then chooses the next lowest-risk, highest-evidence action instead of
   encoding a blind retry.
3. **`research_design` claim-evidence shape.** The contract now has a claim ledger with evidence
   surface, status (`confirmed`, `approximate`, `support-only`, or `blocked`), and remaining
   uncertainty.
4. **Visible budget semantics.** An enforced budget stop is now explicitly incomplete, with a
   progress/evidence/blocker/next-step handoff rather than a completion claim.

The implementation also separates Outcome, Verification surface, Constraints, Boundaries,
Iteration policy, and Blocked stop condition into independently testable Given/When/Then sections.
Each section separately captures positive, negative, and edge scenarios; `not applicable` needs an
evidence-based reason. A plain-English user approval is required only when a material element is
ambiguous.

These additions complement rather than replace the repository's stronger safeguards, including
pre-authoring investigation, independent challenge, and protected-plan verification.
