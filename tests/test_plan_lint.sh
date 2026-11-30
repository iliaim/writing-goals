#!/usr/bin/env bash
# Protected G14 oracle: structural plan-lint contract, frozen before maker work.
set -u
. "$(dirname "$0")/testlib.sh"

linter="$REPO_DIR/scripts/plan-lint.sh"
recipe="$REPO_DIR/shared/planning-recipe.md"
template="$REPO_DIR/assets/goal.md.tmpl"
fixtures="$REPO_DIR/tests/fixtures/plan-lint"

missing() { printf '%s\n' 'FAIL: G14_PLAN_LINT_CONTRACT_MISSING' >&2; exit 1; }

# This guard deliberately precedes parsing and execution: absence is the exact
# protected red, never a broken fixture or a host-tool failure.
[ -f "$linter" ] && [ -x "$linter" ] && [ -f "$recipe" ] && [ -f "$template" ] && [ -d "$fixtures" ] || missing

run_lint() {
  local case_name="$1"
  run_command bash "$linter" --plan "$fixtures/$case_name/plan.yml" --manifest "$fixtures/$case_name/manifest.json" --index "$fixtures/$case_name/index.md"
}

run_variant() {
  local name expected plan manifest
  name="$1"
  expected="$2"
  plan="$TEST_TMP/plan-lint-$name.yml"
  manifest="$TEST_TMP/plan-lint-$name.json"
  shift 2
  "$@" > "$plan"
  printf '{"schema":"writing-goals-plan-manifest/v1","plan_digest":"sha256:%s"}\n' \
    "$(wg_sha256_file "$plan")" > "$manifest"
  if [ "${PLAN_LINT_EXTGLOB:-}" = yes ]; then
    run_command bash -O extglob "$linter" --plan "$plan" --manifest "$manifest" --index "$fixtures/valid/index.md"
  else
    run_command bash "$linter" --plan "$plan" --manifest "$manifest" --index "$fixtures/valid/index.md"
  fi
  assert_nonzero "G14_SCOPED_PARSER: $name is rejected"
  assert_contains "$(cat "$RUN_OUT" "$RUN_ERR")" "$expected" \
    "G14_SCOPED_PARSER: $name reports its exact structural failure"
}

run_valid_variant() {
  local name plan manifest
  name="$1"
  plan="$TEST_TMP/plan-lint-$name.yml"
  manifest="$TEST_TMP/plan-lint-$name.json"
  shift
  "$@" > "$plan"
  printf '{"schema":"writing-goals-plan-manifest/v1","plan_digest":"sha256:%s"}\n' \
    "$(wg_sha256_file "$plan")" > "$manifest"
  run_command bash "$linter" --plan "$plan" --manifest "$manifest" --index "$fixtures/valid/index.md"
  assert_success "G14_SCOPED_PARSER: $name accepts conventional YAML spacing around paths"
}

run_outside_path_variant() {
  local name path temp_repo outside plan manifest expected
  name="$1"
  path="$2"
  temp_repo="$TEST_TMP/$name-repo"
  outside="$TEST_TMP/$name-outside"
  if [ "$name" = outside-newline-symlink ]; then outside="${outside}"$'\n'; fi
  plan="$temp_repo/plan.yml"
  manifest="$temp_repo/manifest.json"
  mkdir -p "$temp_repo" "$outside"
  git -C "$temp_repo" init --quiet
  cp "$fixtures/valid/index.md" "$temp_repo/index.md"
  case "$name" in
    outside-directory-symlink) ln -s "$outside" "$temp_repo/external" ;;
    outside-dangling-directory-symlink) ln -s "$outside/missing" "$temp_repo/external" ;;
    outside-file-symlink) ln -s "$outside/owned.md" "$temp_repo/external-file" ;;
    outside-newline-symlink) ln -s "$outside" "$temp_repo/external"; printf 'outside target\n' > "$outside/owned.md" ;;
  esac
  awk -v path="$path" 'BEGIN { changed=0 } !changed && /maker_paths:/ { sub(/\[shared\/example\.md\]/, "[" path "]"); changed=1 } { print }' \
    "$fixtures/valid/plan.yml" > "$plan"
  printf '{"schema":"writing-goals-plan-manifest/v1","plan_digest":"sha256:%s"}\n' \
    "$(wg_sha256_file "$plan")" > "$manifest"
  run_command bash "$linter" --plan "$plan" --manifest "$manifest" --index "$temp_repo/index.md"
  assert_nonzero "G14_SCOPED_PARSER: $name is rejected"
  expected='maker path resolves outside the repository'
  [ "$name" != outside-newline-symlink ] || expected='(unable to resolve maker path|maker path resolves outside the repository)'
  assert_contains "$(cat "$RUN_OUT" "$RUN_ERR")" "$expected" \
    "G14_SCOPED_PARSER: $name reports repository escape"
}

