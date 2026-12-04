# Changelog

Notable changes to this workspace, newest first. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the crates follow
[SemVer](https://semver.org/) — with the caveat that for a `0.1.z` version the *middle* number is
the slot Cargo treats as breaking, so a compatible change ships as a `z` bump.

## 0.3.1 — 2026-12-04

It publishes `buildl-core`, `buildl-lua`, `buildl` and `buildl-cli` at 0.3.1, and `buildl-cargo` at
0.1.3 so `cargo buildl` runs the 0.3.1 engine. No public type changes: the bumps carry
dependency upgrades and their fallout. The `rust` and `c` plugins are unchanged; `cargo buildl
init` still pins `plugin-rust-v0.2.1`.

### Changed

- **`buildl-lua`**: on airsl 0.3. Every host module describes itself, as airsl 0.3 requires, and
  the descriptions are locked by `luals::verify` tests. The engine builds on a sealed grant set,
  now that `GrantSet::declared` holds every host-access member; `require` answers only the root
  table, and a denied `require` classifies as a refusal.
- **`buildl`**: manifests parse with toml 1 and `toml_edit` 0.25. Two parser-wording expectations
  move to the 1.x texts at the same positions.
- **`buildl-core`**: the `std::process::ExitCode` purity ban is gone. rustc's generated test
  harness names it through libtest's re-export, which clippy 1.100 flags with a spanless error on
  every test target; the other 14 process bans stay.

## buildl-cargo 0.1.2 and the rust plugin 0.2.1 — 2026-11-11

It publishes `buildl-cargo` at 0.1.2 and tags the `rust` plugin `plugin-rust-v0.2.1`. No other
crate is released, and the plugin's code does not change.

### Fixed

- **`plugin-rust-v0.2.0` was tagged at the 0.1.0 plugin**: at that tag `rust.library` takes `kind`
  as a string and accepts `output`, so a workspace pinning it ran 0.1.0. `plugin-rust-v0.2.1` is
  the plugin 0.2.0 describes (`kind` a list of crate types, `output` refused), and
  `cargo buildl init` pins it from `buildl-cargo` 0.1.2. A
  workspace on `plugin-rust-v0.2.0` moves by changing its `rev` to `plugin-rust-v0.2.1` and running
  `buildl plugins fetch`. `plugin-rust-v0.2.0` is left where it is.

## 0.3.0 — 2026-11-10

It publishes `buildl-core`, `buildl-lua`, `buildl` and `buildl-cli` at 0.3.0, and `buildl-cargo` at
0.1.1 so `cargo buildl` runs the 0.3.0 engine. The library crates change their public types (see
Changed). The `rust` and `c` plugins are unchanged; `cargo buildl init` still pins
`plugin-rust-v0.2.0`.

### Added

- **`.buildlignore` files** leave paths out of the build. Each one applies to its folder and below,
  like `.gitignore`, in the same syntax. An ignored path is never listed, entered or counted by
  `buildl.sources`; an `inputs` entry or a `subdir` naming one is refused at load with exit code 5;
  and `watch` starts no cycle for a change under one. A `.buildlignore` with a bad pattern, invalid
  UTF-8 or a symlink in place of the file is refused with exit code 5, naming the file and line. The
  root `build.lua` and `buildl.toml` are always read, and the output directory, the state directory
  and `.git` stay skipped whatever the rules say. See "Leaving paths out: .buildlignore" in the
  book's chapter 3.

### Changed

- **`buildl-core`**: a new port, `IgnoreRules`, with the default `NothingIgnored`; `Ports` gains
  `type Ignore`, `Cycles` gains `type Ignore` and `rules()`, and `Error` gains `Ignored` and
  `IgnoreFile`.
- **`buildl-lua`**: `LuaSource` is generic over the rule set, and `LuaSource::new` takes it after
  the skipped directories.
- **`buildl`**: a new adapter, `ignore_rules::BuildlIgnore`, built on the `ignore` crate.

## 0.2.1 — 2026-11-09

It publishes `buildl` and `buildl-cli` at 0.2.1 and the new `buildl-cargo` at 0.1.0, and tags the
`rust` plugin as `plugin-rust-v0.2.0`. `buildl-core` and `buildl-lua` are unchanged and stay at
0.2.0. The crates change compatibly; the `rust` plugin's `rust.library` does not (see Changed).
`cargo buildl init` pins `plugin-rust-v0.2.0`.

### Added

- **`buildl-cargo`**, a fifth crate that ships `cargo-buildl`, run as `cargo buildl`.
  `cargo buildl init` writes `buildl.toml`, `build.lua` and `.gitignore` for a Cargo project and
  fetches the `rust` plugin; `cargo buildl sync` rewrites the generated section of `build.lua` from
  `Cargo.toml`, and `sync --check` exits 5 when it is out of date. Every buildl command also runs as
  `cargo buildl <command>`. Install it with `cargo install --locked buildl-cargo`.

### Changed

- **The command line moved into the `buildl` library** (`buildl::cli`), so `buildl-cli` is only
  `main`; the `buildl` program behaves as before.
- **The `rust` plugin is 0.2.0**, tagged `plugin-rust-v0.2.0` at release. `rust.library` copies
  what `cargo build --lib` builds, as `Cargo.toml`'s `crate-type` lists it: `kind` is a list,
  `{ "staticlib" }`, `{ "cdylib" }` or both, and one target copies every file under the name cargo
  gives it (`lib<name>.a`, `lib<name>.so` or `lib<name>.dylib`). A library listing `cdylib` asks
  `rust.platform()` itself. `kind` as a string and `output` on `rust.library` are refused.

## 0.2.0 — 2026-11-08

A breaking release. It publishes the four crates at 0.2.0, and tags the `c` plugin as
`plugin-c-v0.2.0` and the new `rust` plugin as `plugin-rust-v0.1.0`. A build file that declares
`env` as a list (`env = { "PATH" }`) is refused: write each variable as a mark, `"key"` or
`"unkeyed"` (see Changed). Both plugin tags need buildl 0.2.0.

### Added

- **The `rust` plugin.** `rust.binary`, `rust.library` and `rust.test` build and test a Rust
  crate with the `cargo` you already have, and fill in the inputs, `HOME` and `PATH` (unkeyed) and
  the network setting. The helpers `rust.package` and `rust.features` build the `args`,
  `rust.platform` names the host, and `rust.shared_name` gives the file name of a shared library on
  it. A build file loads it with `buildl.use("rust")`, and `buildl.toml` names it in
  `[plugins.rust]` (`dir = "plugins/rust"`). It is tagged `plugin-rust-v0.1.0` at release.
- **`examples/rust-workspace`.** A Cargo workspace with an rlib, a proc-macro and a binary using
  both, built through the `rust` plugin: one call per artifact, none for the rlib or the
  proc-macro, and `rust.test` over the whole workspace and over one crate with a feature on.
- **`examples/rust-ffi`.** C and Rust calling each other through both plugins: a Cargo workspace
  builds a static library and a shared one with `rust.library`, and `c.binary` links each by
  label; `c.library` builds a C library that a `rust.binary` links through its `build.rs`; a C
  header edit leaves the Rust targets clean.

### Changed

- **The `rust` and `polyglot` examples build through the `rust` plugin.** The binary is now
  `out/hello` in `examples/rust` (it was `out/hello/bin/hello`) and `out/rust/cli` in
  `examples/polyglot` (it was `out/rust/cli/bin/cli`), and `examples/polyglot` gains a Rust test
  target, `//rust:cli_test`.
- **`env` is a table of marks.** A target declares each variable as `"key"`, whose value is in the
  action key, or `"unkeyed"`, which the command gets but whose name alone is in the key;
  `env.unkeyed` in `buildl.toml` and `extension.toml` allows the unkeyed ones. The list form
  `env = { "PATH" }` is refused. A value that holds this machine's home, workspace or sandbox
  folder is refused with exit code 5, so the same target gets the same key on every machine.
- **The `c` plugin is 0.2.0**, tagged `plugin-c-v0.2.0` at release: its link and archive steps
  mark `PATH` unkeyed. `plugin-c-v0.1.0` uses the list form and works only with buildl 0.1.0.

### Fixed

- **A program in `out/` that loads a shared library from its own folder.** On macOS such a program
  could fail to find the library, because `out/` held a hard link to the program's copy in the
  store and the system could resolve it under the store's name. Runnable outputs, programs and
  shared libraries that carry the run bit, are now copied into `out/` instead of hard-linked.

## 0.1.0 — 2026-10-31

First release. It publishes four crates — `buildl-core`, `buildl-lua`, `buildl` and `buildl-cli`
(the package that holds the `buildl` binary) — at 0.1.0, and tags the `c` plugin as
`plugin-c-v0.1.0`.

### Added

- **The build pipeline and its commands.** Build files are written in Lua and only declare targets;
  `buildl` loads them, plans, runs the actions and records the results. `check`, `graph`, `query`
  (`deps()` and `rdeps()`), `plan`, `build`, `test`, `log`, `clean` and `gc` work on a real
  workspace. A target is rebuilt only when its action key changes, and a dependency rebuilt to the
  same bytes leaves what depends on it alone. `plan` says what would run and why. Build files load
  in parallel.
- **The sandbox and `verify`.** `build` and `test` run each action in a directory outside the
  workspace that holds copies of its declared inputs, with `TZ`, `LC_ALL` and `SOURCE_DATE_EPOCH`
  pinned. `strategy = "bare"` runs actions as plain processes instead. `buildl verify` re-runs
  cached actions in the sandbox — all of them, or the `--sample N` lowest by key — and names those
  whose outputs differ from the cache.
- **The approver.** `buildl.toml` sets a ceiling on what a build may reach, and an approver decides
  within it after planning and before anything runs: `manifest` (the default), `interactive`, which
  asks once on a terminal and remembers a yes outside the workspace, or `deny`. `buildl doctor`
  prints the ceiling, the approver, the run settings and everything the build asks for, and
  refuses nothing.
- **Plugins and discovery targets.** A build file calls `buildl.use` to load a plugin kept in the
  workspace or fetched from git by `buildl plugins fetch` and pinned in `buildl.lock`. A plugin is described
  by an `extension.toml`, and what it declares carries its name through `plan`, `doctor`, the
  approver and `graph`. A discovery target (`buildl.discover`, read back with
  `buildl.discovered`) is a cached action whose output a second declaration pass consumes.
- **The remote cache and remote execution.** A `[remote]` table in `buildl.toml` names a server that
  speaks the Remote Execution API v2 over gRPC. `build` and `test` look up a target the local cache
  cannot serve there and report a hit as `fetched`; uploads happen only when asked for. With
  `execute = true`, a target neither cache can serve is sent to the server to run and reported as
  `remote`. Calls are retried on transient errors, `--no-remote` turns the remote off and
  `--no-remote-execute` turns off remote execution only, and asking for an upload or for execution under `strategy = "bare"` is refused.
- **Watch mode.** `buildl watch [target]...` takes `build`'s flags, builds, then builds again when a
  file the build reads changes or when the build files declare a different graph.
- **The `c` plugin for C and C++.** Each source compiles to its own object, and a discovery target
  finds the headers it reads, so editing one header rebuilds only the objects that read it. It
  builds programs, static libraries, shared libraries and tests on Linux and macOS with gcc or
  clang.
- **Agent skills.** The `buildl` skill guides an agent writing and running build files, and
  `buildl-migrate` one moving an existing build to buildl. `skills/install.sh` installs them.
- **Install routes.** Prebuilt archives for macOS (Apple Silicon and Intel) and Linux (x86_64 and
  ARM64, each as a glibc build and a static musl build) are published as a GitHub Release with a
  SHA-256 checksum and a GitHub artifact attestation per archive, along with a shell installer for
  macOS and Linux that installs `buildl` into `~/.local/bin`. Every archive is smoke-tested before
  the release is published. `cargo install --locked buildl-cli` builds it from crates.io.
