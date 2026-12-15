-- scripts/gates/module_edges.lua: buildl-core's module-to-module imports match
-- crates/expected-module-edges.txt; spellings the listing cannot read are refused.
-- Run from the workspace root as:
--   airsl run --policy confined --allow-read . scripts/gates/module_edges.lua
-- (`buildl test //:guard-module-edges` runs it in the action sandbox.)

local src = "crates/buildl-core/src"
local golden_path = "crates/expected-module-edges.txt"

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

-- The .rs files below src/, as paths relative to it, in byte order.
local function rs_files()
  local found = {}
  for _, rel in ipairs(airsstack.fs.walk(src)) do
    if rel:sub(-3) == ".rs" then
      found[#found + 1] = rel
    end
  end
  table.sort(found)
  return found
end

local files = rs_files()
if #files == 0 then
  error("guard: no .rs files under " .. src, 0)
end
local function read(rel)
  return airsstack.fs.read(src .. "/" .. rel)
end

-- Lines matching pattern in the files where `wanted(rel)` holds, as grep -rnE
-- would print them: path:number:line.
local function matching(pattern, wanted)
  local hits = {}
  for _, rel in ipairs(files) do
    if wanted(rel) then
      local number = 0
      for _, line in ipairs(split(read(rel))) do
        number = number + 1
        if airsstack.regex.is_match(pattern, line) then
          hits[#hits + 1] = src .. "/" .. rel .. ":" .. tostring(number) .. ":" .. line
        end
      end
    end
  end
  return hits
end

local function any(_rel)
  return true
end

-- Spellings the edge listing cannot read.
local unreadable = matching("crate::\\{|super::super", any)
if #unreadable > 0 then
  print(table.concat(unreadable, "\n"))
  error(
    "guard: the imports above cross modules in a spelling the edge listing cannot read"
      .. "\n       write each one as crate::<module>::<item>",
    0
  )
end

-- super:: in a module's mod.rs names the crate root.
local function is_mod_rs(rel)
  return rel:match("^[^/]+/mod%.rs$") ~= nil
end
local supers = matching("super::", is_mod_rs)
if #supers > 0 then
  print(table.concat(supers, "\n"))
  error(
    "guard: super:: in a module's mod.rs names the crate root"
      .. "\n       write each one as crate::<module>::<item>",
    0
  )
end

-- crate::Item names an item through the crate root, which hides its module.
-- Comment lines are skipped, as the shell's grep -v does.
local rooted = {}
for _, rel in ipairs(files) do
  local number = 0
  for _, line in ipairs(split(read(rel))) do
    number = number + 1
    if not line:match("^%s*//") and airsstack.regex.is_match("crate::[A-Z]", line) then
      rooted[#rooted + 1] = src .. "/" .. rel .. ":" .. tostring(number) .. ":" .. line
    end
  end
end
if #rooted > 0 then
  print(table.concat(rooted, "\n"))
  error(
    "guard: the lines above name an item through the crate root, which hides its module"
      .. "\n       write each one as crate::<module>::<item>",
    0
  )
end

-- The edges, one sorted block per module in byte module order: the shell's
-- `for entry` loop with `sort -u` inside.
local by_module = {}
for _, rel in ipairs(files) do
  local module = rel:match("^[^/]+"):gsub("%.rs$", "")
  if module ~= "lib" then
    local seen = by_module[module]
    if seen == nil then
      seen = {}
      by_module[module] = seen
    end
    for _, line in ipairs(split(read(rel))) do
      if not line:match("^%s*//") then
        for _, hit in ipairs(airsstack.regex.find_all("crate::[a-z_]+", line)) do
          local to = hit:sub(8)
          if to ~= module then
            seen[to] = true
          end
        end
      end
    end
  end
end
local modules = {}
for module in pairs(by_module) do
  modules[#modules + 1] = module
end
table.sort(modules)
local actual = {}
for _, module in ipairs(modules) do
  local edges = {}
  for to in pairs(by_module[module]) do
    edges[#edges + 1] = module .. " -> " .. to
  end
  table.sort(edges)
  for _, edge in ipairs(edges) do
    actual[#actual + 1] = edge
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
    "guard: buildl-core's module edges do not match "
      .. golden_path
      .. "\n       remove the import, or update the golden file if the edge is intended",
    0
  )
end
