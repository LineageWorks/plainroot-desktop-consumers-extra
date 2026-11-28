#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
source "$ROOT_DIR/scripts/workspace-paths.sh"
build_root="$(workspace_build_root "$ROOT_DIR")"
test_runner="$(plainroot_shared_script "$ROOT_DIR" bin/meson-tests)"

if (($# == 0)); then
  printf 'Usage: %s [TEST ...] or %s --list [--json]\n' "${0##*/}" "${0##*/}" >&2
  exit 2
fi
list_tests=0
if [[ "$1" == --list ]]; then
  list_tests=1
  shift
  if (($# > 1)) || [[ -n ${1:-} && ${1:-} != --json ]]; then
    printf 'Usage: %s --list [--json]\n' "${0##*/}" >&2
    exit 2
  fi
fi

project_build="$build_root/plainroot-billiards"
if ((list_tests)); then
  exec "$test_runner" --list "$project_build" "$@"
fi
use_workspace_libraries "$build_root"
exec "$test_runner" "$project_build" "$@"
