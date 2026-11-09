#!/usr/bin/env bash
# Resolve private writing-goals artifacts outside a consuming checkout.
set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd -P)"
. "$SCRIPT_DIR/../shared/sha256.sh"

die() { printf 'state-path: %s\n' "$*" >&2; exit 1; }

canonical_dir() {
  [ -d "$1" ] || die "directory does not exist: $1"
  (cd "$1" && pwd -P)
}

canonical_future_dir() {
  local candidate suffix part parent
  candidate="$1"
  suffix=''
  case "$candidate" in /*) ;; *) die 'state root must be absolute' ;; esac
  case "$candidate" in
    */./*|*/../*|*/.|*/..) die 'state root must not contain . or .. path components' ;;
  esac
  while [ ! -d "$candidate" ]; do
    [ ! -L "$candidate" ] || die "state path is a dangling symlink: $candidate"
    part="$(basename "$candidate")"
    parent="$(dirname "$candidate")"
    [ "$parent" != "$candidate" ] || die 'cannot resolve state root'
    suffix="$part${suffix:+/$suffix}"
    candidate="$parent"
  done
  candidate="$(canonical_dir "$candidate")"
  if [ -n "$suffix" ]; then printf '%s/%s\n' "${candidate%/}" "$suffix"; else printf '%s\n' "$candidate"; fi
}

stat_signature() {
  local path="$1" raw device inode birth
  case "$(uname -s)" in
    Darwin) raw="$(stat -f '%d|%i|%B' "$path" 2>/dev/null)" || die "cannot identify filesystem instance: $path" ;;
    Linux) raw="$(stat -c '%d|%i|%w' -- "$path" 2>/dev/null)" || die "cannot identify filesystem instance: $path" ;;
    *) die "persistent state identity is unsupported on $(uname -s)" ;;
  esac
  IFS='|' read -r device inode birth <<EOF
$raw
EOF
  case "$device:$inode" in *[!0-9:]*|:|*:|:*) die "invalid filesystem identity: $path" ;; esac
  case "$birth" in ''|'-'|0|0.0) die "filesystem creation identity is unavailable: $path" ;; esac
  printf '%s:%s:%s\n' "$device" "$inode" "$birth"
}

