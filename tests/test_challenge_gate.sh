#!/usr/bin/env bash
# G15 oracle: a non-trivial review packet requires an exact-plan independent challenge.
set -u
. "$(dirname "$0")/testlib.sh"

validator="$REPO_DIR/scripts/validate-review-packet.sh"
receipt_renderer="$REPO_DIR/scripts/render-planning-receipt.sh"
plan="$REPO_DIR/tests/fixtures/planning-receipts/valid/plan.yml"
manifest="$REPO_DIR/tests/fixtures/planning-receipts/valid/manifest.json"
plan_digest="$(sed -nE 's/.*"plan_digest"[[:space:]]*:[[:space:]]*"sha256:([0-9a-f]{64})".*/\1/p' "$manifest")"

missing() { printf '%s\n' 'FAIL: G15_CHALLENGE_GATE_MISSING' >&2; exit 1; }
[ -x "$validator" ] && [ -x "$receipt_renderer" ] && [ -f "$plan" ] && [ -f "$manifest" ] || missing

challenge="$TEST_TMP/challenge.json"
run_command bash "$receipt_renderer" \
  --plan "$plan" --manifest "$manifest" \
  --role writing-goals-challenger --status pass \
  --review-mode independent_agent --reviewer-id challenger-01 \
  --findings-ref findings.md --evidence-ref evidence.md --follow-up-ref follow-up.md \
  --output "$challenge"
assert_success 'G15_CHALLENGE_RECEIPT: independent challenger receipt renders'

packet="$TEST_TMP/review-packet.json"
run_command bash "$validator" --plan "$plan" --manifest "$manifest" --challenge "$challenge" --output "$packet"
assert_success 'G15_REVIEW_PACKET_GATE: matching passing challenge permits review packet'
assert_file_contains "$packet" '"schema"[[:space:]]*:[[:space:]]*"writing-goals-review-packet/v1"' \
  'G15_REVIEW_PACKET_GATE: packet has the derived review schema'
assert_file_contains "$packet" '"presentation_gate"[[:space:]]*:[[:space:]]*"challenge_passed"' \
  'G15_REVIEW_PACKET_GATE: packet records the challenge gate'
run_command jq -e '. | keys == ["challenge_receipt_digest", "challenge_status", "plan_manifest_digest", "presentation_gate", "schema"]' "$packet"
assert_success 'G15_REVIEW_PACKET_GATE: packet is a closed derived envelope'

run_command bash "$validator" --plan "$plan" --manifest "$manifest" --challenge "$TEST_TMP/missing.json" --output "$TEST_TMP/missing-packet.json"
assert_nonzero 'G15_REVIEW_PACKET_GATE: missing challenge is rejected'

empty_ref="$TEST_TMP/empty-ref.json"
sed 's/"evidence_ref":"[^"]*"/"evidence_ref":""/' "$challenge" > "$empty_ref"
run_command bash "$validator" --plan "$plan" --manifest "$manifest" --challenge "$empty_ref" --output "$TEST_TMP/empty-ref-packet.json"
assert_nonzero 'G15_REVIEW_PACKET_GATE: empty evidence reference is rejected'

failed_challenge="$TEST_TMP/failed-challenge.json"
sed 's/"status":"pass"/"status":"fail"/' "$challenge" > "$failed_challenge"
run_command bash "$validator" --plan "$plan" --manifest "$manifest" --challenge "$failed_challenge" --output "$TEST_TMP/failed-packet.json"
assert_nonzero 'G15_REVIEW_PACKET_GATE: failed challenge is rejected'

wrong_mode="$TEST_TMP/wrong-mode.json"
sed 's/"review_mode":"independent_agent"/"review_mode":"fresh_context"/' "$challenge" > "$wrong_mode"
run_command bash "$validator" --plan "$plan" --manifest "$manifest" --challenge "$wrong_mode" --output "$TEST_TMP/wrong-mode-packet.json"
assert_nonzero 'G15_REVIEW_PACKET_GATE: non-independent challenge is rejected'

wrong_digest="$TEST_TMP/wrong-digest.json"
sed "s/sha256:$plan_digest/sha256:0000000000000000000000000000000000000000000000000000000000000000/" "$challenge" > "$wrong_digest"
run_command bash "$validator" --plan "$plan" --manifest "$manifest" --challenge "$wrong_digest" --output "$TEST_TMP/wrong-digest-packet.json"
assert_nonzero 'G15_REVIEW_PACKET_GATE: stale challenge is rejected'

nested_manifest="$TEST_TMP/nested-manifest.json"
jq -n --arg good "sha256:$plan_digest" '{schema:"writing-goals-plan-manifest/v1",plan_digest:"sha256:0000000000000000000000000000000000000000000000000000000000000000",metadata:{plan_digest:$good}}' > "$nested_manifest"
run_command bash "$validator" --plan "$plan" --manifest "$nested_manifest" --challenge "$challenge" --output "$TEST_TMP/nested-packet.json"
assert_nonzero 'G15_REVIEW_PACKET_GATE: nested plan digest is rejected'

run_command bash "$receipt_renderer" \
  --plan "$plan" --manifest "$manifest" \
  --role writing-goals-challenger --status pass \
  --findings-ref findings.md --evidence-ref evidence.md --follow-up-ref follow-up.md \
  --output "$TEST_TMP/incomplete-challenge.json"
assert_nonzero 'G15_CHALLENGE_RECEIPT: challenger receipt requires independent-agent metadata'

run_command bash "$validator" --plan "$plan" --manifest "$manifest" --challenge "$challenge" --output "$TEST_TMP"
assert_nonzero 'review packet rejects a directory output path'

finish_tests
