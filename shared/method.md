---
okf_version: "0.2"
---

# Canonical goal method

This is the platform-neutral contract for writing and running goals. Platform adapters add only
invocation and host facts; they do not redefine the method.

## 1. Choose the lightest useful tier

Do not create a goal for a small one-shot edit with no useful verification boundary. For work that
does need a contract, choose one tier before authoring:

- **Lightweight contract** — the default for normal interactive coding. Persist one concise draft
  with outcome, scope, exact checks, credible alternatives considered, and the observed result;
  freeze it when that result is recorded. It is not lifecycle authority and does not need a
  scheduler, hook, human approval receipt, or mandatory fresh verifier.
- **Full protected plan** — required only for unattended execution or an objective that needs
  multiple genuinely independent executable slices. It has a frozen plan, per-node contracts, a protected
  approval attestation, host-owned lifecycle state, and fresh verification.

The tier describes assurance, not importance. Do not promote routine interactive work merely to
make it look controlled.

## 2. Resolve context before authoring

Read the current session, any active goal or plan, the latest user message, and the repository
state together. The latest message is evidence, not the only source of intent. A message that does
not repeat an objective is not, by itself, a reason to stop or to create a smaller replacement
goal.

- If an active non-terminal delivery objective still matches the session and the user has not
  replaced its scope, retain that parent objective and advance the next appropriate phase.
- If the surrounding context supports one likely outcome but some details remain derivable, state
  the proposed parent delivery objective and continue investigation; do not pretend that a child
  task is the whole outcome.
- If a material choice about outcome, scope, Definition of Done, risk, or acceptance remains
  ambiguous, present a compact **decision packet**: the decision needed, the recommended option
  and why, one or two credible alternatives with their consequences, and the proposed default.
  Ask only the decision-bearing question needed to proceed.
- If no active or credible outcome can be found, say what was checked and ask for a bounded
  objective. Do not silently complete the interaction with only “no new objective.”

For a full protected run, conversational context may explain a request to continue or revise, but
it never selects a plan, run, or cursor. The protected host authority remains the only source of
the exact lifecycle state.

Before setting a native goal, apply this user-intent gate. If any material part of the outcome,
verification surface, preservation constraint, allowed boundary, iteration policy, or blocked stop
is unclear, state the proposed understanding in plain English and ask the user for approval of the
one material decision before setting the goal. Do not make the user re-approve a clear request:
if intent is clear, do not ask again; record the facts and proceed. This is conversational intent confirmation, not a replacement for
the separate full-plan approval attestation.

## 3. Investigate before authoring

Read repository guidance, implementation, tests, package scripts, CI configuration, and working
tree state. Identify the strongest practical verification surface and its exact command; never
infer a command from a language or framework. Follow `shared/investigate.md`.

Classify each required fact:

- **MUST-ASK:** user intent, scope, Definition of Done, absolute targets, irreversible choices,
  and a missing decomposition specification. Stop for an answer, or propose a bounded
  specification and get approval before execution.
- **DERIVE-then-CONFIRM:** repository facts that can be discovered, such as commands, paths,
  conventions, relative baselines, and candidate execution limits. Read first, record meaningful
  choices, and confirm a choice that changes product behavior or scope.

For a lightweight contract, run a safe, scoped baseline check when practical. For coordinated or
multi-turn work, after each bounded slice run the named safe validation when practical and record
its exit/pass signal at that slice's checkpoint. If it is not practical, record the specific reason
and the next validation gate; never require an expensive, networked, costly, or side-effectful
command merely to satisfy a rule.
A full protected plan requires a host-owned green baseline before maker activation.

## 4. Author a lightweight contract

Persist one concise contract for normal interactive work, then freeze it with its observed result.
It contains:

1. six distinct goal-quality sections—**Outcome**, **Verification surface**, **Constraints**,
   **Boundaries**, **Iteration policy**, and **Blocked stop condition**—each with its own material
 **Given**, completed action/state **When**, and independently observable **Then**; never merge
 one section's criterion into another or replace it with generic prose;
   for every section, separately name a representative positive scenario, a negative/rejected
   scenario, and a material edge case. `Not applicable` is allowed only with an evidence-based
   reason, never as a way to omit scenario analysis;
2. the exact repository, issue, specification, or other sources to read first;
3. an outcome whose `Then` names the externally checkable result, rather than an implementation
   task or an aspiration;
