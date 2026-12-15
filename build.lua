-- buildl builds buildl, with the release `.buildl-version` names.
-- Written by hand, not by `cargo buildl init` or `cargo buildl sync`.
local rust = buildl.use("rust")

-- The shipped binaries, release profile: dev keeps the absolute build path in debug
-- info, release holds no path, and the dist archive below packs what is built here.
rust.binary("buildl", { args = rust.package("buildl-cli"), profile = "release", version_probe = true })
rust.binary("cargo-buildl", { args = rust.package("buildl-cargo"), profile = "release", version_probe = true })
rust.test("tests", {
  args = { "--workspace", "--all-targets", "--all-features" },
  version_probe = true,
})
rust.test("doctests", {
  args = { "--workspace", "--all-features", "--doc" },
  version_probe = true,
})

-- The pin, read back on the second pass to name the dist archive.
buildl.discover("version", {
  inputs = { ".buildl-version" },
  run = { "cat", "$in" },
  stdout = true,
})

-- `rust.platform()` declares its discovery on the first pass and answers on the
-- second, so it is called unconditionally; the archive is declared only once both
-- discoveries have run.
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

-- The gate: `buildl test` is the Definition of Done. The steps below are the
-- guideline-rust pack's command set: fmt, clippy, rustdoc, tests, doctests, every
-- one warnings-as-errors, plus the four guards on clippy's back.
local cargo_env = { HOME = "unkeyed", PATH = "unkeyed" }
local cargo_files = { "Cargo.toml", "Cargo.lock", "rust-toolchain.toml" }
local member_manifests = buildl.sources("crates/*/Cargo.toml")
local rs_files = buildl.sources("crates/**/*.rs")

-- `clippy` and `doc` compile and read what the plugin's targets read: every file
-- cargo sees. The walk also meets target/ and .git/, which are left out as the
-- plugin leaves them.
local function cargo_inputs()
  local kept = {}
  for _, file in ipairs(buildl.sources("**/*")) do
    if file:sub(1, 7) ~= "target/" and file:sub(1, 5) ~= ".git/" then
      kept[#kept + 1] = file
    end
  end
  return kept
end
local all_inputs = cargo_inputs()

buildl.test("fmt-check", {
  inputs = { cargo_files, member_manifests, rs_files },
  run = { "cargo", "fmt", "--all", "--", "--check" },
  env = cargo_env,
})

buildl.test("clippy", {
  inputs = all_inputs,
  run = { "cargo", "clippy", "--workspace", "--all-targets", "--all-features", "--", "-D", "warnings" },
  env = cargo_env,
})

-- RUSTDOCFLAGS is inlined so the gate fails closed: as keyed env, an unset ambient
-- variable would silently turn this step into a report. It is still keyed — it sits
-- in the `run` string.
buildl.test("doc", {
  inputs = all_inputs,
  run = { "sh", "-c", "RUSTDOCFLAGS='-D warnings' exec cargo doc --workspace --all-features --no-deps" },
  env = cargo_env,
})

-- The four guards as Lua gates under scripts/gates/, run with `airsl run` under the
-- confined policy. The two gates that run cargo take every input: `cargo tree` and
-- `cargo clippy` refuse a workspace whose member targets are missing, so manifests
-- alone fail; the read-only gates take their trees, their goldens and their scripts.
local gates = "scripts/gates/"
local read_grants = { "airsl", "run", "--policy", "confined", "--allow-read", "." }
local cargo_grants = {
  "airsl",
  "run",
  "--policy",
  "confined",
  "--allow-read",
  ".",
  "--allow-exec",
  "cargo",
  "--allow-env",
  "HOME",
  "--allow-env",
  "PATH",
}

local function gate_run(grants, script)
  local run = {}
  for _, item in ipairs(grants) do
    run[#run + 1] = item
  end
  run[#run + 1] = gates .. script
  return run
end

buildl.test("guard-crate-edges", {
  inputs = all_inputs,
  run = gate_run(cargo_grants, "crate_edges.lua"),
  env = cargo_env,
})

buildl.test("guard-module-edges", {
  inputs = { buildl.sources("crates/buildl-core/src/**/*.rs"), "crates/expected-module-edges.txt", gates .. "module_edges.lua" },
  run = gate_run(read_grants, "module_edges.lua"),
})

buildl.test("guard-adapter-isolation", {
  inputs = { buildl.sources("crates/buildl/src/**/*.rs"), gates .. "adapter_isolation.lua" },
  run = gate_run(read_grants, "adapter_isolation.lua"),
})

buildl.test("guard-core-purity", {
  inputs = all_inputs,
  run = gate_run(cargo_grants, "core_purity.lua"),
  env = cargo_env,
})
