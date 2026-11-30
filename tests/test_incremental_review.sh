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
  digest="sha256:$(printf '%s' "$raw" | wg_sha256_stdin)"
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
incomplete_base="$TEST_TMP/incomplete-base.json"
incomplete_current="$TEST_TMP/incomplete-current.json"
presentation_base="$TEST_TMP/base.md"
presentation_current="$TEST_TMP/current.md"
manifest "$base" 'sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa' 'sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa' true stable
cp "$base" "$same"
manifest "$presentation" 'sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa' 'sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa' true stable
manifest "$delta" 'sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa' 'sha256:9999999999999999999999999999999999999999999999999999999999999999' true stable
manifest "$global" 'sha256:9999999999999999999999999999999999999999999999999999999999999999' 'sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa' true stable
manifest "$topology" 'sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa' 'sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa' true changed
manifest "$incomplete" 'sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa' 'sha256:9999999999999999999999999999999999999999999999999999999999999999' false stable
manifest "$incomplete_base" 'sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa' 'sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa' false stable
manifest "$incomplete_current" 'sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa' 'sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa' false stable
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

run_command "$classifier" --base "$incomplete_base" --current "$incomplete_base"
assert_success 'incomplete base on unchanged path escalates'
assert_contains "$(cat "$RUN_OUT")" '"classification":"full_review"' 'incomplete unchanged base uses full review'
assert_contains "$(cat "$RUN_OUT")" '"reused_nodes":\[\]' 'full review does not claim reused nodes'
assert_contains "$(cat "$RUN_OUT")" '"dependency_graph_complete":false' 'impact graph completeness includes both revisions'

run_command "$classifier" --base "$base" --current "$incomplete_current"
assert_success 'incomplete current on unchanged path escalates'
assert_contains "$(cat "$RUN_OUT")" '"classification":"full_review"' 'incomplete unchanged current uses full review'
assert_contains "$(cat "$RUN_OUT")" '"reused_nodes":\[\]' 'current incomplete full review does not claim reused nodes'

run_command "$classifier" --base "$incomplete_base" --current "$presentation" --base-presentation "$presentation_base" --current-presentation "$presentation_current"
assert_success 'incomplete base on presentation-only path escalates'
assert_contains "$(cat "$RUN_OUT")" '"classification":"full_review"' 'incomplete presentation-only base uses full review'

run_command "$classifier" --base "$base" --current "$incomplete_current" --base-presentation "$presentation_base" --current-presentation "$presentation_current"
assert_success 'incomplete current on presentation-only path escalates'
assert_contains "$(cat "$RUN_OUT")" '"classification":"full_review"' 'incomplete presentation-only current uses full review'

jq '.extra="reject"' "$same" > "$TEST_TMP/unknown.json"
run_command "$classifier" --base "$base" --current "$TEST_TMP/unknown.json"
assert_nonzero 'unknown manifest fields fail closed'

graph_variant() {
  local file="$1" filter="$2" raw digest
  raw="$(jq -cS "del(.revision_digest) | $filter" "$base")"
  digest="sha256:$(printf '%s' "$raw" | wg_sha256_stdin)"
  jq --arg digest "$digest" '.revision_digest=$digest' <<< "$raw" > "$file"
}
graph_variant "$TEST_TMP/converging.json" '
  .nodes[0] as $sample |
  .nodes = [range(0; 16) as $layer | range(0; 2) as $lane |
    $sample | .id = "\($layer)-\($lane)" |
    .dependencies = (if $layer == 0 then [] else ["\($layer - 1)-0", "\($layer - 1)-1"] end)]'
run_command "$classifier" --base "$TEST_TMP/converging.json" --current "$TEST_TMP/converging.json"
assert_success 'converging dependency graph is accepted'
graph_variant "$TEST_TMP/cycle.json" '.nodes[0].dependencies = ["b"]'
run_command "$classifier" --base "$base" --current "$TEST_TMP/cycle.json"
assert_nonzero 'dependency cycles are rejected'
assert_file_contains "$RUN_ERR" 'contains a cycle' 'cycle rejection names the graph error'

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

failed_receipt="$TEST_TMP/failed-receipt.json"
run_command "$renderer" --impact "$impact" --manifest "$delta" --scope-kind delta_review --challenger-id challenger-1 --reviewer-id reviewer-1 --status fail --findings-ref findings.txt --evidence-ref evidence.txt --output "$failed_receipt"
assert_success 'failed scoped receipt renders'
run_command "$validator" --impact "$impact" --receipt "$failed_receipt" --manifest "$delta"
assert_success 'failed scoped receipt validates as evidence only'
assert_contains "$(cat "$RUN_OUT")" '"authority":"evidence_only"' 'failed scoped validation remains evidence only'
assert_file_contains "$failed_receipt" '"status"[[:space:]]*:[[:space:]]*"fail"' 'failed scoped receipt preserves its status'

jq '.base_revision_digest="sha256:0000000000000000000000000000000000000000000000000000000000000000"' "$receipt" > "$TEST_TMP/tampered-base-receipt.json"
run_command "$validator" --impact "$impact" --receipt "$TEST_TMP/tampered-base-receipt.json" --manifest "$delta"
assert_nonzero 'receipt with a tampered base revision is rejected'

jq '.scope_kind="presentation_only"' "$receipt" > "$TEST_TMP/tampered-scope-receipt.json"
run_command "$validator" --impact "$impact" --receipt "$TEST_TMP/tampered-scope-receipt.json" --manifest "$delta"
assert_nonzero 'receipt with a tampered scope is rejected'

jq '.current_revision_digest="sha256:0000000000000000000000000000000000000000000000000000000000000000"' "$receipt" > "$TEST_TMP/tampered-current-receipt.json"
run_command "$validator" --impact "$impact" --receipt "$TEST_TMP/tampered-current-receipt.json" --manifest "$delta"
assert_nonzero 'receipt with a tampered current revision is rejected'

jq '.plan_manifest_digest="sha256:0000000000000000000000000000000000000000000000000000000000000000"' "$receipt" > "$TEST_TMP/tampered-manifest-receipt.json"
run_command "$validator" --impact "$impact" --receipt "$TEST_TMP/tampered-manifest-receipt.json" --manifest "$delta"
assert_nonzero 'receipt with a tampered plan manifest digest is rejected'

jq '.impact_report_digest="sha256:0000000000000000000000000000000000000000000000000000000000000000"' "$receipt" > "$TEST_TMP/tampered-impact-receipt.json"
run_command "$validator" --impact "$impact" --receipt "$TEST_TMP/tampered-impact-receipt.json" --manifest "$delta"
assert_nonzero 'receipt with a tampered impact report digest is rejected'

assert_file_contains "$REPO_DIR/shared/planning-recipe.md" 'status is unknown, bypass delta classification and use full review' 'unknown baseline provenance escalates to full review'
assert_file_contains "$REPO_DIR/shared/method.md" 'one final integration challenge against the complete current plan' 'final approval has one full-plan integration challenge'

finish_tests
