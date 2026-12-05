# Plainroot Desktop Consumers Extra

This workspace holds larger-scale or exploratory PlainrootDE consumer projects
that are kept separate from the core desktop applications. It currently owns
Plainroot Billiards, a Lua-authored toolkit application used to exercise
large, extensible widget compositions.

Clone this root and its app repositories with:

```sh
git clone --recurse-submodules https://github.com/LineageWorks/plainroot-desktop-consumers-extra.git
cd plainroot-desktop-consumers-extra
```

The sibling `plainroot-api` checkout supplies shared library sources and
uninstalled Meson packages. Set `PLAINROOT_API_ROOT` to use another checkout.
The shared `plainroot-scripts` checkout is expected beside this root; set
`PLAINROOT_SCRIPTS_ROOT` to override it.

## Build and run

```sh
just build
just test
just --set locale ru run-billiards
just stage
```

The build uses the API root's uninstalled libraries and writes build and stage
outputs under this root. It does not install libraries on the host. Set
`PLAINROOT_REBUILD=0` to reuse a configured build tree. `PLAINROOT_BUILD_ROOT`,
`PLAINROOT_API_ROOT`, `PLAINROOT_API_BUILD_ROOT`, `PLAINROOT_BUILD_TYPE`,
`PLAINROOT_BUILD_JOBS`, and `PLAINROOT_STAGE_ROOT` can override defaults.

## License

The workspace scripts, build files, and accompanying workspace documentation are
licensed under the [MIT License](LICENSE). Each component retains its own license.
