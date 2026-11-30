#!/usr/bin/env bash
# G09 regression: local refresh needs explicit authority before touching installs.
set -u
. "$(dirname "$0")/testlib.sh"

refresh="$REPO_DIR/scripts/refresh-local.sh"
roles='planner challenger oracle-author maker verifier reviewer publisher'

assert_copy_tree() {
  local path="$1" label="$2"
  TEST_COUNT=$((TEST_COUNT + 1))
  if [ -d "$path" ] && [ ! -L "$path" ] && ! find "$path" -type l -print -quit | grep -q .; then
    pass "$label"
  else
    fail "$label (expected a real symlink-free directory)"
  fi
}

TEST_COUNT=$((TEST_COUNT + 1))
if [ -f "$refresh" ] && [ -x "$refresh" ]; then
  pass 'G09_SAFE_REFRESH: refresh command is installed as an executable script'
else
  fail 'G09_SAFE_REFRESH: scripts/refresh-local.sh is missing or not executable'
fi

run_command bash "$refresh" --help
assert_success 'G09_SAFE_REFRESH: help is available without source or install changes'
assert_contains "$(cat "$RUN_ERR")" '^usage:.*--install' 'G09_SAFE_REFRESH: help requires an explicit install flag'

status_home="$TEST_TMP/status-home"
run_command env HOME="$status_home" CODEX_HOME="$status_home/.codex" bash "$refresh" --status
assert_success 'G09_VERSION_STATUS: offline status succeeds without installed copies'
assert_contains "$(cat "$RUN_OUT")" '^Source: version 0\.1\.0 revision [0-9a-f]{40}$' 'G09_VERSION_STATUS: status identifies the source version and revision'
assert_contains "$(cat "$RUN_OUT")" '^Claude: not installed$' 'G09_VERSION_STATUS: status reports a missing Claude install'
assert_contains "$(cat "$RUN_OUT")" '^Claude agents: differs from source \(missing or linked: planner, challenger, oracle-author, maker, verifier, reviewer, publisher; changed: none\)$' 'G09_VERSION_STATUS: status detects missing Claude roles'
assert_contains "$(cat "$RUN_OUT")" '^Codex: not installed$' 'G09_VERSION_STATUS: status reports a missing Codex install'

run_command bash "$refresh"
assert_nonzero 'G09_SAFE_REFRESH: default invocation refuses to change installed copies'
assert_contains "$(cat "$RUN_ERR")" 'explicit --install' 'G09_SAFE_REFRESH: refusal explains the required authority'

assert_file_contains "$refresh" 'bash tests/run\.sh' 'G09_SAFE_REFRESH: refresh verifies the source before installation'
assert_file_contains "$refresh" 'scripts/build-bundles\.sh' 'G09_SAFE_REFRESH: refresh installs a self-contained bundle'
assert_file_contains "$refresh" '\.archive/writing-goals' 'G09_SAFE_REFRESH: refresh preserves replaced targets in the repository archive'
assert_file_contains "$refresh" 'claude-agents/writing-goals-' 'G09_SAFE_REFRESH: refresh backs up the installed Claude roles'
assert_file_contains "$REPO_DIR/.gitignore" '^/dist/$' 'G09_SAFE_REFRESH: generated refresh bundles do not leave the source checkout dirty'
assert_file_contains "$REPO_DIR/.gitignore" '^/\.archive/$' 'G09_SAFE_REFRESH: local backup archives do not dirty the source checkout'

