#!/usr/bin/env bash
# Produce a portable, self-contained writing-goals distribution bundle.
set -euo pipefail

usage() {
  printf 'usage: %s OUTPUT_DIRECTORY\n' "$0" >&2
  exit 2
}

[ "$#" -eq 1 ] || usage

source_root="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
. "$source_root/shared/sha256.sh"
output="$1"
parent="$(dirname -- "$output")"
name="$(basename -- "$output")"

[ -f "$source_root/VERSION" ] && [ ! -L "$source_root/VERSION" ] || {
  printf 'ERROR: source version is missing or invalid\n' >&2
  exit 1
}
version="$(tr -d '\r\n' < "$source_root/VERSION")"
printf '%s\n' "$version" | grep -Eq '^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$' || {
  printf 'ERROR: source version is not a release version: %s\n' "$version" >&2
  exit 1
}
revision="$(git -C "$source_root" rev-parse --verify HEAD 2>/dev/null)" || {
  printf 'ERROR: bundle build requires a Git checkout with HEAD\n' >&2
  exit 1
}

[ -d "$parent" ] || { printf 'ERROR: output parent does not exist: %s\n' "$parent" >&2; exit 1; }
[ ! -e "$output" ] && [ ! -L "$output" ] || { printf 'ERROR: output already exists: %s\n' "$output" >&2; exit 1; }

stage="$(mktemp -d "$parent/.${name}.writing-goals.XXXXXX")"
cleanup() { rm -rf -- "$stage"; }
trap cleanup EXIT HUP INT TERM

# -L deliberately resolves the source tree's development-only codex links.
for entry in claude codex shared assets; do
  cp -RL "$source_root/$entry" "$stage/$entry"
done
# These source-side renderers are installed as host-native assets because the
# review gate must be callable from the installed skill, not only this checkout.
for tool in plan-lint.sh render-planning-receipt.sh validate-review-packet.sh review-impact.sh preflight-verification-commands.sh render-scoped-review-receipt.sh validate-scoped-review.sh; do
  cp -p "$source_root/scripts/$tool" "$stage/assets/$tool"
  cp -p "$source_root/scripts/$tool" "$stage/codex/assets/$tool"
done
cp -p "$source_root/install.sh" "$stage/install.sh"
printf 'format=1\nversion=%s\nrevision=%s\n' "$version" "$revision" > "$stage/shared/release-info.env"
printf 'format=1\nversion=%s\nrevision=%s\n' "$version" "$revision" > "$stage/codex/shared/release-info.env"

# Bundles are reproducible across checkouts: directory and file permissions do
# not inherit a caller's umask, and the manifest is traversed in byte order.
find "$stage" -type d -exec chmod 755 {} +
find "$stage" -type f -exec chmod 644 {} +
find "$stage/assets" -type f -name '*.sh' -exec chmod 755 {} +
find "$stage/codex/assets" -type f -name '*.sh' -exec chmod 755 {} +
chmod 755 "$stage/install.sh"

if find "$stage" -type l -print -quit | grep -q .; then
  printf 'ERROR: bundle source contains a symbolic link\n' >&2
  exit 1
fi

(
  cd "$stage"
  LC_ALL=C find . -type f ! -path './MANIFEST.sha256' -print | LC_ALL=C sort |
    while IFS= read -r file; do
      digest="$(wg_sha256_file "$file")" || exit 1
      printf '%s  %s\n' "$digest" "$file"
    done > MANIFEST.sha256
)

mv -- "$stage" "$output"
trap - EXIT HUP INT TERM
