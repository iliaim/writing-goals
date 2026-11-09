#!/usr/bin/env bash
# G12: target-bound goal artifacts live in a private external per-user store.
set -u
. "$(dirname "$0")/testlib.sh"

resolver="$REPO_DIR/assets/state-path.sh"
fixture="$REPO_DIR/tests/fixtures/okf/valid"

make_repo() {
  local root="$1"
  mkdir -p "$root"
  git -C "$root" init -q
  git -C "$root" config user.email writing-goals-test@example.invalid
  git -C "$root" config user.name 'writing-goals test'
  : > "$root/tracked.txt"
  git -C "$root" add tracked.txt
  git -C "$root" commit -qm init
}

resolve_for() {
  local home="$1" xdg="$2" target="$3"
  HOME="$home" XDG_STATE_HOME="$xdg" bash "$resolver" resolve --target "$target"
}

repo="$TEST_TMP/repo"
home="$TEST_TMP/home"
xdg="$TEST_TMP/state"
mkdir -p "$home"
make_repo "$repo"

root_a="$(resolve_for "$home" "$xdg" "$repo")"
root_a_again="$(resolve_for "$home" "$xdg" "$repo")"
TEST_COUNT=$((TEST_COUNT + 1))
if [ "$root_a" = "$root_a_again" ]; then pass 'G12_EXTERNAL_STATE_STABLE: repeated resolution returns one target store'; else fail 'G12_EXTERNAL_STATE_STABLE: repeated resolution changed target store'; fi
assert_contains "$root_a" '^.*/state/writing-goals/targets/[0-9a-f]{64}/\.writing-goals$' 'G12_EXTERNAL_STATE_PATH: absolute XDG state home selects external private state'
assert_path_absent "$repo/.writing-goals" 'G12_RESOLVE_READ_ONLY: resolve creates no checkout directory'
assert_path_absent "$xdg" 'G12_RESOLVE_READ_ONLY: resolve does not initialize the state store'

ln -s "$repo" "$TEST_TMP/repo-alias"
root_alias="$(resolve_for "$home" "$xdg" "$TEST_TMP/repo-alias")"
TEST_COUNT=$((TEST_COUNT + 1))
if [ "$root_a" = "$root_alias" ]; then pass 'G12_TARGET_ALIAS: symlink aliases resolve to one canonical store'; else fail 'G12_TARGET_ALIAS: symlink alias selected another store'; fi

git -C "$repo" worktree add -q -b external-state-worktree "$TEST_TMP/worktree" HEAD
root_worktree="$(resolve_for "$home" "$xdg" "$TEST_TMP/worktree")"
TEST_COUNT=$((TEST_COUNT + 1))
if [ "$root_a" != "$root_worktree" ]; then pass 'G12_WORKTREE_ISOLATION: distinct worktree receives a distinct store'; else fail 'G12_WORKTREE_ISOLATION: worktree shares the primary store'; fi

remote_repo="$TEST_TMP/remote-repo"
remote_home="$TEST_TMP/remote-home"
remote_xdg="$TEST_TMP/remote-state"
mkdir -p "$remote_home"
make_repo "$remote_repo"
git -C "$remote_repo" remote add origin https://example.invalid/owner/first.git
remote_root_a="$(resolve_for "$remote_home" "$remote_xdg" "$remote_repo")"
git -C "$remote_repo" remote set-url origin https://example.invalid/owner/second.git
remote_root_b="$(resolve_for "$remote_home" "$remote_xdg" "$remote_repo")"
TEST_COUNT=$((TEST_COUNT + 1))
if [ "$remote_root_a" != "$remote_root_b" ]; then pass 'G12_ORIGIN_IDENTITY: changed origin remote resolves a distinct target store'; else fail 'G12_ORIGIN_IDENTITY: origin remote did not affect target identity'; fi

relative_root="$(HOME="$home" XDG_STATE_HOME='relative/state' bash "$resolver" resolve --target "$repo")"
home_canonical="$(cd "$home" && pwd -P)"
relative_prefix="$home_canonical/.local/state/writing-goals/targets/"
TEST_COUNT=$((TEST_COUNT + 1))
case "$relative_root" in
  "$relative_prefix"*) pass 'G12_XDG_ABSOLUTE_ONLY: relative XDG state home uses the documented HOME fallback' ;;
  *) fail 'G12_XDG_ABSOLUTE_ONLY: relative XDG state home did not use the canonical HOME fallback' ;;
esac

run_command env HOME="$home" XDG_STATE_HOME="$repo/.state" bash "$resolver" base --target "$repo"
assert_nonzero 'G12_STATE_OUTSIDE_TARGET: an in-checkout absolute XDG state home is rejected'
assert_path_absent "$repo/.state" 'G12_STATE_OUTSIDE_TARGET: rejection creates no checkout-local state'

