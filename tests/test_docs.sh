#!/usr/bin/env bash
set -u
. "$(dirname "$0")/testlib.sh"

method="$REPO_DIR/shared/method.md"
claude="$REPO_DIR/claude/SKILL.md"
codex="$REPO_DIR/codex/SKILL.md"
template="$REPO_DIR/assets/goal.md.tmpl"
readme="$REPO_DIR/README.md"
codex_metadata="$REPO_DIR/codex/agents/openai.yaml"

extract_fenced_block() {
  local file="$1" heading="$2"
  awk -v heading="$heading" '
    $0 == "## " heading { in_section=1; next }
    in_section && !opened && /^## / { exit }
    in_section && !opened && /^```text$/ { opened=1; next }
    in_section && opened && /^```$/ { closed=1; exit }
    in_section && opened && $0 != "" { has_body=1; print }
    END {
      if (!in_section || !opened || !closed || !has_body) exit 2
    }
  ' "$file"
}

assert_example_shape() {
  local contract="$1" label="$2"
  assert_contains "$contract" '^Outcome:[[:space:]]+[^[:space:]]' "$label names the desired result"
  assert_contains "$contract" '^(Acceptance|Proof):[[:space:]]+[^[:space:]]' "$label names observable proof"
  assert_contains "$contract" '^Constraints?:[[:space:]]+[^[:space:]]' "$label records material constraints"
  assert_contains "$contract" '^Stop:[[:space:]]+[^[:space:]]' "$label names completion and stop conditions"
  assert_not_contains "$contract" '^Given:|^When:|^Positive scenario:|^Negative scenario:|^Edge case:|^Step [0-9]+:' "$label avoids mandatory scenario matrices and implementation steps"
}
assert_file_contains "$method" 'lightest useful tier|Choose.*tier' 'canonical shared method documents triage'
assert_file_contains "$method" 'investigat' 'canonical shared method documents investigation'
assert_file_contains "$method" 'MUST-ASK|DERIVE' 'canonical shared method documents fact classification'
assert_file_contains "$method" 'Resolve context before authoring|Resolve.*context' 'canonical shared method resolves session context before authoring'
assert_file_contains "$method" 'decision packet' 'canonical shared method presents recommended options for material ambiguity'
assert_file_contains "$method" 'parent outcome' 'canonical shared method retains the end-to-end user outcome'
assert_file_contains "$method" 'Plan only when coordination needs it' 'canonical shared method uses plans only when coordination needs them'
assert_file_contains "$method" 'protected host authority remains the only source' 'canonical shared method keeps full-tier cursor selection outside conversational prose'
assert_file_contains "$method" 'exact checks and pass signals' 'canonical shared method requires proof of the requested outcome'
assert_file_contains "$method" 'Observed result' 'canonical shared method records outcome evidence'
assert_file_contains "$method" 'gate' 'canonical shared method documents gates'
assert_file_contains "$method" 'multiple independently executable slices|shallow DAG' 'canonical shared method documents full-plan chaining'
assert_file_contains "$method" 'autonom' 'canonical shared method documents autonomy'
assert_file_contains "$method" 'Iteration caps.*enforceable|iteration cap' 'canonical method requires an enforceable iteration limit for the full tier'
assert_file_contains "$method" 'Time and cost.*estimates|time and cost.*estimates' 'canonical method does not promise unenforceable time or cost stops'
assert_file_contains "$method" 'protected preflight.*baseline|preflight record' 'canonical method requires protected preflight before full-tier maker work'
assert_file_contains "$method" 'read first|read-first' 'canonical method records exact sources to read before authoring'
assert_file_contains "$method" 'non-goals|constraints' 'canonical method requires explicit non-goals and constraints'
assert_file_contains "$method" 'documentation-impact|documentation impact' 'canonical method requires a documentation-impact decision'
assert_file_contains "$method" 'terminal stop rule|stop successfully only when' 'canonical method requires one terminal stop rule'
assert_file_contains "$method" 'new ADR|decision record' 'canonical method requires human review for new decision records'
assert_file_contains "$method" 'Record a checkpoint only when it materially helps review or resumption' 'canonical method makes checkpoints conditional on usefulness'
assert_file_contains "$method" 'update states the current activity' 'canonical method keeps progress updates concise'
assert_file_contains "$claude" 'shared/method.md' 'Claude adapter mandates the canonical shared method'
assert_file_contains "$codex" 'shared/method.md' 'Codex adapter mandates the canonical shared method'
assert_file_contains "$claude" '4,?000' 'Claude adapter documents the official 4,000-character condition limit'
assert_file_contains "$claude" 'stop_hook_active' 'Claude adapter documents stop_hook_active'
assert_file_contains "$claude" 'eight consecutive|8 consecutive' 'Claude adapter documents the eight-consecutive-block limit'
assert_file_contains "$claude" 'By default.*eight consecutive blocks without progress|By default.*8 consecutive blocks without progress' 'Claude adapter states the default no-progress block condition'
assert_file_contains "$claude" 'CLAUDE_CODE_STOP_HOOK_BLOCK_CAP' 'Claude adapter names the platform block-cap override'
assert_file_contains "$claude" 'GOAL_GATE_CAP.*<= 8|GOAL_GATE_CAP.*at least the chosen repository cap' 'Claude adapter keeps repository and platform caps compatible'
assert_file_contains "$codex" 'PreToolUse' 'Codex adapter documents PreToolUse coverage'
assert_file_contains "$codex" 'Bash' 'Codex adapter names Bash PreToolUse coverage'
assert_file_contains "$codex" 'apply_patch' 'Codex adapter names apply_patch PreToolUse coverage'
assert_file_contains "$codex" 'validates only.*Bash' 'Codex adapter explicitly bounds validated PreToolUse coverage'
assert_file_contains "$codex" 'do not infer coverage.*other tool.*payload shape' 'Codex adapter disclaims unvalidated tools and payloads'
assert_not_contains "$(cat "$codex")" 'MCP|Hosted tools|write_stdin' 'Codex adapter makes no stale broad coverage claim'
assert_file_contains "$claude" 'https://code.claude.com/docs/' 'Claude platform facts cite official documentation'
assert_file_contains "$codex" 'https://learn.chatgpt.com/docs/hooks' 'Codex platform facts cite official documentation'
assert_file_contains "$codex" '/goal <objective>' 'Codex adapter documents the conditional native /goal invocation'
assert_file_contains "$codex" '`/goal` to inspect it and the goal progress controls above the composer' 'Codex adapter documents native goal UI controls'
assert_file_contains "$codex" 'pause or resume the goal' 'Codex adapter documents goal pause/resume UI controls'
assert_file_contains "$codex" 'edit the goal text, or clear the goal' 'Codex adapter documents goal edit/clear UI controls'
assert_file_contains "$codex" 'codex exec resume' 'Codex adapter preserves the protected continuation command'
assert_not_contains "$(cat "$codex")" '/goal[[:space:]]+(pause|resume|clear)([[:space:]]|$)' 'Codex adapter has no unsupported slash lifecycle commands'
assert_not_contains "$(cat "$codex")" 'documented[[:space:]]+edit[[:space:]]+command' 'Codex adapter has no unsupported edit command wording'
assert_file_contains "$codex" 'only when.*available|when.*available.*active Codex surface' 'Codex adapter bounds native /goal applicability'
assert_file_contains "$codex" 'Codex slash commands|reference/slash-commands' 'Codex adapter cites current native goal command documentation'
assert_not_contains "$(cat "$codex_metadata")" '/goal' 'Codex UI metadata makes no unsupported /goal claim'
assert_not_contains "$(cat "$REPO_DIR/shared/autonomy.md")" 'Codex caveat:.*shell only|PreToolUse.*intercepts.*shell only' 'shared autonomy policy has no stale Codex shell-only claim'
shared_policy="$(cat "$REPO_DIR"/shared/*.md)"
assert_not_contains "$shared_policy" '`/goal|claude -p|codex exec|--dangerously-skip-permissions|CLAUDE_CODE_|stop_hook_active|#47810|transcript-only|transcript evaluator|Claude Code' 'shared policy contains no known platform-specific invocation or mechanics'

