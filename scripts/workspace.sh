#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
source "$ROOT_DIR/scripts/workspace-paths.sh"
BUILD_ROOT="$(workspace_build_root "$ROOT_DIR")"
STAGE_ROOT="${PLAINROOT_STAGE_ROOT:-$ROOT_DIR/.stage}"
PREFIX="${PLAINROOT_PREFIX:-/usr}"
BUILD_TYPE="${PLAINROOT_BUILD_TYPE:-debugoptimized}"
BUILD_TESTS="${PLAINROOT_BUILD_TESTS:-false}"
PLAINROOT_REBUILD="${PLAINROOT_REBUILD:-1}"
JOBS="${PLAINROOT_BUILD_JOBS:-$(getconf _NPROCESSORS_ONLN 2>/dev/null || printf '2')}"

usage() { printf 'Usage: %s {build|build-if-needed|build-project PROJECT|test|stage}\n' "${0##*/}"; }
if (($# < 1 || $# > 2)); then usage >&2; exit 2; fi
ACTION=$1
PROJECT_ARG=${2:-}
case "$ACTION" in
  build|build-if-needed|test|stage) (($# == 1)) || { usage >&2; exit 2; } ;;
  build-project) (($# == 2)) || { usage >&2; exit 2; } ;;
  *) usage >&2; exit 2 ;;
esac
if [[ "$ACTION" == build-project && "$PROJECT_ARG" != plainroot-billiards ]]; then
  printf 'error: unknown Extra consumer project: %s\n' "$PROJECT_ARG" >&2
  exit 2
fi
[[ "$PLAINROOT_REBUILD" == 0 || "$PLAINROOT_REBUILD" == 1 ]] || { printf 'error: PLAINROOT_REBUILD must be 0 or 1\n' >&2; exit 2; }
[[ "$BUILD_TESTS" == true || "$BUILD_TESTS" == false ]] || { printf 'error: PLAINROOT_BUILD_TESTS must be true or false\n' >&2; exit 2; }
[[ "$ACTION" != test ]] || BUILD_TESTS=true
[[ "$JOBS" =~ ^[1-9][0-9]*$ ]] || { printf 'error: PLAINROOT_BUILD_JOBS must be a positive integer\n' >&2; exit 2; }
[[ "$STAGE_ROOT" == /* ]] || STAGE_ROOT="$ROOT_DIR/$STAGE_ROOT"
[[ -n "$STAGE_ROOT" && "$STAGE_ROOT" != / ]] || { printf 'error: refusing unsafe stage root: %s\n' "$STAGE_ROOT" >&2; exit 2; }

LOCAL_PKGCONFIG_PATH=""
for project in "${API_PROJECTS[@]}"; do
  LOCAL_PKGCONFIG_PATH+="${LOCAL_PKGCONFIG_PATH:+:}$API_BUILD_ROOT/$project/meson-uninstalled"
done
LOCAL_PKGCONFIG_PATH+="${LOCAL_PKGCONFIG_PATH:+:}$BUILD_ROOT/plainroot-billiards/meson-uninstalled"
export PKG_CONFIG_PATH="$LOCAL_PKGCONFIG_PATH"

ensure_api_build() {
  [[ -x "$API_ROOT/scripts/workspace.sh" ]] || { printf 'error: plainroot-api workspace is missing: %s\n' "$API_ROOT" >&2; exit 1; }
  PLAINROOT_BUILD_ROOT="$API_BUILD_ROOT" PLAINROOT_BUILD_TESTS=false \
    "$API_ROOT/scripts/workspace.sh" build-if-needed
}

configure_billiards() {
  local project_dir="$ROOT_DIR/plainroot-billiards" build_dir="$BUILD_ROOT/plainroot-billiards"
  local dependency workspace_project pc_file dependency_info expected_build_dir
  local -a dependencies=() meson_args=(--prefix "$PREFIX" --buildtype "$BUILD_TYPE" --pkg-config-path "$LOCAL_PKGCONFIG_PATH")
  mapfile -t dependencies < <(sed -nE "s/.*dependency\\(['\"](plainroot-[[:alnum:]-]+)['\"].*/\\1/p" "$project_dir/meson.build" | sort -u)
  for dependency in "${dependencies[@]}"; do
    workspace_project="$dependency"
    case "$dependency" in
      plainroot-source) workspace_project=plainroot-core ;;
      plainroot-toolkit-lua|plainroot-toolkit-graph-view|plainroot-toolkit-shortcut-config) workspace_project=plainroot-toolkit ;;
      plainroot-storage-client|plainroot-storage-network-client) workspace_project=plainroot-storage ;;
    esac
    pc_file="$API_BUILD_ROOT/$workspace_project/meson-uninstalled/$dependency-uninstalled.pc"
    [[ -f "$pc_file" ]] || { printf 'error: Billiards dependency %s is not built: %s\n' "$dependency" "$pc_file" >&2; exit 1; }
  done
  if [[ -f "$project_dir/meson.options" ]] && grep -q "^option('build_tests'," "$project_dir/meson.options"; then
    meson_args+=("-Dbuild_tests=$BUILD_TESTS")
  fi
  printf '\n==> Configure and build plainroot-billiards\n'
  plainroot_meson_configure "$project_dir" "$build_dir" "${meson_args[@]}"
  meson compile -C "$build_dir" -j "$JOBS"
  dependency_info="$(meson introspect --dependencies "$build_dir")"
  for dependency in "${dependencies[@]}"; do
    workspace_project="$dependency"
    case "$dependency" in
      plainroot-source) workspace_project=plainroot-core ;;
      plainroot-toolkit-lua|plainroot-toolkit-graph-view|plainroot-toolkit-shortcut-config) workspace_project=plainroot-toolkit ;;
      plainroot-storage-client|plainroot-storage-network-client) workspace_project=plainroot-storage ;;
    esac
    expected_build_dir="$(cd -- "$API_BUILD_ROOT/$workspace_project" && pwd -P)"
    grep -Fq "$expected_build_dir/" <<<"$dependency_info" || {
      printf 'error: Billiards did not resolve %s from %s\n' "$dependency" "$expected_build_dir" >&2; exit 1;
    }
  done
}