run_newline_index_directory_variant() {
  local sibling_repo newline_repo outside plan manifest
  sibling_repo="$TEST_TMP/newline-root"
  newline_repo="${sibling_repo}"$'\n'
  outside="$TEST_TMP/newline-root-outside"
  plan="$newline_repo/plan.yml"
  manifest="$newline_repo/manifest.json"
  mkdir -p "$sibling_repo/external" "$newline_repo" "$outside"
  git -C "$sibling_repo" init --quiet
  git -C "$newline_repo" init --quiet
  cp "$fixtures/valid/index.md" "$sibling_repo/index.md"
  cp "$fixtures/valid/index.md" "$newline_repo/index.md"
  printf 'inside sibling checkout\n' > "$sibling_repo/external/owned.md"
  ln -s "$outside" "$newline_repo/external"
  sed 's/maker_paths: \[shared\/example\.md\]/maker_paths: [external\/owned.md]/' \
    "$fixtures/valid/plan.yml" > "$plan"
  printf '{"schema":"writing-goals-plan-manifest/v1","plan_digest":"sha256:%s"}\n' \
    "$(wg_sha256_file "$plan")" > "$manifest"
  run_command bash "$linter" --plan "$plan" --manifest "$manifest" --index "$newline_repo/index.md"
  assert_nonzero 'G14_REPO_ROOT: newline in index directory cannot redirect validation to a sibling checkout'
  assert_contains "$(cat "$RUN_OUT" "$RUN_ERR")" 'repository root contains unsupported control characters' \
    'G14_REPO_ROOT: newline-ending checkout fails closed instead of selecting a sibling'
}

assert_file_contains "$recipe" 'behavioral_code.*(red|characterization).*green|behavioral_code.*green' 'G14_TASK_CLASS_ROUTING: behavioral code has a red-to-green route'
assert_file_contains "$recipe" 'docs_config.*(red|characterization).*green|docs_config.*green' 'G14_TASK_CLASS_ROUTING: docs/config has a red-to-green route'
assert_file_contains "$recipe" 'refactor.*characterization.*green|refactor.*green' 'G14_TASK_CLASS_ROUTING: refactor has a characterization route'
assert_file_contains "$recipe" 'research_design.*(source|challenge)' 'G14_TASK_CLASS_ROUTING: research design has sourced challenge'
assert_file_contains "$recipe" 'research_design.*(does not|no).*red|no.*red.*research_design' 'G14_TASK_CLASS_ROUTING: research never invents red/green work'
assert_file_contains "$recipe" 'node.*task class|task class.*node|per-node' 'G14_NODE_SCOPED_TASK_CLASS: task class is declared per node'
assert_file_contains "$recipe" 'literal.*repo-relative|repo-relative.*literal' 'G14_PATH_BOUNDARIES: write paths are repository-relative literals'
assert_file_contains "$recipe" 'unquoted, literal, repo-relative paths' 'G14_PATH_BOUNDARIES: write paths use unquoted literal syntax'
assert_file_contains "$recipe" 'YAML-coercible scalar values' 'G14_PATH_BOUNDARIES: paths remain string scalars in YAML'
assert_file_contains "$recipe" 'YAML tags or anchors' 'G14_PATH_BOUNDARIES: paths cannot use YAML tags or anchors'
assert_file_contains "$recipe" 'leading YAML indicators' 'G14_PATH_BOUNDARIES: flow-list paths reject reserved leading indicators'
assert_file_contains "$recipe" 'flow-list ambiguous paths' 'G14_PATH_BOUNDARIES: paths avoid YAML flow-list indicators'
assert_file_contains "$recipe" 'host that dispatches a full plan must resolve' 'G14_PATH_OVERLAP: dispatch host resolves filesystem-equivalent aliases'
assert_file_contains "$recipe" 'filesystem-equivalent aliases' 'G14_PATH_OVERLAP: filesystem-specific aliases remain a host responsibility'
assert_file_contains "$recipe" 'rejects paths that resolve' 'G14_PATH_OVERLAP: physical path escapes are rejected'
assert_file_contains "$recipe" 'outside the repository' 'G14_PATH_OVERLAP: resolved paths remain repository-contained'
assert_file_contains "$recipe" 'case aliases' 'G14_PATH_OVERLAP: host accounts for case-insensitive filesystems'
assert_file_contains "$recipe" 'Unicode normalization' 'G14_PATH_OVERLAP: host accounts for normalized Unicode filenames'
assert_file_contains "$recipe" 'ancestor|parent path|directory.*overlap' 'G14_PATH_OVERLAP: ancestor and descendant paths cannot cross maker/oracle ownership'
assert_file_contains "$recipe" 'host derives that manifest from the frozen plan' 'G14_COMMAND_PREFLIGHT_BOUND: hard-gate preflight must be derived from the frozen plan'
assert_file_contains "$recipe" 'evidence_route' 'G14_TASK_CLASS_ROUTING: nodes declare a structural evidence route'
assert_file_contains "$recipe" 'alternatives.*rejection|rejection.*alternatives' 'G14_ALTERNATIVES_RECORDED: full plans record credible alternatives and rejected reasons'
assert_file_contains "$recipe" 'activatable successor revision.*complete, self-contained' 'G14_SUCCESSOR_AUTHORITY_COMPLETE: an activatable successor must bind the complete plan'
assert_file_contains "$recipe" 'narrow correction|untrusted evidence only' 'G14_PARTIAL_CORRECTION_NONAUTHORITATIVE: a partial correction cannot become execution authority'
assert_file_contains "$linter" '(not|never).*(semantic|prose)|(semantic|prose).*(not|never)' 'G14_NO_AUTOMATED_SEMANTIC_APPROVAL: linter is structural only'