resolve_context() {
  local requested="$1" cwd git_root git_dir remote_identity target_signature git_signature state_base
  if [ -n "$requested" ]; then
    [ -d "$requested" ] || die "target is not a directory: $requested"
    cwd="$(canonical_dir "$requested")"
    git_root="$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null || true)"
    target="$cwd"
  else
    cwd="$(canonical_dir "$PWD")"
    git_root="$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null || true)"
    if [ -n "$git_root" ]; then target="$(canonical_dir "$git_root")"; else target="$cwd"; fi
  fi

  git_dir="$(git -C "$target" rev-parse --absolute-git-dir 2>/dev/null || true)"
  if [ -n "$git_dir" ]; then git_dir="$(canonical_dir "$git_dir")"; fi
  remote_identity="$(git -C "$target" remote get-url origin 2>/dev/null || true)"
  [ -n "$remote_identity" ] || remote_identity='no-origin-remote'
  case "$remote_identity" in
    *://*@*)
      local remote_scheme remote_authority remote_path
      remote_scheme="${remote_identity%%://*}"
      remote_authority="${remote_identity#*://}"
      remote_path=''
      case "$remote_authority" in
        */*) remote_path="/${remote_authority#*/}"; remote_authority="${remote_authority%%/*}" ;;
      esac
      remote_authority="${remote_authority##*@}"
      remote_identity="$remote_scheme://$remote_authority$remote_path"
      ;;
    *@*:* ) remote_identity="${remote_identity#*@}" ;;
  esac
  target_signature="$(stat_signature "$target")" || die "cannot identify target checkout: $target"
  if [ -n "$git_dir" ]; then git_signature="$(stat_signature "$git_dir")" || die "cannot identify Git directory: $git_dir"; else git_signature='no-git-directory'; fi
  INSTANCE_KEY="$( { printf 'writing-goals-target-v1\0'; printf '%s\0' "$target" "$target_signature" "$git_dir" "$git_signature" "$remote_identity"; } | wg_sha256_stdin)" || die 'could not hash the target identity'
  TARGET_ROOT="$target"

  if [ -n "${XDG_STATE_HOME:-}" ] && case "$XDG_STATE_HOME" in /*) true ;; *) false ;; esac; then
    state_base="$XDG_STATE_HOME"
  else
    [ -n "${HOME:-}" ] || die 'neither an absolute XDG_STATE_HOME nor HOME supplies a state location'
    state_base="$HOME/.local/state"
  fi
  STATE_BASE="$(canonical_future_dir "$state_base")" || die 'cannot resolve state root'
  case "$STATE_BASE" in
    "$TARGET_ROOT"|"$TARGET_ROOT"/*) die 'state root resolves inside the target; refusing project-local storage' ;;
  esac
  STATE_APP_ROOT="${STATE_BASE%/}/writing-goals"
  TARGET_STATE_ROOT="$STATE_APP_ROOT/targets/$INSTANCE_KEY"
  GOAL_ROOT="$TARGET_STATE_ROOT/.writing-goals"
}

check_owned_directory() {
  local path="$1" parent leaf
  parent="$(dirname "$path")"
  leaf="$(basename "$path")"
  if ! (
    cd "$parent" 2>/dev/null || exit 1
    [ "$(pwd -P)" = "$parent" ] || exit 1
    [ -d "$leaf" ] && [ ! -L "$leaf" ] || exit 1
    cd "$leaf" 2>/dev/null || exit 1
    [ "$(pwd -P)" = "$path" ] || exit 1
    case "$(uname -s)" in
      Darwin) raw="$(stat -f '%u|%Lp' . 2>/dev/null)" || exit 1 ;;
      Linux) raw="$(stat -c '%u|%a' -- . 2>/dev/null)" || exit 1 ;;
      *) exit 1 ;;
    esac
    IFS='|' read -r owner mode <<EOF
$raw
EOF
    [ "$owner" = "$(id -u)" ] || exit 1
    [ "$mode" = 700 ] || chmod 700 . || exit 1
    [ "$(pwd -P)" = "$path" ] || exit 1
  ); then
    die "state directory is missing, redirected, not owned by the current user, or cannot be made private: $path"
  fi
}

ensure_real_directory() {
  local path parent actual leaf
  path="$1"
  [ "$path" != '/' ] || return 0
  if [ -e "$path" ] || [ -L "$path" ]; then
    [ -d "$path" ] && [ ! -L "$path" ] || die "state path is not a real directory: $path"
    actual="$(canonical_dir "$path")"
    [ "$actual" = "$path" ] || die "state path changed while being checked: $path"
    return 0
  fi

  parent="$(dirname "$path")"
  ensure_real_directory "$parent"
  leaf="$(basename "$path")"
  if ! (
    cd "$parent" 2>/dev/null || exit 1
    [ "$(pwd -P)" = "$parent" ] || exit 1
    if ! mkdir "$leaf" 2>/dev/null; then
      [ -d "$leaf" ] && [ ! -L "$leaf" ] || exit 1
    fi
    [ -d "$leaf" ] && [ ! -L "$leaf" ] || exit 1
    actual="$(cd "$leaf" 2>/dev/null && pwd -P)" || exit 1
    [ "$actual" = "$path" ]
  ); then
    if [ -d "$path" ] && [ ! -L "$path" ]; then
      actual="$(canonical_dir "$path")"
      [ "$actual" = "$path" ] || die "state path was redirected during creation: $path"
      return 0
    fi
    die "cannot create private state directory or path changed during creation: $path"
  fi
}

create_real_directory_once() {
  local path parent leaf actual
  path="$1"
  parent="$(dirname "$path")"
  leaf="$(basename "$path")"
  (
    cd "$parent" 2>/dev/null || exit 1
    [ "$(pwd -P)" = "$parent" ] || exit 1
    mkdir "$leaf" 2>/dev/null || exit 1
    [ -d "$leaf" ] && [ ! -L "$leaf" ] || exit 1
    actual="$(cd "$leaf" 2>/dev/null && pwd -P)" || exit 1
    [ "$actual" = "$path" ]
  )
}

ensure_state_parents() {
  local path
  umask 077
  ensure_real_directory "$STATE_APP_ROOT"
  ensure_real_directory "$STATE_APP_ROOT/targets"
  for path in "$STATE_APP_ROOT" "$STATE_APP_ROOT/targets"; do
    check_owned_directory "$path"
  done
}

ensure_target_root() {
  local path create_goal_root
  create_goal_root="${1:-no}"
  ensure_state_parents
  ensure_real_directory "$TARGET_STATE_ROOT"
  check_owned_directory "$TARGET_STATE_ROOT"
  if [ "$create_goal_root" = yes ]; then
    ensure_real_directory "$GOAL_ROOT"
    check_owned_directory "$GOAL_ROOT"
  fi
  if [ -e "$GOAL_ROOT" ] || [ -L "$GOAL_ROOT" ]; then
    check_owned_directory "$GOAL_ROOT"
  fi
}

validate_existing_state() {
  local path raw owner mode
  for path in "$STATE_APP_ROOT" "$STATE_APP_ROOT/targets" "$TARGET_STATE_ROOT" "$GOAL_ROOT"; do
    [ -e "$path" ] || [ -L "$path" ] || continue
    [ -d "$path" ] && [ ! -L "$path" ] || die "state path is not a real directory: $path"
    case "$(uname -s)" in
      Darwin) raw="$(stat -f '%u|%Lp' "$path")" || die "cannot inspect state directory: $path" ;;
      Linux) raw="$(stat -c '%u|%a' -- "$path")" || die "cannot inspect state directory: $path" ;;
    esac
    IFS='|' read -r owner mode <<EOF
$raw
EOF
    [ "$owner" = "$(id -u)" ] || die "state directory is not owned by the current user: $path"
    [ "$mode" = 700 ] || die "state directory permissions must be 700; run ensure to repair: $path"
  done
}

validate_tree() {
  local root entry name found
  root="$1"
  [ -d "$root" ] && [ ! -L "$root" ] || die "migration source is not a real directory: $root"
  found="$(find "$root" -type l -print -quit 2>/dev/null)"
  [ -z "$found" ] || die "migration refuses symlinks: $found"
  found="$(find "$root" ! -type f ! -type d -print -quit 2>/dev/null)"
  [ -z "$found" ] || die "migration refuses special files: $found"
  for entry in "$root"/* "$root"/.[!.]* "$root"/..?*; do
    [ -e "$entry" ] || [ -L "$entry" ] || continue
    name="$(basename "$entry")"
    if [ -d "$entry" ]; then
      printf '%s\n' "$name" | grep -Eq '^[0-9]{8}-[0-9A-HJKMNP-TV-Z]{6}--[a-z0-9][a-z0-9-]{0,31}$' || die "unexpected directory in goal state: $entry"
      bash "$SCRIPT_DIR/validate-markdown.sh" "$entry" || die "legacy workspace failed structural validation: $entry"
    elif [ "$name" != '.DS_Store' ]; then
      die "unexpected file at goal-state root: $entry"
    fi
  done
}

cleanup_migration_lock() {
  local parent leaf
  if [ -n "${MIGRATION_LOCK:-}" ]; then
    parent="$(dirname "$MIGRATION_LOCK")"
    leaf="$(basename "$MIGRATION_LOCK")"
    (
      cd "$parent" 2>/dev/null || exit 0
      [ "$(pwd -P)" = "$parent" ] || exit 0
      [ -d "$leaf" ] && [ ! -L "$leaf" ] || exit 0
      rmdir "$leaf" 2>/dev/null || true
    )
  fi
}

acquire_migration_lock() {
  MIGRATION_LOCK="$STATE_APP_ROOT/targets/.migration.${INSTANCE_KEY}.lock"
  create_real_directory_once "$MIGRATION_LOCK" || die "state initialization or migration is already in progress, or the lock path changed during creation; inspect $MIGRATION_LOCK and any .migration.* staging directories before retrying"
  trap cleanup_migration_lock EXIT
  trap 'cleanup_migration_lock; exit 1' HUP INT TERM
}

do_migrate() {
  local source="$1" destination stage payload publish_name nested_payload
  [ -n "$source" ] || source="$TARGET_ROOT/.writing-goals"
  [ -d "$source" ] && [ ! -L "$source" ] || die "migration source does not exist or is redirected: $source"
  source="$(canonical_dir "$source")"
  ensure_state_parents
  acquire_migration_lock
  ensure_target_root no
  destination="$GOAL_ROOT"

  validate_tree "$source"
  if [ -e "$destination" ] || [ -L "$destination" ]; then
    check_owned_directory "$destination"
    if [ -n "$(find "$destination" -mindepth 1 -print -quit 2>/dev/null)" ]; then
      validate_tree "$destination"
      diff -r "$source" "$destination" >/dev/null 2>&1 || die 'external state already exists with different content; no files were changed'
      printf 'already imported: %s\n' "$destination"
      return 0
    fi
    rmdir "$destination" || die 'cannot replace an empty initialized goal-state directory'
  fi

  stage="$(mktemp -d "$TARGET_STATE_ROOT/.migration.XXXXXX")" || die 'cannot create migration staging directory'
  publish_name=".migration-publish-${stage##*.}"
  payload="$stage/$publish_name"
  mkdir "$payload" || die 'cannot create migration payload directory'
  cp -R "$source/." "$payload/" || die 'copy failed; source is unchanged and staged data was not activated'
  diff -r "$source" "$payload" >/dev/null 2>&1 || die 'staged copy differs from source; source is unchanged and staged data was not activated'
  validate_tree "$payload"
  find "$payload" -type d -exec chmod 700 {} \; || die 'cannot make imported directories private'
  find "$payload" -type f -exec chmod 600 {} \; || die 'cannot make imported files private'
  [ ! -e "$destination" ] && [ ! -L "$destination" ] || die "external goal-state destination appeared during migration; staged copy remains at $stage"
  mv "$payload" "$destination" || die 'cannot publish complete migration; source is unchanged'
  if [ -e "$destination/$publish_name" ] || [ -L "$destination/$publish_name" ]; then
    nested_payload="$destination/$publish_name"
    if [ -d "$nested_payload/$publish_name" ] && [ ! -L "$nested_payload/$publish_name" ] && diff -r "$source" "$nested_payload/$publish_name" >/dev/null 2>&1; then
      nested_payload="$nested_payload/$publish_name"
    fi
    if [ -d "$nested_payload" ] && [ ! -L "$nested_payload" ] && diff -r "$source" "$nested_payload" >/dev/null 2>&1; then
      mv "$nested_payload" "$payload" || die "migration destination appeared during publication; staged copy remains at $nested_payload"
      [ ! -L "$destination" ] && [ ! -L "$destination/$publish_name" ] || die "migration destination was redirected during publication; staged copy restored at $payload"
      die "migration destination appeared during publication; staged copy restored at $payload"
    fi
    die "migration destination appeared during publication; inspect $destination and $stage; concurrent state was left untouched"
  fi
  [ ! -L "$destination" ] && [ ! -L "$destination/$publish_name" ] || die "migration destination was redirected during publication; inspect $destination and $stage"
  rmdir "$stage" 2>/dev/null || true
  printf 'imported and verified: %s\nlegacy source preserved: %s\n' "$destination" "$source"
}

usage() {
  cat <<'EOF'
usage:
  state-path.sh resolve [--target DIRECTORY]
  state-path.sh base [--target DIRECTORY]
  state-path.sh ensure [--target DIRECTORY]
  state-path.sh migrate [--target DIRECTORY] [--source .writing-goals-directory]

resolve is read-only. ensure creates only the private external goal-state root.
migrate imports legacy state without deleting its source.
EOF
}

command_name="${1:-}"
[ -n "$command_name" ] || { usage >&2; exit 2; }
shift
target_arg=''
source_arg=''
while [ "$#" -gt 0 ]; do
  case "$1" in
    --target|--source)
      [ "$#" -ge 2 ] || die "$1 requires a value"
      case "$1" in --target) target_arg="$2" ;; --source) source_arg="$2" ;; esac
      shift 2
      ;;
    -h|--help) usage; exit 0 ;;
    *) die "unknown argument: $1" ;;
  esac
done

resolve_context "$target_arg"
case "$command_name" in
  resolve)
    validate_existing_state
    printf '%s\n' "$GOAL_ROOT"
    ;;
  base)
    validate_existing_state
    printf '%s\n' "$STATE_BASE"
    ;;
  ensure)
    ensure_state_parents
    acquire_migration_lock
    ensure_target_root yes
    printf '%s\n' "$GOAL_ROOT"
    ;;
  migrate) do_migrate "$source_arg" ;;
  *) usage >&2; exit 2 ;;
esac
