---
okf_version: "0.2"
---

# Examples

These examples demonstrate the contract shape. Commands, paths, and targets must be
derived from or approved for the repository where the goal will run.

## Native Codex goal

Use a native goal only after investigation has identified the outcome, proof, and boundaries. If a
material part remains unclear, first state that understanding in plain English and obtain approval;
do not re-ask when the user's intent is already clear. This example keeps every decision separate:

```text
Objective: reduce checkout p95 latency below 120 ms without weakening checkout correctness
Read first: services/checkout/, benchmarks/checkout/, tests/checkout/, docs/performance.md

## Outcome
Given: the checkout benchmark uses the committed representative fixture
When: the focused checkout change is complete
Then: checkout p95 latency is below 120 ms
Positive scenario: the representative cart completes below 120 ms p95
Negative scenario: an unsupported checkout request remains rejected without starting payment
Edge case: an empty cart reports its existing validation error without entering the latency sample

## Verification surface
Evidence: bash benchmarks/checkout/run.sh and bash tests/checkout/run.sh
Given: the benchmark reports p95 for the committed fixture and the suite exercises checkout correctness
When: both commands are rerun after the change
Then: the benchmark exits 0 and reports p95 < 120 ms; the suite exits 0 with no FAIL lines
Positive scenario: the committed representative fixture reports p95 < 120 ms
Negative scenario: an invalid fixture causes a nonzero benchmark exit, never a latency pass
Edge case: a partial benchmark report is treated as unavailable evidence and blocks completion

## Constraints
Preserve: checkout correctness, public API compatibility, and the existing regression suite
Given: those preservation requirements are the accepted baseline
When: Codex changes checkout performance code
Then: the correctness suite remains green and no public API changes
Positive scenario: representative checkout remains correct after the performance change
Negative scenario: any checkout correctness failure rejects the latency result
Edge case: a compatibility-sensitive client continues using the unchanged public checkout API

## Boundaries
Allowed: services/checkout/, benchmarks/checkout/, tests/checkout/, repository-local tools and fixtures
Forbidden: other services, production data, external benchmarks, and new dependencies
Given: the allowed repository-local resources are sufficient
When: Codex investigates, changes, or verifies the work
Then: only allowed resources are used; widening a boundary needs approval
Positive scenario: the benchmark runs solely with committed local fixtures
Negative scenario: a request to query production data stops for approval
Edge case: a generated local benchmark file remains inside the listed benchmark path

## Iteration policy
Given: an experiment produced a benchmark or test result
When: choosing the next experiment
Then: record the hypothesis, change, and result; choose the next lowest-risk, highest-evidence action
Positive scenario: a profile identifies a bounded checkout hot path for the next experiment
Negative scenario: a repeated unchanged benchmark failure stops the retry and triggers reassessment
Edge case: conflicting profile and benchmark evidence requires a reproducing experiment first

## Blocked stop condition
Given: the benchmark cannot run, the threshold cannot be tested, or no defensible path remains
When: that condition is evidenced
Then: do not claim success; report attempted paths, evidence gathered, blocker, and the specific input, access, or decision that unlocks progress
Positive scenario: the required benchmark fixture is unavailable after every approved repository-local recovery path is exhausted, so the full blocked handoff is reported
Negative scenario: one benchmark failure still has a defensible profile-guided experiment, so Codex continues rather than declaring the goal blocked
Edge case: a host budget stop reports incomplete evidence and the next useful step, never success

Document: docs/performance.md records the benchmark target and result
Details (optional): goals/checkout-p95.md
Checkpoint: current phase=benchmark iteration; exact evidence observed=checkout benchmark exited 0 with p95 127 ms; next gate=profile the measured checkout hot path; blocker/decision needed=none
Stop when: Outcome, Verification surface, Constraints, Boundaries, and Iteration policy criteria plus named proof pass, OR the Blocked stop condition is evidenced and its complete non-success handoff is reported
```

## Small vertical slice