# Exercise the public wrapper from a clean, committed clone. Its suite stub
# proves that the wrapper invokes tests/run.sh before first installation; the
# outer test run separately validates the actual portable suite.
refresh_source="$TEST_TMP/refresh-source"
mkdir -p "$refresh_source"
refresh_archive="$TEST_TMP/refresh-source.tar"
run_command git -C "$REPO_DIR" archive --format=tar --output="$refresh_archive" HEAD
assert_success 'G09_SAFE_REFRESH: isolated refresh source archive is available'
run_command tar -xf "$refresh_archive" -C "$refresh_source"
assert_success 'G09_SAFE_REFRESH: isolated refresh source archive extracts'
run_command git -C "$refresh_source" init --quiet
assert_success 'G09_VERSION_STATUS: isolated refresh source repository initializes'
run_command git -C "$refresh_source" add -A
assert_success 'G09_VERSION_STATUS: isolated refresh source stages a synthetic baseline'
run_command git -C "$refresh_source" -c user.name='writing-goals test' -c user.email='test@example.invalid' commit -qm 'test: seed refresh fixture'
assert_success 'G09_VERSION_STATUS: isolated refresh source commits a synthetic baseline'
run_command git -C "$refresh_source" branch -M refresh-test
assert_success 'G09_VERSION_STATUS: isolated refresh source has a shallow-safe dedicated test branch'
cp "$REPO_DIR/VERSION" "$refresh_source/VERSION"
cp "$REPO_DIR/install.sh" "$refresh_source/install.sh"
cp "$REPO_DIR/scripts/build-bundles.sh" "$refresh_source/scripts/build-bundles.sh"
cp "$REPO_DIR/shared/sha256.sh" "$refresh_source/shared/sha256.sh"
cp "$REPO_DIR/scripts/refresh-local.sh" "$refresh_source/scripts/refresh-local.sh"
cp "$REPO_DIR/scripts/render-planning-receipt.sh" "$refresh_source/scripts/render-planning-receipt.sh"
cp "$REPO_DIR/scripts/plan-lint.sh" "$refresh_source/scripts/plan-lint.sh"
cp "$REPO_DIR/scripts/validate-review-packet.sh" "$refresh_source/scripts/validate-review-packet.sh"
cp "$REPO_DIR/scripts/review-impact.sh" "$refresh_source/scripts/review-impact.sh"
cp "$REPO_DIR/scripts/preflight-verification-commands.sh" "$refresh_source/scripts/preflight-verification-commands.sh"
cp "$REPO_DIR/scripts/render-scoped-review-receipt.sh" "$refresh_source/scripts/render-scoped-review-receipt.sh"
cp "$REPO_DIR/scripts/validate-scoped-review.sh" "$refresh_source/scripts/validate-scoped-review.sh"
chmod +x "$refresh_source/scripts/build-bundles.sh" "$refresh_source/scripts/refresh-local.sh" \
  "$refresh_source/scripts/render-planning-receipt.sh" "$refresh_source/scripts/validate-review-packet.sh" \
  "$refresh_source/scripts/review-impact.sh" "$refresh_source/scripts/preflight-verification-commands.sh" \
  "$refresh_source/scripts/render-scoped-review-receipt.sh" "$refresh_source/scripts/validate-scoped-review.sh"
refresh_suite_marker="$TEST_TMP/refresh-suite.marker"
printf '%s\n' '#!/usr/bin/env bash' 'set -eu' '[ -n "${WG_REFRESH_SUITE_MARKER:-}" ]' 'if [ "${WG_REFRESH_EXPECT_EMPTY_TARGETS:-}" = 1 ]; then' '  [ ! -e "$HOME/.claude/skills/writing-goals" ]' '  [ ! -e "$HOME/.claude/agents/writing-goals-planner.md" ]' '  [ ! -e "${CODEX_HOME:-$HOME/.codex}/skills/writing-goals" ]' 'fi' ': > "$WG_REFRESH_SUITE_MARKER"' > "$refresh_source/tests/run.sh"
chmod +x "$refresh_source/tests/run.sh"

