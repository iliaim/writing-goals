#!/usr/bin/env bash
# Install a writing-goals bundle as real copies, never development links.
set -euo pipefail

usage() {
  printf 'usage: %s [claude|codex|all]\n' "$0" >&2
  exit 2
}

selection="${1:-all}"
[ "$#" -le 1 ] || usage
case "$selection" in claude|codex|all) ;; *) usage ;; esac

bundle_root="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
roles='planner challenger oracle-author maker verifier reviewer publisher'
claude_target="$HOME/.claude/skills/writing-goals"
claude_agents_dir="$HOME/.claude/agents"
codex_root="${CODEX_HOME:-$HOME/.codex}"
case "$codex_root" in /*) ;; *) codex_root="$PWD/$codex_root" ;; esac
codex_target="$codex_root/skills/writing-goals"
agents_dir="$codex_root/agents"
work="$(mktemp -d "${TMPDIR:-/tmp}/writing-goals-install.XXXXXX")"
work="$(CDPATH='' cd -- "$work" && pwd -P)"
backup_targets=()
pending_target=''
pending_backup=''
created=()
created_directories=()

finish() {
  local status=$?
  trap - EXIT
  trap '' HUP INT TERM
  if [ "$status" -ne 0 ] && ! rollback; then
    printf 'ERROR: installation rollback was incomplete. Recovery files are in %s\n' "$work" >&2
  else
    rm -rf -- "$work"
  fi
  exit "$status"
}
trap finish EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

fail() { printf 'ERROR: %s\n' "$*" >&2; return 1; }

require_file() {
  [ -f "$1" ] || fail "invalid bundle: missing $1"
}

require_bundle() (
  cd -- "$bundle_root" || return 1
  [ -f MANIFEST.sha256 ] || { fail 'invalid bundle: missing MANIFEST.sha256'; return 1; }
  if find . ! -type f ! -type d -print -quit | grep -q .; then
    fail 'invalid bundle: only regular files and directories are installable'
    return 1
  fi
  require_file claude/SKILL.md
  require_file codex/SKILL.md
  for prefix in '' codex/; do
    for path in shared/method.md shared/sha256.sh assets/state-path.sh assets/validate-markdown.sh \
      assets/gate.claude.sh assets/gate.codex.sh assets/plan-lint.sh assets/render-planning-receipt.sh \
      assets/validate-review-packet.sh assets/review-impact.sh assets/preflight-verification-commands.sh \
      assets/render-scoped-review-receipt.sh assets/validate-scoped-review.sh; do
      require_file "$prefix$path"
    done
  done
  for role in $roles; do
    require_file "claude/agents/writing-goals-$role.md"
    require_file "codex/agents/writing-goals-$role.toml"
  done
  LC_ALL=C find . -type f ! -path './MANIFEST.sha256' -print | LC_ALL=C sort > "$work/bundle-files"
  if LC_ALL=C grep -Eqv '^[0-9a-f]{64}  \./.+' MANIFEST.sha256; then
    fail 'invalid bundle: malformed MANIFEST.sha256'
    return 1
  fi
  cut -c 67- MANIFEST.sha256 > "$work/manifest-files"
  if ! cmp -s "$work/bundle-files" "$work/manifest-files"; then
    fail 'invalid bundle: files do not match MANIFEST.sha256'
    return 1
  fi
  if command -v shasum >/dev/null 2>&1; then
    shasum -a 256 -c --status MANIFEST.sha256
  elif command -v sha256sum >/dev/null 2>&1; then
    sha256sum -c --status MANIFEST.sha256
  else
    fail 'SHA-256 requires shasum or sha256sum'
  fi || { fail 'invalid bundle: checksum verification failed'; return 1; }
)

same_tree() {
  [ -d "$1" ] && [ ! -L "$1" ] && ! find "$1" -type l -print -quit | grep -q . && diff -qr "$1" "$2" >/dev/null 2>&1
}

prepare_sources() {
  mkdir -p "$work/claude" || return 1
  cp -p "$bundle_root/claude/SKILL.md" "$work/claude/SKILL.md" || return 1
  cp -RL "$bundle_root/shared" "$work/claude/shared" || return 1
  cp -RL "$bundle_root/assets" "$work/claude/assets" || return 1
  cp -RL "$bundle_root/codex" "$work/codex" || return 1
  mkdir -p "$work/claude-agents" || return 1
  for role in $roles; do
    cp -p "$bundle_root/claude/agents/writing-goals-$role.md" "$work/claude-agents/writing-goals-$role.md" || return 1
  done
  mkdir -p "$work/agents" || return 1
  for role in $roles; do
    cp -p "$bundle_root/codex/agents/writing-goals-$role.toml" "$work/agents/writing-goals-$role.toml" || return 1
  done
}

preflight_ancestors() {
  local path="$1" ancestor
  ancestor="$(dirname -- "$path")"
  while [ "$ancestor" != / ]; do
    if [ -e "$ancestor" ] || [ -L "$ancestor" ]; then
      [ -d "$ancestor" ] || { fail "destination ancestor is not a directory: $ancestor"; return 1; }
    fi
    ancestor="$(dirname -- "$ancestor")"
  done
}

# This is a test-only transaction exercise, deliberately narrow enough that it
# cannot make claude/codex selections overwrite a collision.  Its only path
# through installation is an unconditional failure and rollback after Claude.
controlled_rollback_injection() {
  [ "$selection" = all ] && [ "${WG_INSTALL_FAIL_AFTER_STAGE:-}" = codex ]
}

preflight_target() {
  local target="$1" source="$2"
  preflight_ancestors "$target" || return 1
  if [ -e "$target" ] || [ -L "$target" ]; then
    if same_tree "$target" "$source"; then return 0; fi
    controlled_rollback_injection && return 0
    fail "destination already exists and is not this install: $target"
    return 1
  fi
}

preflight_file() {
  local target="$1" source="$2"
  preflight_ancestors "$target" || return 1
  if [ -e "$target" ] || [ -L "$target" ]; then
    if [ -f "$target" ] && [ ! -L "$target" ] && cmp -s "$target" "$source"; then return 0; fi
    controlled_rollback_injection && return 0
    fail "destination already exists and is not this install: $target"
    return 1
  fi
}

backup_target() {
  local target="$1"
  if [ -e "$target" ] || [ -L "$target" ]; then
    pending_target="$target"
    pending_backup="$work/backup-${#backup_targets[@]}"
    mv "$target" "$pending_backup" || return 1
    backup_targets+=("$target")
    pending_backup=''
  else
    created+=("$target")
  fi
}

ensure_directory() {
  local current="$1" directory index
  local -a missing_directories
  missing_directories=()
  while [ ! -d "$current" ]; do
    [ ! -e "$current" ] && [ ! -L "$current" ] || { fail "destination ancestor is not a directory: $current"; return 1; }
    missing_directories+=("$current")
    current="$(dirname -- "$current")"
  done
  for ((index = ${#missing_directories[@]} - 1; index >= 0; index--)); do
    directory="${missing_directories[$index]}"
    mkdir "$directory" || return 1
    created_directories+=("$directory")
  done
}

rollback() {
  local index backup failed=0
  for ((index = ${#created[@]} - 1; index >= 0; index--)); do
    rm -rf -- "${created[$index]}" || failed=1
  done
  for ((index = ${#backup_targets[@]} - 1; index >= 0; index--)); do
    backup="$work/backup-$index"
    if ! rm -rf -- "${backup_targets[$index]}" ||
       ! mv -- "$backup" "${backup_targets[$index]}"; then
      printf 'ERROR: restore %s to %s\n' "$backup" "${backup_targets[$index]}" >&2
      failed=1
    fi
  done
  for ((index = ${#created_directories[@]} - 1; index >= 0; index--)); do
    rmdir "${created_directories[$index]}" 2>/dev/null || true
  done
  if [ -e "$pending_backup" ] || [ -L "$pending_backup" ]; then
    printf 'ERROR: inspect interrupted backup %s for %s\n' "$pending_backup" "$pending_target" >&2
    failed=1
  fi
  [ "$failed" -eq 0 ]
}

install_selection() {
  local role target
  case "$selection" in
    claude)
      backup_target "$claude_target" || return 1
      for role in $roles; do backup_target "$claude_agents_dir/writing-goals-$role.md" || return 1; done
      ;;
    codex)
      backup_target "$codex_target" || return 1
      for role in $roles; do backup_target "$agents_dir/writing-goals-$role.toml" || return 1; done
      ;;
    all)
      backup_target "$claude_target" || return 1
      for role in $roles; do backup_target "$claude_agents_dir/writing-goals-$role.md" || return 1; done
      backup_target "$codex_target" || return 1
      for role in $roles; do backup_target "$agents_dir/writing-goals-$role.toml" || return 1; done
      ;;
  esac

  case "$selection" in
    claude)
      ensure_directory "$(dirname -- "$claude_target")" || return 1
      ensure_directory "$claude_agents_dir" || return 1
      cp -RL "$work/claude" "$claude_target" || return 1
      for role in $roles; do
        target="$claude_agents_dir/writing-goals-$role.md"
        cp -p "$work/claude-agents/writing-goals-$role.md" "$target" || return 1
      done
      ;;
    codex)
      ensure_directory "$(dirname -- "$codex_target")" || return 1
      ensure_directory "$agents_dir" || return 1
      cp -RL "$work/codex" "$codex_target" || return 1
      for role in $roles; do
        target="$agents_dir/writing-goals-$role.toml"
        cp -p "$work/agents/writing-goals-$role.toml" "$target" || return 1
      done
      ;;
    all)
      ensure_directory "$(dirname -- "$claude_target")" || return 1
      ensure_directory "$claude_agents_dir" || return 1
      ensure_directory "$(dirname -- "$codex_target")" || return 1
      ensure_directory "$agents_dir" || return 1
      cp -RL "$work/claude" "$claude_target" || return 1
      for role in $roles; do
        target="$claude_agents_dir/writing-goals-$role.md"
        cp -p "$work/claude-agents/writing-goals-$role.md" "$target" || return 1
      done
      if [ "${WG_INSTALL_FAIL_AFTER_STAGE:-}" = codex ]; then
        fail 'controlled failure after Claude stage'
        return 1
      fi
      cp -RL "$work/codex" "$codex_target" || return 1
      for role in $roles; do
        target="$agents_dir/writing-goals-$role.toml"
        cp -p "$work/agents/writing-goals-$role.toml" "$target" || return 1
      done
      ;;
  esac
}

require_bundle
prepare_sources

case "$selection" in
  claude)
    preflight_target "$claude_target" "$work/claude"
    for role in $roles; do preflight_file "$claude_agents_dir/writing-goals-$role.md" "$work/claude-agents/writing-goals-$role.md"; done
    ;;
  codex)
    preflight_target "$codex_target" "$work/codex"
    for role in $roles; do preflight_file "$agents_dir/writing-goals-$role.toml" "$work/agents/writing-goals-$role.toml"; done
    ;;
  all)
    preflight_target "$claude_target" "$work/claude"
    for role in $roles; do preflight_file "$claude_agents_dir/writing-goals-$role.md" "$work/claude-agents/writing-goals-$role.md"; done
    preflight_target "$codex_target" "$work/codex"
    for role in $roles; do preflight_file "$agents_dir/writing-goals-$role.toml" "$work/agents/writing-goals-$role.toml"; done
    ;;
esac

install_selection || { fail 'installation failed'; exit 1; }
printf 'Installed writing-goals copies for %s.\n' "$selection"
