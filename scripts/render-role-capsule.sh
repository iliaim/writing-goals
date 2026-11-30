#!/usr/bin/env bash
# Render an ephemeral role view; it neither approves nor dispatches work.
set -u

usage() { printf '%s\n' 'usage: render-role-capsule.sh --plan PLAN --manifest MANIFEST --role ROLE --output FILE' >&2; exit 2; }
fail() { printf 'render-role-capsule: %s\n' "$1" >&2; exit 1; }

plan= manifest= role= output=
while [ "$#" -gt 0 ]; do
  case "$1" in
    --plan|--manifest|--role|--output)
      [ "$#" -ge 2 ] || usage
      case "$1" in --plan) plan=$2 ;; --manifest) manifest=$2 ;; --role) role=$2 ;; --output) output=$2 ;; esac
      shift 2 ;;
    *) usage ;;
  esac
done
[ -n "$plan" ] && [ -n "$manifest" ] && [ -n "$role" ] && [ -n "$output" ] || usage
[ -f "$plan" ] && [ -f "$manifest" ] || fail 'canonical inputs must be files'
case "$role" in writing-goals-planner|writing-goals-challenger|writing-goals-oracle-author|writing-goals-maker|writing-goals-verifier|writing-goals-reviewer|writing-goals-publisher) ;; *) fail 'unknown role' ;; esac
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
[ ! -d "$output" ] || fail 'output must be a file'
tmp=$(mktemp -- "$(dirname -- "$output")/.writing-goals.XXXXXX") || fail 'cannot stage capsule'
trap 'rm -f -- "$tmp"' EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM
printf '{\n  "schema": "writing-goals-role-capsule/v1",\n  "plan_manifest_digest": "sha256:%s",\n  "role": "%s"\n}\n' "$digest" "$role" >"$tmp" || fail 'cannot render capsule'
mv -f -- "$tmp" "$output" || fail 'cannot publish capsule'
