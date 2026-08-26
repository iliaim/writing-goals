---
okf_version: "0.2"
---

# Authoring contracts

Investigate first. A contract that a reviewer cannot understand without trusting the maker is not
ready.

## Lightweight contract — the normal path

Use `assets/goal.md.tmpl` for ordinary interactive work. It is persisted so a later reviewer can
see what was intended, but it never drives lifecycle state or authorizes activation.

A lightweight contract requires:

1. **Six independent goal-quality sections** — `Outcome`, `Verification surface`, `Constraints`,
   `Boundaries`, `Iteration policy`, and `Blocked stop condition`. Each section has its own
   material **Given**, completed **When**, and independently observable **Then**; do not combine
   a preservation requirement with proof, a boundary with scope, or a blocked stop with success.
   For every section, separately record a representative positive scenario, a negative/rejected
   scenario, and a material edge case. `Not applicable` needs an evidence-based reason; it cannot
   be a shortcut around scenario analysis.
2. **Outcome and scope** — one vertical result and exact sources to read first.
3. **Verification surface** — an exact test, benchmark, report, artifact, command output, or
   source material with a concrete pass signal that proves the named outcome.
4. **Constraints and boundaries** — explicit preservation requirements, writable and protected
   paths, and the allowed files, tools, data, repositories, and external resources. Repository-local
   resources are the default; record approval before widening that boundary.
5. **Iteration and blocking** — retain the hypothesis/action and evidence after each attempt,
   select the next lowest-risk, highest-evidence action, and stop without success when no defensible
   path remains. A blocked handoff names attempted paths, evidence, the blocker, and what unlocks it.
6. **Delivery plan and user review** — for coordinated multi-step work, one parent delivery
   objective; the applicable context, review, implementation, verification/validation, and
   delivery/closure phases; their deliverables and gates; and the user's approval, revision, or
   recorded review waiver before implementation. This is intent evidence, not lifecycle state.
7. **Acceptance criteria** — identify material starting conditions as **Given**, the completed
   action as **When**, and each independently observable, cumulative success condition as
   **Then**. Every success criterion is mandatory; the Blocked stop condition instead governs a
   mutually exclusive non-success handoff. Use a concrete expected output, access decision, file,
   response, or other observable result rather than “works correctly.”
8. **Verification** — one exact, copy-pasteable acceptance command with a concrete pass signal,
   plus a specific manual observation where automation cannot establish a criterion; relevant
   repository regression checks are listed separately.
9. **Stop condition and checkpoints** — the cumulative success stop, human-needed stop, and
   no-progress rule; for coordinated or multi-turn work, concise checkpoint evidence and the next
   gate.
10. **Documentation impact** — exact focused documentation updates for user-visible behavior,
   configuration, interfaces, or operations, or `not applicable` with a reason.
11. **Investigation record** — the selected baseline status, or why a safe baseline run was not
   practical.
12. **Alternatives considered** — record credible approaches and why each was rejected. Do not add
   invented alternatives just to fill a number.
13. **Observed result and closure** — record the executed command, exit status, concise result,
   delivery or handoff evidence where applicable, and any residual risk or unmet requirement. Link or
   retain full output for failures and whenever it is useful for diagnosis.

The maker must not edit, skip, xfail, delete, weaken, or narrow the verification surface to reach
green. Do not refactor unrelated code or add dependencies unless the approved scope and acceptance
criteria require it. A build, typecheck, or lint is a proxy unless it exercises the requested
behavior; label it honestly.

Before setting a native goal, restate the proposed outcome, proof, constraints, and boundaries in
plain English and seek approval only when a material point remains ambiguous. If the user's intent
is clear from the request and investigated context, do not ask again; set the concrete contract.
For `research_design`, add a claim-evidence ledger with a source, support status (`confirmed`,
`approximate`, `support-only`, or `blocked`), and remaining uncertainty for each claim. If an
enforceable host budget ends the run, report it as incomplete with progress, evidence, blocker, and
next useful step—not as completion.

## Full protected plan — exceptional path

Use a full plan only for unattended or genuinely independent multi-slice work. Every node carries the same essentials as
a lightweight contract plus its task class, objective route, maker and oracle write boundaries,
and exact evidence binding. `shared/planning-recipe.md` defines the complete shape.

The protected oracle author creates and freezes oracle-owned tests before activation. The maker
then changes only maker-owned paths. A fresh verifier and reviewer rerun and inspect the result.

## Evidence and escalation

Do not treat a maker’s prose as proof. A lightweight reviewer reruns the named command when the
risk warrants it; the full tier always does. Stop and escalate on a blocked baseline, an unclear
acceptance target, a required external action, a new ADR or dependency, or repeated no-progress.
For a non-trivial contract, before freezing or presenting it perform a fresh-context challenge:
the challenger must reread the contract and its read-first sources, then check scope and
constraints, cumulative acceptance, exact validation, documentation impact, stop rules, and
assumptions. Use a separate read-only agent for this pass; a same-model fresh context is a fallback
only when the task is low risk, and must be labelled as correlated evidence. Record `Challenge
result` in the contract as `pass` with the evidence reviewed, or as an unresolved issue with its
evidence; do not freeze or present while a material gap remains. For a full-plan review packet,
the exact-plan challenge receipt must pass `assets/validate-review-packet.sh` before the packet is
shown to the human. A challenge result is evidence only and never lifecycle authority. An
iteration cap may be enforced by the full-tier host; time and cost are estimates unless the host
measures them.
