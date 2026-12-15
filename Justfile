set shell := ["bash", "-euo", "pipefail", "-c"]

locale := env_var_or_default("PLAINROOT_LOCALE", "system")
shared_scripts := env_var_or_default("PLAINROOT_SCRIPTS_ROOT", "../plainroot-scripts")

[group("help")]
default:
    @just --list

[group("build")]
build:
    ./scripts/workspace.sh build

[group("tests")]
build-tests:
    PLAINROOT_BUILD_TESTS=true ./scripts/workspace.sh build

[group("tests")]
test:
    ./scripts/workspace.sh test

[group("tests")]
[positional-arguments]
test-list *args:
    @./scripts/run-workspace-meson-tests.sh --list "$@"

[group("tests")]
[positional-arguments]
test-project *tests:
    @./scripts/run-workspace-meson-tests.sh "$@"

[group("apps")]
[positional-arguments]
run-billiards *args:
    ./scripts/workspace.sh build-if-needed
    ./scripts/run-workspace.sh --locale {{quote(locale)}} "plainroot-billiards/po" plainroot-billiards/plainroot-billiards "$@"

[group("staged")]
stage:
    ./scripts/workspace.sh stage

[group("repos")]
update:
    git submodule update --remote --merge

[group("repos")]
status:
    {{quote(shared_scripts / "bin/workspace-repos")}} . status

[group("repos")]
push:
    {{quote(shared_scripts / "bin/workspace-repos")}} . push
