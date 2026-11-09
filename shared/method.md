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
  freeze it when that result is recorded. Store it under the installed `assets/state-path.sh`
  external target root, not in the consuming checkout. It is not lifecycle authority and does not
  need a scheduler, hook, human approval receipt, or mandatory fresh verifier.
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
  and any acceptance target that cannot be derived from the request or repository. Stop for an answer, or propose a bounded
  specification and get approval before execution.
- **DERIVE-then-CONFIRM:** repository facts that can be discovered, such as commands, paths,
  conventions, relative baselines, and candidate execution limits. Read first, record meaningful
  choices, and confirm a choice that changes product behavior or scope.

For a lightweight contract, run a safe, scoped baseline check when practical. For coordinated or
multi-turn work, validate at meaningful decision or integration points. Record a concise checkpoint
when it helps someone resume or review the work; do not require a log after every action. Never run
an expensive, networked, costly, or side-effectful command merely to satisfy a rule.
A full protected plan requires a host-owned green baseline before maker activation.

## 4. Author a lightweight contract

Persist one concise contract for normal interactive work, then record the observed result. Describe
the result the user needs, not a prescribed implementation sequence. Keep the contract focused on:

1. **Outcome** — one externally checkable end state, with acceptance criteria only where they
   distinguish meaningful success or failure.
2. **Proof** — exact checks and pass signals that demonstrate the outcome, plus a specific manual
   observation only when automation cannot prove a material criterion.
3. **Material limits** — preservation requirements, non-goals, writable paths, or resource
   boundaries that affect this request. Code changes stay within the authorized project scope;
   writing-goals contracts and planning artifacts use its external per-user state root. Ask before
   widening other resource boundaries.
4. **Completion and stop** — when the evidence is sufficient to finish and what missing decision,
   access, or proof requires a human handoff. A blocked handoff reports the blocker and the specific
   unlock without claiming success.
5. **Useful context** — exact read-first sources, focused documentation impact, and credible
   alternatives when they help someone understand or maintain the result. Do not create a quota of
   artificial sections or alternatives.
6. **Observed result** — command, exit status, and concise pass signal, or why a relevant check
   could not run.

For multi-turn work, use evidence to choose the next action and do not repeat a failed attempt without
a new diagnosis. Record a checkpoint only when it materially helps review or resumption. Do not
require a running log for routine actions.

For code changes, prefer the smallest maintainable change that achieves the requested outcome and
fits the surrounding code. Consider portability, scalability, modularity, compatibility,
accessibility, security, performance, and other quality properties only when the changed surface or
user requirement makes them relevant. Turn a material property into observable acceptance; do not
add a universal quality checklist. Future-proofing means keeping likely changes inexpensive to
accommodate, not building extension points for hypothetical needs.

Use Given/When/Then or positive, negative, and edge scenarios when they clarify a distinct outcome,
false-pass risk, compatibility boundary, or safe stop. They are optional formats, not required
fields for every goal. Keep blocked handling mutually exclusive from success and preserve explicit
authorization for irreversible, external, or higher-risk actions.

A lightweight contract supports review and resumption; it is not lifecycle authority or permission
for unattended work. A full protected plan remains required for unattended execution or genuinely
independent executable slices. Record decisions that materially affect behavior, interfaces, data,
security, verification, or irreversible/external actions. Do not create a new ADR or decision record
as an implicit deliverable.

Every contract has one terminal stop rule: finish only when the outcome and its required proof pass;
return to the user when product input, an absolute target, an irreversible/external action, a new
dependency or decision record, or a changed objective is required. For coordinated work, each status
update states the current activity, whether work remains on track, and the next meaningful gate.
Repeated failure without a new diagnosis or materially different candidate is no-progress.

When a host supplies an enforceable budget, a budget stop is incomplete work, not success and not a
resolved blocker. Do not create a budget field or claim a hard budget when the host cannot measure
and enforce it.