assert_file_contains "$template" 'type: lightweight-goal-contract' 'default template is a lightweight contract'
assert_not_contains "$(cat "$template")" 'status:|drives run-loop' 'lightweight template has no lifecycle authority'
assert_file_contains "$template" '## Outcome' 'lightweight template leads with the user outcome'
assert_file_contains "$template" '## Proof' 'lightweight template binds the outcome to evidence'
assert_file_contains "$template" 'Exact command or evidence' 'lightweight template names an exact proof surface'
assert_file_contains "$template" 'Expected signal' 'lightweight template names an observable pass signal'
assert_file_contains "$template" '## Constraints and boundaries' 'lightweight template records material limits together'
assert_file_contains "$template" 'smallest maintainable change' 'lightweight template includes a code-quality lens'
assert_file_contains "$template" 'measurable property that matters for this surface' 'quality attributes are conditional on relevance'
assert_file_contains "$template" 'likely future-change cost when relevant' 'template considers likely change cost without making it universal'
assert_file_contains "$template" '## Completion and stop' 'lightweight template names the completion condition'
assert_file_contains "$template" 'Return to the user when' 'lightweight template names the human-needed stop'
assert_file_contains "$template" 'Observed result and closure' 'lightweight template records the delivered result'
assert_file_contains "$template" 'Read first' 'lightweight template records exact sources when useful'
assert_file_contains "$template" 'Research evidence' 'lightweight template supports research claims'
assert_file_contains "$template" 'Baseline / observed result' 'one proof row carries expected and observed signals'
assert_not_contains "$(cat "$template")" 'Positive scenario:|Negative scenario:|Edge case:|Revision review scope|Parent completion rollup|Scoped receipt|Impact command|## Delivery plan and user review' 'lightweight template has no mandatory scenario matrix or full-plan fields'

assert_file_contains "$method" 'result the user needs, not a prescribed implementation sequence' 'canonical method prioritizes outcomes over steps'
assert_file_contains "$method" 'optional formats, not required' 'canonical method makes scenario formats optional'
assert_file_contains "$method" 'universal quality checklist' 'canonical method makes quality attributes relevant, not universal'
assert_file_contains "$method" 'Future-proofing means keeping likely changes inexpensive' 'canonical method defines future-proofing without speculative extension work'
assert_file_contains "$method" 'Do not add a plan-approval round trip when the user has clearly authorized the outcome' 'canonical method avoids approval friction for clear authorized work'
assert_file_contains "$method" 'scripts/validate-review-packet.sh' 'canonical method reserves exact receipt validation for the full tier'
assert_file_contains "$method" 'does not attest reviewer identity' 'canonical method does not overstate receipt assurance'
assert_file_contains "$method" 'genuinely independent executable slices' 'canonical method qualifies full-tier multi-slice work'
assert_file_contains "$method" 'plain English.*approval|approval.*plain English' 'canonical method resolves material ambiguity before setting a goal'
assert_file_contains "$method" 'clear.*do not.*ask again|do not.*ask again.*clear' 'canonical method avoids re-confirming clear intent'
assert_file_contains "$method" 'parent outcome and acceptance criteria' 'canonical method keeps native goals tied to parent acceptance'
assert_file_contains "$method" 'frozen `objective_acceptance`' 'canonical method derives full-plan parent criteria from the frozen plan'
assert_file_contains "$method" 'fresh verifier|required.*full tier' 'canonical method preserves full-tier verification'
assert_file_contains "$template" 'manual observation' 'lightweight template allows manual proof when automation is insufficient'
assert_file_contains "$codex_metadata" 'requested end result and the evidence' 'Codex picker leads with result and proof'
assert_file_contains "$codex_metadata" 'leave implementation approach open' 'Codex picker does not prescribe implementation steps'
assert_file_contains "$codex_metadata" 'do not add a review pause to clear, already-authorized work' 'Codex picker avoids routine review friction'
assert_not_contains "$(cat "$codex_metadata")" 'six separate Given/When/Then|positive.*negative.*edge.*scenario' 'Codex picker does not demand scenario triplets'
for adapter in "$claude" "$codex"; do
  assert_file_contains "$adapter" 'desired end state|Desired end state|Objective:' 'native goal leads with the user outcome'
  assert_file_contains "$adapter" 'Acceptance.*proof|Acceptance and proof' 'native goal names observable proof'
  assert_file_contains "$adapter" '[Dd]o not prescribe implementation steps' 'native goal leaves the method open'
  assert_file_contains "$adapter" 'Ask only when a material outcome' 'native goal asks only for unresolved material decisions'
  assert_file_contains "$adapter" 'slice cannot complete the parent|[Cc]hild completion cannot complete the parent' 'native goal cannot complete from a child slice'
  assert_not_contains "$(cat "$adapter")" 'Positive scenario:|Negative scenario:|Edge case:' 'native goal does not require scenario triplets'
