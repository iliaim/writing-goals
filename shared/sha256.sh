#!/usr/bin/env bash
# Shared SHA-256 helpers for source scripts and installed bundle assets.

wg_sha256_file() {
  local output
  [ "$#" -eq 1 ] || return 2
  if command -v shasum >/dev/null 2>&1; then
    output="$(shasum -a 256 -- "$1")" || return 1
  elif command -v sha256sum >/dev/null 2>&1; then
    output="$(sha256sum -- "$1")" || return 1
  else
    printf '%s\n' 'SHA-256 requires shasum or sha256sum' >&2
    return 1
  fi
  printf '%s\n' "$output" | awk '{print $1}'
}

wg_sha256_stdin() {
  local output
  if command -v shasum >/dev/null 2>&1; then
    output="$(shasum -a 256)" || return 1
  elif command -v sha256sum >/dev/null 2>&1; then
    output="$(sha256sum)" || return 1
  else
    printf '%s\n' 'SHA-256 requires shasum or sha256sum' >&2
    return 1
  fi
  printf '%s\n' "$output" | awk '{print $1}'
}