run_lint valid
assert_success 'G14_RECIPE_FIELDS_REQUIRED: complete canonical recipe is accepted'
run_valid_variant spaced-path-list \
  sed -e 's/maker_paths: \[shared\/example\.md\]/maker_paths: [ shared\/example.md , docs\/other.md ]/' \
      -e 's/oracle_paths: \[tests\/example\.sh\]/oracle_paths: [ tests\/example.sh ]/' \
      "$fixtures/valid/plan.yml"

run_variant empty-alternatives 'empty alternatives need an explicit reason' \
  awk 'BEGIN { replacing=0 } /^alternatives:/ { print "alternatives: []"; replacing=1; next } replacing && /^dag:/ { replacing=0 } !replacing { print }' "$fixtures/valid/plan.yml"
run_variant missing-route 'invalid evidence route' \
  sed '/^    evidence_route: /d' "$fixtures/valid/plan.yml"
run_variant incomplete-evidence 'evidence command is incomplete' \
  sed 's/^          expected_exit:/        expected_exit:/' "$fixtures/valid/plan.yml"
run_variant evidence-cross-section 'evidence command is incomplete' \
  awk 'BEGIN { removed=0; injected=0 }
       /^          expected_exit: 0$/ && !removed { removed=1; next }
       /^      handoff:/ && removed && !injected {
         print "      handoff:"; print "        detail:"; print "          expected_exit: 0"; injected=1; next
       }
       { print }' "$fixtures/valid/plan.yml"
run_variant cyclic-dag 'dag is cyclic' \
  sed '1,/^    depends_on: \[\]$/s/^    depends_on: \[\]$/    depends_on: [verify]/' "$fixtures/valid/plan.yml"
run_variant invalid-node-id 'dag node id is missing or invalid' \
  sed 's/^  - id: author$/  - id: invalid.id/' "$fixtures/valid/plan.yml"
run_variant duplicate-node-id 'dag node ids must be unique' \
  sed 's/^  - id: verify$/  - id: author/' "$fixtures/valid/plan.yml"
run_variant unknown-dependency 'dag dependency is unknown' \
  sed 's/^    depends_on: \[author\]$/    depends_on: [unknown]/' "$fixtures/valid/plan.yml"
run_variant missing-execution-recipe 'missing execution recipe' \
  sed '/^    execution_recipe:/d' "$fixtures/valid/plan.yml"