done
assert_file_contains "$codex" 'plain English.*approval|approval.*plain English' 'Codex resolves material ambiguity before setting a goal'
assert_file_contains "$codex" 'clear.*do not.*ask again|do not.*ask again.*clear' 'Codex does not re-ask when intent is clear'
assert_file_contains "$method" 'budget stop is incomplete work, not success' 'Codex method treats an enforced budget stop as incomplete work'
assert_file_contains "$REPO_DIR/shared/autonomy.md" 'Class 3' 'autonomy policy names Class 3 actions'
assert_file_contains "$REPO_DIR/shared/autonomy.md" 'explicit.*bounded.*human|human.*bounded.*authori' 'Class 3 external or spending actions require bounded human authority'
assert_file_contains "$REPO_DIR/shared/autonomy.md" 'Class 4' 'autonomy policy names Class 4 actions'
assert_file_contains "$REPO_DIR/shared/autonomy.md" 'unattended' 'Class 4 policy is scoped to unattended execution'
assert_file_contains "$REPO_DIR/shared/autonomy.md" 'any `push`' 'Class 4 policy denies every unattended git push'
assert_file_contains "$REPO_DIR/shared/autonomy.md" 'commit.*authori|authori.*commit' 'commits require user or repository authority'
assert_file_contains "$REPO_DIR/shared/chaining.md" 'insufficient' 'disjoint artifacts are explicitly insufficient for parallelism'

for gate in "$REPO_DIR/assets/gate.claude.sh" "$REPO_DIR/assets/gate.codex.sh"; do
  assert_not_contains "$(cat "$gate")" 'GATE_CMD:-pytest' 'gate has no stale implicit pytest command default'
  assert_file_contains "$gate" 'GATE_CMD' 'gate names explicit GATE_CMD configuration'
  assert_file_contains "$gate" 'GOAL_GATE_CAP' 'gate names explicit GOAL_GATE_CAP configuration'
done
assert_file_contains "$REPO_DIR/shared/gates.md" 'GATE_SURFACE' 'gate guide names mandatory GATE_SURFACE configuration'
assert_file_contains "$REPO_DIR/shared/gates.md" 'GATE_PREFLIGHT_RECORD' 'gate guide requires the protected preflight record'
assert_file_contains "$REPO_DIR/shared/gates.md" 'ordinary shell word splitting.*glob expansion|shell glob/list' 'gate guide documents exact surface expansion semantics'
assert_file_contains "$REPO_DIR/shared/gates.md" 'read-only.*maker' 'gate guide requires a protected surface before maker work'
assert_file_contains "$REPO_DIR/shared/gates.md" 'first post-edit.*never creates|never.*first post-edit' 'gate guide rejects maker-created baselines'
assert_file_contains "$REPO_DIR/shared/gates.md" '[Rr]equired for every full-tier run' 'gate guide requires lifecycle verification for every full-tier run'
assert_not_contains "$(cat "$REPO_DIR/shared/gates.md")" 'relevant script into|mandatory inputs, and use the skill adapter.*mandatory inputs' 'gate guide has no duplicated installation fragment'

assert_file_contains "$readme" 'finish line.*prove|bounded goal contract' 'README leads with a concrete outcome'
assert_file_contains "$readme" 'platform-neutral.*Claude Code.*Codex|Claude Code.*Codex.*platform-neutral' 'README accurately bounds platform support'
assert_not_contains "$(cat "$readme")" 'safe unattended execution' 'README does not make an absolute unattended-safety claim'
assert_file_contains "$readme" '^```mermaid' 'README includes a GitHub-native workflow diagram'
assert_file_contains "$readme" '## Quick start' 'README provides a first-use path'
assert_file_contains "$readme" '## Worked example' 'README demonstrates a bounded goal contract'
assert_file_contains "$readme" '## When to use it' 'README explains when the method is appropriate'
assert_file_contains "$readme" 'not a security boundary|not containment' 'README states the hook safety boundary'
assert_file_contains "$readme" '\[Quick start\]\(docs/quickstart\.md\)' 'README links the detailed quick start'
assert_file_contains "$readme" '\[Examples\]\(docs/examples\.md\)' 'README links checked examples'
assert_file_contains "$readme" '\[Security model\]\(docs/security-model\.md\)' 'README links the security model'
assert_file_contains "$readme" 'scripts/build-bundles\.sh' 'README documents bundle construction'
assert_file_contains "$readme" 'install\.sh' 'README documents bundle-local copy installation'
assert_file_contains "$readme" 'requires macOS.*sandbox-exec|macOS.*sandbox-exec' 'README documents the protected continuation platform boundary'
assert_file_contains "$readme" 'Protected foreground continuation.*macOS only' 'README platform matrix scopes Codex continuation to macOS'
assert_file_contains "$readme" 'refresh-local\.sh.*--install' 'README documents the explicit local refresh command'
assert_file_contains "$readme" '\.archive/writing-goals' 'README documents the repository-local refresh archive'
assert_file_contains "$readme" 'refuses an occupied target|force-overwrite' 'README documents collision refusal without overwrite'
assert_file_contains "$readme" 'jq' 'README documents jq prerequisite'
assert_file_contains "$readme" 'GATE_CMD' 'README documents trusted GATE_CMD'
assert_file_contains "$readme" 'GOAL_GATE_CAP' 'README documents explicit gate cap'
assert_file_contains "$readme" 'GATE_SURFACE' 'README documents mandatory gate surface'
assert_file_contains "$readme" 'GATE_PREFLIGHT_RECORD' 'README explains the protected preflight receipt'
assert_file_contains "$readme" 'green preflight receipt.*before maker|before maker.*green preflight receipt' 'README gives an operationally safe receipt setup'
assert_file_contains "$readme" 'never.*first post-edit|first post-edit.*never' 'README rejects maker-created baselines'
assert_file_contains "$readme" 'decision.*block' 'README documents retry hook output'
assert_file_contains "$readme" 'continue.*false|needs-human|needs human' 'README documents terminal gate output'
assert_file_contains "$readme" '\.claude/settings\.json' 'README shows Claude hook registration'
assert_file_contains "$readme" '\.codex/hooks\.json' 'README shows Codex hook registration'
assert_file_contains "$readme" 'bash tests/run.sh' 'README names the contract test command'
assert_file_contains "$readme" 'foreground continuation supervisor' 'README documents the bounded Codex continuation controller'
assert_file_contains "$readme" 'Leave the implementation approach' 'README keeps the goal focused on outcome rather than steps'
assert_file_contains "$readme" 'Clear, already-authorized.*without another plan-approval round trip' 'README avoids routine approval friction'
assert_file_contains "$readme" 'Full protected plans retain their explicit approval' 'README preserves full-tier approval and safety controls'

