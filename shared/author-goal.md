---
okf_version: "0.2"
---

# Authoring goals

A goal is a completion contract. Write the result the user needs and how to recognize it; do not
turn the goal into an implementation recipe or a required log of steps.

## Lightweight contract — the normal path

Use `assets/goal.md.tmpl` for multi-turn interactive work when a durable outcome and useful proof
will help. Skip it for direct one-shot edits that need no coordination. The contract records intent
and observed evidence; it does not authorize unattended work or drive lifecycle state.

Keep the contract concise and include what matters for this request:

- **Outcome:** an observable end state, not a task list or aspiration.
- **Proof:** the exact command, artifact, report, or manual observation and its expected signal.
- **Material limits:** preservation requirements, scope, writable paths, or resource boundaries that
  affect the work. Code edits stay within the authorized project scope; contracts and planning
  artifacts live under the external root returned by the installed `assets/state-path.sh`.
- **Completion and stop:** the evidence that completes the request and the specific ambiguity,
  decision, access, or missing proof that requires a human handoff.
- **Useful context:** read-first sources, documentation impact, credible alternatives, and meaningful
  checkpoints only when they help someone make, review, or resume the work.
- **Observed result:** exact command and exit/pass signal, or why a relevant check could not run.

Given/When/Then and positive, negative, or edge scenarios are optional formats. Use them when they
make a distinct acceptance condition, false-pass risk, compatibility boundary, or stop condition
clear. Do not require each conceptual concern to have its own scenario matrix.

For code changes, prefer the smallest maintainable change that fits local patterns and achieves the
outcome. Consider portability, scalability, modularity, compatibility, accessibility, security,
performance, or other quality attributes only when the changed surface or user requirement makes
them relevant. Make a material attribute observable; do not add a universal checklist. Keep likely
future changes inexpensive to accommodate without building flexibility for hypothetical needs.

Before creating a new goal, resolve its external target root and use `ensure` only when a write is
needed. On resume, read the external root first. If the target identity changed or an active goal is
missing, stop and require an explicit import from a known prior root; never start a replacement goal
or write project-local state silently.

When shared issue tracking is needed or repository policy requires it, use the existing issue through
`/track-work` and follow that skill's claim, announcement, update, and evidence rules. GitHub issues
own shared outcome, ownership, status, and issue relationships. They do not replace the exact local
plan revisions or protected lifecycle authority. Create sub-issues only for independently verifiable
outcomes that need separate ownership or scheduling; do not create an issue for every lightweight
goal by default.

For multi-turn work, choose the next action from evidence and do not retry a failure without a new
diagnosis. Record a checkpoint when it helps review or resumption, not after every routine action.
Do not weaken, skip, delete, or narrow tests to pass. Do not add dependencies or refactor unrelated
code unless the authorized outcome requires them.

Use a delivery plan only when coordination needs it. Do not add an approval round trip to clear,
already-authorized work. Ask for a decision when user intent, acceptance, ownership, risk, or scope is
materially unresolved, or before an irreversible or external action. A new ADR or decision record
requires human approval.

For research design, keep one evidence-led row per claim and distinguish `confirmed`, `approximate`,
`support-only`, and `blocked`. A time or cost limit is a hard stop only when the host can measure and
enforce it; otherwise report it as an estimate.

## Full protected plan — exceptional path

Use the full tier only for unattended execution or genuinely independent executable slices. It keeps
the frozen plan, per-node acceptance, maker/oracle boundaries, human approval attestation, protected
state, host-owned lifecycle, sandbox, and fresh verification defined in
`shared/planning-recipe.md`. These controls do not become requirements for ordinary interactive
work.

## Evidence and escalation

A reviewer should be able to reproduce the named proof when risk warrants it; the full tier always
requires an independent fresh verifier. Use a fresh challenge when it can resolve material scope,
acceptance, or risk uncertainty. Record unresolved material findings and address them before
acceptance. For a full-plan presentation, challenge the exact plan and run
`scripts/validate-review-packet.sh`; the receipt validates shape and freshness, not reviewer
identity. Without host-owned dispatch and enforcement, describe the challenge as cooperative.

Stop when no defensible path remains under the authorized scope. Report the evidence, blocker, and
the specific input or decision that would unlock progress; never call incomplete work a success.
