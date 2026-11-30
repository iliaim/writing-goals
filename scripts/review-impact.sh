#!/usr/bin/env bash
# Classify a plan-manifest revision conservatively for evidence-only re-review.
set -euo pipefail
script_root="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
. "$script_root/shared/sha256.sh"

usage() { printf '%s\n' 'usage: review-impact.sh --base MANIFEST --current MANIFEST [--base-presentation FILE --current-presentation FILE] [--output FILE]' >&2; exit 2; }
fail() { printf 'review-impact: %s\n' "$1" >&2; exit 1; }

base=''
current=''
output=''
base_presentation=''
current_presentation=''
while [ "$#" -gt 0 ]; do
  case "$1" in
    --base) [ "$#" -ge 2 ] || usage; base="$2"; shift 2 ;;
    --current) [ "$#" -ge 2 ] || usage; current="$2"; shift 2 ;;
    --base-presentation) [ "$#" -ge 2 ] || usage; base_presentation="$2"; shift 2 ;;
    --current-presentation) [ "$#" -ge 2 ] || usage; current_presentation="$2"; shift 2 ;;
    --output) [ "$#" -ge 2 ] || usage; output="$2"; shift 2 ;;
    *) usage ;;
  esac
done
[ -n "$base" ] && [ -n "$current" ] || usage
[ -f "$base" ] || fail "base manifest is missing: $base"
[ -f "$current" ] || fail "current manifest is missing: $current"
[ -z "$base_presentation" ] && [ -z "$current_presentation" ] || { [ -f "$base_presentation" ] && [ -f "$current_presentation" ] || fail 'both presentation files are required'; }
command -v jq >/dev/null 2>&1 || fail 'jq is required'
{ command -v shasum >/dev/null 2>&1 || command -v sha256sum >/dev/null 2>&1; } || fail 'shasum or sha256sum is required'

digest_re='^sha256:[0-9a-f]{64}$'
id_re='^[A-Za-z0-9._-]+$'
top_keys='acceptance_digest,dependency_graph_complete,nodes,objective_digest,policy_digest,revision_digest,schema,toolchain_digest'
node_keys='command_digest,dependencies,id,policy_digest,semantic_digest,toolchain_digest'

validate_manifest() {
  local file="$1" canonical expected actual
  jq -e 'type == "object"' "$file" >/dev/null 2>&1 || fail "manifest is not a JSON object: $file"
  actual="$(jq -r 'keys_unsorted | sort | join(",")' "$file")" || fail "cannot read manifest keys: $file"
  [ "$actual" = "$top_keys" ] || fail "manifest has unknown or missing top-level keys: $file"
  jq -e --arg keys "$node_keys" --arg digest_re "$digest_re" --arg id_re "$id_re" '
    .schema == "writing-goals-review-manifest/v1" and
    (.revision_digest | type == "string" and test($digest_re)) and
    ([.objective_digest,.acceptance_digest,.policy_digest,.toolchain_digest][] | type == "string" and test($digest_re)) and
    (.dependency_graph_complete | type == "boolean") and
    (.nodes | type == "array" and length > 0) and
    (all(.nodes[]; (keys_unsorted | sort | join(",")) == $keys)) and
    (all(.nodes[]; (.id | type == "string" and test($id_re)))) and
    (all(.nodes[]; ([.semantic_digest,.command_digest,.toolchain_digest,.policy_digest][] | type == "string" and test($digest_re)))) and
    (all(.nodes[]; (.dependencies | type == "array" and all(.[]; type == "string" and test($id_re))))) and
    (([.nodes[].id] | length) == ([.nodes[].id] | unique | length)) and
    (all(.nodes[]; (.dependencies | length) == (.dependencies | unique | length))) and
    (. as $root | ($root.nodes | map(.id)) as $ids | all($root.nodes[]; all(.dependencies[]?; . as $d | ($ids | index($d)) != null)))
  ' "$file" >/dev/null 2>&1 || fail "manifest fields are invalid: $file"
  canonical="$(jq -cS 'del(.revision_digest)' "$file")" || fail "cannot canonicalize manifest: $file"
  expected="sha256:$(printf '%s' "$canonical" | wg_sha256_stdin)"
  actual="$(jq -r '.revision_digest' "$file")"
  [ "$actual" = "$expected" ] || fail "revision_digest does not match canonical manifest: $file"
  # Remove ready nodes in layers. A nonempty layer with no ready nodes has a cycle.
  jq -e '
    def acyclic:
      if length == 0 then true
      else
        (map(select(.dependencies | length == 0) | {key: .id, value: true}) | from_entries) as $ready |
        if ($ready | length) == 0 then false
        else map(select($ready[.id] == null) |
          .dependencies |= map(select($ready[.] == null))) | acyclic
        end
      end;
    .nodes | acyclic
  ' "$file" >/dev/null 2>&1 || fail "manifest dependency graph contains a cycle: $file"
}