traversal_parent="$TEST_TMP/path-traversal"
traversal_repo="$traversal_parent/project"
traversal_home="$TEST_TMP/path-traversal-home"
traversal_xdg="$traversal_parent/missing/../project/.state"
mkdir -p "$traversal_repo" "$traversal_home"
run_command env HOME="$traversal_home" XDG_STATE_HOME="$traversal_xdg" bash "$resolver" base --target "$traversal_repo"
assert_nonzero 'G12_STATE_DOTDOT_REJECTED: a missing-component dot-dot path is rejected before resolution'
assert_contains "$(cat "$RUN_ERR")" 'must not contain . or .. path components' 'G12_STATE_DOTDOT_REJECTED: rejection explains unsafe path components'
run_command env HOME="$traversal_home" XDG_STATE_HOME="$traversal_xdg" bash "$resolver" ensure --target "$traversal_repo"
assert_nonzero 'G12_STATE_DOTDOT_REJECTED: ensure rejects the path before creating state'
assert_path_absent "$traversal_repo/.state" 'G12_STATE_DOTDOT_REJECTED: rejection creates no project-local state'

symlink_race_parent="$TEST_TMP/state-parent-race"
symlink_race_repo="$TEST_TMP/state-parent-race-repo"
symlink_race_home="$TEST_TMP/state-parent-race-home"
symlink_race_base="$symlink_race_parent/raced-state"
symlink_race_bin="$TEST_TMP/state-parent-race-bin"
mkdir -p "$symlink_race_repo" "$symlink_race_home" "$symlink_race_bin"
make_repo "$symlink_race_repo"
real_mkdir="$(command -v mkdir)"
cat > "$symlink_race_bin/mkdir" <<EOF
#!/bin/sh
if [ "\$1" = "raced-state" ] && [ ! -L "$symlink_race_parent" ]; then
  mv "$symlink_race_parent" "$symlink_race_parent.original"
  ln -s "$symlink_race_repo" "$symlink_race_parent"
fi
exec "$real_mkdir" "\$@"
EOF
chmod +x "$symlink_race_bin/mkdir"
if PATH="$symlink_race_bin:$PATH" HOME="$symlink_race_home" XDG_STATE_HOME="$symlink_race_base" bash "$resolver" ensure --target "$symlink_race_repo" > "$TEST_TMP/state-parent-race.out" 2> "$TEST_TMP/state-parent-race.err"; then
  fail 'G12_STATE_PARENT_SYMLINK_RACE: ensure rejects a parent redirected during component creation'
else
  pass 'G12_STATE_PARENT_SYMLINK_RACE: ensure rejects a parent redirected during component creation'
fi
assert_contains "$(cat "$TEST_TMP/state-parent-race.err")" 'path changed during creation' 'G12_STATE_PARENT_SYMLINK_RACE: failure identifies the raced path'
assert_path_absent "$symlink_race_repo/raced-state" 'G12_STATE_PARENT_SYMLINK_RACE: no state directory is left inside the checkout'

symlink_preserve_parent="$TEST_TMP/state-preserve-parent-race"
symlink_preserve_repo="$TEST_TMP/state-preserve-parent-race-repo"
symlink_preserve_home="$TEST_TMP/state-preserve-parent-race-home"
symlink_preserve_base="$symlink_preserve_parent/raced-state"
symlink_preserve_bin="$TEST_TMP/state-preserve-parent-race-bin"
mkdir -p "$symlink_preserve_repo" "$symlink_preserve_home" "$symlink_preserve_bin"
make_repo "$symlink_preserve_repo"
mkdir "$symlink_preserve_repo/raced-state"
printf '%s\n' 'pre-existing' > "$symlink_preserve_repo/raced-state/sentinel"
cat > "$symlink_preserve_bin/mkdir" <<EOF
#!/bin/sh
if [ "\$1" = "raced-state" ] && [ ! -L "$symlink_preserve_parent" ]; then
  mv "$symlink_preserve_parent" "$symlink_preserve_parent.original"
  ln -s "$symlink_preserve_repo" "$symlink_preserve_parent"
fi
exec "$real_mkdir" "\$@"
EOF
chmod +x "$symlink_preserve_bin/mkdir"
if PATH="$symlink_preserve_bin:$PATH" HOME="$symlink_preserve_home" XDG_STATE_HOME="$symlink_preserve_base" bash "$resolver" ensure --target "$symlink_preserve_repo" > "$TEST_TMP/state-preserve-parent-race.out" 2> "$TEST_TMP/state-preserve-parent-race.err"; then
  fail 'G12_STATE_PARENT_SYMLINK_RACE: ensure rejects a raced path without removing pre-existing target data'
else
  pass 'G12_STATE_PARENT_SYMLINK_RACE: ensure rejects a raced path without removing pre-existing target data'
fi
assert_contains "$(cat "$TEST_TMP/state-preserve-parent-race.err")" 'path changed during creation|redirected during creation' 'G12_STATE_PARENT_SYMLINK_RACE: occupied target is reported'
assert_file_contains "$symlink_preserve_repo/raced-state/sentinel" '^pre-existing$' 'G12_STATE_PARENT_SYMLINK_RACE: pre-existing target directory remains intact'

