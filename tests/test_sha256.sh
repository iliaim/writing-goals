#!/usr/bin/env bash
# Portable SHA-256 utility selection used by repository and installed scripts.
set -u
. "$(dirname "$0")/testlib.sh"

helper="$REPO_DIR/shared/sha256.sh"
payload="$TEST_TMP/hash-payload"
printf '%s\n' 'writing-goals sha256 portability fixture' > "$payload"

if command -v shasum >/dev/null 2>&1; then
  real_sha="$(command -v shasum)"
  expected_file="$(shasum -a 256 "$payload" | awk '{print $1}')"
  expected_stdin="$(printf '%s' 'stream fixture' | shasum -a 256 | awk '{print $1}')"
elif command -v sha256sum >/dev/null 2>&1; then
  real_sha="$(command -v sha256sum)"
  expected_file="$(sha256sum "$payload" | awk '{print $1}')"
  expected_stdin="$(printf '%s' 'stream fixture' | sha256sum | awk '{print $1}')"
else
  fail 'G09_SHA256_AVAILABLE: test host needs a documented SHA-256 utility'
  finish_tests
  exit 1
fi

run_command /bin/bash -c '. "$1"; printf "%s\n%s\n" "$(wg_sha256_file "$2")" "$(printf "%s" "stream fixture" | wg_sha256_stdin)"' _ "$helper" "$payload"
assert_success 'G09_SHA256_PRIMARY: shared helper hashes files and streams'
assert_contains "$(cat "$RUN_OUT")" "$expected_file" 'G09_SHA256_PRIMARY: file digest matches the host utility'
assert_contains "$(cat "$RUN_OUT")" "$expected_stdin" 'G09_SHA256_PRIMARY: stream digest matches the host utility'

dash_payload="$TEST_TMP/-payload"
printf '%s\n' 'dash-leading filename fixture' > "$dash_payload"
expected_dash="$(wg_sha256_file "$dash_payload")"
run_command /bin/bash -c 'cd "$1" && . "$2" && wg_sha256_file -payload' _ "$TEST_TMP" "$helper"
assert_success 'G09_SHA256_DASH_PATH: relative filenames beginning with a dash are accepted'
assert_contains "$(cat "$RUN_OUT")" "$expected_dash" 'G09_SHA256_DASH_PATH: dash-leading file digest matches'

fallback_path="$TEST_TMP/sha256sum-only"
mkdir -p "$fallback_path"
ln -s "$(command -v awk)" "$fallback_path/awk"
cat > "$fallback_path/sha256sum" <<'SH'
#!/bin/sh
case "${REAL_SHA##*/}" in
  shasum) exec "$REAL_SHA" -a 256 "$@" ;;
  *) exec "$REAL_SHA" "$@" ;;
esac
SH
chmod +x "$fallback_path/sha256sum"
run_command env PATH="$fallback_path" REAL_SHA="$real_sha" /bin/bash -c '. "$1"; printf "%s\n%s\n" "$(wg_sha256_file "$2")" "$(printf "%s" "stream fixture" | wg_sha256_stdin)"' _ "$helper" "$payload"
assert_success 'G09_SHA256_FALLBACK: helper uses sha256sum when shasum is unavailable'
assert_contains "$(cat "$RUN_OUT")" "$expected_file" 'G09_SHA256_FALLBACK: file digest remains stable'
assert_contains "$(cat "$RUN_OUT")" "$expected_stdin" 'G09_SHA256_FALLBACK: stream digest remains stable'

finish_tests
