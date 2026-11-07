#!/usr/bin/env bash
# Protected G03 oracle: validates planning discipline without introducing a
# separate planning artifact or lifecycle state machine.
set -u
. "$(dirname "$0")/testlib.sh"

workflow="$REPO_DIR/shared/workflow.md"
recipe="$REPO_DIR/shared/planning-recipe.md"
template="$REPO_DIR/assets/goal.md.tmpl"
fixture="$REPO_DIR/tests/fixtures/planning/planning-contracts.tsv"
rejected="$REPO_DIR/tests/fixtures/planning/rejected-artifacts.txt"

fail_missing_contract() {
  printf '%s\n' 'FAIL: G03_PLANNING_CONTRACT_MISSING' >&2
  exit 1
}

# Keep this initial check deterministic. A missing policy is the intended red;
# fixture, parser, or host-version failures are wrong-red failures.
[ -f "$workflow" ] || fail_missing_contract
[ -f "$recipe" ] || fail_missing_contract
[ -f "$template" ] || fail_missing_contract
[ -f "$fixture" ] || fail_missing_contract
[ -f "$rejected" ] || fail_missing_contract

planning_surface="$(cat "$workflow" "$template")"
while IFS=$'\t' read -r assertion_id pattern; do
  case "$assertion_id" in ''|'#'*) continue ;; esac
  assert_contains "$planning_surface" "$pattern" "$assertion_id: canonical workflow or goal template carries the planning rule"
done < "$fixture"

assert_file_contains "$workflow" 'credible alternatives.*rejection reasons|alternatives.*rejection reasons' \
  'G03_ALTERNATIVE_REJECTION: planning records credible alternatives and why rejected'
assert_file_contains "$workflow" 'A human approves the frozen plan before' \
  'G03_APPROVAL_BARRIER: no maker dispatch or activation precedes plan approval'
assert_file_contains "$workflow" 'user-visible review packet|review packet.*canonical plan' \
  'G03_PLAN_REVIEW_PACKET: full-tier planning presents phases and deliverables for user review'
assert_file_contains "$workflow" 'validate-review-packet|challenge.*before.*render|challenge.*before.*present' \
  'G03_PLAN_CHALLENGE_GATE: challenge passes before the review packet is presented'
assert_file_contains "$recipe" 'command level|syntax/argument smoke check' \
  'G03_COMMAND_PREFLIGHT: exact verification commands are preflighted before challenge dispatch'
assert_file_contains "$workflow" 'approve, request revision, change scope, pause, or cancel' \
  'G03_PLAN_REVIEW_OUTCOMES: full-tier planning records the available user review outcomes'
assert_file_contains "$template" 'Desired end state.*observable result' \
  'G03_TEMPLATE_OUTCOME: lightweight contract names its observable outcome'
assert_file_contains "$template" 'Scope.*included and excluded paths' \
  'G03_TEMPLATE_SCOPE: lightweight contract records scope when needed'
assert_file_contains "$template" '^## Proof$' \
  'G03_TEMPLATE_CHECKS: lightweight contract names a concise proof surface'
assert_file_contains "$template" 'Exact command or evidence' \
  'G03_TEMPLATE_CHECKS: lightweight contract names exact verification evidence'
assert_file_contains "$template" 'Credible alternatives' \
  'G03_TEMPLATE_ALTERNATIVES: lightweight contract records material alternatives without a quota'
assert_file_contains "$template" 'Read first' \
  'G03_TEMPLATE_READ_FIRST: lightweight contract records sources when useful'
assert_file_contains "$template" '^## Constraints and boundaries$|\*\*Preserve:\*\*' \
  'G03_TEMPLATE_CONSTRAINTS: lightweight contract records material preservation constraints'
assert_file_contains "$template" '^## Completion and stop$|Blocked handoff' \
  'G03_TEMPLATE_STOP_RULE: lightweight contract has a terminal stop and blocked handoff'
assert_file_contains "$template" 'Add a checkpoint only when it materially helps review or resumption' \
  'G03_TEMPLATE_CHECKPOINTS: lightweight checkpoints are conditional on usefulness'
assert_file_contains "$template" '\*\*Documentation:\*\*' \
  'G03_TEMPLATE_DOCUMENTATION: lightweight contract records focused documentation impact'
assert_not_contains "$(cat "$template")" 'Challenge receipt|pre-freeze challenge' \
  'G03_TEMPLATE_CHALLENGE: lightweight contracts do not require full-tier challenge metadata'

while IFS= read -r artifact; do
  case "$artifact" in ''|'#'*) continue ;; esac
  assert_contains "$planning_surface" "(no|without|reject).*${artifact}" \
    "G03_REJECTED_PLANNING_ARTIFACTS: policy rejects new $artifact planning state"
done < "$rejected"

finish_tests
