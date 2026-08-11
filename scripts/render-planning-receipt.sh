#!/usr/bin/env bash
# Render a closed, ephemeral receipt from explicit inputs; it does not manage work.
set -u

usage() { printf '%s\n' 'usage: render-planning-receipt.sh --plan PLAN --manifest MANIFEST --role ROLE --status STATUS [--review-mode MODE --reviewer-id ID] --findings-ref REF --evidence-ref REF --follow-up-ref REF --output FILE' >&2; exit 2; }
fail() { printf 'render-planning-receipt: %s\n' "$1" >&2; exit 1; }

validate_fixture= plan= manifest= role= status= review_mode= reviewer_id= findings= evidence= follow_up= output=
while [ "$#" -gt 0 ]; do
  case "$1" in
    --validate-fixture) [ "$#" -ge 2 ] || usage; validate_fixture=$2; shift 2 ;;
    --plan|--manifest|--role|--status|--review-mode|--reviewer-id|--findings-ref|--evidence-ref|--follow-up-ref|--output)
      [ "$#" -ge 2 ] || usage
      case "$1" in --plan) plan=$2 ;; --manifest) manifest=$2 ;; --role) role=$2 ;; --status) status=$2 ;; --review-mode) review_mode=$2 ;; --reviewer-id) reviewer_id=$2 ;; --findings-ref) findings=$2 ;; --evidence-ref) evidence=$2 ;; --follow-up-ref) follow_up=$2 ;; --output) output=$2 ;; esac
      shift 2 ;;
    *) usage ;;
  esac
done
if [ -n "$validate_fixture" ]; then
  [ -d "$validate_fixture" ] || fail 'fixture must be a directory'
  find "$validate_fixture" -type f -print | grep -Eq '.' || fail 'fixture is empty'
  if find "$validate_fixture" -type f -exec grep -Eqi '(mutable-plan|task_class:|execution_recipe:|semantic_approval|selected_task|dispatch)' {} +; then
    fail 'fixture contains prohibited persistent or generated planning material'
  fi
  fail 'fixture does not prove the prohibited material was rejected'
fi
[ -n "$plan" ] && [ -n "$manifest" ] && [ -n "$role" ] && [ -n "$status" ] && [ -n "$findings" ] && [ -n "$evidence" ] && [ -n "$follow_up" ] && [ -n "$output" ] || usage
[ -f "$plan" ] && [ -f "$manifest" ] || fail 'canonical inputs must be files'
case "$role" in writing-goals-planner|writing-goals-challenger|writing-goals-oracle-author|writing-goals-maker|writing-goals-verifier|writing-goals-reviewer|writing-goals-publisher) ;; *) fail 'unknown role' ;; esac
case "$status" in needs_human|pass|fail) ;; *) fail 'unknown receipt status' ;; esac
case "$review_mode" in ''|independent_agent|fresh_context|deterministic) ;; *) fail 'unknown review mode' ;; esac
case "$role" in
  writing-goals-challenger)
    [ "$review_mode" = independent_agent ] || fail 'challenger receipts require independent_agent review mode'
    printf '%s\n' "$reviewer_id" | grep -Eq '^[A-Za-z0-9][A-Za-z0-9._:-]*$' || fail 'challenger receipts require a safe reviewer id'
    ;;
  *)
    [ -z "$review_mode" ] && [ -z "$reviewer_id" ] || fail 'review metadata is only valid for challenger receipts'
    ;;
esac
safe_ref() { case "$1" in ''|*[!A-Za-z0-9._/@:+=-]*) fail 'references must be single-line safe tokens' ;; esac; }
safe_ref "$findings"; safe_ref "$evidence"; safe_ref "$follow_up"
manifest_key_count=$(grep -o '"plan_digest"' "$manifest" | wc -l | tr -d '[:space:]')
[ "$manifest_key_count" = 1 ] || fail 'manifest must contain exactly one plan_digest'
digest=$(jq -er '
  if type != "object" or .schema != "writing-goals-plan-manifest/v1" then error("invalid schema")
  elif (.plan_digest | type) != "string" then error("missing digest")
  elif (.plan_digest | test("^sha256:[0-9a-f]{64}$") | not) then error("invalid digest")
  else .plan_digest[7:]
  end
' "$manifest" 2>/dev/null) || fail 'manifest lacks a valid SHA-256 digest'
if command -v shasum >/dev/null 2>&1; then actual_digest=$(shasum -a 256 "$plan" | awk '{print $1}'); else actual_digest=$(sha256sum "$plan" | awk '{print $1}'); fi
[ "$digest" = "$actual_digest" ] || fail 'manifest digest does not bind the exact plan'
tmp=$(mktemp "${TMPDIR:-/tmp}/writing-goals-receipt.XXXXXX") || exit 1
trap 'rm -f "$tmp"' EXIT HUP INT TERM
if [ "$role" = writing-goals-challenger ]; then
  jq -cn --arg digest "sha256:$digest" --arg role "$role" --arg status "$status" --arg mode "$review_mode" --arg reviewer "$reviewer_id" --arg findings "$findings" --arg evidence "$evidence" --arg follow_up "$follow_up" \
    '{schema:"writing-goals-planning-receipt/v1",plan_manifest_digest:$digest,role:$role,status:$status,review_mode:$mode,reviewer_id:$reviewer,findings_ref:$findings,evidence_ref:$evidence,follow_up_ref:$follow_up}' >"$tmp" || fail 'cannot render challenger receipt'
else
  printf '{\n  "schema": "writing-goals-planning-receipt/v1",\n  "plan_manifest_digest": "sha256:%s",\n  "role": "%s",\n  "status": "%s",\n  "findings_ref": "%s",\n  "evidence_ref": "%s",\n  "follow_up_ref": "%s"\n}\n' "$digest" "$role" "$status" "$findings" "$evidence" "$follow_up" >"$tmp"
fi
mv "$tmp" "$output"
trap - EXIT HUP INT TERM