assert_file_contains "$REPO_DIR/docs/quickstart.md" '## Install|## Choose' 'quick start documents installation'
assert_file_contains "$REPO_DIR/docs/quickstart.md" '\.claude/agents/' 'quick start documents Claude role installation'
assert_file_contains "$REPO_DIR/docs/quickstart.md" 'namespaced role files' 'quick start documents safe role-file cleanup'
assert_file_contains "$REPO_DIR/docs/quickstart.md" 'refresh-local\.sh.*--install' 'quick start documents the explicit local refresh command'
assert_file_contains "$REPO_DIR/docs/quickstart.md" '\.archive/writing-goals' 'quick start documents the repository-local refresh archive'
assert_file_contains "$REPO_DIR/docs/quickstart.md" '/writing-goals' 'quick start documents Claude invocation'
assert_file_contains "$REPO_DIR/docs/quickstart.md" '\$writing-goals' 'quick start documents Codex invocation'

# The installer invocation is the public entry point and is duplicated across the
# README and the quick start, which nothing previously bound together.  Every
# other assertion here is a presence check: it proves a pinned string exists, not
# that the documented command still matches the code.  So derive the accepted
# selections from install.sh and check both directions instead of pinning a
# literal, which would drift with the very code it claims to document.
installer_selections="$(sed -n 's/^case "$selection" in \([^)]*\)).*/\1/p' "$REPO_DIR/install.sh" | head -1)"

TEST_COUNT=$((TEST_COUNT + 1))
if [ -n "$installer_selections" ]; then
  pass 'installer selection set is discoverable for documentation binding'
else
  fail 'installer selection set is discoverable for documentation binding'
fi

assert_file_contains "$readme" 'dist/writing-goals/install\.sh' 'README documents the bundle installer invocation'
assert_file_contains "$REPO_DIR/docs/quickstart.md" 'dist/writing-goals/install\.sh' 'quick start documents the bundle installer invocation'

# Forward: every selection install.sh accepts is documented for the reader.
while read -r installer_selection; do
  [ -n "$installer_selection" ] || continue
  assert_file_contains "$readme" "install\.sh $installer_selection" \
    "README documents the $installer_selection installer selection"
done <<< "$(printf '%s\n' "$installer_selections" | tr '|' '\n')"

# Reverse: every selection the documentation advertises is one install.sh still
# accepts.  This is the direction that catches a stale duplicated block.
documented_selections="$(grep -Eho 'dist/writing-goals/install\.sh [A-Za-z0-9_-]+' \
  "$readme" "$REPO_DIR/docs/quickstart.md" | awk '{ print $2 }' | sort -u)"

TEST_COUNT=$((TEST_COUNT + 1))
if [ -n "$documented_selections" ]; then
  pass 'documented installer invocations are discoverable in README and quick start'
else
  fail 'documented installer invocations are discoverable in README and quick start'
fi

while read -r documented_selection; do
  [ -n "$documented_selection" ] || continue
  TEST_COUNT=$((TEST_COUNT + 1))
  if printf '%s' "|$installer_selections|" | grep -Fq -- "|$documented_selection|"; then
    pass "documented installer selection $documented_selection is accepted by install.sh"
  else
    fail "documented installer selection $documented_selection is accepted by install.sh (accepts $installer_selections)"
  fi
done <<< "$documented_selections"

# scripts/refresh-local.sh is the documented update path and carries the same
# risk as install.sh above: the documentation names a selection, and only the
# script knows which selections are real.
#
# The forward direction deliberately does NOT apply here.  README and the quick
# start show the one recommended `--install all` invocation rather than
# enumerating every accepted selection, so requiring each accepted selection to
# appear in the prose would fight the documents' intent rather than protect the
# reader.  Bind the reverse direction instead, plus the two safety properties
# the surrounding prose actually claims: that --install is a real flag, and that
# the script refuses to touch installed copies without it.
refresh_script="$REPO_DIR/scripts/refresh-local.sh"
refresh_selections="$(sed -n 's/^case "$selection" in \([^)]*\)).*/\1/p' "$refresh_script" | head -1)"

TEST_COUNT=$((TEST_COUNT + 1))
if [ -n "$refresh_selections" ]; then
  pass 'refresh selection set is discoverable for documentation binding'
else
  fail 'refresh selection set is discoverable for documentation binding'
fi

assert_file_contains "$refresh_script" '^  --install\)' 'refresh script implements the documented --install flag'
assert_file_contains "$refresh_script" '^  --status\)' 'refresh script implements the documented offline status flag'
assert_file_contains "$refresh_script" '^  --check-updates\)' 'refresh script implements the documented upstream check flag'
assert_file_contains "$refresh_script" 'explicit --install is required' 'refresh script refuses to run without the documented explicit flag'
assert_file_contains "$readme" 'refresh-local\.sh --status' 'README documents the offline version status command'
assert_file_contains "$readme" 'whether each installed role definition matches the checkout' 'README documents installed role drift status'
assert_file_contains "$readme" 'refresh-local\.sh --check-updates' 'README documents the explicit upstream check command'
assert_file_contains "$REPO_DIR/docs/quickstart.md" 'refresh-local\.sh --status' 'quick start documents the offline version status command'
assert_file_contains "$REPO_DIR/docs/quickstart.md" 'whether each installed role definition matches the checkout' 'quick start documents installed role drift status'
assert_file_contains "$REPO_DIR/docs/quickstart.md" 'refresh-local\.sh --check-updates' 'quick start documents the explicit upstream check command'

documented_refresh="$(grep -Eho 'refresh-local\.sh --install [A-Za-z0-9_-]+' \
  "$readme" "$REPO_DIR/docs/quickstart.md" | awk '{ print $3 }' | sort -u)"

TEST_COUNT=$((TEST_COUNT + 1))
if [ -n "$documented_refresh" ]; then
  pass 'documented refresh invocations are discoverable in README and quick start'
else
  fail 'documented refresh invocations are discoverable in README and quick start'
fi

while read -r refresh_selection; do
  [ -n "$refresh_selection" ] || continue
  TEST_COUNT=$((TEST_COUNT + 1))
  if printf '%s' "|$refresh_selections|" | grep -Fq -- "|$refresh_selection|"; then
    pass "documented refresh selection $refresh_selection is accepted by refresh-local.sh"
  else
    fail "documented refresh selection $refresh_selection is accepted by refresh-local.sh (accepts $refresh_selections)"
  fi