# Make the status assertion hermetic. The synthetic committed baseline avoids
# depending on either an inherited origin or a parent that shallow GitHub
# checkouts intentionally omit.
refresh_remote="$TEST_TMP/refresh-remote.git"
run_command git init --bare --quiet "$refresh_remote"
assert_success 'G09_VERSION_STATUS: local test remote is available'
run_command git -C "$refresh_source" push --quiet "$refresh_remote" 'HEAD:refs/heads/main'
assert_success 'G09_VERSION_STATUS: local test remote has the fixture predecessor'
run_command git -C "$refresh_source" add VERSION install.sh shared/sha256.sh scripts/build-bundles.sh scripts/refresh-local.sh scripts/render-planning-receipt.sh scripts/plan-lint.sh scripts/validate-review-packet.sh scripts/review-impact.sh scripts/preflight-verification-commands.sh scripts/render-scoped-review-receipt.sh scripts/validate-scoped-review.sh tests/run.sh
assert_success 'G09_SAFE_REFRESH: clone stages its sequence-checking suite stub'
run_command git -C "$refresh_source" -c user.name='writing-goals test' -c user.email='test@example.invalid' commit -qm 'test: add refresh suite stub'
assert_success 'G09_SAFE_REFRESH: clone is clean before refresh'
run_command git -C "$refresh_source" remote add origin "$refresh_remote"
assert_success 'G09_VERSION_STATUS: local test remote is the fixture origin'
run_command git -C "$refresh_source" fetch --quiet origin 'refs/heads/main:refs/remotes/origin/main'
assert_success 'G09_VERSION_STATUS: local test remote tracking ref is available'
run_command env HOME="$TEST_TMP/no-upstream-home" bash "$refresh_source/scripts/refresh-local.sh" --check-updates
assert_nonzero 'update check without a configured upstream fails'
assert_file_contains "$RUN_ERR" 'requires a branch upstream' 'missing upstream has an actionable diagnostic'
run_command git -C "$refresh_source" branch --set-upstream-to=origin/main refresh-test
assert_success 'G09_VERSION_STATUS: test branch tracks the local test remote'

refresh_script="$refresh_source/scripts/refresh-local.sh"
refresh_home="$TEST_TMP/refresh-home"
run_command env HOME="$refresh_home" CODEX_HOME="$refresh_home/.codex" bash "$refresh_script"
assert_nonzero 'G09_SAFE_REFRESH: clean temporary home still requires explicit install authority'
assert_path_absent "$refresh_home/.claude/skills/writing-goals" 'G09_SAFE_REFRESH: no-opt-in refresh leaves Claude untouched'
assert_path_absent "$refresh_home/.codex/skills/writing-goals" 'G09_SAFE_REFRESH: no-opt-in refresh leaves Codex untouched'

mkdir -p "$refresh_home"
run_command env HOME="$refresh_home" CODEX_HOME=.codex WG_REFRESH_SUITE_MARKER="$refresh_suite_marker" WG_REFRESH_EXPECT_EMPTY_TARGETS=1 \
  bash -c 'cd "$HOME" && bash "$1" --install all' _ "$refresh_script"
assert_success 'G09_SAFE_REFRESH: clean temporary-home refresh installs both platforms'
TEST_COUNT=$((TEST_COUNT + 1))
if [ -f "$refresh_suite_marker" ]; then
  pass 'G09_SAFE_REFRESH: refresh runs its suite before the first install'
else
  fail 'G09_SAFE_REFRESH: refresh runs its suite before the first install'
fi
assert_copy_tree "$refresh_home/.claude/skills/writing-goals" 'G09_SAFE_REFRESH: refreshed Claude target is a real copy'
assert_copy_tree "$refresh_home/.codex/skills/writing-goals" 'G09_SAFE_REFRESH: refreshed Codex target is a real copy'
assert_file_contains "$refresh_home/.claude/skills/writing-goals/shared/release-info.env" '^version=0\.1\.0$' 'G09_VERSION_STATUS: Claude install retains release metadata'
assert_file_contains "$refresh_home/.codex/skills/writing-goals/shared/release-info.env" '^version=0\.1\.0$' 'G09_VERSION_STATUS: Codex install retains release metadata'
for role in $roles; do
  TEST_COUNT=$((TEST_COUNT + 1))
  if [ -f "$refresh_home/.claude/agents/writing-goals-$role.md" ] && [ ! -L "$refresh_home/.claude/agents/writing-goals-$role.md" ]; then
    pass "G09_SAFE_REFRESH: refreshed Claude $role agent is a real copy"
  else
    fail "G09_SAFE_REFRESH: refreshed Claude $role agent is missing or linked"
  fi
