#!/usr/bin/env bash
# Render evidence-only receipt for a deterministic presentation or delta review.
set -euo pipefail
script_root="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
. "$script_root/shared/sha256.sh"

usage() { printf '%s\n' 'usage: render-scoped-review-receipt.sh --impact REPORT --manifest MANIFEST --scope-kind KIND --challenger-id ID --reviewer-id ID --status STATUS --findings-ref REF --evidence-ref REF --output FILE' >&2; exit 2; }
fail() { printf 'render-scoped-review-receipt: %s\n' "$1" >&2; exit 1; }
impact=''; manifest=''; scope=''; challenger=''; reviewer=''; status=''; findings=''; evidence=''; output=''
while [ "$#" -gt 0 ]; do
  case "$1" in
    --impact) [ "$#" -ge 2 ] || usage; impact="$2"; shift 2 ;;
    --manifest) [ "$#" -ge 2 ] || usage; manifest="$2"; shift 2 ;;
    --scope-kind) [ "$#" -ge 2 ] || usage; scope="$2"; shift 2 ;;
    --challenger-id) [ "$#" -ge 2 ] || usage; challenger="$2"; shift 2 ;;
    --reviewer-id) [ "$#" -ge 2 ] || usage; reviewer="$2"; shift 2 ;;
    --status) [ "$#" -ge 2 ] || usage; status="$2"; shift 2 ;;
    --findings-ref) [ "$#" -ge 2 ] || usage; findings="$2"; shift 2 ;;
    --evidence-ref) [ "$#" -ge 2 ] || usage; evidence="$2"; shift 2 ;;
    --output) [ "$#" -ge 2 ] || usage; output="$2"; shift 2 ;;
    *) usage ;;
  esac
done
[ -f "$impact" ] && [ -f "$manifest" ] && [ -n "$output" ] || usage
command -v jq >/dev/null 2>&1 || fail 'jq is required'
case "$scope" in presentation_only|delta_review) ;; *) fail 'scope-kind must be presentation_only or delta_review' ;; esac
case "$status" in pass|fail) ;; *) fail 'scoped receipt status must be pass or fail' ;; esac
id_re='^[A-Za-z0-9._-]+$'
printf '%s' "$challenger" | grep -Eq "$id_re" || fail 'invalid challenger id'
printf '%s' "$reviewer" | grep -Eq "$id_re" || fail 'invalid reviewer id'
[ -n "$findings" ] && [ -n "$evidence" ] || fail 'evidence references are required'
digest_re='^sha256:[0-9a-f]{64}$'
jq -e --arg scope "$scope" --arg digest_re "$digest_re" '
  .schema == "writing-goals-review-impact/v1" and
  .classification == $scope and
  (.affected_nodes | type == "array") and
  (.current_revision_digest | type == "string" and test($digest_re))
' "$impact" >/dev/null 2>&1 || fail 'impact report does not match scope'
current="$(jq -r '.current_revision_digest' "$impact")"
manifest_digest="$(jq -r '.revision_digest' "$manifest")"
[ "$manifest_digest" = "$current" ] || fail 'manifest digest does not match impact report'
reviewed="$(jq -c 'if .classification == "delta_review" then .affected_nodes else [] end' "$impact")"
report_digest="sha256:$(wg_sha256_file "$impact")"
receipt="$(jq -n \
  --arg schema 'writing-goals-scoped-review/v1' \
  --arg scope "$scope" \
  --arg base "$(jq -r '.base_revision_digest' "$impact")" \
  --arg current "$current" \
  --arg manifest_digest "$manifest_digest" \
  --arg impact "$report_digest" \
  --argjson reviewed "$reviewed" \
  --arg challenger "$challenger" \
  --arg reviewer "$reviewer" \
  --arg status "$status" \
  --arg findings "$findings" \
  --arg evidence "$evidence" \
  '{schema:$schema,scope_kind:$scope,base_revision_digest:$base,current_revision_digest:$current,plan_manifest_digest:$manifest_digest,impact_report_digest:$impact,reviewed_nodes:$reviewed,challenger_id:$challenger,challenger_mode:"read_only_independent",reviewer_id:$reviewer,status:$status,findings_ref:$findings,evidence_ref:$evidence}')"
printf '%s\n' "$receipt" > "$output"
