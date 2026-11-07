#!/usr/bin/env bash
# Validate exact verification argv without executing arbitrary verification commands.
set -euo pipefail
script_root="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
. "$script_root/shared/sha256.sh"

usage() { printf '%s\n' 'usage: preflight-verification-commands.sh --manifest MANIFEST [--output FILE]' >&2; exit 2; }
fail() { printf 'preflight-verification-commands: %s\n' "$1" >&2; exit 1; }
manifest=''; output=''
while [ "$#" -gt 0 ]; do
  case "$1" in
    --manifest) [ "$#" -ge 2 ] || usage; manifest="$2"; shift 2 ;;
    --output) [ "$#" -ge 2 ] || usage; output="$2"; shift 2 ;;
    *) usage ;;
  esac
done
[ -f "$manifest" ] || fail "manifest is missing: $manifest"
command -v jq >/dev/null 2>&1 || fail 'jq is required'
id_re='^[A-Za-z0-9._-]+$'
jq -e --arg id_re "$id_re" '
  type == "object" and
  (keys_unsorted | sort | join(",")) == "commands,schema" and
  .schema == "writing-goals-command-manifest/v1" and
  (.commands | type == "array" and length > 0) and
  (all(.commands[]; (keys_unsorted | sort | join(",")) == "argv,expected_exit,id")) and
  (all(.commands[]; .id | type == "string" and test($id_re))) and
  (([.commands[].id] | length) == ([.commands[].id] | unique | length)) and
  (all(.commands[]; .argv | type == "array" and length > 0 and all(.[]; type == "string" and length > 0))) and
  (all(.commands[]; .expected_exit | type == "number" and floor == . and . >= 0 and . <= 255))
' "$manifest" >/dev/null 2>&1 || fail 'manifest schema, keys, or values are invalid'

results='[]'
count="$(jq -r '.commands|length' "$manifest")"
i=0
while [ "$i" -lt "$count" ]; do
  id="$(jq -r ".commands[$i].id" "$manifest")"
  exe="$(jq -r ".commands[$i].argv[0]" "$manifest")"
  if printf '%s' "$exe" | grep -q '/'; then
    [ -x "$exe" ] || fail "command $id is not executable: $exe"
    resolved="$exe"
  else
    resolved="$(command -v "$exe" 2>/dev/null || true)"
    [ -n "$resolved" ] || fail "command $id cannot be resolved: $exe"
  fi
  syntax='not_applicable'
  argc="$(jq -r ".commands[$i].argv|length" "$manifest")"
  if { [ "$exe" = bash ] || [ "$exe" = sh ] || [ "$exe" = zsh ]; } && [ "$(jq -r ".commands[$i].argv[1]" "$manifest")" = -n ]; then
    if [ "$argc" -eq 4 ] && [ "$(jq -r ".commands[$i].argv[2]" "$manifest")" = -c ]; then
      script="$(jq -r ".commands[$i].argv[3]" "$manifest")"
      syntax='checked'
      # Only the interpreter's parser is invoked; the script is never run.
      "$resolved" -n -c "$script" >/dev/null 2>&1 || fail "command $id has invalid shell syntax"
    elif [ "$argc" -eq 3 ] && [ -f "$(jq -r ".commands[$i].argv[2]" "$manifest")" ]; then
      arg2="$(jq -r ".commands[$i].argv[2]" "$manifest")"
      syntax='checked'
      "$resolved" -n "$arg2" >/dev/null 2>&1 || fail "command $id has invalid shell syntax"
    else
      fail "command $id uses unsupported shell syntax form"
    fi
  fi
  results="$(jq -c --arg id "$id" --arg executable "$resolved" --arg syntax "$syntax" '. + [{id:$id,executable:$executable,syntax:$syntax}]' <<< "$results")"
  i=$((i + 1))
done
manifest_digest="$(wg_sha256_file "$manifest")" || fail 'cannot compute command manifest digest'
report="$(jq -nc \
  --arg schema 'writing-goals-command-preflight/v1' \
  --arg manifest_digest "sha256:$manifest_digest" \
  --argjson commands "$results" \
  '{schema:$schema,status:"pass",manifest_digest:$manifest_digest,commands:$commands}')"
if [ -n "$output" ]; then printf '%s\n' "$report" > "$output"; else printf '%s\n' "$report"; fi