4. an exact verification surface and pass signal: a test, benchmark, report, artifact, command
   output, or source material that proves the outcome, plus a specific manual observation when
   automation cannot establish a criterion;
5. preservation constraints and explicit non-goals, including unrelated code, dependency,
   interface, and data changes that are out of scope;
6. explicit writable and protected paths and the allowed files, tools, data, repositories, and
   external resources. Repository-local resources are the default; expanding the boundary needs
   recorded authorization;
7. an evidence-led iteration policy: after every attempt, retain the hypothesis/action and result,
   then select the next lowest-risk, highest-evidence action. Repeating a failed action without a
   new diagnosis is not progress;
8. a blocked stop condition: when no defensible path remains under the approved limits, stop
   without claiming success and report attempted paths, evidence, the blocker, and the specific
   input, access, or decision that would unlock progress;
9. a documentation-impact decision: the exact documentation to update, or `not applicable` with
   a reason. User-visible behavior, configuration, interfaces, and operational changes require
   focused documentation unless a human approves the exception;
10. relevant inherited repository checks, selected from investigation rather than copied blindly;
11. credible alternatives considered and why each was rejected;
12. the observed exit/result after work, or a concise reason it could not be run; and
13. for non-trivial work, a fresh read-only challenge result recorded before freezing or presenting
    the contract.

Every successful contract treats its Outcome, Verification surface, Constraints, Boundaries, and
Iteration policy criteria as required. The Blocked stop condition is a mutually exclusive
non-success branch: its `Then` governs the handoff only after its `Given`/`When` establish that
no defensible path remains. Record decisions that materially affect behavior, interfaces, data,
security, verification, or irreversible/external actions.

Always consider alternatives, but never invent a quota of fake options. Avoid unverifiable criteria
such as “works correctly”; name the expected output, access decision, file, response, or other
observable result instead. A lightweight contract is an
auditable aid to review and resumption, not proof that a maker may self-certify unattended
completion.

Every contract has one terminal stop rule: stop successfully only when all cumulative criteria and
required checks pass; stop and return to the user when product input, an absolute target, an
irreversible/external action, a new dependency, a new ADR or decision record, or a changed objective
is required. For coordinated or multi-turn work, each checkpoint records the current phase, the
evidence observed, the next gate, and any blocker; progress updates should be one concise sentence.
When monitoring a running goal, every user-facing status check follows that same one-sentence
format and names whether the run remains on track.
Repeated failure without a new diagnosis or materially different candidate is no-progress, not a
new iteration.

When a host supplies an enforceable budget, a budget stop is incomplete work, not success and not
a resolved blocker. Stop substantive work and report progress, evidence, the blocker, and the next
useful step. Do not create a budget field or claim a hard budget when the host cannot measure and
enforce it.

For `research_design`, maintain a claim-evidence ledger. For each claim, name the source or other
evidence surface, label the support as `confirmed`, `approximate`, `support-only`, or `blocked`,
and record the remaining uncertainty. Do not represent an approximate reproduction or supporting
source as confirmation.

Where a host supports a native goal, its parent-level outcome and acceptance criteria must be
self-contained, and its final acceptance check must be explicit. It may include one optional
stable, workspace-relative pointer to the persisted contract or frozen plan for navigation, but
the pointer cannot replace a criterion, redefine scope, or become lifecycle authority. For a full
plan, derive the native parent criteria from the frozen `objective_acceptance`; completing child
slices is intermediate evidence, not the parent outcome.

## 5. Present a reviewable delivery plan before implementation

For work that needs coordination beyond a direct one-shot edit, create one parent **delivery
objective** and a concise, user-visible plan before making implementation changes. The plan is a
review packet, not a second goal or a new lifecycle authority. It names the intended user value,
scope and non-goals, cumulative final acceptance, verification methods, dependencies, risks, and
the deliverable and gate for each applicable phase:

1. **Context and intent** — the active outcome or a resolved decision packet.
2. **Plan and user review** — the delivery objective, proposed work, alternatives, and review
   outcome.
3. **Implementation and integration** — bounded slices that produce concrete evidence.
4. **Verification and validation** — verification proves the stated criteria; validation confirms
   the delivered behavior meets the underlying user need.
5. **Delivery and closure** — final acceptance, authorized handoff or publication where relevant,
   residual risks or unmet requirements, and durable evidence of the result.