run_variant missing-top-level-routes 'missing top-level acceptance routes' \
  sed '/^objective_acceptance:/d' "$fixtures/valid/plan.yml"
run_variant placeholder 'placeholders are not permitted' \
  awk '{ print } END { print "# TODO: remove" }' "$fixtures/valid/plan.yml"
run_variant workflow-order 'workflow must lint before challenge and freeze' \
  sed 's/^workflow:.*/workflow: [discover, author, challenge, lint, freeze]/' "$fixtures/valid/plan.yml"
run_variant traversal-path 'must not contain . or .. components' \
  awk 'BEGIN { changed=0 } !changed && /maker_paths:/ { sub(/\[shared\/example\.md\]/, "[shared/../tests]"); changed=1 } { print }' "$fixtures/valid/plan.yml"
run_variant quoted-path 'path entries must be unquoted literals' \
  awk 'BEGIN { changed=0 } !changed && /maker_paths:/ { sub(/\[shared\/example\.md\]/, "[\"shared\"]"); changed=1 } { print }' "$fixtures/valid/plan.yml"
for yaml_scalar in null true '~' 42 2026-11-07; do
  run_variant "yaml-scalar-$yaml_scalar" 'path entries must be unambiguous YAML strings' \
    awk -v scalar="$yaml_scalar" 'BEGIN { changed=0 } !changed && /maker_paths:/ { sub(/\[shared\/example\.md\]/, "[" scalar "]"); changed=1 } { print }' "$fixtures/valid/plan.yml"
done
for yaml_octal in 012 00 0_7; do
  run_variant "yaml-octal-$yaml_octal" 'path entries must be unambiguous YAML strings' \
    awk -v scalar="$yaml_octal" 'BEGIN { changed=0 } !changed && /maker_paths:/ { sub(/\[shared\/example\.md\]/, "[" scalar "]"); changed=1 } { print }' "$fixtures/valid/plan.yml"
done
run_variant yaml-tag 'must not use YAML tags or anchors' \
  awk 'BEGIN { changed=0 } !changed && /maker_paths:/ { sub(/\[shared\/example\.md\]/, "[!!null]"); changed=1 } { print }' "$fixtures/valid/plan.yml"
run_variant yaml-anchor 'must not use YAML tags or anchors' \
  awk 'BEGIN { changed=0 } !changed && /maker_paths:/ { sub(/\[shared\/example\.md\]/, ""); $0=$0 "[&shared]"; changed=1 } { print }' "$fixtures/valid/plan.yml"
run_variant yaml-indicator 'must not start with a YAML indicator' \
  awk 'BEGIN { changed=0 } !changed && /maker_paths:/ { sub(/\[shared\/example\.md\]/, "[@shared]"); changed=1 } { print }' "$fixtures/valid/plan.yml"
run_variant yaml-percent-indicator 'must not start with a YAML indicator' \
  awk 'BEGIN { changed=0 } !changed && /maker_paths:/ { sub(/\[shared\/example\.md\]/, "[%shared]"); changed=1 } { print }' "$fixtures/valid/plan.yml"
run_variant yaml-flow-dash-indicator 'must not start with a YAML indicator' \
  awk 'BEGIN { changed=0 } !changed && /maker_paths:/ { sub(/\[shared\/example\.md\]/, "[-]"); changed=1 } { print }' "$fixtures/valid/plan.yml"
run_variant yaml-sexagesimal 'path entries must be unambiguous YAML strings' \
  awk 'BEGIN { changed=0 } !changed && /maker_paths:/ { sub(/\[shared\/example\.md\]/, "[12:34]"); changed=1 } { print }' "$fixtures/valid/plan.yml"
run_variant yaml-sexagesimal-float 'path entries must be unambiguous YAML strings' \
  awk 'BEGIN { changed=0 } !changed && /maker_paths:/ { sub(/\[shared\/example\.md\]/, "[12:34.]"); changed=1 } { print }' "$fixtures/valid/plan.yml"
run_variant yaml-flow-indicator 'must not end with a YAML flow mapping indicator' \
  awk 'BEGIN { changed=0 } !changed && /maker_paths:/ { sub(/\[shared\/example\.md\]/, "[file:]"); changed=1 } { print }' "$fixtures/valid/plan.yml"
