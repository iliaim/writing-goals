#!/usr/bin/env bash
# Focused contract tests for conservative delta-review routing.
set -u
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
# shellcheck source=tests/testlib.sh
. "$SCRIPT_DIR/testlib.sh"

classifier="$REPO_DIR/scripts/review-impact.sh"
preflight="$REPO_DIR/scripts/preflight-verification-commands.sh"
renderer="$REPO_DIR/scripts/render-scoped-review-receipt.sh"
validator="$REPO_DIR/scripts/validate-scoped-review.sh"

manifest() {
  local file="$1" objective="$2" a_digest="$3" complete="$4" topology="$5" raw digest
  if [ "$topology" = changed ]; then
    jq -n --arg objective "$objective" --arg a "$a_digest" --argjson complete "$complete" '{schema:"writing-goals-review-manifest/v1",revision_digest:"",objective_digest:$objective,acceptance_digest:"sha256:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb",policy_digest:"sha256:cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc",toolchain_digest:"sha256:dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd",dependency_graph_complete:$complete,nodes:[{id:"a",semantic_digest:$a,command_digest:"sha256:eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee",toolchain_digest:"sha256:ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff",policy_digest:"sha256:1111111111111111111111111111111111111111111111111111111111111111",dependencies:[]},{id:"b",semantic_digest:"sha256:2222222222222222222222222222222222222222222222222222222222222222",command_digest:"sha256:3333333333333333333333333333333333333333333333333333333333333333",toolchain_digest:"sha256:4444444444444444444444444444444444444444444444444444444444444444",policy_digest:"sha256:5555555555555555555555555555555555555555555555555555555555555555",dependencies:[]}]}' > "$file"
  else
    jq -n --arg objective "$objective" --arg a "$a_digest" --argjson complete "$complete" '{schema:"writing-goals-review-manifest/v1",revision_digest:"",objective_digest:$objective,acceptance_digest:"sha256:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb",policy_digest:"sha256:cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc",toolchain_digest:"sha256:dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd",dependency_graph_complete:$complete,nodes:[{id:"a",semantic_digest:$a,command_digest:"sha256:eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee",toolchain_digest:"sha256:ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff",policy_digest:"sha256:1111111111111111111111111111111111111111111111111111111111111111",dependencies:[]},{id:"b",semantic_digest:"sha256:2222222222222222222222222222222222222222222222222222222222222222",command_digest:"sha256:3333333333333333333333333333333333333333333333333333333333333333",toolchain_digest:"sha256:4444444444444444444444444444444444444444444444444444444444444444",policy_digest:"sha256:5555555555555555555555555555555555555555555555555555555555555555",dependencies:["a"]}]}' > "$file"
  fi
  raw="$(jq -cS 'del(.revision_digest)' "$file")"
  digest="sha256:$(printf '%s' "$raw" | shasum -a 256 | awk '{print $1}')"
  jq --arg digest "$digest" '.revision_digest=$digest' "$file" > "$file.next"
  mv "$file.next" "$file"
}

base="$TEST_TMP/base.json"
same="$TEST_TMP/same.json"
presentation="$TEST_TMP/presentation.json"
delta="$TEST_TMP/delta.json"
global="$TEST_TMP/global.json"
topology="$TEST_TMP/topology.json"
incomplete="$TEST_TMP/incomplete.json"
presentation_base="$TEST_TMP/base.md"
presentation_current="$TEST_TMP/current.md"
manifest "$base" 'sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa' 'sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa' true stable
cp "$base" "$same"
manifest "$presentation" 'sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa' 'sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa' true stable
manifest "$delta" 'sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa' 'sha256:9999999999999999999999999999999999999999999999999999999999999999' true stable
manifest "$global" 'sha256:9999999999999999999999999999999999999999999999999999999999999999' 'sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa' true stable
manifest "$topology" 'sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa' 'sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa' true changed
manifest "$incomplete" 'sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa' 'sha256:9999999999999999999999999999999999999999999999999999999999999999' false stable
printf '%s\n' 'same presentation' > "$presentation_base"
printf '%s\n' 'changed presentation' > "$presentation_current"