permission_race_parent="$TEST_TMP/state-permission-race"
permission_race_repo="$TEST_TMP/state-permission-race-repo"
permission_race_home="$TEST_TMP/state-permission-race-home"
permission_race_xdg="$permission_race_parent/state"
permission_race_app="$permission_race_xdg/writing-goals"
permission_race_bin="$TEST_TMP/state-permission-race-bin"
mkdir -p "$permission_race_app" "$permission_race_repo" "$permission_race_home" "$permission_race_bin"
make_repo "$permission_race_repo"
mkdir "$permission_race_repo/.state"
chmod 755 "$permission_race_repo/.state" "$permission_race_app"
permission_race_app_real="$(cd "$permission_race_app" && pwd -P)"
real_chmod="$(command -v chmod)"
cat > "$permission_race_bin/chmod" <<EOF
#!/bin/sh
if [ "\$1" = 700 ] && [ "\$2" = . ] && [ "\$(pwd -P)" = "$permission_race_app_real" ] && [ ! -L "$permission_race_app" ]; then
  mv "$permission_race_app" "$permission_race_app.original"
  ln -s "$permission_race_repo/.state" "$permission_race_app"
fi
exec "$real_chmod" "\$@"
EOF
chmod +x "$permission_race_bin/chmod"
if PATH="$permission_race_bin:$PATH" HOME="$permission_race_home" XDG_STATE_HOME="$permission_race_xdg" bash "$resolver" ensure --target "$permission_race_repo" > "$TEST_TMP/state-permission-race.out" 2> "$TEST_TMP/state-permission-race.err"; then
  fail 'G12_STATE_PERMISSION_SYMLINK_RACE: ensure rejects a replaced permission target'
else
  pass 'G12_STATE_PERMISSION_SYMLINK_RACE: ensure rejects a replaced permission target'
fi
assert_contains "$(cat "$TEST_TMP/state-permission-race.err")" 'state directory is missing, redirected' 'G12_STATE_PERMISSION_SYMLINK_RACE: changed state path is reported'
case "$(uname -s)" in
  Darwin) permission_race_mode="$(stat -f '%Lp' "$permission_race_repo/.state")" ;;
  Linux) permission_race_mode="$(stat -c '%a' -- "$permission_race_repo/.state")" ;;
  *) permission_race_mode='unsupported' ;;
esac
TEST_COUNT=$((TEST_COUNT + 1))
if [ "$permission_race_mode" = 755 ]; then pass 'G12_STATE_PERMISSION_SYMLINK_RACE: checkout target permissions remain unchanged'; else fail "G12_STATE_PERMISSION_SYMLINK_RACE: checkout target mode changed to $permission_race_mode"; fi

lock_cleanup_repo="$TEST_TMP/state-lock-cleanup-repo"
lock_cleanup_home="$TEST_TMP/state-lock-cleanup-home"
lock_cleanup_xdg="$TEST_TMP/state-lock-cleanup-state"
lock_cleanup_bin="$TEST_TMP/state-lock-cleanup-bin"
mkdir -p "$lock_cleanup_repo" "$lock_cleanup_home" "$lock_cleanup_bin"
make_repo "$lock_cleanup_repo"
lock_cleanup_root="$(resolve_for "$lock_cleanup_home" "$lock_cleanup_xdg" "$lock_cleanup_repo")"
lock_cleanup_target_state="${lock_cleanup_root%/.writing-goals}"
lock_cleanup_parent="$(dirname "$lock_cleanup_target_state")"
lock_cleanup_instance="$(basename "$lock_cleanup_target_state")"
lock_cleanup_name=".migration.${lock_cleanup_instance}.lock"
mkdir -p "$lock_cleanup_repo/.state/targets/$lock_cleanup_name"
cat > "$lock_cleanup_bin/mkdir" <<EOF
#!/bin/sh
if [ "\$1" = "$lock_cleanup_instance" ] && [ "\$(pwd -P)" = "$lock_cleanup_parent" ] && [ ! -L "$lock_cleanup_parent" ]; then
  mv "$lock_cleanup_parent" "$lock_cleanup_parent.original"
  ln -s "$lock_cleanup_repo/.state/targets" "$lock_cleanup_parent"
fi
exec "$real_mkdir" "\$@"
EOF
chmod +x "$lock_cleanup_bin/mkdir"
if PATH="$lock_cleanup_bin:$PATH" HOME="$lock_cleanup_home" XDG_STATE_HOME="$lock_cleanup_xdg" bash "$resolver" ensure --target "$lock_cleanup_repo" > "$TEST_TMP/state-lock-cleanup.out" 2> "$TEST_TMP/state-lock-cleanup.err"; then
  fail 'G12_MIGRATION_LOCK_CLEANUP_RACE: ensure rejects a replaced state parent'
