#!/bin/sh
# Test fixture: fail exactly one installer backup move, then delegate normally.
if [ "${WG_FAIL_RESTORE:-}" = 1 ]; then
  [ "${1:-}" != -- ] || shift
  if [ "${2:-}" = "${WG_FAIL_MV_SOURCE:-}" ]; then exit 92; fi
  exec "$REAL_MV" "$@"
fi
if [ "${1:-}" = "${WG_FAIL_MV_SOURCE:-}" ]; then
  if [ "${WG_PARTIAL_BACKUP:-}" = 1 ]; then mkdir -- "$2" || exit 93; fi
  exit 92
fi
exec "$REAL_MV" "$@"