run_variant nested-path-overlap 'maker and oracle paths overlap across the dag' \
  awk 'BEGIN { maker=0; oracle=0 }
       !maker && /maker_paths:/ { sub(/\[shared\/example\.md\]/, "[shared]"); maker=1 }
       !oracle && /oracle_paths:/ { sub(/\[tests\/example\.sh\]/, "[shared/example.md]"); oracle=1 }
       { print }' "$fixtures/valid/plan.yml"
run_variant symlink-path-overlap 'maker and oracle paths overlap through filesystem aliases' \
  awk 'BEGIN { maker=0; oracle=0 }
       !maker && /maker_paths:/ { sub(/\[shared\/example\.md\]/, "[shared/method.md]"); maker=1 }
       !oracle && /oracle_paths:/ { sub(/\[tests\/example\.sh\]/, "[codex/shared/method.md]"); oracle=1 }
       { print }' "$fixtures/valid/plan.yml"
run_outside_path_variant outside-directory-symlink external/owned.md
run_outside_path_variant outside-dangling-directory-symlink external/owned.md
run_outside_path_variant outside-file-symlink external-file
run_outside_path_variant outside-newline-symlink external/owned.md
run_newline_index_directory_variant
PLAN_LINT_EXTGLOB=yes run_variant extglob-path 'must not contain extended shell globs' \
  awk 'BEGIN { changed=0 } !changed && /maker_paths:/ { sub(/\[shared\/example\.md\]/, "[shared/@(example.md|other.md)]"); changed=1 } { print }' "$fixtures/valid/plan.yml"
run_variant duplicate-maker-paths 'duplicate maker_paths or oracle_paths in dag node' \
  awk 'BEGIN { added=0 } /^      maker_paths:/ && !added { print; print "      maker_paths: [shared/second.md]"; added=1; next } { print }' "$fixtures/valid/plan.yml"
run_variant duplicate-oracle-paths 'duplicate maker_paths or oracle_paths in dag node' \
  awk 'BEGIN { added=0 } /^      oracle_paths:/ && !added { print; print "      oracle_paths: [tests/second.sh]"; added=1; next } { print }' "$fixtures/valid/plan.yml"

run_command bash "$linter" --plan "$fixtures/valid/plan.yml" --manifest "$fixtures/valid/manifest.json" --index "$fixtures/duplicate-index/index.md"
assert_nonzero 'G14_INDEX_POLICY: duplicated plan policy in the navigation index is rejected'
assert_contains "$(cat "$RUN_OUT" "$RUN_ERR")" 'navigation index must not duplicate plan policy' \
  'G14_INDEX_POLICY: index policy diagnostic is exact'
run_lint digest-mismatch
assert_nonzero 'G14_DIGEST_BINDING: a manifest cannot bind a different plan'
assert_contains "$(cat "$RUN_OUT" "$RUN_ERR")" 'manifest digest does not bind the exact plan' \
  'G14_DIGEST_BINDING: digest binding diagnostic is exact'
for case_name in fake-task-class expanded-node-missing-depends write-collision; do
  run_lint "$case_name"
  case "$case_name" in
    fake-task-class) assertion_id=G14_TASK_CLASS_ROUTING ;;
    expanded-node-missing-depends) assertion_id=G14_DAG_AND_ORDER_VALID ;;
    write-collision) assertion_id=G14_WRITE_COLLISIONS_REJECTED ;;
  esac
  assert_nonzero "$assertion_id: $case_name structural fixture is rejected"
  case "$case_name" in
    fake-task-class) expected='unsupported task class' ;;
    expanded-node-missing-depends) expected='missing dependency declaration' ;;
    write-collision) expected='maker and oracle paths overlap across the dag' ;;
  esac
  assert_contains "$(cat "$RUN_OUT" "$RUN_ERR")" "$expected" \
    "$assertion_id: $case_name rejects for its declared invariant"
done

external_plan="$TEST_TMP/external-plan"
cp -R "$fixtures/valid" "$external_plan"
run_command bash "$linter" --plan "$external_plan/plan.yml" --manifest "$external_plan/manifest.json" --index "$external_plan/index.md" --repo "$REPO_DIR"
assert_success 'an external plan can validate paths against its target checkout'
run_command bash "$linter" --plan "$external_plan/plan.yml" --manifest "$external_plan/manifest.json" --index "$external_plan/index.md" --repo "$external_plan"
assert_nonzero 'external plan lint rejects a target outside a Git checkout'

finish_tests