else
  pass 'G12_MIGRATION_LOCK_CLEANUP_RACE: ensure rejects a replaced state parent'
fi
if [ -d "$lock_cleanup_repo/.state/targets/$lock_cleanup_name" ] && [ ! -L "$lock_cleanup_repo/.state/targets/$lock_cleanup_name" ]; then
  pass 'G12_MIGRATION_LOCK_CLEANUP_RACE: cleanup preserves the pre-existing checkout directory'
else
  fail 'G12_MIGRATION_LOCK_CLEANUP_RACE: cleanup preserves the pre-existing checkout directory'
fi

ensured="$(HOME="$home" XDG_STATE_HOME="$xdg" bash "$resolver" ensure --target "$repo")"
TEST_COUNT=$((TEST_COUNT + 1))
if [ "$ensured" = "$root_a" ] && [ -d "$root_a" ]; then pass 'G12_EXTERNAL_STATE_ENSURE: ensure creates the external goal root'; else fail 'G12_EXTERNAL_STATE_ENSURE: ensure did not create the resolved root'; fi
for directory in "$xdg/writing-goals" "$xdg/writing-goals/targets" "${root_a%/.writing-goals}" "$root_a"; do
  case "$(uname -s)" in
    Darwin) mode="$(stat -f '%Lp' "$directory" 2>/dev/null)" ;;
    Linux) mode="$(stat -c '%a' -- "$directory" 2>/dev/null)" ;;
    *) mode='unsupported' ;;
  esac
  TEST_COUNT=$((TEST_COUNT + 1))
  if [ "$mode" = 700 ]; then pass "G12_EXTERNAL_STATE_PRIVATE: directory has mode 700 (${directory##*/})"; else fail "G12_EXTERNAL_STATE_PRIVATE: directory mode is $mode (${directory##*/})"; fi
done
status="$(git -C "$repo" status --short)"
TEST_COUNT=$((TEST_COUNT + 1))
if [ -z "$status" ]; then pass 'G12_NO_CHECKOUT_WRITES: resolve and ensure leave Git status clean'; else fail 'G12_NO_CHECKOUT_WRITES: resolver wrote inside the checkout'; fi

writer_repo="$TEST_TMP/writer-repo"
writer_home="$TEST_TMP/writer-home"
writer_xdg="$TEST_TMP/writer-state"
mkdir -p "$writer_home"
make_repo "$writer_repo"
writer_root="$(HOME="$writer_home" XDG_STATE_HOME="$writer_xdg" bash "$resolver" ensure --target "$writer_repo")"
mkdir -p "$writer_root/20261108-GV53BZ--lightweight/plans/p01" "$writer_root/20261108-GV53BZ--full/plans/p01"
printf '%s\n' 'lightweight contract' > "$writer_root/20261108-GV53BZ--lightweight/index.md"
printf '%s\n' 'full plan' > "$writer_root/20261108-GV53BZ--full/plans/p01/index.md"
assert_file_contains "$writer_root/20261108-GV53BZ--lightweight/index.md" '^lightweight contract$' 'G12_EXTERNAL_ARTIFACT_WRITES: lightweight contract is written under the resolved root'
assert_file_contains "$writer_root/20261108-GV53BZ--full/plans/p01/index.md" '^full plan$' 'G12_EXTERNAL_ARTIFACT_WRITES: full plan is written under the resolved root'
assert_path_absent "$writer_repo/.writing-goals" 'G12_EXTERNAL_ARTIFACT_WRITES: representative artifacts create no checkout-local store'
status="$(git -C "$writer_repo" status --short)"
TEST_COUNT=$((TEST_COUNT + 1))
if [ -z "$status" ]; then pass 'G12_EXTERNAL_ARTIFACT_WRITES: representative external writes leave checkout clean'; else fail 'G12_EXTERNAL_ARTIFACT_WRITES: representative writes changed Git status'; fi

legacy_repo="$TEST_TMP/legacy-repo"
legacy_home="$TEST_TMP/legacy-home"
legacy_xdg="$TEST_TMP/legacy-state"
mkdir -p "$legacy_home"
make_repo "$legacy_repo"
legacy_root="$(resolve_for "$legacy_home" "$legacy_xdg" "$legacy_repo")"
legacy="$legacy_repo/.writing-goals"
mkdir -p "$legacy"
cp -R "$fixture" "$legacy/20260729-GV53BZ--writing-goals-v1"
run_command env HOME="$legacy_home" XDG_STATE_HOME="$legacy_xdg" bash "$resolver" migrate --target "$legacy_repo"
assert_success 'G12_LEGACY_IMPORT: valid legacy state imports successfully'
assert_contains "$(cat "$RUN_OUT")" '^imported and verified:' 'G12_LEGACY_IMPORT: complete copy is verified before publication'
assert_contains "$(cat "$RUN_OUT")" '^legacy source preserved:' 'G12_LEGACY_IMPORT: import reports non-destructive source retention'
run_command bash "$REPO_DIR/assets/validate-markdown.sh" "$legacy_root/20260729-GV53BZ--writing-goals-v1"
assert_success 'G12_LEGACY_IMPORT: imported workspace passes the canonical validator'
run_command diff -r "$legacy" "$legacy_root"
assert_success 'G12_LEGACY_IMPORT: original source remains byte-identical after import'
run_command env HOME="$legacy_home" XDG_STATE_HOME="$legacy_xdg" bash "$resolver" migrate --target "$legacy_repo"
assert_success 'G12_LEGACY_IMPORT_IDEMPOTENT: repeat import succeeds'
assert_contains "$(cat "$RUN_OUT")" '^already imported:' 'G12_LEGACY_IMPORT_IDEMPOTENT: matching destination is reused'

