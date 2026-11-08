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

legacy="$repo/.writing-goals"
mkdir -p "$legacy"
cp -R "$fixture" "$legacy/20260729-GV53BZ--writing-goals-v1"
run_command env HOME="$home" XDG_STATE_HOME="$xdg" bash "$resolver" migrate --target "$repo"
assert_success 'G12_LEGACY_IMPORT: valid legacy state imports successfully'
assert_contains "$(cat "$RUN_OUT")" '^imported and verified:' 'G12_LEGACY_IMPORT: complete copy is verified before publication'
assert_contains "$(cat "$RUN_OUT")" '^legacy source preserved:' 'G12_LEGACY_IMPORT: import reports non-destructive source retention'
run_command bash "$REPO_DIR/assets/validate-markdown.sh" "$root_a/20260729-GV53BZ--writing-goals-v1"
assert_success 'G12_LEGACY_IMPORT: imported workspace passes the canonical validator'
run_command diff -r "$legacy" "$root_a"
assert_success 'G12_LEGACY_IMPORT: original source remains byte-identical after import'
run_command env HOME="$home" XDG_STATE_HOME="$xdg" bash "$resolver" migrate --target "$repo"
assert_success 'G12_LEGACY_IMPORT_IDEMPOTENT: repeat import succeeds'
assert_contains "$(cat "$RUN_OUT")" '^already imported:' 'G12_LEGACY_IMPORT_IDEMPOTENT: matching destination is reused'

changed_state="$TEST_TMP/changed-state"
changed_root="$(resolve_for "$home" "$changed_state" "$repo")"
TEST_COUNT=$((TEST_COUNT + 1))
if [ "$changed_root" != "$root_a" ] && [ ! -e "$changed_root" ]; then pass 'G12_STATE_HOME_CHANGE: changed state home never silently activates prior store'; else fail 'G12_STATE_HOME_CHANGE: changed state home reused or created an unrequested store'; fi
run_command env HOME="$home" XDG_STATE_HOME="$changed_state" bash "$resolver" migrate --target "$repo" --source "$root_a"
assert_success 'G12_STATE_HOME_IMPORT: explicit import from a known prior state root succeeds'
TEST_COUNT=$((TEST_COUNT + 1))
if [ -f "$changed_root/20260729-GV53BZ--writing-goals-v1/index.md" ]; then pass 'G12_STATE_HOME_IMPORT: imported data appears only in the selected new root'; else fail 'G12_STATE_HOME_IMPORT: imported workspace is missing'; fi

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
