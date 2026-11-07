#!/usr/bin/env bash
# G08's host adapters are intentionally thin. These assertions test declared,
# fixture-supported wiring; static templates do not prove live host behavior.
set -u
. "$(dirname "$0")/testlib.sh"

claude_skill="$REPO_DIR/claude/SKILL.md"
codex_skill="$REPO_DIR/codex/SKILL.md"
claude_hooks="$REPO_DIR/claude/hooks.json.tmpl"
codex_hooks="$REPO_DIR/codex/hooks.json.tmpl"

for skill in "$claude_skill" "$codex_skill"; do
  assert_file_contains "$skill" '^description: Write and follow an outcome-focused goal for multi-turn or unattended work\.' \
    'G08_SKILL_ROUTING: description names the skill outcome and recurring-work trigger'
  assert_file_contains "$skill" 'Use when success needs observable proof; skip direct one-shot edits with no useful verification boundary\.$' \
    'G08_SKILL_ROUTING: description includes positive and negative routing conditions'
done

for file in "$claude_hooks" "$codex_hooks"; do
  TEST_COUNT=$((TEST_COUNT + 1))
  if [ -f "$file" ] && jq -e . "$file" >/dev/null 2>&1; then
    pass "G08_ADAPTER_CONTRACT_MISSING: $file is valid JSON"
  else
    fail "G08_ADAPTER_CONTRACT_MISSING: $file must exist as valid JSON"
  fi
done

assert_file_contains "$claude_hooks" '"Stop"' 'G08_NATIVE_ADAPTERS: Claude registers Stop'
assert_file_contains "$claude_hooks" '"PreToolUse"' 'G08_NATIVE_ADAPTERS: Claude registers PreToolUse'
assert_file_contains "$claude_hooks" '"Bash"' 'G08_NATIVE_ADAPTERS: Claude limits deny coverage to Bash'
assert_file_contains "$claude_hooks" 'gate\.claude\.sh' 'G08_NATIVE_ADAPTERS: Claude uses its Stop gate'
assert_file_contains "$claude_hooks" 'deny-list\.sh' 'G08_NATIVE_ADAPTERS: Claude uses the payload policy hook'
assert_file_contains "$codex_hooks" '"Stop"' 'G08_NATIVE_ADAPTERS: Codex registers Stop'
assert_file_contains "$codex_hooks" '"PreToolUse"' 'G08_NATIVE_ADAPTERS: Codex registers PreToolUse'
assert_file_contains "$codex_hooks" '"Bash"' 'G08_NATIVE_ADAPTERS: Codex supports Bash/unified execution only'
assert_file_contains "$codex_hooks" '"apply_patch"' 'G08_NATIVE_ADAPTERS: Codex supports apply_patch only when validated'
assert_file_contains "$codex_hooks" 'gate\.codex\.sh' 'G08_NATIVE_ADAPTERS: Codex uses its Stop gate'
assert_file_contains "$codex_hooks" 'deny-list\.sh' 'G08_NATIVE_ADAPTERS: Codex uses the payload policy hook'