changed_state="$TEST_TMP/changed-state"
changed_root="$(resolve_for "$legacy_home" "$changed_state" "$legacy_repo")"
TEST_COUNT=$((TEST_COUNT + 1))
if [ "$changed_root" != "$legacy_root" ] && [ ! -e "$changed_root" ]; then pass 'G12_STATE_HOME_CHANGE: changed state home never silently activates prior store'; else fail 'G12_STATE_HOME_CHANGE: changed state home reused or created an unrequested store'; fi
run_command env HOME="$legacy_home" XDG_STATE_HOME="$changed_state" bash "$resolver" migrate --target "$legacy_repo" --source "$legacy_root"
assert_success 'G12_STATE_HOME_IMPORT: explicit import from a known prior state root succeeds'
TEST_COUNT=$((TEST_COUNT + 1))
if [ -f "$changed_root/20260729-GV53BZ--writing-goals-v1/index.md" ]; then pass 'G12_STATE_HOME_IMPORT: imported data appears only in the selected new root'; else fail 'G12_STATE_HOME_IMPORT: imported workspace is missing'; fi

empty_repo="$TEST_TMP/empty-destination-repo"
empty_home="$TEST_TMP/empty-destination-home"
empty_xdg="$TEST_TMP/empty-destination-state"
mkdir -p "$empty_home" "$empty_repo/.writing-goals"
make_repo "$empty_repo"
cp -R "$fixture" "$empty_repo/.writing-goals/20260729-GV53BZ--writing-goals-v1"
empty_root="$(HOME="$empty_home" XDG_STATE_HOME="$empty_xdg" bash "$resolver" ensure --target "$empty_repo")"
run_command env HOME="$empty_home" XDG_STATE_HOME="$empty_xdg" bash "$resolver" migrate --target "$empty_repo"
assert_success 'G12_MIGRATION_EMPTY_DESTINATION: import safely replaces an initialized empty root under lock'
assert_file_contains "$empty_root/20260729-GV53BZ--writing-goals-v1/index.md" '.+' 'G12_MIGRATION_EMPTY_DESTINATION: imported workspace is published at the expected path'
assert_file_contains "$empty_repo/.writing-goals/20260729-GV53BZ--writing-goals-v1/index.md" '.+' 'G12_MIGRATION_EMPTY_DESTINATION: legacy source remains intact'

race_repo="$TEST_TMP/migration-race-repo"
race_home="$TEST_TMP/migration-race-home"
race_xdg="$TEST_TMP/migration-race-state"
race_bin="$TEST_TMP/migration-race-bin"
race_release="$TEST_TMP/migration-race-release"
race_copy_done="$TEST_TMP/migration-race-copy-done"
race_migrate_out="$TEST_TMP/migration-race-migrate.out"
race_migrate_err="$TEST_TMP/migration-race-migrate.err"
race_ensure_out="$TEST_TMP/migration-race-ensure.out"
race_ensure_err="$TEST_TMP/migration-race-ensure.err"
mkdir -p "$race_home" "$race_bin" "$race_repo/.writing-goals"
make_repo "$race_repo"
cp -R "$fixture" "$race_repo/.writing-goals/20260729-GV53BZ--writing-goals-v1"
real_cp="$(command -v cp)"
cat > "$race_bin/cp" <<EOF
#!/bin/sh
"$real_cp" "\$@"
: > "$race_copy_done"
while [ ! -e "$race_release" ]; do sleep 0.01; done
EOF
chmod +x "$race_bin/cp"
PATH="$race_bin:$PATH" HOME="$race_home" XDG_STATE_HOME="$race_xdg" bash "$resolver" migrate --target "$race_repo" > "$race_migrate_out" 2> "$race_migrate_err" &
migrate_pid=$!
for attempt in $(seq 1 1000); do
  [ -e "$race_copy_done" ] && break
  kill -0 "$migrate_pid" 2>/dev/null || break
  sleep 0.02
done
if [ ! -e "$race_copy_done" ]; then
  : > "$race_release"
  wait "$migrate_pid" || true
  fail 'G12_MIGRATION_ENSURE_SERIALIZED: migration reached the staged copy pause'
