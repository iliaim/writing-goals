#!/usr/bin/env bash
# Validate the pre-human review gate for a non-trivial plan.
# This renders only a closed derived envelope; it is not approval or lifecycle state.
set -u

usage() { printf '%s\n' 'usage: validate-review-packet.sh --plan PLAN --manifest MANIFEST --challenge RECEIPT --output FILE' >&2; exit 2; }
fail() { printf 'validate-review-packet: %s\n' "$1" >&2; exit 1; }

plan= manifest= challenge= output=
while [ "$#" -gt 0 ]; do
  case "$1" in
    --plan|--manifest|--challenge|--output)
      [ "$#" -ge 2 ] || usage
      case "$1" in --plan) plan=$2 ;; --manifest) manifest=$2 ;; --challenge) challenge=$2 ;; --output) output=$2 ;; esac
      shift 2 ;;
    *) usage ;;
  esac
done
[ -n "$plan" ] && [ -n "$manifest" ] && [ -n "$challenge" ] && [ -n "$output" ] || usage
[ -f "$plan" ] && [ ! -L "$plan" ] || fail 'plan must be a regular file'
[ -f "$manifest" ] && [ ! -L "$manifest" ] || fail 'manifest must be a regular file'
[ -f "$challenge" ] && [ ! -L "$challenge" ] || fail 'challenge receipt must be a regular file'
command -v jq >/dev/null 2>&1 || fail 'jq is required'

manifest_key_count=$(grep -o '"plan_digest"' "$manifest" | wc -l | tr -d '[:space:]')
[ "$manifest_key_count" = 1 ] || fail 'manifest must contain exactly one plan_digest'
manifest_digest=$(jq -er '
  if type != "object" or .schema != "writing-goals-plan-manifest/v1" then error("invalid schema")
  elif (.plan_digest | type) != "string" then error("missing digest")
  elif (.plan_digest | test("^sha256:[0-9a-f]{64}$") | not) then error("invalid digest")
  else .plan_digest[7:]
  end
' "$manifest" 2>/dev/null) || fail 'manifest has an invalid schema or SHA-256 digest'
if command -v shasum >/dev/null 2>&1; then
  plan_digest=$(shasum -a 256 "$plan" | awk '{print $1}')
else
  plan_digest=$(sha256sum "$plan" | awk '{print $1}')
fi
[ "$manifest_digest" = "$plan_digest" ] || fail 'manifest digest does not bind the exact plan'

expected_digest="sha256:$manifest_digest"
jq -e --arg digest "$expected_digest" '
  . | type == "object" and
  (keys == ["evidence_ref", "findings_ref", "follow_up_ref", "plan_manifest_digest", "review_mode", "reviewer_id", "role", "schema", "status"]) and
  .schema == "writing-goals-planning-receipt/v1" and
  .plan_manifest_digest == $digest and
  .role == "writing-goals-challenger" and
  .status == "pass" and
  .review_mode == "independent_agent" and
  (.reviewer_id | type == "string" and test("^[A-Za-z0-9][A-Za-z0-9._:-]*$")) and
  (.findings_ref | type == "string" and length > 0 and test("^[A-Za-z0-9._/@:+=-]+$")) and
  (.evidence_ref | type == "string" and length > 0 and test("^[A-Za-z0-9._/@:+=-]+$")) and
  (.follow_up_ref | type == "string" and length > 0 and test("^[A-Za-z0-9._/@:+=-]+$"))
' "$challenge" >/dev/null 2>&1 || fail 'challenge receipt is missing a matching independent pass'

if command -v shasum >/dev/null 2>&1; then
  challenge_digest=$(shasum -a 256 "$challenge" | awk '{print $1}')
else
  challenge_digest=$(sha256sum "$challenge" | awk '{print $1}')
fi
printf '%s\n' "$challenge_digest" | grep -Eq '^[0-9a-f]{64}$' || fail 'challenge receipt digest is invalid'

[ ! -d "$output" ] || fail 'output must be a file'
tmp=$(mktemp -- "$(dirname -- "$output")/.writing-goals.XXXXXX") || fail 'cannot stage review packet gate'
trap 'rm -f -- "$tmp"' EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM
jq -cn --arg plan "$expected_digest" --arg challenge "sha256:$challenge_digest" \
  '{schema:"writing-goals-review-packet/v1",plan_manifest_digest:$plan,challenge_receipt_digest:$challenge,challenge_status:"pass",presentation_gate:"challenge_passed"}' >"$tmp" || fail 'cannot render review packet gate'
mv -f -- "$tmp" "$output" || fail 'cannot publish review packet gate'
