-- scripts/gates/adapter_isolation.lua: no adapter module of buildl names another
-- module of the crate beside state and search_path; spellings the listing cannot
-- read are refused. Run from the workspace root as:
--   airsl run --policy confined --allow-read . scripts/gates/adapter_isolation.lua
-- (`buildl test //:guard-adapter-isolation` runs it in the action sandbox.)

local src = "crates/buildl/src"

-- The modules that wire adapters together, and the modules adapters may share.
local composition = { local_ports = true, workspace = true, cli = true }
local support = { state = true, search_path = true }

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

-- Lines matching pattern in the files where `wanted(rel)` holds, as grep -nE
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

-- In a mod.rs, and in a module that is one file, super is the crate root.
local function is_root_level(rel)
  return rel:find("/", 1, true) == nil or rel:match("^[^/]+/mod%.rs$") ~= nil
end
local supers = matching("super::", is_root_level)
if #supers > 0 then
  print(table.concat(supers, "\n"))
  error(
    "guard: super:: in a mod.rs or in a single-file module names the crate root"
      .. "\n       write crate::<module>::<item>, in that file's tests too",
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
      .. "\n       name a buildl-core item as buildl_core::<item>, and a module's as crate::<module>::<item>",
    0
  )
end

-- The edges, as module pairs in byte order.
local edges = {}
local seen = {}
for _, rel in ipairs(files) do
  local module = rel:match("^[^/]+"):gsub("%.rs$", "")
  if module ~= "lib" then
    for _, line in ipairs(split(read(rel))) do
      if not line:match("^%s*//") then
        for _, hit in ipairs(airsstack.regex.find_all("crate::[a-z_]+", line)) do
          local to = hit:sub(8)
          if to ~= module then
            local key = module .. " -> " .. to
            if not seen[key] then
              seen[key] = true
              edges[#edges + 1] = { from = module, to = to }
            end
          end
        end
      end
    end
  end
end

local failed = false
for _, edge in ipairs(edges) do
  if composition[edge.from] then
    -- A composition module may name any module.
  elseif support[edge.to] and not support[edge.from] then
    -- An adapter may name the shared modules.
  else
    print("guard: " .. edge.from .. " -> " .. edge.to .. ": a module of buildl names a module it may not")
    failed = true
  end
end
if failed then
  error(
    "guard: an adapter module may name state and search_path and no other module of the crate;"
      .. "\n       state and search_path name none; adapters meet only in local_ports, workspace and cli"
      .. "\n       (book/src/ch11-03-four-crates.md dependency rule 2)",
    0
  )
end
print("guard-adapter-isolation: OK (" .. tostring(#edges) .. " edges)")