else
  pass 'G12_MIGRATION_ENSURE_SERIALIZED: migration reached the staged copy pause'
fi
if env HOME="$race_home" XDG_STATE_HOME="$race_xdg" bash "$resolver" ensure --target "$race_repo" > "$race_ensure_out" 2> "$race_ensure_err"; then
  fail 'G12_MIGRATION_ENSURE_SERIALIZED: concurrent ensure is rejected while migration owns the lock'
else
  pass 'G12_MIGRATION_ENSURE_SERIALIZED: concurrent ensure is rejected while migration owns the lock'
fi
assert_contains "$(cat "$race_ensure_err")" 'initialization or migration is already in progress' 'G12_MIGRATION_ENSURE_SERIALIZED: ensure reports the held state lock'
: > "$race_release"
wait "$migrate_pid"
assert_contains "$(cat "$race_migrate_out")" '^imported and verified:' 'G12_MIGRATION_ENSURE_SERIALIZED: import succeeds after the competing ensure is blocked'
race_root="$(resolve_for "$race_home" "$race_xdg" "$race_repo")"
assert_file_contains "$race_root/20260729-GV53BZ--writing-goals-v1/index.md" '.+' 'G12_MIGRATION_ENSURE_SERIALIZED: workspace is published at the expected root'
assert_path_absent "$race_root/payload" 'G12_MIGRATION_ENSURE_SERIALIZED: payload is not nested under the goal root'