Before presenting this packet, obtain a fresh read-only challenge for the exact plan revision. For
a full-plan packet, render and validate the closed challenge receipt with
`assets/validate-review-packet.sh`; a missing, failed, stale, or non-independent receipt returns
the plan to revision and blocks presentation. Then present the packet to the user and give them a
clear opportunity to approve it, request a revision, change scope, pause, or cancel. Do not start
implementation until the user has provided a review outcome, unless the task is a direct one-shot
edit or the user has expressly waived plan review. A user review is ordinary conversational
authorization for lightweight work; it does not replace the protected approval attestation required
for a full plan. A phase can enable the next phase, but neither a completed slice nor a completed
phase can complete the parent delivery objective. Do not create a new ADR or decision record as an
implicit deliverable; preserve and use an existing one when appropriate, and return to the user
when a new record needs approval.

The receipt helper is a deterministic shape and freshness check, not an attestation service. The
host must bind the challenger to an independently dispatched context and enforce the successful
validator result before presentation if the workflow is meant to provide a hard barrier. If that
host integration is unavailable, label the result as a cooperative challenge rather than silently
overstating the assurance.

## 6. Author a full protected plan only when needed

A full plan is a shallow DAG of immutable node contracts. Every node has its own task class,
scope, write paths, protected oracle paths, acceptance command, expected exit, and route to the
approved objective acceptance. A plan may mix task classes; its summary is derived from the
nodes. Use `shared/planning-recipe.md` and its structural validator.

Before activation, the host must have:

- an exact frozen objective and plan digest;
- a protected human approval attestation bound to both digests;
- a protected preflight record proving the verification surface was baselined before maker work;
- a protected lifecycle authority and a sandbox that protects it from the maker.

The host, not this skill, selects work, dispatches roles, and resumes a run. See
`shared/workflow.md` and `shared/state.md`.

## 7. Verify proportionately

For lightweight work, record the exact commands, expected pass signals, and observed exit/result.
For each bounded slice in coordinated or multi-turn work, record the safe slice-validation result
or the concrete reason it was deferred and the next gate. Slice validation is incremental evidence,
not a replacement for cumulative final acceptance or the fresh verifier required by the full tier.
Retain or link full output when it is useful, and always retain it for a failure or investigation.
A reviewer may rerun the named commands; a bare “tests passed” claim is never evidence.

For full protected work, a trusted verifier reruns the acceptance command in a fresh process. The
maker may not weaken, skip, delete, or rewrite the verification surface to pass. The lifecycle
gate, its retry counter, and surface protection are required for every full-tier run. OS sandbox
and egress containment remain additional controls for unattended execution.

When a plan revision is smaller than the original review scope, retain evidence by deterministic
impact rather than by changed paths alone: presentation-only edits reuse it, node changes review
the changed nodes and reverse dependency closure, and global or ambiguous inputs use the full
review path. Bind the decision to explicit objective, acceptance, policy, toolchain, command,
dependency, and node digests. A scoped receipt records evidence only; it never replaces host-owned
approval, lifecycle, or the protected exact-plan validator.

Iteration caps are enforceable controls. Time and cost are planning estimates and escalation
signals unless the host explicitly supplies a trustworthy measurement and enforcement mechanism;
do not describe them as hard stops otherwise.

## 8. Apply autonomy by blast radius

Use the action classes in `shared/autonomy.md`. Read-only and scoped reversible actions may run
within their bounds. External, spending, irreversible, or trust-boundary actions require explicit,
bounded human authorization. Unattended Class 4 actions are denied.

Hooks are defense in depth, not containment. Full protected execution requires an OS sandbox,
least privilege, scoped writable mounts, restricted egress, protected state, and a kill path.

## Completion checklist

- The chosen tier is the lightest one that provides the needed assurance.
- The outcome, read-first sources, scope, non-goals, exact check, and pass signal trace to approved
  intent.
- The documentation-impact decision and terminal stop rule are explicit.
- Alternatives were genuinely considered and material choices are recorded.
- A coordinated delivery plan was presented for user review before implementation, or a valid
  one-shot/review-waiver exception is recorded.
- Lightweight evidence names exact commands and observed results; full-tier evidence is rerun
  independently.
- A full plan has approval, preflight, protected state, and fresh verification before completion.
- No claim of a hard time or cost stop is made without actual host enforcement.
