#!/usr/bin/env bash
# Validate evidence-only scoped review receipt. This never replaces the protected gate.
set -euo pipefail
script_root="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
. "$script_root/shared/sha256.sh"

usage() { printf '%s\n' 'usage: validate-scoped-review.sh --impact REPORT --receipt RECEIPT --manifest MANIFEST' >&2; exit 2; }
fail() { printf 'validate-scoped-review: %s\n' "$1" >&2; exit 1; }
impact=''; receipt=''; manifest=''
while [ "$#" -gt 0 ]; do
  case "$1" in
    --impact) [ "$#" -ge 2 ] || usage; impact="$2"; shift 2 ;;
    --receipt) [ "$#" -ge 2 ] || usage; receipt="$2"; shift 2 ;;
    --manifest) [ "$#" -ge 2 ] || usage; manifest="$2"; shift 2 ;;
    *) usage ;;
  esac
done
[ -f "$impact" ] && [ -f "$receipt" ] && [ -f "$manifest" ] || usage
command -v jq >/dev/null 2>&1 || fail 'jq is required'
digest_re='^sha256:[0-9a-f]{64}$'
id_re='^[A-Za-z0-9._-]+$'
jq -e --arg digest_re "$digest_re" --arg id_re "$id_re" '
  type == "object" and
  (keys_unsorted | sort | join(",")) == "base_revision_digest,challenger_id,challenger_mode,current_revision_digest,evidence_ref,findings_ref,impact_report_digest,plan_manifest_digest,reviewed_nodes,reviewer_id,schema,scope_kind,status" and
  .schema == "writing-goals-scoped-review/v1" and
  (.scope_kind == "presentation_only" or .scope_kind == "delta_review") and
  .challenger_mode == "read_only_independent" and
  (.status == "pass" or .status == "fail") and
  (.challenger_id | type == "string" and test($id_re)) and
  (.reviewer_id | type == "string" and test($id_re)) and
  ([.base_revision_digest,.current_revision_digest,.plan_manifest_digest,.impact_report_digest][] | type == "string" and test($digest_re)) and
  (.reviewed_nodes | type == "array" and all(.[]; type == "string" and test($id_re)) and (length == (unique | length))) and
  (.findings_ref | type == "string" and length > 0) and
  (.evidence_ref | type == "string" and length > 0)
' "$receipt" >/dev/null 2>&1 || fail 'receipt schema or authority fields are invalid'
jq -e '
  .schema == "writing-goals-review-impact/v1" and
  (.classification == "presentation_only" or .classification == "delta_review")
' "$impact" >/dev/null 2>&1 || fail 'impact report is not a scoped report'
current="$(jq -r '.current_revision_digest' "$impact")"
manifest_digest="$(jq -r '.revision_digest' "$manifest")"
[ "$manifest_digest" = "$current" ] || fail 'manifest does not match impact current revision'
jq -e --arg current "$current" --arg manifest_digest "$manifest_digest" --arg base "$(jq -r '.base_revision_digest' "$impact")" --arg scope "$(jq -r '.classification' "$impact")" --arg impact_digest "sha256:$(wg_sha256_file "$impact")" '.current_revision_digest == $current and .plan_manifest_digest == $manifest_digest and .base_revision_digest == $base and .scope_kind == $scope and .impact_report_digest == $impact_digest' "$receipt" >/dev/null 2>&1 || fail 'receipt impact, base, scope, or manifest bindings are stale'
expected="$(jq -c 'if .classification == "delta_review" then .affected_nodes|sort else [] end' "$impact")"
actual="$(jq -c '.reviewed_nodes|sort' "$receipt")"
[ "$actual" = "$expected" ] || fail 'receipt reviewed node set does not match exact affected closure'
printf '%s\n' '{"schema":"writing-goals-scoped-review-validation/v1","status":"pass","authority":"evidence_only"}'