publish_race_repo="$TEST_TMP/migration-publish-race-repo"
publish_race_home="$TEST_TMP/migration-publish-race-home"
publish_race_xdg="$TEST_TMP/migration-publish-race-state"
publish_race_bin="$TEST_TMP/migration-publish-race-bin"
publish_race_out="$TEST_TMP/migration-publish-race.out"
publish_race_err="$TEST_TMP/migration-publish-race.err"
publish_race_name_file="$TEST_TMP/migration-publish-race-name"
mkdir -p "$publish_race_home" "$publish_race_bin" "$publish_race_repo/.writing-goals"
make_repo "$publish_race_repo"
cp -R "$fixture" "$publish_race_repo/.writing-goals/20260729-GV53BZ--writing-goals-v1"
publish_race_root="$(resolve_for "$publish_race_home" "$publish_race_xdg" "$publish_race_repo")"
publish_race_target_state="${publish_race_root%/.writing-goals}"
real_mv="$(command -v mv)"
cat > "$publish_race_bin/mv" <<EOF
#!/bin/sh
source_name=\${1##*/}
if [ "\$2" = "$publish_race_root" ]; then
  printf '%s\\n' "\$source_name" > "$publish_race_name_file"
  mkdir -p "$publish_race_root"
fi
"$real_mv" "\$@"
EOF
chmod +x "$publish_race_bin/mv"
if PATH="$publish_race_bin:$PATH" HOME="$publish_race_home" XDG_STATE_HOME="$publish_race_xdg" bash "$resolver" migrate --target "$publish_race_repo" > "$publish_race_out" 2> "$publish_race_err"; then
  fail 'G12_MIGRATION_PUBLICATION_RACE: late destination creation cannot report a nested import as successful'
else
  pass 'G12_MIGRATION_PUBLICATION_RACE: late destination creation cannot report a nested import as successful'
fi
assert_contains "$(cat "$publish_race_err")" 'destination appeared during publication; staged copy restored' 'G12_MIGRATION_PUBLICATION_RACE: collision is reported after restoring staging'
publish_race_name="$(cat "$publish_race_name_file")"
assert_path_absent "$publish_race_root/$publish_race_name" 'G12_MIGRATION_PUBLICATION_RACE: importer does not leave a nested payload'
assert_path_absent "$publish_race_root/20260729-GV53BZ--writing-goals-v1" 'G12_MIGRATION_PUBLICATION_RACE: incomplete import is not active state'
assert_file_contains "$publish_race_repo/.writing-goals/20260729-GV53BZ--writing-goals-v1/index.md" '.+' 'G12_MIGRATION_PUBLICATION_RACE: legacy source remains intact'
publish_race_staged="$(find "$publish_race_target_state" -mindepth 2 -maxdepth 2 -type d -name "$publish_race_name" -print -quit 2>/dev/null || true)"
if [ -n "$publish_race_staged" ]; then pass 'G12_MIGRATION_PUBLICATION_RACE: complete staged copy is retained for safe retry'; else fail 'G12_MIGRATION_PUBLICATION_RACE: complete staged copy is retained for safe retry'; fi

occupied_race_repo="$TEST_TMP/migration-occupied-race-repo"
occupied_race_home="$TEST_TMP/migration-occupied-race-home"
occupied_race_xdg="$TEST_TMP/migration-occupied-race-state"
occupied_race_bin="$TEST_TMP/migration-occupied-race-bin"
occupied_race_out="$TEST_TMP/migration-occupied-race.out"
occupied_race_err="$TEST_TMP/migration-occupied-race.err"
occupied_race_name_file="$TEST_TMP/migration-occupied-race-name"
mkdir -p "$occupied_race_home" "$occupied_race_bin" "$occupied_race_repo/.writing-goals"
make_repo "$occupied_race_repo"
cp -R "$fixture" "$occupied_race_repo/.writing-goals/20260729-GV53BZ--writing-goals-v1"
occupied_race_root="$(resolve_for "$occupied_race_home" "$occupied_race_xdg" "$occupied_race_repo")"
occupied_race_target_state="${occupied_race_root%/.writing-goals}"
real_mv="$(command -v mv)"
cat > "$occupied_race_bin/mv" <<EOF
#!/bin/sh
source_name=\${1##*/}
if [ "\$2" = "$occupied_race_root" ]; then
  printf '%s\\n' "\$source_name" > "$occupied_race_name_file"
  mkdir -p "$occupied_race_root/\$source_name"
  printf '%s\\n' 'concurrent writer state' > "$occupied_race_root/\$source_name/marker"
  "$real_mv" "\$1" "$occupied_race_root/\$source_name"
  exit \$?
fi
"$real_mv" "\$@"
EOF
chmod +x "$occupied_race_bin/mv"
if PATH="$occupied_race_bin:$PATH" HOME="$occupied_race_home" XDG_STATE_HOME="$occupied_race_xdg" bash "$resolver" migrate --target "$occupied_race_repo" > "$occupied_race_out" 2> "$occupied_race_err"; then
  fail 'G12_MIGRATION_OCCUPIED_PUBLICATION_RACE: collision cannot report success'
else
  pass 'G12_MIGRATION_OCCUPIED_PUBLICATION_RACE: collision cannot report success'
fi
assert_contains "$(cat "$occupied_race_err")" 'destination appeared during publication; staged copy restored' 'G12_MIGRATION_OCCUPIED_PUBLICATION_RACE: error identifies recovered publication collision'
occupied_race_name="$(cat "$occupied_race_name_file")"
assert_file_contains "$occupied_race_root/$occupied_race_name/marker" '^concurrent writer state$' 'G12_MIGRATION_OCCUPIED_PUBLICATION_RACE: concurrent destination data remains unchanged'
assert_path_absent "$occupied_race_root/$occupied_race_name/$occupied_race_name" 'G12_MIGRATION_OCCUPIED_PUBLICATION_RACE: importer does not remain nested in concurrent state'
assert_path_absent "$occupied_race_root/20260729-GV53BZ--writing-goals-v1" 'G12_MIGRATION_OCCUPIED_PUBLICATION_RACE: incomplete import is not active state'
assert_file_contains "$occupied_race_repo/.writing-goals/20260729-GV53BZ--writing-goals-v1/index.md" '.+' 'G12_MIGRATION_OCCUPIED_PUBLICATION_RACE: legacy source remains intact'
occupied_race_staged="$(find "$occupied_race_target_state" -mindepth 2 -maxdepth 2 -type d -name "$occupied_race_name" -print -quit 2>/dev/null || true)"
if [ -n "$occupied_race_staged" ]; then pass 'G12_MIGRATION_OCCUPIED_PUBLICATION_RACE: staged import is restored without moving concurrent data'; else fail 'G12_MIGRATION_OCCUPIED_PUBLICATION_RACE: staged import is restored without moving concurrent data'; fi

symlink_publish_repo="$TEST_TMP/migration-symlink-publish-repo"
symlink_publish_home="$TEST_TMP/migration-symlink-publish-home"
symlink_publish_xdg="$TEST_TMP/migration-symlink-publish-state"
symlink_publish_bin="$TEST_TMP/migration-symlink-publish-bin"
symlink_publish_out="$TEST_TMP/migration-symlink-publish.out"
symlink_publish_err="$TEST_TMP/migration-symlink-publish.err"
symlink_publish_name_file="$TEST_TMP/migration-symlink-publish-name"
mkdir -p "$symlink_publish_home" "$symlink_publish_bin" "$symlink_publish_repo/.writing-goals" "$symlink_publish_repo/.state"
make_repo "$symlink_publish_repo"
cp -R "$fixture" "$symlink_publish_repo/.writing-goals/20260729-GV53BZ--writing-goals-v1"
symlink_publish_root="$(resolve_for "$symlink_publish_home" "$symlink_publish_xdg" "$symlink_publish_repo")"
symlink_publish_target_state="${symlink_publish_root%/.writing-goals}"
real_mv="$(command -v mv)"
cat > "$symlink_publish_bin/mv" <<EOF
#!/bin/sh
source_name=\${1##*/}
if [ "\$2" = "$symlink_publish_root" ]; then
  printf '%s\\n' "\$source_name" > "$symlink_publish_name_file"
  ln -s "$symlink_publish_repo/.state" "$symlink_publish_root"
fi
"$real_mv" "\$@"
EOF
chmod +x "$symlink_publish_bin/mv"
if PATH="$symlink_publish_bin:$PATH" HOME="$symlink_publish_home" XDG_STATE_HOME="$symlink_publish_xdg" bash "$resolver" migrate --target "$symlink_publish_repo" > "$symlink_publish_out" 2> "$symlink_publish_err"; then
  fail 'G12_MIGRATION_SYMLINK_PUBLICATION_RACE: redirected destination cannot report success'
else
  pass 'G12_MIGRATION_SYMLINK_PUBLICATION_RACE: redirected destination cannot report success'
fi
assert_contains "$(cat "$symlink_publish_err")" 'cannot publish complete migration|destination was redirected during publication' 'G12_MIGRATION_SYMLINK_PUBLICATION_RACE: redirected collision is reported'
symlink_publish_name="$(cat "$symlink_publish_name_file")"
assert_path_absent "$symlink_publish_repo/.state/$symlink_publish_name" 'G12_MIGRATION_SYMLINK_PUBLICATION_RACE: no imported data remains at the symlink target'
assert_file_contains "$symlink_publish_repo/.writing-goals/20260729-GV53BZ--writing-goals-v1/index.md" '.+' 'G12_MIGRATION_SYMLINK_PUBLICATION_RACE: legacy source remains intact'
symlink_publish_staged="$(find "$symlink_publish_target_state" -mindepth 2 -maxdepth 2 -type d -name "$symlink_publish_name" -print -quit 2>/dev/null || true)"
if [ -n "$symlink_publish_staged" ]; then pass 'G12_MIGRATION_SYMLINK_PUBLICATION_RACE: imported data remains in recoverable staging'; else fail 'G12_MIGRATION_SYMLINK_PUBLICATION_RACE: imported data remains in recoverable staging'; fi

conflict_repo="$TEST_TMP/conflict-repo"
conflict_home="$TEST_TMP/conflict-home"
conflict_xdg="$TEST_TMP/conflict-state"
mkdir -p "$conflict_home"
make_repo "$conflict_repo"
mkdir -p "$conflict_repo/.writing-goals"
cp -R "$fixture" "$conflict_repo/.writing-goals/20260729-GV53BZ--writing-goals-v1"
conflict_root="$(resolve_for "$conflict_home" "$conflict_xdg" "$conflict_repo")"
mkdir -p "$conflict_root/20260729-GV53BZ--writing-goals-v1"
printf '%s\n' 'conflicting' > "$conflict_root/20260729-GV53BZ--writing-goals-v1/marker"
run_command env HOME="$conflict_home" XDG_STATE_HOME="$conflict_xdg" bash "$resolver" migrate --target "$conflict_repo"
assert_nonzero 'G12_LEGACY_CONFLICT: conflicting destination blocks import'
assert_contains "$(cat "$RUN_ERR")" 'different content|unexpected file|failed structural validation' 'G12_LEGACY_CONFLICT: conflict is reported without overwriting destination'
TEST_COUNT=$((TEST_COUNT + 1))
if [ -f "$conflict_repo/.writing-goals/20260729-GV53BZ--writing-goals-v1/index.md" ]; then pass 'G12_LEGACY_CONFLICT: legacy source remains unchanged'; else fail 'G12_LEGACY_CONFLICT: legacy source was changed'; fi
assert_file_contains "$conflict_root/20260729-GV53BZ--writing-goals-v1/marker" '^conflicting$' 'G12_LEGACY_CONFLICT: existing destination remains unchanged'

symlink_repo="$TEST_TMP/symlink-repo"
symlink_home="$TEST_TMP/symlink-home"
symlink_xdg="$TEST_TMP/symlink-state"
mkdir -p "$symlink_home"
make_repo "$symlink_repo"
mkdir -p "$symlink_repo/.writing-goals/20260729-GV53BZ--writing-goals-v1"
ln -s "$fixture" "$symlink_repo/.writing-goals/20260729-GV53BZ--writing-goals-v1/redirect"
run_command env HOME="$symlink_home" XDG_STATE_HOME="$symlink_xdg" bash "$resolver" migrate --target "$symlink_repo"
assert_nonzero 'G12_LEGACY_SYMLINK: migration refuses redirected legacy data'
assert_contains "$(cat "$RUN_ERR")" 'refuses symlinks' 'G12_LEGACY_SYMLINK: failure identifies the unsafe source entry'
symlink_root="$(resolve_for "$symlink_home" "$symlink_xdg" "$symlink_repo")"
assert_path_absent "$symlink_root" 'G12_LEGACY_SYMLINK: failed import never publishes a partial destination'

if [ "$TEST_FAILURES" -ne 0 ]; then
  printf 'FAIL: %s of %s assertions failed\n' "$TEST_FAILURES" "$TEST_COUNT" >&2
  exit 1
fi
printf 'PASS: %s assertions\n' "$TEST_COUNT"