validate_manifest "$base"
validate_manifest "$current"

base_digest="$(jq -r '.revision_digest' "$base")"
current_digest="$(jq -r '.revision_digest' "$current")"

graphs_complete="$(jq -n -e --slurpfile b "$base" --slurpfile c "$current" '
  $b[0].dependency_graph_complete == true and $c[0].dependency_graph_complete == true
' >/dev/null && printf true || printf false)"

if [ "$graphs_complete" != true ]; then
  classification='full_review'; reason='base or current dependency graph is incomplete'; changed='[]'; affected='[]'
else
  semantic_same="$(jq -n -e --slurpfile b "$base" --slurpfile c "$current" '
    ($b[0]) as $base_doc | ($c[0]) as $current_doc |
    ([$base_doc.objective_digest,$base_doc.acceptance_digest,$base_doc.policy_digest,$base_doc.toolchain_digest] ==
     [$current_doc.objective_digest,$current_doc.acceptance_digest,$current_doc.policy_digest,$current_doc.toolchain_digest]) and
    (($base_doc.nodes | map({id,semantic_digest,command_digest,toolchain_digest,policy_digest,dependencies}) | sort_by(.id)) ==
     ($current_doc.nodes | map({id,semantic_digest,command_digest,toolchain_digest,policy_digest,dependencies}) | sort_by(.id)))
  ' >/dev/null && printf true || printf false)"

if [ "$graphs_complete" = true ] && [ "$semantic_same" = true ]; then
  presentation_same=true
  if [ -n "$base_presentation" ]; then
    [ "$(wg_sha256_file "$base_presentation")" = "$(wg_sha256_file "$current_presentation")" ] || presentation_same=false
  fi
  if [ "$presentation_same" = false ]; then classification='presentation_only'; reason='canonical semantic fields unchanged; presentation digest changed'; else classification='reuse'; reason='no semantic or presentation change'; fi
  changed='[]'
  affected='[]'
else
  global_same="$(jq -n -e --slurpfile b "$base" --slurpfile c "$current" '
    ($b[0]) as $base_doc | ($c[0]) as $current_doc |
    [$base_doc.objective_digest,$base_doc.acceptance_digest,$base_doc.policy_digest,$base_doc.toolchain_digest] ==
    [$current_doc.objective_digest,$current_doc.acceptance_digest,$current_doc.policy_digest,$current_doc.toolchain_digest]
  ' >/dev/null && printf true || printf false)"
  topology_same="$(jq -n -e --slurpfile b "$base" --slurpfile c "$current" '
    (($b[0].nodes | map({id,dependencies}) | sort_by(.id)) == ($c[0].nodes | map({id,dependencies}) | sort_by(.id)))
  ' >/dev/null && printf true || printf false)"
  if [ "$global_same" != true ]; then
    classification='full_review'; reason='objective, acceptance, policy, or toolchain digest changed'; changed='[]'; affected='[]'
  elif [ "$topology_same" != true ]; then
    classification='full_review'; reason='node set or dependency edges changed'; changed='[]'; affected='[]'
  else
    changed="$(jq -n --slurpfile b "$base" --slurpfile c "$current" '
      [$c[0].nodes[] | . as $n | ($b[0].nodes[] | select(.id == $n.id)) as $old |
        select([.semantic_digest,.command_digest,.toolchain_digest,.policy_digest] != [$old.semantic_digest,$old.command_digest,$old.toolchain_digest,$old.policy_digest]) | .id]
    ')"
    affected="$(jq -n --slurpfile c "$current" --argjson seeds "$changed" '
      def closure($root; $seen):
        ([$root.nodes[] | select(any(.dependencies[]?; . as $dep | ($seen | index($dep)) != null)) | .id] + $seen | unique) as $next
        | if ($next | length) == ($seen | length) then $next else closure($root; $next) end;
      closure($c[0]; $seeds) | sort
    ')"
    classification='delta_review'; reason='changed nodes and reverse dependency closure';
  fi
fi
fi

report="$(jq -nc --arg schema 'writing-goals-review-impact/v1' --arg base "$base_digest" --arg current "$current_digest" --arg classification "$classification" --arg reason "$reason" --argjson changed "$changed" --argjson affected "$affected" --slurpfile b "$base" --slurpfile c "$current" '
  {schema:$schema,base_revision_digest:$base,current_revision_digest:$current,classification:$classification,changed_nodes:($changed|sort),affected_nodes:($affected|sort),reused_nodes:(if $classification == "full_review" then [] else ([$c[0].nodes[].id] - ($affected|sort) | sort) end),reasons:[$reason],dependency_graph_complete:($b[0].dependency_graph_complete and $c[0].dependency_graph_complete)}
')"
if [ -n "$output" ]; then printf '%s\n' "$report" > "$output"; else printf '%s\n' "$report"; fi