```text
Objective:     reject expired sessions with a regression-tested authentication change
Read first:    AGENTS.md, src/session.sh, tests/test_login.sh

## Outcome
Given:         expired sessions are part of the authentication baseline
When:          the focused authentication change is complete
Then:          expired sessions are rejected
Positive scenario: an expired session is rejected
Negative scenario: a malformed session remains rejected safely
Edge case:    a session expiring during validation is rejected

## Verification surface
Evidence:       bash tests/test_login.sh and bash tests/run.sh
Given:          the focused test exercises expiry behavior
When:           both commands run after the change
Then:           the focused test exits 0 with "ok: expired session rejected" and "PASS: 1 assertion"; the suite exits 0 with no FAIL lines
Positive scenario: the expiry fixture reports its named pass signal
Negative scenario: a broken expiry path produces a nonzero focused test
Edge case:    unavailable test infrastructure blocks completion rather than passing by proxy

## Constraints
Given:          tests/test_login.sh and existing authentication behavior are protected
When:           Codex changes src/session.sh
Then:           no test is weakened and no dependency is added
Positive scenario: the unchanged test passes after the bounded code edit
Negative scenario: editing or narrowing the acceptance test is rejected
Edge case:    an incompatible session storage change needs separate approval

## Boundaries
Given:          src/session.sh and repository-local tests are sufficient
When:           Codex investigates, changes, or verifies
Then:           only src/session.sh and repository-local tools are used
Positive scenario: the code edit stays in src/session.sh
Negative scenario: a new dependency or external system is refused
Edge case:    a generated local test artifact remains under the test path

## Iteration policy
Given:          a test result exists
When:           choosing the next action
Then:           record hypothesis, change, and result; choose the next lowest-risk, highest-evidence action
Positive scenario: a focused failure identifies a bounded source edit
Negative scenario: the same failure without a new diagnosis stops and reassesses
Edge case:    conflicting test output requires a reproducing check first

## Blocked stop condition
Given:          no defensible in-bound code or test path remains
When:           that condition is evidenced
Then:           report attempted paths, evidence, blocker, and the input or decision that unlocks progress without claiming success
Positive scenario: unavailable required test access after approved recovery paths produces the complete handoff
Negative scenario: a defensible next diagnosis means continue, not blocked
Edge case:    a budget limit reports incomplete progress and the next useful step

Document:      no documentation path is authorized or required for this code-only slice; derive or obtain an approved target before a separate documentation slice
Details (optional): goals/expired-session.md
Checkpoint:    current phase=implementation; exact evidence observed=bash tests/test_login.sh exited 0 and reported "ok: expired session rejected" and "PASS: 1 assertion"; next gate=bash tests/run.sh; blocker/decision needed=none
Alternatives:  expand the session storage schema -- rejected because it is out of scope for this behavior change
Stop when:     Outcome, Verification surface, Constraints, Boundaries, and Iteration policy proof pass, or the Blocked stop condition is evidenced and its non-success handoff is reported
```

Why this is well formed:

- it delivers one observable behavior;
- the behavioral check is stronger than the full-suite regression proxy;
- the maker cannot edit the named acceptance test;
- a reviewer can rerun both commands when proportionate; and
- normal work escalates repeated red rather than carrying a universal numeric cap.

## Documentation change