build_tree_exists() {
  [[ -f "$BUILD_ROOT/plainroot-billiards/meson-private/coredata.dat" && -f "$BUILD_ROOT/plainroot-billiards/build.ninja" ]]
}

prepare_build() {
  ensure_api_build
  if [[ "$PLAINROOT_REBUILD" == 1 ]] || ! build_tree_exists; then
    configure_billiards
  else
    printf '==> Reusing existing Billiards build (PLAINROOT_REBUILD=0)\n'
  fi
}

stage_all() {
  prepare_build
  mkdir -p -- "$STAGE_ROOT"
  for project in "${API_PROJECTS[@]}"; do
    meson install -C "$API_BUILD_ROOT/$project" --no-rebuild --destdir "$STAGE_ROOT"
  done
  meson install -C "$BUILD_ROOT/plainroot-billiards" --no-rebuild --destdir "$STAGE_ROOT"
  local art_root art_build_root art_stage_script
  art_root="${PLAINROOT_ART_ROOT:-$ROOT_DIR/../plainroot-art}"
  [[ "$art_root" == /* ]] || art_root="$ROOT_DIR/$art_root"
  art_root="$(realpath -m -- "$art_root")"
  if [[ -f "$art_root/meson.build" ]]; then
    art_stage_script="$(plainroot_shared_script "$ROOT_DIR" bin/stage-plainroot-art-icons)"
    art_build_root="${PLAINROOT_ART_BUILD_ROOT:-$BUILD_ROOT/plainroot-art}"
    [[ "$art_build_root" == /* ]] || art_build_root="$ROOT_DIR/$art_build_root"
    art_build_root="$(realpath -m -- "$art_build_root")"
    "$art_stage_script" "$art_root" "$art_build_root" "$STAGE_ROOT" "$PREFIX" "$BUILD_TYPE"
  else
    printf '==> plainroot-art checkout not found; skipping optional staged icon themes (%s)\n' "$art_root"
  fi
}

build_project() {
  ensure_api_build
  configure_billiards
}

printf 'Extra consumers root: %s\nBuild tree: %s\nAPI root: %s\n' "$ROOT_DIR" "$BUILD_ROOT" "$API_ROOT"
case "$ACTION" in
  build) ensure_api_build; configure_billiards ;;
  build-if-needed) prepare_build ;;
  build-project) build_project "$PROJECT_ARG" ;;
  test)
    prepare_build
    env LD_LIBRARY_PATH="$(workspace_library_path "$BUILD_ROOT")" meson test --no-rebuild -C "$BUILD_ROOT/plainroot-billiards" --print-errorlogs ;;
  stage) stage_all ;;
esac