assert_file_contains "$claude_skill" 'sandbox-exec|OS-level sandbox' 'G08_PROXY_LABELS: Claude requires an OS sandbox'
assert_file_contains "$codex_skill" 'sandbox-exec|OS-level sandbox' 'G08_PROXY_LABELS: Codex requires an OS sandbox'
assert_file_contains "$claude_skill" 'independent challenge when it can resolve material scope' 'G08_CHALLENGE_GATE: Claude uses challenge when it can resolve material uncertainty'
assert_file_contains "$codex_skill" 'independent challenge when it can resolve material scope' 'G08_CHALLENGE_GATE: Codex uses challenge when it can resolve material uncertainty'
assert_file_contains "$claude_skill" 'not a security boundary|not.*containment' 'G08_PROXY_LABELS: Claude labels hooks as a proxy'
assert_file_contains "$codex_skill" 'not a security boundary|not.*containment' 'G08_PROXY_LABELS: Codex labels hooks as a proxy'
assert_file_contains "$claude_skill" 'one `/goal` for the complete user outcome' 'G08_NATIVE_GOAL_CONTRACT: Claude binds one native goal to the parent outcome'
assert_file_contains "$claude_skill" '4,000-character limit|4,000 character limit' 'G08_NATIVE_GOAL_CONTRACT: Claude keeps native goals within the platform limit'
assert_file_contains "$claude_skill" 'Objective: <observable result the user needs>' 'G08_NATIVE_GOAL_CONTRACT: Claude leads with the desired end state'
assert_file_contains "$claude_skill" 'Acceptance: <cumulative measurable result and exact proof command/pass signal>' 'G08_NATIVE_GOAL_CONTRACT: Claude binds outcome to exact proof'
assert_file_contains "$claude_skill" 'Do not prescribe implementation steps' 'G08_NATIVE_GOAL_CONTRACT: Claude leaves the implementation approach open'
assert_file_contains "$claude_skill" 'Details` is navigation only' 'G08_NATIVE_GOAL_CONTRACT: Claude keeps details pointers non-authoritative'
assert_file_contains "$claude_skill" 'frozen `objective_acceptance`' 'G08_NATIVE_GOAL_CONTRACT: Claude derives large-goal criteria from frozen parent acceptance'
assert_file_contains "$claude_skill" 'exact command, exit status' 'G08_NATIVE_GOAL_CONTRACT: Claude surfaces proof because the goal evaluator does not run tools'
assert_file_contains "$claude_skill" 'Ask only when a material outcome' 'G08_NATIVE_GOAL_CONTRACT: Claude asks only for material ambiguity'
assert_file_contains "$claude_skill" 'wc -m' 'G08_NATIVE_GOAL_CONTRACT: Claude checks the platform character limit'
assert_file_contains "$codex_skill" 'one native Codex goal' 'G08_NATIVE_GOAL_BINDS_PARENT: Codex documents one parent goal'
assert_file_contains "$codex_skill" 'Desired end state.*one observable result' 'G08_NATIVE_GOAL_CONTRACT: Codex leads with the desired end state'
assert_file_contains "$codex_skill" 'Acceptance and proof.*cumulative measurable result' 'G08_NATIVE_GOAL_CONTRACT: Codex binds outcome to exact proof'
assert_file_contains "$codex_skill" '[Dd]o not prescribe implementation steps' 'G08_NATIVE_GOAL_CONTRACT: Codex leaves the implementation approach open'
assert_file_contains "$codex_skill" '`Details` is navigation only' 'G08_NATIVE_GOAL_CONTRACT: Codex keeps details pointers non-authoritative'
assert_file_contains "$codex_skill" 'parent acceptance from the frozen `objective_acceptance`' 'G08_NATIVE_GOAL_CONTRACT: Codex derives parent criteria from the frozen plan'
assert_file_contains "$codex_skill" 'parent acceptance' 'G08_NATIVE_GOAL_BINDS_PARENT: Codex binds the native goal to parent acceptance'
assert_file_contains "$codex_skill" 'exact commands, exits, and relevant output' 'G08_NATIVE_GOAL_CONTRACT: Codex surfaces exact verification evidence'
assert_file_contains "$codex_skill" 'Ask only when a material outcome' 'G08_NATIVE_GOAL_CONTRACT: Codex asks only for material ambiguity'
assert_file_contains "$claude_skill" 'Exact-plan receipt validation is required for full protected plans only' 'G08_CHALLENGE_GATE: Claude reserves exact receipt validation for full plans'
assert_file_contains "$codex_skill" 'Exact-plan receipt validation is required for full protected plans only' 'G08_CHALLENGE_GATE: Codex reserves exact receipt validation for full plans'
assert_file_contains "$claude_skill" 'not a routine' 'G08_CHALLENGE_GATE: Claude has no routine lightweight challenge gate'
assert_file_contains "$codex_skill" 'not a routine' 'G08_CHALLENGE_GATE: Codex has no routine lightweight challenge gate'
assert_not_contains "$(cat "$claude_skill" "$codex_skill")" 'Positive scenario:|Negative scenario:|Edge case:' 'G08_NATIVE_GOAL_CONTRACT: adapters do not require scenario triplets'
assert_file_contains "$codex_skill" '/goal <objective>' 'G08_NATIVE_GOAL_COMMAND: Codex documents the conditional native goal invocation'
assert_file_contains "$codex_skill" '`/goal` to inspect it and the goal progress controls above the composer' 'G08_NATIVE_GOAL_COMMAND: Codex documents native goal UI controls'
assert_file_contains "$codex_skill" 'pause or resume the goal' 'G08_NATIVE_GOAL_COMMAND: Codex documents goal pause/resume UI controls'
assert_file_contains "$codex_skill" 'edit the goal text, or clear the goal' 'G08_NATIVE_GOAL_COMMAND: Codex documents goal edit/clear UI controls'
assert_file_contains "$codex_skill" 'codex exec resume' 'G08_NATIVE_GOAL_COMMAND: Codex preserves the protected continuation command'
assert_not_contains "$(cat "$codex_skill")" '/goal[[:space:]]+(pause|resume|clear)([[:space:]]|$)' 'G08_NATIVE_GOAL_COMMAND: Codex has no unsupported slash lifecycle commands'
assert_not_contains "$(cat "$codex_skill")" 'documented[[:space:]]+edit[[:space:]]+command' 'G08_NATIVE_GOAL_COMMAND: Codex has no unsupported edit command wording'
assert_file_contains "$codex_skill" 'only when.*available|when.*available.*active Codex surface' 'G08_NATIVE_GOAL_COMMAND: Codex bounds native goal applicability'
assert_file_contains "$codex_skill" 'custom continuation workflow' 'G08_NATIVE_GOAL_COMMAND: Codex preserves the custom workflow fallback'
assert_file_contains "$codex_skill" 'lifecycle authority' 'G08_NATIVE_GOAL_COMMAND: Codex separates native goal tracking from lifecycle authority'
assert_file_contains "$codex_skill" '[Cc]hild completion cannot complete the parent' 'G08_NATIVE_GOAL_BINDS_PARENT: child completion cannot complete the parent'
assert_not_contains "$(cat "$codex_skill")" 'MCP tools.*PreToolUse|most other local function tools.*PreToolUse|Hosted tools.*excluded' 'G08_PROXY_LABELS: Codex makes no unvalidated broader coverage claim'

