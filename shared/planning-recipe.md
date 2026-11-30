---
okf_version: "0.2"
---

# Full protected-plan recipe

From the installed skill, run `assets/plan-lint.sh --repo REPOSITORY --plan PLAN --manifest MANIFEST --index INDEX`
with absolute paths to check an externally stored plan against its target checkout. In a source
checkout, the same command is available at `scripts/plan-lint.sh`. Existing in-repository indices
can infer the target when `--repo` is omitted.

This recipe applies only to unattended or genuinely independent multi-slice work. It records a bounded, human-approved
decomposition; it is not a scheduler, task queue, or mutable execution state. Normal interactive
work uses the lightweight contract in `assets/goal.md.tmpl` instead.

## Required full-plan fields

The plan records an `id`, `objective_acceptance`, credible `alternatives`, a dependency `dag`, and
the fixed planning `workflow`. Every DAG node names:

- an `id`, one permitted `task_class`, and a structural `evidence_route` compatible with that
  task class;
- requirement and objective-acceptance routes;
- an execution recipe with inputs, outputs, disjoint maker and oracle paths, ordered exact-argv
  evidence commands with expected exits, handoff, fan-in owner, risks, and stop conditions; and
- dependencies on known nodes only.

Commands are copied exactly from investigated repository surfaces, never invented as placeholders.
Plans may mix node task classes. A node—not a whole plan—selects its evidence route:

| task_class | required route |
|---|---|
| behavioral_code | `red_to_green` or `characterization_to_green` |
| docs_config | `red_to_green` or `characterization_to_green` |
| refactor | `characterization_to_green` |
| research_design | `source_and_challenge`; research_design does not invent red/green work |

Every credible alternative considered is recorded with its rejection reason. The alternatives and
their rejection reasons are evidence of a decision, not a fixed quota. Do not manufacture a
fixed number of alternatives; an obvious option may have one rejected alternative, while an
unusually constrained problem may record none with a top-level `no_credible_alternative_reason`.

The DAG has unique node ids, refers only to known dependencies, and is acyclic. The workflow is
`discover, author, lint, challenge, freeze`: lint completes before challenge and freeze. A
navigation index links to the canonical plan but does not duplicate this policy. The challenger
receipt must identify an independent read-only agent, pass, and bind the exact plan manifest digest;
`assets/validate-review-packet.sh` is the pre-human presentation gate.

Before dispatching the challenger, lint every exact verification command in the final plan revision
at the command level. Execute read-only commands against the frozen baseline or a disposable fixture
when practical; otherwise perform a syntax/argument smoke check and record the limitation. In
particular, validate embedded shell, JavaScript, and `jq` payloads after their final quoting is
written. The challenger reviews scope, semantics, and safety; it is not the first parser for a
command that the author could have checked locally.

`maker_paths` and `oracle_paths` are unquoted, literal, repo-relative paths, not shell globs.
Reject quoted paths, YAML tags or anchors, leading YAML indicators, YAML-coercible scalar values,
flow-list ambiguous paths such as trailing colons, absolute paths, whitespace, `.` or `..`
components, repeated separators, trailing separators, and glob characters. A declared directory
covers its descendants; the linter rejects equal or ancestor/descendant maker/oracle paths anywhere
in the DAG, checks existing directory symlinks and same-file targets, and rejects paths that resolve
outside the repository. It cannot prove aliases for paths that do not exist yet.
A host that dispatches a full plan must resolve filesystem-equivalent aliases, including symlinks,
case aliases, and Unicode normalization where
the target volume treats them as equivalent, and escalate if it cannot establish disjoint ownership.

For each draft revision, compare the candidate to the immediately preceding reviewed baseline.
`assets/review-impact.sh` has no runtime caller in this repository: the host or caller supplies the
base manifest and must establish that it is the latest reviewed revision. If its identity or reviewed
status is unknown, bypass delta classification and use full review. The helper classifies only the
manifests supplied to it. It compares the closed-world `writing-goals-review-manifest/v1`: presentation-
only changes reuse substantive evidence; a changed node reviews that node plus its reverse dependency
closure. Objective, acceptance, policy, toolchain, topology, overlap, incomplete, or unknown impact
escalates to full review. Check dependency-graph completeness before any reuse path; either an
incomplete base or current graph requires full review. The classifier also fails closed on unknown
fields, invalid digests, duplicate ids, missing dependencies, and cycles. Run cheap mechanical checks
against the whole current plan on each revision, while reusing valid evidence for unaffected scope.
Before exact-revision human approval, perform one final full-plan integration challenge for coherence,
acceptance, and material finding dispositions. This final pass may reuse valid evidence for unchanged
scope; it does not reopen resolved findings unless their basis changes. Findings cite the affected
criterion, concrete evidence, consequence, severity, and confidence. No material findings is a valid
pass, and optional preferences do not block. Scoped receipts record pass or fail as evidence only;
they cannot approve, activate, close, or replace a plan.

Verification commands use `writing-goals-command-manifest/v1` and the argv-only
`assets/preflight-verification-commands.sh`. It resolves executables and syntax-checks only
supported `bash|sh|zsh -n` forms; it never executes arbitrary commands or treats prose as proof.
The host derives that manifest from the frozen plan's exact `execution_recipe.evidence` entries and
binds its digest to the frozen plan before treating a passing preflight as a hard gate. The shipped
helper validates the manifest itself; it does not compare it with a plan. Without that host binding,
its output is cooperative preflight evidence only.

The receipt fields are not trusted provenance by themselves. The host owns independent dispatch
identity and must enforce the validator on the presentation path for this to be a hard gate; absent
that integration, the receipt is evidence of a cooperative process step only.

## Approval and activation

The host stores approval separately from the immutable plan. Before activation, a protected
approval attestation binds the exact objective digest, plan digest, approver identity, approval
timestamp, and revocation status. A new digest or revocation requires new approval; the receipt
does not duplicate scope or bounds already bound by the plan.

The host also stores a protected preflight record that proves a green verification baseline and
the frozen verification-surface digest before maker work. The full-tier validator checks the
record bindings; it does not select work or create a scheduler.

## Authority and derived records

Planner, challenger, and reviewer read the canonical plan and this recipe rather than copying
policy into prompts. A role capsule, planning receipt, and review-packet gate are rendered on demand
from a plan manifest and explicit inputs; they are derived, ephemeral outputs, not plan, dispatch,
selection, or approval state. The review-packet gate must pass before the derived packet is shown to
the human.

An activatable successor revision is a complete, self-contained canonical plan: it binds every
retained goal and the complete frozen execution order through its own manifest. A narrow correction
to an already completed revision is untrusted evidence only; it must not claim activation or
terminal/release authority. This prevents a partial patch from silently becoming a second plan.

Do not create a separate planning spec, ticket, map, or hierarchy to hold planning state; heuristics
are not state. When shared outcome, ownership, or status tracking is needed, use `/track-work` to
reuse or create the canonical issue, and do not duplicate the detailed plan there. Scope narrowing
requires approval; return to the user when it changes approved intent.
