-- scripts/gates/core_purity.lua: buildl-core names no I/O, process, thread,
-- environment or clock API: the clippy bans resolve, nothing silences them, and the
-- crate's lint table stays plain. Run from the workspace root as:
--   airsl run --policy confined --allow-read . --allow-exec cargo \
--     --allow-env HOME --allow-env PATH scripts/gates/core_purity.lua
-- (`buildl test //:guard-core-purity` runs it in the action sandbox.)

local config = "crates/buildl-core/clippy.toml"
local manifest = "crates/buildl-core/Cargo.toml"
local tree = "crates/buildl-core"

-- Splits text into lines, with no phantom last line when it ends with a newline.
local function split(text)
  local lines = {}
  for line in (text .. "\n"):gmatch("(.-)\n") do
    lines[#lines + 1] = line
  end
  if text:sub(-1) == "\n" then
    lines[#lines] = nil
  end
  return lines
end

if not airsstack.fs.exists(config) then
  error("guard: " .. config .. " is missing — every purity ban is gone", 0)
end

local run = airsstack.proc.run({
  "cargo",
  "clippy",
  "-p",
  "buildl-core",
  "--all-targets",
  "--all-features",
  "--",
  "-D",
  "warnings",
})
print(run.stdout .. run.stderr)
if run.status ~= 0 then
  error("guard: cargo clippy -p buildl-core failed; its output is above", 0)
end

-- Any diagnostic whose span points at the config file means a ban stopped resolving.
if
  airsstack.regex.is_match("clippy\\.toml:[0-9]+", run.stdout)
  or airsstack.regex.is_match("clippy\\.toml:[0-9]+", run.stderr)
then
  error("guard: a ban in crates/buildl-core/clippy.toml no longer resolves", 0)
end

-- The config's own header comment documents allow-invalid, so comment lines are
-- skipped first; a live entry on a TOML line fails.
for _, line in ipairs(split(airsstack.fs.read(config))) do
  if not line:match("^%s*#") and line:find("allow-invalid", 1, true) ~= nil then
    error("guard: allow-invalid disables rot detection for a ban entry", 0)
  end
end

-- The lint name alone, no attribute spelling around it: allowing clippy::all or
-- clippy::style would silence the disallowed_* bans without ever naming them.
local scanned = {}
for _, rel in ipairs(airsstack.fs.walk(tree)) do
  if rel:sub(-3) == ".rs" then
    scanned[#scanned + 1] = rel
  end
end
if #scanned == 0 then
  error("guard: no .rs files under " .. tree, 0)
end
local suppressed = {}
for _, rel in ipairs(scanned) do
    local path = tree .. "/" .. rel
    local number = 0
    for _, line in ipairs(split(airsstack.fs.read(path))) do
      number = number + 1
      if airsstack.regex.is_match("clippy::(disallowed_|all\\b|style\\b)", line) then
        suppressed[#suppressed + 1] = path .. ":" .. tostring(number) .. ":" .. line
      end
    end
end
if #suppressed > 0 then
  print(table.concat(suppressed, "\n"))
  error(
    "guard: a purity ban was suppressed in source"
      .. "\n       move the call to an adapter behind a port, or delete the ban"
      .. "\n       and record the decision in book/src/ch11-06-decision-records.md",
    0
  )
end

-- The manifest's [lints] table is exactly `workspace = true`: a crate-local
-- override could allow a disallowed_* lint as effectively as a suppression.
local in_lints = false
local kept = {}
for _, line in ipairs(split(airsstack.fs.read(manifest))) do
  if line:match("^%[lints") then
    in_lints = true
  elseif in_lints and line:match("^%[") then
    break
  elseif in_lints and not line:match("^%s*$") then
    kept[#kept + 1] = line
  end
end
if table.concat(kept, "\n") ~= "workspace = true" then
  error(
    "guard: crates/buildl-core/Cargo.toml's [lints] table is not plain `workspace = true`"
      .. "\n       a crate-local lint override can allow a disallowed_* lint",
    0
  )
end