```text
Objective:     update agent-facing documentation without changing the contract or installer behavior
Read first:    shared/method.md, README.md, docs/quickstart.md, tests/test_docs.sh

## Outcome
Given:         the public guides are the documented baseline
When:          the focused documentation change is complete
Then:          the guides describe the current contract consistently
Positive scenario: a reader finds the intended current guidance in both guides
Negative scenario: contradictory guidance is not introduced
Edge case:    an intentionally unchanged guide is recorded with a reason

## Verification surface
Evidence:       bash tests/test_docs.sh and bash tests/run.sh
Given:          the documentation tests exercise the public contract shape
When:           both checks run after the change
Then:           test_docs exits 0 and its final line matches `^PASS: [0-9]+ assertions$`; the full suite exits 0 with no FAIL lines
Positive scenario: the focused documentation test reports its named pass signal
Negative scenario: a missing or stale required statement fails the focused test
Edge case:    a full-suite environment failure is reported separately from documentation evidence

## Constraints
Given:          installer, safety, and verification boundaries are protected
When:           Codex edits README.md and docs/quickstart.md
Then:           those boundaries remain unchanged and tests/test_docs.sh is not weakened
Positive scenario: current behavior remains documented without contract changes
Negative scenario: changing installer behavior or deleting a check is rejected
Edge case:    a user-visible configuration change requires a separate approved slice

## Boundaries
Given:          README.md, docs/quickstart.md, and repository-local checks are sufficient
When:           Codex investigates, changes, or verifies
Then:           only those paths and local tools are used
Positive scenario: edits remain in the named guides
Negative scenario: external publishing or installer changes are refused
Edge case:    a linked but unchanged guide is retained with a documented rationale

## Iteration policy
Given:          a documentation check produces evidence
When:           choosing the next action
Then:           record hypothesis, change, and result; choose the next lowest-risk, highest-evidence action
Positive scenario: a precise failed assertion identifies the next prose correction
Negative scenario: blind wording retries stop and reassess
Edge case:    conflicting documentation claims require source-of-truth inspection first

## Blocked stop condition
Given:          no defensible in-bound documentation change remains
When:           that condition is evidenced
Then:           report attempted paths, evidence, blocker, and the unlock without claiming success
Positive scenario: missing product wording after approved local research produces a complete handoff
Negative scenario: an available source-of-truth check means continue, not blocked
Edge case:    an enforced budget reports incomplete progress and the next useful step

Document:      update README.md and docs/quickstart.md; record any intentionally unchanged guide
Details (optional): goals/docs-contract.md
Checkpoint:    current phase=documentation; exact evidence observed=bash tests/test_docs.sh exited 0 and reported PASS: [0-9]+ assertions; next gate=bash tests/run.sh; blocker/decision needed=none
Alternatives:  add a new guide or change installer behavior -- rejected because the public contract and installer behavior are out of scope
Stop when:     Outcome, Verification surface, Constraints, Boundaries, and Iteration policy proof pass, or the Blocked stop condition is evidenced and its non-success handoff is reported
```

This is a contract-level check of required documentation structure. It does not prove that every
reader will understand the prose, so a human or fresh-context editorial review remains valuable.

## Larger approved objective

A specification that needs multiple genuinely independent, verifiable slices can use a shallow workspace plan:

```text
plans/p01/
  objective.md
  goals/g01-walking-skeleton.md
  goals/g02-feature-a.md
  goals/g03-feature-b.md
  goals/g04-integration.md
```

Each node has its own task class, exact acceptance command, and protected iteration condition.
Dependencies form an acyclic graph. Goals that write shared files or have semantic dependencies
remain serialized.
See [`../shared/chaining.md`](../shared/chaining.md).

## Evidence

Record the observed result, retaining full output when it helps diagnosis:

```text
$ bash tests/test_login.sh
ok: expired session rejected
PASS: 1 assertion
$ echo $?
0
```

The output above is illustrative, not evidence for this repository. Real completion evidence must
come from a fresh run in the target checkout and include the exact exit code.

## Anti-patterns

| Avoid | Why it fails | Replace with |
|---|---|---|
| “Improve test coverage” | No approved target or exact check | Ask for the target, then name the coverage command and threshold |
| “Make it faster” | No baseline or success number | Use an approved absolute SLA or a recorded relative target |
| “Run the tests” | The command and pass signal are missing | Name the exact scoped command and required exit/result |
| “Keep trying until it works” | An unbounded retry loop | Escalate repeated red; use a protected iteration cap for full-tier work |
| “Build passes, therefore behavior works” | Build is only a proxy | Prefer a behavioral or integration check |
| Maker edits the failing test | Verification surface is compromised | Freeze the acceptance surface before implementation |
| Hook equals sandbox | A cooperative guardrail is mistaken for containment | Use OS isolation and treat hooks as defense in depth |

## Second-agent test

Before execution, ask whether a fresh agent could confirm completion from only:

- the contract;
- the named files; and
- the exact command plus observed exit/result.

If confirmation requires trusting the maker's prose, the goal is not ready.