done
run_command env HOME="$refresh_home" CODEX_HOME="$refresh_home/.codex" bash "$refresh_script" --status
assert_success 'G09_VERSION_STATUS: status succeeds after installation'
assert_contains "$(cat "$RUN_OUT")" '^Claude: version 0\.1\.0 revision [0-9a-f]{40} \(matches source\)$' 'G09_VERSION_STATUS: Claude status matches the source copy'
assert_contains "$(cat "$RUN_OUT")" '^Codex: version 0\.1\.0 revision [0-9a-f]{40} \(matches source\)$' 'G09_VERSION_STATUS: Codex status matches the source copy'
assert_contains "$(cat "$RUN_OUT")" '^Claude agents: matches source$' 'G09_VERSION_STATUS: Claude role status matches the source copy'
assert_contains "$(cat "$RUN_OUT")" '^Codex agents: matches source$' 'G09_VERSION_STATUS: Codex role status matches the source copy'
rm "$refresh_home/.claude/agents/writing-goals-maker.md"
printf '%s\n' 'modified for status test' >> "$refresh_home/.codex/agents/writing-goals-maker.toml"
run_command env HOME="$refresh_home" CODEX_HOME="$refresh_home/.codex" bash "$refresh_script" --status
assert_success 'G09_VERSION_STATUS: status reports role drift without failing'
assert_contains "$(cat "$RUN_OUT")" '^Claude agents: differs from source \(missing or linked: maker; changed: none\)$' 'G09_VERSION_STATUS: status detects a missing Claude role'
assert_contains "$(cat "$RUN_OUT")" '^Codex agents: differs from source \(missing or linked: none; changed: maker\)$' 'G09_VERSION_STATUS: status detects a changed Codex role'
cp "$REPO_DIR/claude/agents/writing-goals-maker.md" "$refresh_home/.claude/agents/writing-goals-maker.md"
cp "$REPO_DIR/codex/agents/writing-goals-maker.toml" "$refresh_home/.codex/agents/writing-goals-maker.toml"
run_command env HOME="$refresh_home" CODEX_HOME="$refresh_home/.codex" bash "$refresh_script" --check-updates
assert_success 'G09_VERSION_STATUS: explicit upstream check succeeds against the local test remote'
assert_contains "$(cat "$RUN_OUT")" '^Upstream: local checkout is ahead by [1-9][0-9]* commit\(s\); no update to install\.$' 'G09_VERSION_STATUS: upstream check distinguishes a local commit from an available update'
for role in $roles; do
  TEST_COUNT=$((TEST_COUNT + 1))
  if [ -f "$refresh_home/.codex/agents/writing-goals-$role.toml" ] && [ ! -L "$refresh_home/.codex/agents/writing-goals-$role.toml" ]; then
    pass "G09_SAFE_REFRESH: refreshed Codex $role agent is a real copy"
  else
    fail "G09_SAFE_REFRESH: refreshed Codex $role agent is missing or linked"
  fi
done

# A successful replacement retains the previous exact targets in its archive.
previous="$TEST_TMP/refresh-preimage"
mkdir -p "$previous"
cp -R "$refresh_home/.claude" "$previous/.claude"
cp -R "$refresh_home/.codex" "$previous/.codex"
sleep 1
run_command env HOME="$refresh_home" CODEX_HOME="$refresh_home/.codex" WG_REFRESH_SUITE_MARKER="$refresh_suite_marker" bash "$refresh_script" --install all
assert_success 'G09_SAFE_REFRESH: existing temporary targets refresh successfully'
success_backup_root="$(sed -n 's/^Backup: //p' "$RUN_OUT")"
TEST_COUNT=$((TEST_COUNT + 1))
if [ -n "$success_backup_root" ] && [ -d "$success_backup_root/claude-writing-goals" ] && [ -d "$success_backup_root/claude-agents" ] && [ -d "$success_backup_root/codex-writing-goals" ] && [ -d "$success_backup_root/codex-agents" ]; then
  pass 'G09_SAFE_REFRESH: successful refresh preserves exact targets in a timestamped backup'