done <<< "$documented_refresh"

small_vertical_contract=""
small_vertical_status=0
small_vertical_contract="$(extract_fenced_block "$REPO_DIR/docs/examples.md" 'Small vertical slice')" || small_vertical_status=$?
TEST_COUNT=$((TEST_COUNT + 1))
if [ "$small_vertical_status" -eq 0 ] && [ -n "$small_vertical_contract" ]; then
  pass 'documentation examples extract the complete Small vertical slice fence'
else
  fail 'documentation examples extract the complete Small vertical slice fence'
fi

docs_example_contract=""
docs_example_status=0
docs_example_contract="$(extract_fenced_block "$REPO_DIR/docs/examples.md" 'Documentation change')" || docs_example_status=$?
TEST_COUNT=$((TEST_COUNT + 1))
if [ "$docs_example_status" -eq 0 ] && [ -n "$docs_example_contract" ]; then
  pass 'documentation examples extract the complete Documentation change fence'
else
  fail 'documentation examples extract the complete Documentation change fence'
fi

readme_example_contract=""
readme_example_status=0
readme_example_contract="$(extract_fenced_block "$readme" 'Worked example')" || readme_example_status=$?
TEST_COUNT=$((TEST_COUNT + 1))
if [ "$readme_example_status" -eq 0 ] && [ -n "$readme_example_contract" ]; then
  pass 'documentation examples extract the complete README Worked example fence'
else
  fail 'documentation examples extract the complete README Worked example fence'
fi

native_goal_example=""
native_goal_example_status=0
native_goal_example="$(extract_fenced_block "$REPO_DIR/docs/examples.md" 'Native Codex goal')" || native_goal_example_status=$?
TEST_COUNT=$((TEST_COUNT + 1))
if [ "$native_goal_example_status" -eq 0 ] && [ -n "$native_goal_example" ]; then
  pass 'documentation examples extract the complete Native Codex goal fence'
else
  fail 'documentation examples extract the complete Native Codex goal fence'
fi

assert_example_shape "$small_vertical_contract" 'small vertical slice example'
assert_example_shape "$docs_example_contract" 'documentation change example'
assert_contains "$readme_example_contract" '^Outcome:' 'README example states the user-visible result'
assert_contains "$readme_example_contract" '^Proof:' 'README example gives a direct verification signal'
assert_contains "$readme_example_contract" '^Constraint:' 'README example keeps a material constraint'
assert_not_contains "$readme_example_contract" '^Given:|^When:|^Positive scenario:|^Negative scenario:|^Edge case:' 'README example avoids the scenario matrix'
assert_contains "$native_goal_example" '^Objective:' 'native Codex example states the parent outcome'
assert_contains "$native_goal_example" '^Acceptance:' 'native Codex example binds outcome to measurable proof'
assert_contains "$native_goal_example" '^Constraints:' 'native Codex example keeps material boundaries'
assert_contains "$native_goal_example" '^Stop:' 'native Codex example names the completion condition'
assert_contains "$native_goal_example" '^Details:' 'native Codex example includes an optional navigation pointer'
assert_not_contains "$native_goal_example" '^Positive scenario:|^Negative scenario:|^Edge case:|^Step [0-9]+:' 'native Codex example does not prescribe scenario matrices or steps'
assert_contains "$small_vertical_contract" 'ok: expired session rejected' 'small vertical slice binds the behavioral pass signal'
assert_contains "$small_vertical_contract" 'PASS: 1 assertion' 'small vertical slice binds the assertion pass signal'
assert_contains "$small_vertical_contract" 'bash tests/run.sh' 'small vertical slice binds the full-suite failure signal'
assert_contains "$docs_example_contract" 'final line matches `\^PASS: \[0-9\]\+ assertions\$`' 'documentation example binds the exact docs-test pass pattern'
assert_contains "$docs_example_contract" 'bash tests/run.sh` exits 0 with no FAIL lines' 'documentation example binds the full-suite failure pattern'
assert_file_contains "$method" 'validate at meaningful decision or integration points' 'canonical method validates at meaningful gates'
assert_file_contains "$template" 'Add a checkpoint only when it materially helps review or resumption' 'lightweight template makes checkpoints conditional'
assert_file_contains "$REPO_DIR/shared/author-goal.md" 'Use a fresh challenge when it can resolve material scope' 'authoring guidance uses challenge proportionately'
assert_file_contains "$method" 'exact-plan challenge and' 'full plans keep exact-plan challenge'
assert_file_contains "$method" 'scripts/validate-review-packet.sh' 'full plans keep exact receipt validation'
assert_file_contains "$claude" 'checkpoint only when useful to review or resume' 'Claude keeps checkpoints outcome-supporting and conditional'
assert_file_contains "$codex" 'checkpoints only when they help review or resumption' 'Codex keeps checkpoints outcome-supporting and conditional'
assert_not_contains "$(sed -n '1,55p' "$REPO_DIR/docs/examples.md")" 'max_iterations' 'ordinary examples do not imply a universal iteration cap'
assert_file_contains "$method" 'then record the observed result' 'lightweight contract closes with observed evidence'
assert_file_contains "$readme" 'Full protected plans retain their explicit approval' 'README preserves full-tier controls'
assert_file_contains "$readme" 'genuinely independent multi-slice' 'README qualifies the full-tier multi-slice threshold'
assert_file_contains "$REPO_DIR/shared/author-goal.md" 'genuinely independent executable slices' 'authoring guidance qualifies the full-tier multi-slice threshold'
assert_file_contains "$REPO_DIR/shared/planning-recipe.md" 'genuinely independent multi-slice' 'planning recipe qualifies the full-tier multi-slice threshold'
assert_file_contains "$template" 'genuinely independent multi-slice' 'lightweight template qualifies the full-tier multi-slice threshold'
assert_file_contains "$method" 'genuinely independent executable slices' 'canonical method qualifies the full-tier multi-slice threshold'
assert_file_contains "$REPO_DIR/docs/quickstart.md" 'genuinely independent executable multi-slice' 'quick start qualifies the full-tier multi-slice threshold'
first_request="$(sed -n '/^## Make a first request$/,/^## Check the result$/p' "$REPO_DIR/docs/quickstart.md")"
assert_contains "$first_request" 'Clear, already-authorized interactive work can proceed without another approval round trip' 'quick start allows clear authorized interactive work to proceed'
assert_contains "$first_request" 'Ask for a decision when a material outcome' 'quick start reserves questions for material decisions'
assert_not_contains "$first_request" 'Review the resulting contract before execution|For any non-trivial coordinated plan' 'quick start does not add an interactive approval step or over-trigger full planning'
assert_contains "$first_request" 'challenger reviews the exact plan revision' 'quick start keeps exact-revision challenge on full plans'
quickstart_contract="$(sed -n '/^## Check the result$/,/^## /p' "$REPO_DIR/docs/quickstart.md" | sed '$d')"
assert_contains "$quickstart_contract" 'outcome, useful proof, material limits' 'quick start describes the concise interactive contract'
assert_contains "$quickstart_contract" 'help someone make, review, or resume' 'quick start makes supporting context conditional'
assert_contains "$quickstart_contract" 'optional formats' 'quick start makes scenario formats optional'
assert_contains "$quickstart_contract" 'full protected plan only for unattended execution or genuinely independent executable' 'quick start preserves the full-tier boundary'
assert_not_contains "$quickstart_contract" 'exact sources to read first|paths that may and may not change|checkpoint evidence for coordinated|If any of these are missing' 'quick start does not impose the old universal checklist'
assert_file_contains "$REPO_DIR/PLAN.md" 'concise lightweight contract for ordinary interactive work' 'PLAN records the current ordinary contract'
assert_file_contains "$REPO_DIR/PLAN.md" 'Full protected plans remain limited to unattended work or' 'PLAN preserves the full-tier boundary'
assert_not_contains "$(cat "$REPO_DIR/PLAN.md")" 'six independently specified sections|separate positive, negative, and edge scenarios in each' 'PLAN has no superseded universal scenario matrix'
assert_file_contains "$REPO_DIR/CHANGELOG.md" 'Replaced the universal six-part, scenario-matrix goal contract' 'changelog records the public contract change'
assert_not_contains "$(cat "$REPO_DIR/CHANGELOG.md")" 'six-part native-goal contract for Codex|same six independently evaluated' 'changelog has no stale six-part contract claim'
assert_file_contains "$REPO_DIR/docs/examples.md" 'genuinely independent, verifiable slices' 'examples qualify multi-slice workspace plans'
assert_not_contains "$(cat "$codex_metadata")" 'complete stop rules' 'Codex default prompt avoids universal stop-rule friction'
assert_file_contains "$REPO_DIR/shared/skill-quality.md" 'can actually measure and enforce' 'quality policy qualifies host-dependent budgets'
assert_file_contains "$REPO_DIR/docs/security-model.md" 'OS-level sandbox' 'security model names the real unattended boundary'
assert_file_contains "$REPO_DIR/docs/security-model.md" 'requires macOS `sandbox-exec`' 'security model documents the shipped continuation platform limit'
assert_file_contains "$REPO_DIR/docs/security-model.md" 'does not ship a Linux continuation sandbox backend' 'security model does not imply Linux continuation support'
assert_file_contains "$REPO_DIR/shared/roles.md" 'available across that user.s projects' 'role docs explain the Claude agent scope'
assert_file_contains "$REPO_DIR/shared/roles.md" 'installer copies the Claude role definitions to `~/.claude/agents/`' 'role docs identify the installed Claude agent location'
assert_file_contains "$REPO_DIR/docs/security-model.md" 'threat|Threat' 'security model documents threats'