run_command "$classifier" --base "$base" --current "$same"
assert_success 'unchanged manifest reuses evidence'
assert_contains "$(cat "$RUN_OUT")" '"classification":"reuse"' 'reuse classification is explicit'

run_command "$classifier" --base "$base" --current "$presentation" --base-presentation "$presentation_base" --current-presentation "$presentation_current"
assert_success 'presentation-only change is classified'
assert_contains "$(cat "$RUN_OUT")" '"classification":"presentation_only"' 'presentation-only classification is explicit'

run_command "$classifier" --base "$base" --current "$delta"
assert_success 'local node change is classified'
assert_contains "$(cat "$RUN_OUT")" '"classification":"delta_review"' 'local change uses delta review'
assert_contains "$(cat "$RUN_OUT")" '"affected_nodes":\["a","b"\]' 'reverse dependency closure includes dependent node'

run_command "$classifier" --base "$base" --current "$global"
assert_success 'global objective change escalates'
assert_contains "$(cat "$RUN_OUT")" '"classification":"full_review"' 'global change uses full review'

run_command "$classifier" --base "$base" --current "$topology"
assert_success 'dependency topology change escalates'
assert_contains "$(cat "$RUN_OUT")" '"classification":"full_review"' 'topology change uses full review'

run_command "$classifier" --base "$base" --current "$incomplete"
assert_success 'incomplete graph escalates'
assert_contains "$(cat "$RUN_OUT")" '"classification":"full_review"' 'incomplete graph uses full review'

jq '.extra="reject"' "$same" > "$TEST_TMP/unknown.json"
run_command "$classifier" --base "$base" --current "$TEST_TMP/unknown.json"
assert_nonzero 'unknown manifest fields fail closed'

commands="$TEST_TMP/commands.json"
jq -n '{schema:"writing-goals-command-manifest/v1",commands:[{id:"shell",argv:["bash","-n","-c","if true; then printf ok; fi"],expected_exit:0},{id:"jq",argv:["jq",".foo"],expected_exit:0}]}' > "$commands"
run_command "$preflight" --manifest "$commands"
assert_success 'argv command preflight passes without execution'
assert_contains "$(cat "$RUN_OUT")" '"status":"pass"' 'command preflight emits pass evidence'
jq -n '{schema:"writing-goals-command-manifest/v1",commands:[{id:"bad",argv:["bash","-n","-c","if true then"],expected_exit:0}]}' > "$TEST_TMP/bad-commands.json"
run_command "$preflight" --manifest "$TEST_TMP/bad-commands.json"
assert_nonzero 'invalid shell syntax fails preflight'

impact="$TEST_TMP/impact.json"
receipt="$TEST_TMP/receipt.json"
run_command "$classifier" --base "$base" --current "$delta" --output "$impact"
assert_success 'impact report can be persisted'
run_command "$renderer" --impact "$impact" --manifest "$delta" --scope-kind delta_review --challenger-id challenger-1 --reviewer-id reviewer-1 --status pass --findings-ref findings.txt --evidence-ref evidence.txt --output "$receipt"
assert_success 'scoped receipt renders'
run_command "$validator" --impact "$impact" --receipt "$receipt" --manifest "$delta"
assert_success 'scoped receipt validates as evidence only'
assert_contains "$(cat "$RUN_OUT")" '"authority":"evidence_only"' 'scoped validator declares evidence-only authority'
jq '.reviewed_nodes=[]' "$receipt" > "$TEST_TMP/stale-receipt.json"
run_command "$validator" --impact "$impact" --receipt "$TEST_TMP/stale-receipt.json" --manifest "$delta"
assert_nonzero 'receipt with incomplete closure is rejected'

finish_tests
