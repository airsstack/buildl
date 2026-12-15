# buildl

**A sandboxed, deterministic build system whose build files are written in Lua and evaluated on
the [airsl](https://github.com/airsstack/airsl) embedded runtime.**

Build files only declare targets: what each reads, what it makes, which command makes it. The
`buildl` program, written in Rust, then works out what is out of date, runs those commands in
parallel, each in a sandbox, and caches what they produce. The rule underneath is airsl's:
**nothing is ambient**. A build cannot run a program, read a file or see an environment variable
unless it was declared and the workspace allowed it. buildl is pre-release.

- **Build files are safe to read:** evaluating them grants them nothing.
- **Rebuilds you can explain:** `buildl plan` tells you what would rebuild, and why.
- **Authority you can see:** what a build may touch is checked against a limit before anything runs.

## A taste

`build.lua`, from [`examples/python`](examples/python):

```lua
local b = buildl

local app = b.sources("app/*.py")

-- zipapp packs the app directory into one runnable archive, out/app.pyz.
b.target("app.pyz", {
  inputs = { app },
  run = { "python3", "-m", "zipapp", "app", "-o", "$out" },
})

b.test("unit", {
  inputs = { app, b.sources("tests/*.py") },
  run = { "python3", "-m", "unittest", "discover", "-s", "tests" },
})
```

Its `buildl.toml` sets the workspace's
[ceiling](https://airsstack.github.io/buildl/ch04-02-the-ceiling.html): here, `python3` is the
one program any build may run.

## Install

buildl runs on Linux and macOS.

```sh
curl -LsSf https://airsstack.github.io/buildl/install.sh | sh                  # prebuilt, latest release
cargo install --locked buildl-cli                                              # from crates.io
cargo install --git https://github.com/airsstack/buildl buildl-cli --locked   # from GitHub
cargo install --path crates/buildl-cli --locked --force                       # from a checkout
```

The first line installs a prebuilt `buildl` into `~/.local/bin`. The others build it with Cargo.

Then `buildl build`, `buildl test` and `buildl plan` in that example.

A Cargo project starts with `cargo install --locked buildl-cargo && cargo buildl init`: it writes the
`buildl.toml`, `build.lua` and `.gitignore` for the [`rust` plugin](plugins/rust/README.md), and
`cargo buildl sync` keeps the build file in line with `Cargo.toml`. See [cargo
buildl](https://airsstack.github.io/buildl/ch08-06-cargo-buildl.html).

To have an AI agent write and migrate build files, install buildl, airsl (a program already on your
`PATH` is skipped) and the `buildl` and `buildl-migrate` skills in one go. `install.sh` installs the
prebuilt `buildl` and `airsl`, so it needs no Rust unless you run it from a clone or with a `--ref`
other than `main`; `--dir P` copies the skills into `P` for another
agent instead:

```sh
curl -fsSLO https://raw.githubusercontent.com/airsstack/buildl/main/skills/install.sh
sh install.sh --claude
```

### Integrate with an AI agent

Paste this into any coding agent working in your project:

```text
I want to integrate this project with buildl: https://github.com/airsstack/buildl. Explore the repo first to learn how it works, then set up the build here: install buildl if it is missing, write the build.lua and buildl.toml that fit this project, and run buildl check and buildl plan. Show me the plan and ask before widening anything in buildl.toml; if this project already has a build, prove the new one matches it before I switch.
```

## Learn more

**[The buildl Book](https://airsstack.github.io/buildl/)** is the full guide.

| | |
|---|---|
| Start | [Getting started](https://airsstack.github.io/buildl/ch01-00-getting-started.html) · [Build files](https://airsstack.github.io/buildl/ch03-00-build-files.html) |
| Concepts | [Permission](https://airsstack.github.io/buildl/ch04-00-asking-permission.html) · [Caching](https://airsstack.github.io/buildl/ch05-00-caching.html) · [Sandbox](https://airsstack.github.io/buildl/ch06-00-sandbox.html) |
| Features | [Plugins](https://airsstack.github.io/buildl/ch08-00-plugins.html) · [Remote cache and execution](https://airsstack.github.io/buildl/ch09-00-remote.html) · [Watch mode](https://airsstack.github.io/buildl/ch10-00-watch.html) |
| Reference | [Command line](https://airsstack.github.io/buildl/appendix-01-cli.html) · [Exit codes](https://airsstack.github.io/buildl/appendix-04-exit-codes.html) · [Under the hood](https://airsstack.github.io/buildl/ch11-00-under-the-hood.html) |
| AI agents | [With an AI agent](https://airsstack.github.io/buildl/ch01-04-with-an-ai-agent.html) |
| Examples | [`examples/`](examples/): working workspaces for Go, Rust and Python; the Rust one uses the [`rust` plugin](plugins/rust/README.md), as [`plugins/c`](plugins/c/README.md) serves C and C++ |

## Building this repository

buildl builds and tests this repository with the release `.buildl-version` names:

```sh
curl -LsSf https://airsstack.github.io/buildl/install.sh | BUILDL_VERSION="$(cat .buildl-version)" sh
export PATH="$HOME/.local/bin:$PATH"   # the installer changes PATH only for new shells
cargo install --locked airsl-cli       # the gate's Lua checks run under `airsl run`
buildl plugins fetch
buildl build
buildl test
```

`out/` then holds the two release binaries and `buildl-<version>-<platform>.tar.gz`
packing them. `buildl test` is the gate, locally and in CI. See [buildl builds
buildl](https://airsstack.github.io/buildl/ch11-07-testing-layers.html#buildl-builds-buildl).

## Development

Everything else is a plain command. There is no task runner; the repository had one
(`cargo-make`), and `build.lua` plus this table replaced it.

| Task | Command |
|---|---|
| gate, one crate | the five gate commands with `-p <crate>` instead of `--workspace` |
| rewrite formatting | `cargo fmt --all` |
| apply clippy's fixes | `cargo clippy --workspace --all-targets --all-features --fix --allow-dirty` |
| supply chain | `cargo deny check -D unused-wrapper` |
| examples | `sh examples/check-all.sh` |
| plugins' Lua tests | `sh plugins/check.sh` |
| skills | `sh skills/check.sh` |
| marketplace, by hand | `claude plugin validate --strict .` |
| regenerate REAPI code | `cargo run --locked --manifest-path tools/reapi-codegen/Cargo.toml` |
| publish dry-run | `cargo publish --dry-run --workspace` |
| install from a checkout | `cargo install --path crates/buildl-cli --locked --force` |
| serve the book | `mdbook serve book --open` (needs mdBook 0.4.52 and mdbook-mermaid 0.16.2) |
| build the book | `mdbook build book` (same versions; keep in step with CI and `pages.yml`) |

## Crates

| Crate | Holds |
|---|---|
| `buildl-core` | domain data, ports and the pure logic of every phase: no I/O, no Lua |
| `buildl-lua` | build-file evaluation on airsl |
| `buildl` | the remaining adapters and the composition root: the complete framework |
| `buildl-cli` | the `buildl` binary |
| `buildl-cargo` | the `cargo-buildl` binary, run as `cargo buildl` |

## License

Apache-2.0. buildl is part of the [airsstack](https://github.com/airsstack) ecosystem.
