---
okf_version: "0.2"
---

# Examples

These examples demonstrate the contract shape. Commands, paths, and targets must be
derived from or approved for the repository where the goal will run.

## Native Codex goal

A native goal should fit the parent outcome and its proof in a few lines. It may point to a longer
contract when the work needs more detail, but the pointer does not replace acceptance criteria:

```text
Objective: checkout p95 latency is below 120 ms while checkout correctness and the public API remain intact.
Acceptance: `bash benchmarks/checkout/run.sh` exits 0 with p95 < 120 ms; `bash tests/checkout/run.sh` exits 0 with no FAIL lines.
Constraints: use repository fixtures only; do not change the public API or weaken correctness checks.
Stop: finish when both checks pass; if the benchmark or proof is unavailable, report the specific blocker.
Details: goals/checkout-p95.md
```

## Small vertical slice

```text
Outcome: expired sessions are rejected.
Read first: src/session.sh, tests/test_login.sh
Acceptance: `bash tests/test_login.sh` exits 0 with "ok: expired session rejected" and `PASS: 1 assertion`; `bash tests/run.sh` exits 0 with no FAIL lines.
Constraints: preserve the session format and existing tests; change only the focused authentication behavior.
Code quality: follow the local pattern and avoid introducing an abstraction that does not help this outcome.
Stop: finish when both checks pass; if the focused proof cannot run or a broader session-format change is needed, report the blocker and ask for the specific decision.
Documentation: not applicable; the behavior and interface do not change.
```

The contract names the result and proof. It does not require an implementation plan, scenario matrix,
or log for each edit.

## Documentation change

```text
Outcome: the goal guide describes the current verification command and its actual pass signal.
Read first: shared/method.md, docs/quickstart.md, tests/test_docs.sh
Acceptance: `bash tests/test_docs.sh` exits 0 and its final line matches `^PASS: [0-9]+ assertions$`; `bash tests/run.sh` exits 0 with no FAIL lines.
Constraints: keep protected runtime and security claims accurate; do not add dependencies.
Documentation: update the canonical guide and link to it from the README.
Alternatives: keep duplicated instructions only if they serve a distinct reader need; otherwise link to the canonical source.
Stop: finish when the docs check and full suite pass; report any unavailable evidence rather than claiming success.
```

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

## Independent readability

A useful contract lets a reader understand the outcome, its proof, and any material limits without
depending on the maker's summary. Make the command and pass signal concrete. Use a fresh challenge
when it can resolve material uncertainty or when a full protected plan requires it; an ordinary
lightweight goal does not need a second agent.