For `research_design`, maintain a claim-evidence ledger. For each claim, name the source or other
evidence surface, label the support as `confirmed`, `approximate`, `support-only`, or `blocked`, and
record the remaining uncertainty. Do not represent approximate or supporting evidence as
confirmation.

Where a host supports a native goal, keep its parent outcome and acceptance criteria
self-contained, with an explicit final acceptance check. A navigation pointer cannot replace a
criterion or become lifecycle authority. For a full plan, derive native parent criteria from the
frozen `objective_acceptance`; child completion is not parent completion.


## 5. Plan only when coordination needs it

For a direct one-shot edit, do not create a goal or staged plan unless it adds a useful verification
boundary. For work that genuinely needs coordination, keep one parent outcome and a concise plan
that names scope, acceptance evidence, material dependencies, risks, and delivery needs. Describe
deliverables and required decisions; prescribe sequence only when dependency, safety, or delivery
requires it. A plan is a navigation and review aid, not lifecycle authority.

Do not add a plan-approval round trip when the user has clearly authorized the outcome and no
material choice remains. Ask for review or a decision when scope, acceptance, risk, or ownership is
materially unresolved, when the user requested review, or before an irreversible or external action.
Keep full protected-plan human approval and host controls unchanged. A child slice cannot complete
the parent outcome.

Use an independent challenge when it can resolve material scope, acceptance, or risk uncertainty.
For a full protected plan, the exact-plan challenge and
`scripts/validate-review-packet.sh` remain required presentation gates. That script checks receipt
shape and digest freshness; it does not attest reviewer identity. Without host-owned dispatch and
validation enforcement, call the challenge cooperative rather than security-backed.

Do not create a new ADR or decision record as an implicit deliverable. Preserve existing decisions
where appropriate and return to the user when a new record needs approval.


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
For coordinated work, record checks at meaningful integration or decision gates. Slice validation
is useful incremental evidence, not a log requirement for each action and not a replacement for
cumulative final acceptance or the fresh verifier required by the full tier.
Retain or link full output when it is useful, and always retain it for a failure or investigation.
A reviewer may rerun the named commands; a bare “tests passed” claim is never evidence.

For full protected work, a trusted verifier reruns the acceptance command in a fresh process. The
maker may not weaken, skip, delete, or rewrite the verification surface to pass. The lifecycle
gate, its retry counter, and surface protection are required for every full-tier run. OS sandbox
and egress containment remain additional controls for unattended execution.

For draft plan revisions, compare each candidate with the immediately preceding reviewed baseline.
The host or caller must supply that baseline and evidence that it was reviewed; when its identity or
review status cannot be established, use full review. The impact helper has no in-repository runtime
caller and only classifies the manifests it receives. For bounded local changes, review changed nodes
and their reverse dependency closure; reuse valid evidence for untouched nodes. Presentation-only
edits reuse substantive review. Run inexpensive mechanical checks against the whole current plan on
each revision, but do not repeat substantive inspection of unaffected scope during draft iteration.
Use full substantive review for global objective, acceptance, policy, or toolchain changes, dependency
topology changes, incomplete graphs, and ambiguous impact. Bind impact decisions to explicit
objective, acceptance, policy, toolchain, command, dependency, and node digests. Before approval,
perform one final integration challenge against the complete current plan and exact revision: check
coherence, acceptance, and material finding dispositions while reusing valid evidence for unchanged
scope. Findings must cite the affected criterion, concrete evidence, consequence, severity, and
confidence. No material findings is a valid pass; optional preferences do not block. Reopen a resolved
finding only when its basis changes. Scoped receipts record evidence only; they never replace
host-owned approval, lifecycle, or the protected exact-plan validator.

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
- A plan was used only when coordination needed it; user review was requested only for a material
  decision, unresolved intent, higher-risk action, or an explicit user request.
- Lightweight evidence names exact commands and observed results; full-tier evidence is rerun
  independently.
- A full plan has approval, preflight, protected state, and fresh verification before completion.
- No claim of a hard time or cost stop is made without actual host enforcement.