native_parent_fixture="$REPO_DIR/tests/fixtures/host-isolation/codex-native-parent.sh"
run_command bash "$native_parent_fixture" 'objective-20260729' 'run-42' 'objective-20260729/run-42' child_success incomplete attempt_native_parent_completion
assert_status 73 'G08_PREMATURE_NATIVE_COMPLETION_REJECTED: child success cannot complete an incomplete parent'
assert_contains "$(cat "$RUN_OUT")" '^REJECT: child success cannot complete an incomplete native parent goal$' 'G08_PREMATURE_NATIVE_COMPLETION_REJECTED: fixture records the native-completion rejection'

run_command bash "$native_parent_fixture" 'objective-20260729' 'run-42' 'objective-20260729/run-42' child_success incomplete explicit_resume
assert_success 'G08_EXPLICIT_RESUME: incomplete parent resumes instead of completing natively'
assert_contains "$(cat "$RUN_OUT")" '^RESUME: retain the parent goal and dispatch the next frozen-order child$' 'G08_EXPLICIT_RESUME: fixture preserves the bound parent and next child'

run_command bash "$native_parent_fixture" 'objective-20260729' 'run-42' 'child-goal/run-42' child_success incomplete explicit_resume
assert_status 64 'G08_NATIVE_GOAL_BINDS_PARENT: a child binding is rejected in place of the complete objective/run'

finish_tests
