#!/usr/bin/env bash

workspace_scripts_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
source "$workspace_scripts_dir/shared-scripts.sh"
workspace_meson_lib="$(plainroot_shared_script "${workspace_scripts_dir%/*}" lib/meson.sh)" || return
source "$workspace_meson_lib"

ROOT_DIR="$(cd -- "${workspace_scripts_dir%/*}" && pwd -P)"
API_ROOT="${PLAINROOT_API_ROOT:-$ROOT_DIR/../plainroot-api}"
[[ "$API_ROOT" == /* ]] || API_ROOT="$ROOT_DIR/$API_ROOT"
API_ROOT="$(realpath -m -- "$API_ROOT")"
API_BUILD_ROOT="${PLAINROOT_API_BUILD_ROOT:-$API_ROOT/build}"
[[ "$API_BUILD_ROOT" == /* ]] || API_BUILD_ROOT="$ROOT_DIR/$API_BUILD_ROOT"
API_BUILD_ROOT="$(realpath -m -- "$API_BUILD_ROOT")"
PROJECTS=(plainroot-billiards)
API_PROJECTS=(
  plainroot-core plainroot-net plainroot-storage plainroot-config plainroot-i18n
  plainroot-audio plainroot-image plainroot-render plainroot-graph plainroot-graph-lua
  plainroot-system-info plainroot-audio-visualizer plainroot-canvas-lua
  plainroot-gfx-vulkan plainroot-wayland plainroot-settings-client plainroot-state
  plainroot-validation plainroot-ui plainroot-ui-mdviewer plainroot-toolkit
)

workspace_build_root() {
  local workspace_root=$1
  local build_root=${PLAINROOT_CONSUMERS_EXTRA_BUILD_ROOT:-${PLAINROOT_BUILD_ROOT:-$workspace_root/build}}
  [[ "$build_root" == /* ]] || build_root="$workspace_root/$build_root"
  realpath -m -- "$build_root"
}

workspace_library_path() {
  local project build_root=${1:-$(workspace_build_root "$ROOT_DIR")}
  local -a directories=()
  for project in "${API_PROJECTS[@]}"; do
    [[ ! -f "$API_BUILD_ROOT/$project/meson-private/coredata.dat" ]] || directories+=("$API_BUILD_ROOT/$project")
  done
  for project in "${PROJECTS[@]}"; do
    [[ ! -f "$build_root/$project/meson-private/coredata.dat" ]] || directories+=("$build_root/$project")
  done
  local IFS=:
  printf '%s' "${directories[*]}"
}

use_workspace_libraries() {
  export LD_LIBRARY_PATH="$(workspace_library_path "$1")"
}