assert_file_contains "$REPO_DIR/LICENSE" '^MIT License$' 'repository has the standard MIT license'
assert_file_contains "$REPO_DIR/LICENSE" 'Copyright \(c\) 2026 iliaim' 'MIT license identifies the public copyright holder'
assert_file_contains "$REPO_DIR/SECURITY.md" 'private vulnerability reporting|privately' 'security policy provides a private reporting route'
assert_file_contains "$REPO_DIR/SECURITY.md" 'supported|Supported' 'security policy explains supported versions'
assert_file_contains "$REPO_DIR/CONTRIBUTING.md" 'bash tests/run\.sh' 'contributing guide gives the exact verification command'
assert_file_contains "$REPO_DIR/CONTRIBUTING.md" 'trust boundary|security' 'contributing guide calls out safety-sensitive changes'
assert_file_contains "$REPO_DIR/CONTRIBUTING.md" 'install\.sh.*scripts/build-bundles\.sh' 'contributing guide checks current installer scripts'
assert_file_contains "$REPO_DIR/CONTRIBUTING.md" 'shellcheck.*shared/\*\.sh' 'contributing guide checks the shared shell helper'
assert_file_contains "$REPO_DIR/CONTRIBUTING.md" 'shellcheck.*benchmarks/\*\.sh' 'contributing guide checks benchmark shell scripts'
assert_not_contains "$(cat "$REPO_DIR/CONTRIBUTING.md")" 'sync\.sh' 'contributing guide has no retired sync installer reference'
assert_file_contains "$REPO_DIR/SUPPORT.md" 'issue|Issue' 'support policy names the support channel'
assert_file_contains "$REPO_DIR/CODE_OF_CONDUCT.md" 'Our Standards' 'repository has enforceable conduct standards'
assert_file_contains "$REPO_DIR/CHANGELOG.md" '## \[Unreleased\]' 'changelog has an Unreleased section'
assert_file_contains "$REPO_DIR/.github/PULL_REQUEST_TEMPLATE.md" 'bash tests/run\.sh' 'pull request template requires exact verification'
assert_file_contains "$REPO_DIR/.github/PULL_REQUEST_TEMPLATE.md" 'trust boundary|Security' 'pull request template asks about security impact'
assert_file_contains "$REPO_DIR/.github/ISSUE_TEMPLATE/1-documentation.yml" '^name:' 'documentation issue form is discoverable'
assert_file_contains "$REPO_DIR/.github/ISSUE_TEMPLATE/2-bug.yml" '^name:' 'bug issue form is discoverable'
assert_file_contains "$REPO_DIR/.github/ISSUE_TEMPLATE/2-bug.yml" 'bundle/copy installer' 'bug form names the current installer'
assert_not_contains "$(cat "$REPO_DIR/.github/ISSUE_TEMPLATE/2-bug.yml")" 'sync\.sh' 'bug form has no retired sync installer reference'
assert_file_contains "$REPO_DIR/.github/ISSUE_TEMPLATE/3-compatibility.yml" '^name:' 'compatibility issue form is discoverable'
assert_file_contains "$REPO_DIR/.github/ISSUE_TEMPLATE/4-feature-proposal.yml" '^name:.*[Ff]eature proposal' 'feature proposal issue form is discoverable'
assert_file_contains "$REPO_DIR/.github/ISSUE_TEMPLATE/config.yml" 'blank_issues_enabled: false' 'issue chooser directs reporters to structured forms'
assert_path_absent "$REPO_DIR/.github/ISSUE_TEMPLATE/5-public-moderation.yml" 'repository does not expose a public conduct-report form'
assert_file_contains "$REPO_DIR/.github/ISSUE_TEMPLATE/config.yml" 'reporting-abuse-or-spam' 'issue chooser routes private GitHub abuse to GitHub Support'
assert_file_contains "$REPO_DIR/.github/ISSUE_TEMPLATE/4-feature-proposal.yml" 'security/advisories/new' 'feature form routes vulnerabilities to private vulnerability reporting'
assert_file_contains "$REPO_DIR/.github/ISSUE_TEMPLATE/4-feature-proposal.yml" 'reporting-abuse-or-spam' 'feature form routes private GitHub abuse to GitHub Support'
assert_not_contains "$(cat "$REPO_DIR/.github/ISSUE_TEMPLATE/4-feature-proposal.yml")" 'private conduct reports' 'feature form makes no nonexistent private conduct-route claim'
assert_file_contains "$REPO_DIR/CODE_OF_CONDUCT.md" 'separate private conduct-reporting inbox' 'conduct policy states the private-inbox limitation'
assert_file_contains "$REPO_DIR/CODE_OF_CONDUCT.md" 'reporting-abuse-or-spam' 'conduct policy routes private GitHub abuse to GitHub Support'
assert_file_contains "$REPO_DIR/CODE_OF_CONDUCT.md" 'reserved for security vulnerabilities' 'conduct policy reserves private vulnerability reporting for security'
assert_file_contains "$REPO_DIR/CODE_OF_CONDUCT.md" 'times are not guaranteed' 'conduct policy does not promise unavailable response timing'
assert_not_contains "$(cat "$REPO_DIR/CODE_OF_CONDUCT.md")" 'may be raised through|reviewed promptly' 'conduct policy makes no public-form or prompt-response promise'
assert_file_contains "$REPO_DIR/SUPPORT.md" 'security/advisories/new' 'support policy links the private vulnerability route'
assert_file_contains "$REPO_DIR/SUPPORT.md" 'reporting-abuse-or-spam' 'support policy links the private GitHub abuse route'
assert_file_contains "$readme" 'reporting-abuse-or-spam' 'README routes private GitHub abuse separately'
assert_file_contains "$readme" 'security/advisories/new' 'README routes security vulnerabilities separately'
assert_file_contains "$REPO_DIR/PLAN.md" 'as-built|As-built' 'PLAN is an as-built record'
assert_file_contains "$REPO_DIR/PLAN.md" 'compatibility' 'PLAN contains a compatibility record'
assert_file_contains "$REPO_DIR/PLAN.md" 'Bundle-local `install\.sh all`|Symlink-free copy tree' 'PLAN records bundle copy installation'
assert_file_contains "$REPO_DIR/PLAN.md" 'requires macOS `sandbox-exec`' 'PLAN records the Codex continuation platform boundary'
assert_file_contains "$REPO_DIR/PLAN.md" 'derive and bind that manifest' 'PLAN records the command-preflight host boundary'
assert_not_contains "$(cat "$REPO_DIR/PLAN.md")" 'sync\.sh' 'PLAN has no retired sync installer reference'
assert_not_contains "$(cat "$REPO_DIR/PLAN.md")" 'Live symlinks|live symlink' 'PLAN has no live-link installation semantics'
assert_not_contains "$(cat "$REPO_DIR/PLAN.md")" '`--force`' 'PLAN has no force-overwrite installation semantics'
assert_not_contains "$(cat "$REPO_DIR/PLAN.md")" 'Status:.*draft|Ready for your review before build' 'PLAN does not describe the implemented system as a draft'

