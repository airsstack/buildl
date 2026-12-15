-- scripts/gates/crate_edges.lua: every member's direct dependencies match
-- crates/expected-edges.txt. Runs `cargo tree` once per member and compares.
-- Run from the workspace root as:
--   airsl run --policy confined --allow-read . --allow-exec cargo \
--     --allow-env HOME --allow-env PATH scripts/gates/crate_edges.lua
-- (`buildl test //:guard-crate-edges` runs it in the action sandbox.)

local members = { "buildl-core", "buildl-lua", "buildl", "buildl-cli", "buildl-cargo" }
local golden_path = "crates/expected-edges.txt"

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

local actual = {}
for _, member in ipairs(members) do
  actual[#actual + 1] = "# " .. member
  local run = airsstack.proc.run({
    "cargo",
    "tree",
    "--color",
    "never",
    "-p",
    member,
    "--depth",
    "1",
    "--edges",
    "normal,dev",
    "--prefix",
    "none",
    "--format",
    "{lib}",
  })
  if run.status ~= 0 then
    print(run.stderr)
    error("guard: cargo tree -p " .. member .. " exited " .. tostring(run.status), 0)
  end
  local first = true
  for _, line in ipairs(split(run.stdout)) do
    if first then
      first = false -- tail -n +2: drop the "<member> v<version>" header
    else
      actual[#actual + 1] = line
    end
  end
end

local expected = split(airsstack.fs.read(golden_path))
local differs_at = nil
for i = 1, math.max(#expected, #actual) do
  if expected[i] ~= actual[i] then
    differs_at = i
    break
  end
end
if differs_at ~= nil then
  print("first difference at line " .. tostring(differs_at) .. ":")
  print("  expected: " .. tostring(expected[differs_at]))
  print("  actual:   " .. tostring(actual[differs_at]))
  error(
    "guard: crate edges do not match "
      .. golden_path
      .. "\n       fix the manifest, or update the golden file if the change is intended",
    0
  )
end
