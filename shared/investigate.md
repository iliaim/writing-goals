---
okf_version: "0.2"
---

# Investigate the repository and its checks

Before authoring a goal, find the strongest available verification, its exact command, and its
scope. Resolve ordinary uncertainty through repository inspection or a safe check. Ask when a
material choice or unavailable fact belongs to the user.

## 1. Enumerate verification surfaces — then rank, don't grab the first

A *surface* is anything a fresh checker can observe to confirm the outcome without trusting the doer.
List every candidate for **this** outcome, then pick the **strongest available**:

| Strength | Surface | Proves |
|---|---|---|
| strongest | **Behavioral test** (asserts the outcome) | the feature actually works |
| ↑ | **New test written for this outcome** | the specific change is exercised |
| ↑ | **Integration test** | components work together |
| mid | **Typecheck** | types are consistent (not behavior) |
| ↓ | **Build** compiles | it links (not behavior) |
| ↓ | **Lint** clean | style/rules (not behavior) |
| ↓ | **Generated-artifact-exists** | a file/output was produced |
| ↓ | **Empty-queue** / job drained | a process ran to completion |
| weak | **Screenshot / visual diff** | pixels changed |
| weakest | **Human check** | needs a person |

**Rule — surface validity ≠ existence.** A green build / typecheck / lint proves the code *compiles*,
never that the feature *works*. The presence of a surface says nothing about whether it validates the
goal. So: rank surfaces against the outcome; if the goal is **behavioral** but only a weak proxy
exists (build/lint/typecheck), the gate is a proxy — **say so plainly in the goal**, and if nothing
behavioral can be built or the human needs a real guarantee → **MUST-ASK**. Never silently gate a
behavioral outcome on a proxy and call it done.

## 2. Find the EXACT command — by reading config

Confirm the command **exists** by reading, in this order of authority:

| Ecosystem | Read | Look for |
|---|---|---|
| Node | `package.json` → `scripts` | `test`, `test:e2e`, `typecheck`, `build`, `lint` |
| Make | `Makefile` | `test:`, `check:` targets |
| CI (ground truth) | `.github/workflows/*.yml`, `.gitlab-ci.yml` | the command CI actually runs |
| Python | `pyproject.toml`, `tox.ini`, `pytest.ini`, `noxfile.py` | `pytest` args, markers, `[tool.*]` |
| Rust | `Cargo.toml` | `cargo test`, workspace members |
| Go | tree | `go test ./...`, build tags |

- Confirm the command and read its implementation before running it. Use CI configuration to
  identify the checks that actually run for changes.
- Choose safe, proportionate discovery checks. Inspect a command first if it could modify shared
  state, access external services, or incur costs.

## 3. Check whether the result is reliable

Review known failures and test setup for dependencies on time, order, network, shared state, or
randomness. If a check is flaky, diagnose and stabilize it or use a reliable behavioral check
that covers the same acceptance criterion. Repeated green runs alone do not resolve known
flakiness. When dependable evidence is unavailable, record the limitation and ask only if it
changes the required proof.

## 4. Run checks at the scope of the outcome

Find the owning package from the implementation and workspace configuration. Run its targeted
checks first and add repository-wide checks when the change crosses package boundaries or the
project's acceptance command requires them. Ask about package scope only when the intended
outcome remains materially ambiguous after inspection.

## 5. Environment baseline — proportionate to the tier

- **Lightweight contract:** run a safe, scoped baseline check before changes when practical. If it
  is slow, networked, costly, or side-effectful, record that it was not run and why; do not run it
  merely to satisfy policy.
- **Full protected plan:** the host must establish a green baseline before maker activation and
  retain the preflight evidence in protected authority.
- A baseline **red** is reported as pre-existing; never "fix" it by editing, skipping, or deleting
  the verification surface. Escalate when it prevents distinguishing the requested change from the
  environment.

## 6. Map findings → classify (feeds SKILL.md)

| Finding | Class |
|---|---|
| Test/build command located in config | **DERIVE-then-CONFIRM** (log if it resolved ambiguity) |
| File paths, iteration cap, *relative* improvement target | **DERIVE-then-CONFIRM** |
| Absolute threshold (coverage %, latency SLA, "fast enough") | **MUST-ASK** — never invent |
| Determinism unknown / suite flaky | **DERIVE-then-CONFIRM** by investigating reliability. Ask if the required proof remains unavailable. |
| Which package (ambiguous monorepo) | **MUST-ASK** |
| Only a weak proxy for a behavioral goal | **MUST-ASK** |
| Definition-of-done / constraints that must not regress | **MUST-ASK** |

**Worked example.** For “make the checkout API faster,” find the checkout package and its benchmark,
then inspect the workload and measure variation before using a result as acceptance evidence.
Record an agreed relative target against the measured baseline, or obtain the absolute target from
the user when the outcome depends on one.