else
  fail 'G09_SAFE_REFRESH: successful refresh preserves exact targets in a timestamped backup'
fi
TEST_COUNT=$((TEST_COUNT + 1))
if ls -ld "$success_backup_root" | awk 'substr($1, 5, 6) == "------" { found=1 } END { exit !found }'; then
  pass 'G09_PRIVACY: refresh backup root is not accessible to group or other users'
else
  fail 'G09_PRIVACY: refresh backup root is not accessible to group or other users'
fi
run_command diff -ru "$previous/.claude/skills/writing-goals" "$success_backup_root/claude-writing-goals"
assert_success 'G09_SAFE_REFRESH: successful refresh backup preserves the Claude preimage'
for role in $roles; do
  run_command diff -u "$previous/.claude/agents/writing-goals-$role.md" "$success_backup_root/claude-agents/writing-goals-$role.md"
  assert_success "G09_SAFE_REFRESH: successful refresh backup preserves the Claude $role agent preimage"
done
run_command diff -ru "$previous/.codex/skills/writing-goals" "$success_backup_root/codex-writing-goals"
assert_success 'G09_SAFE_REFRESH: successful refresh backup preserves the Codex preimage'
for role in $roles; do
  run_command diff -u "$previous/.codex/agents/writing-goals-$role.toml" "$success_backup_root/codex-agents/writing-goals-$role.toml"
  assert_success "G09_SAFE_REFRESH: successful refresh backup preserves the Codex $role agent preimage"
done

# A failed replacement restores the exact preimage.
restore_before="$TEST_TMP/refresh-restore-before"
mkdir -p "$restore_before"
cp -R "$refresh_home/.claude" "$restore_before/.claude"
cp -R "$refresh_home/.codex" "$restore_before/.codex"
sleep 1
run_command env HOME="$refresh_home" CODEX_HOME="$refresh_home/.codex" WG_REFRESH_SUITE_MARKER="$refresh_suite_marker" WG_INSTALL_FAIL_AFTER_STAGE=codex bash "$refresh_script" --install all
assert_nonzero 'G09_SAFE_REFRESH: injected post-backup installation failure is reported'
run_command diff -ru "$restore_before/.claude" "$refresh_home/.claude"
assert_success 'G09_COLLISION_ROLLBACK: failed refresh restores the Claude preimage'
run_command diff -ru "$restore_before/.codex" "$refresh_home/.codex"
assert_success 'G09_COLLISION_ROLLBACK: failed refresh restores the Codex tree and agents'

restore_shim="$TEST_TMP/failed-refresh-restore"
mkdir "$restore_shim"
cp "$REPO_DIR/tests/fixtures/install/failing-mv.sh" "$restore_shim/mv"
chmod +x "$restore_shim/mv"
sleep 1
failed_restore_target="$refresh_home/.codex/agents/writing-goals-publisher.toml"
run_command env HOME="$refresh_home" CODEX_HOME="$refresh_home/.codex" WG_REFRESH_SUITE_MARKER="$refresh_suite_marker" \
  PATH="$restore_shim:$PATH" REAL_MV="$(command -v mv)" WG_FAIL_RESTORE=1 WG_FAIL_MV_SOURCE="$failed_restore_target" \
  WG_INSTALL_FAIL_AFTER_STAGE=codex bash "$refresh_script" --install all
assert_nonzero 'refresh reports an incomplete restore'
assert_file_contains "$RUN_ERR" 'Recovery files are in' 'incomplete refresh names its recovery directory'
recovery_root="$(sed -n 's/^ERROR: refresh rollback was incomplete. Recovery files are in //p' "$RUN_ERR")"
run_command cmp "$restore_before/.codex/agents/writing-goals-publisher.toml" "$recovery_root/codex-agents/writing-goals-publisher.toml"
assert_success 'refresh preserves the failed role restore in its backup'
run_command diff -ru "$restore_before/.claude" "$refresh_home/.claude"
assert_success 'refresh restores remaining targets after one failed restore'

finish_tests
