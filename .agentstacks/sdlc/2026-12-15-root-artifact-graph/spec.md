---
status: done
created: 2026-12-15
built-on: 396eca2
---

# Spec: a dist archive with deps and discovery at the root

Probes ran on 2026-12-15 on macOS (arm64) with the released `buildl 0.3.1` binary:
a scratch workspace proved `discover` + `cat $in` + `stdout`, second-pass naming,
`alias` to a computed label, and `tar -czf $out -C out <deps>` packing on that
release, and `buildl plugins fetch` in this repository proved the pinned
`plugin-rust-v0.2.1` carries `rust.platform()`.

## 1. `build.lua`

The four calls stay, with the binaries at `profile = "release"`: dev keeps the
absolute build path in debug info, release holds no path, and the archive packs the
binaries buildl built. Then:

```lua
buildl.discover("version", {
  inputs = { ".buildl-version" },
  run = { "cat", "$in" },
  stdout = true,
})

local version = buildl.discovered(":version")
local platform = rust.platform()
if version ~= nil and platform ~= nil then
  local dist = "buildl-" .. version:match("%S+") .. "-" .. platform .. ".tar.gz"
  buildl.target(dist, {
    deps = { ":buildl", ":cargo-buildl" },
    run = { "sh", "-c", "tar -czf $out -C out buildl cargo-buildl" },
  })
  buildl.alias("dist", ":" .. dist)
end
```

- First pass declares 10 (four targets, four probes, two discoveries); the second
  adds the archive and the alias. `rust.platform()` is called unconditionally so its
  discovery is declared on the first pass.
- `version:match("%S+")` trims the file's trailing newline.
- `tar -C out` packs the dep outputs without the `out/` prefix; the archive holds
  exactly `buildl` and `cargo-buildl`.
- The archive is a packaging demo, not a reproducible artifact: tar and gzip headers
  differ between runs (and BSD tar is not GNU tar), so no `verify` step covers it.

## 2. `buildl.toml` and `.buildlignore`

- Ceiling `proc.run` gains `cat` (the version discovery) and `tar` (the archive).
- `.buildlignore` gains `!/.buildl-version`, beside the other un-ignored root files:
  an ignored file is refused as an input. Each cargo target then has 530 inputs, and
  a pin bump dirties them, which the CI key already assumes.

## 3. Counts

`buildl build` covers nine targets: two binaries, the archive, two discoveries, and
all four `<name>.version` probes (plain targets, so `build` runs the tests' probes
too). A pass that changes nothing ends `4 built, 3 cached`; `buildl test` ends
`tests: 9 passed (9 cached)` since the gate chain. `buildl plan` after a full build
reads `4 to run, 3 conditional, 0 clean`. Correction, from CI's first red run on
PR #39: cached discoveries are counted in neither line — the first version of this
section said `5 cached` and `2 clean`.

## 4. CI and docs

- `self-build` expects the new build line, and a new step extracts the one
  `out/buildl-*.tar.gz` and runs `--version` from both binaries it holds.
- `book/src/ch11-07-testing-layers.md`: the table (release profile), the ignore block
  (`!/.buildl-version`, 530 inputs), the probe counts, a "The dist archive" section,
  and the Mermaid second-pass line. `README.md` gains one line naming `out/`'s content.

## 5. Proof

- `buildl check` → `ok: 10 declarations in 1 build file` (observed).
- `buildl build //:version //:rust.platform`, then `buildl graph` names the archive
  `buildl-0.3.1-macos.tar.gz` and the `//:dist` alias, and `buildl plan` reads
  `7 to run, 0 conditional, 0 clean` with the binaries unbuilt (observed).
- Full proof is CI: cold `buildl build` + `buildl test`, the second-pass lines, and
  the archive smoke test, on Linux and macOS. No full local build: two release cargo
  builds would take this laptop for minutes.