assert_file_contains "$REPO_DIR/.github/workflows/ci.yml" 'ubuntu-' 'CI runs on Ubuntu'
assert_not_contains "$(cat "$REPO_DIR/.github/workflows/ci.yml")" 'macos-' 'CI uses Linux runners only'
assert_file_contains "$REPO_DIR/.github/workflows/ci.yml" 'bash tests/run.sh' 'CI runs the portable contract suite'
assert_file_contains "$REPO_DIR/.github/workflows/ci.yml" 'shellcheck' 'CI installs and runs ShellCheck on Ubuntu'
assert_file_contains "$REPO_DIR/.github/workflows/ci.yml" 'shared/\*\.sh' 'CI includes the shared shell helper in ShellCheck'
assert_file_contains "$REPO_DIR/.github/workflows/ci.yml" 'benchmarks/\*\.sh' 'CI includes benchmark scripts in ShellCheck'
assert_file_contains "$REPO_DIR/.github/workflows/ci.yml" 'actions/checkout@[0-9a-f]{40}' 'CI pins checkout to a reviewed commit'
assert_file_contains "$REPO_DIR/.github/workflows/ci.yml" 'persist-credentials:[[:space:]]*false' 'CI does not persist checkout credentials'

# G12 public-integration contract.  These are intentionally separate from the
# earlier documentation checks: G12 is the point at which the public reader
# journey must describe the already-canonical v1 workflow without restating it.
assert_file_contains "$readme" '\[Workflow contract\]\(shared/workflow\.md\)' 'G12_WORKFLOW_DOCS: README links the canonical workflow contract'
assert_file_contains "$readme" 'checkpoint-then-continue|checkpoint then continue' 'G12_WORKFLOW_DOCS: README explains checkpoint-then-continue'
assert_file_contains "$readme" 'automatic local commits' 'G12_POST_G13_EXTERNAL_GATE: README states the automatic local-commit boundary'
assert_file_contains "$readme" 'post-G13|after terminal G13' 'G12_POST_G13_EXTERNAL_GATE: README identifies the one post-G13 gate'
assert_file_contains "$readme" 'human external.*gate|external.*human.*gate' 'G12_POST_G13_EXTERNAL_GATE: README reserves external action for the human gate'
assert_file_contains "$REPO_DIR/shared/publication.md" 'Approved execution may create commits automatically' 'G12_POST_G13_EXTERNAL_GATE: canonical publication policy permits automatic local commits'
assert_file_contains "$REPO_DIR/shared/publication.md" 'One final human gate.*only after terminal G13' 'G12_POST_G13_EXTERNAL_GATE: canonical publication policy has one final external gate'
assert_file_contains "$REPO_DIR/docs/security-model.md" 'OS-level sandbox' 'G12_SECURITY_CLAIMS: security guide names the actual containment boundary'
assert_file_contains "$readme" '\[Security model\]\(docs/security-model\.md\)' 'G12_SECURITY_CLAIMS: README links the security model'
assert_file_contains "$readme" 'all v1 state remains local' 'G12_LOCAL_ONLY_NO_EXPORT_OR_RESTORE: README states the local-only durability boundary'
assert_file_contains "$readme" 'single-machine risk' 'G12_FAILURE_DOMAIN_LIMITS: README records the accepted failure domain'
assert_not_contains "$(cat "$readme" "$REPO_DIR/docs"/*.md)" 'cross-host recovery|remote target|remote backup' 'G12_LOCAL_ONLY_NO_EXPORT_OR_RESTORE: public guides make no remote durability claim'
assert_file_contains "$REPO_DIR/CONTEXT.md" 'immutable Goal definitions' 'G12_GOAL_LEDGER_DOMAIN: Goal Ledger includes immutable Goal definitions'
assert_file_contains "$REPO_DIR/CONTEXT.md" 'protected lifecycle records' 'G12_GOAL_LEDGER_DOMAIN: Goal Ledger includes protected lifecycle records'
assert_file_contains "$REPO_DIR/CONTEXT.md" 'local plan/evidence.*untrusted|local plan and evidence.*untrusted' 'G12_GOAL_LEDGER_DOMAIN: local plan and evidence are untrusted'
assert_file_contains "$readme" 'XDG_STATE_HOME.*writing-goals|writing-goals.*XDG_STATE_HOME' 'G12_EXTERNAL_GOAL_STATE: README documents the external target-bound store'
assert_file_contains "$REPO_DIR/shared/okf.md" 'fails without falling back to project-local storage' 'G12_EXTERNAL_GOAL_STATE: storage failure cannot fall back into the checkout'
assert_file_contains "$claude" 'Keep contracts and plans below' 'G12_EXTERNAL_ARTIFACT_WRITES: Claude routes persisted artifacts through the external root'
assert_file_contains "$codex" 'Keep contracts and plans below' 'G12_EXTERNAL_ARTIFACT_WRITES: Codex routes persisted artifacts through the external root'
assert_file_contains "$claude" 'target identity changes' 'G12_EXTERNAL_RESUME: Claude requires explicit import after target identity changes'
assert_file_contains "$codex" 'target identity changes' 'G12_EXTERNAL_RESUME: Codex requires explicit import after target identity changes'
assert_file_contains "$REPO_DIR/shared/author-goal.md" 'target identity changed' 'G12_EXTERNAL_RESUME: canonical authoring policy prevents replacement after identity changes'
assert_file_contains "$REPO_DIR/shared/okf.md" 'assets/state-path\.sh migrate' 'G12_LEGACY_IMPORT: canonical workspace contract names the explicit importer'
assert_file_contains "$REPO_DIR/docs/quickstart.md" 'XDG_STATE_HOME' 'G12_EXTERNAL_GOAL_STATE: quick start explains state-home selection'
assert_file_contains "$REPO_DIR/shared/author-goal.md" '/track-work' 'G12_TRACK_WORK_OWNERSHIP: authoring guidance reuses the shared issue workflow'
assert_file_contains "$REPO_DIR/shared/author-goal.md" 'protected lifecycle authority' 'G12_TRACK_WORK_OWNERSHIP: GitHub issue is not protected lifecycle authority'
assert_file_contains "$REPO_DIR/shared/planning-recipe.md" 'use `/track-work`' 'G12_TRACK_WORK_OWNERSHIP: canonical planning recipe allows shared issue tracking'
assert_file_contains "$REPO_DIR/shared/planning-recipe.md" 'do not duplicate the detailed plan' 'G12_TRACK_WORK_OWNERSHIP: canonical planning recipe keeps issue text concise'
assert_file_contains "$REPO_DIR/shared/workflow.md" 'independently verifiable outcomes' 'G12_TRACK_WORK_HIERARCHY: sub-issues are limited to independent outcomes'
assert_file_contains "$readme" 'do not duplicate the detailed plan' 'G12_TRACK_WORK_OWNERSHIP: README prevents plan duplication in issues'
assert_file_contains "$REPO_DIR/shared/workflow.md" 'host owns activation and continuation' 'G12_HOST_NATIVE_SEQUENTIAL_SINGLE_MODEL: host owns sequential activation'
assert_file_contains "$REPO_DIR/shared/workflow.md" 'parallel-dispatch request fails closed' 'G12_HOST_NATIVE_SEQUENTIAL_SINGLE_MODEL: parallel dispatch is rejected'
assert_not_contains "$(cat "$codex")" 'external goal-chain driver' 'G12_HOST_NATIVE_SEQUENTIAL_SINGLE_MODEL: Codex skill makes no external-driver claim'
assert_file_contains "$codex" 'host-native continuation|host native continuation' 'G12_HOST_NATIVE_SEQUENTIAL_SINGLE_MODEL: Codex skill declares host-native continuation'
assert_file_contains "$codex" 'non-interactive entrypoint' 'G12_HOST_NATIVE_SEQUENTIAL_SINGLE_MODEL: Codex skill retains its non-interactive boundary'
assert_file_contains "$REPO_DIR/shared/workflow.md" 'leaves the parent in progress until every ordered slice is complete' 'G12_PARENT_CHILD_COMPLETION_DOCS: only all slices complete the parent'
assert_file_contains "$REPO_DIR/shared/workflow.md" 'background continuation, or advance the parent' 'G12_PARENT_CHILD_COMPLETION_DOCS: a checker cannot advance the parent'
assert_file_contains "$REPO_DIR/shared/workflow.md" 'codex-continuation\.sh' 'G12_CONTINUATION_CONTROLLER_DOCS: workflow names the protected foreground controller'
assert_file_contains "$REPO_DIR/docs/security-model.md" 'tool root.*child sandbox|child sandbox.*tool root' 'G12_CONTINUATION_CONTROLLER_DOCS: security model protects the trusted controller and checker'

# The protected-red receipt needs a stable, goal-specific failure line rather
# than a generic assertion summary.  Keep it immediately before finish_tests
# so the normal assertion output remains useful to the maker.
if [ "$TEST_FAILURES" -ne 0 ]; then
  printf '%s\n' 'FAIL: G12_PUBLIC_DOCS_MISSING' >&2
fi

finish_tests
