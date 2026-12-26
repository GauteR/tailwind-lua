-- Loads the addon exactly as the TOC lists it, in order, so a file missing from the TOC (or listed
-- in the wrong order) fails here even though the other tests use their own file lists.
local here = arg and arg[0] or "tests/test_toc.lua"
local dir = here:match("^(.*)[/\\]") or "."
local t = dofile(dir .. "/helper.lua").new(here)
local fakes = dofile(dir .. "/fakes.lua")

local base = dir .. "/../blazon/"
local files = {}
for line in io.lines(base .. "blazon.toc") do
  line = line:gsub("\r", "")
  if line ~= "" and not line:match("^##") and not line:match("^#") then
    files[#files + 1] = line
  end
end
t.assert_eq(#files > 0, true, "TOC lists files")

fakes.install()
Blazon = nil
_G.BZ = nil
local ok, err = pcall(function()
  for _, file in ipairs(files) do dofile(base .. file) end
end)
t.assert_eq(ok, true, "all TOC files load in order" .. (ok and "" or (": " .. tostring(err))))

local BZ = Blazon
for _, name in ipairs({ "Tokens", "Parser", "Style", "Layout", "Apply" }) do
  t.assert_eq(type(BZ[name]), "table", "module " .. name .. " is loaded")
end
for _, name in ipairs({ "Box", "Text", "Button", "Panel" }) do
  t.assert_eq(type(BZ[name]), "function", "widget " .. name .. " is created")
end
t.assert_eq(getmetatable(BZ.Window).__call ~= nil, true, "Window is callable")
t.assert_eq(BZ.Config.DEMO, false, "the shipped Config has DEMO off")
t.assert_eq(BZ.Config.ENABLED, nil, "the shipped Config has no feature flag")
t.assert_eq(BZ.Demo, nil, "no demo module is created with the shipped Config")

-- Short alias: the global BZ points at the library when it is free ...
t.assert_eq(_G.BZ, _G.Blazon, "global BZ is an alias of Blazon")
t.assert_eq(_G.BZ and _G.BZ.Parser, _G.Blazon.Parser, "the alias exposes the same modules")

-- ... and an existing global BZ from another addon is never overwritten
local foreign = { owner = "someone else" }
Blazon = nil
_G.BZ = foreign
dofile(base .. "Config.lua")
t.assert_eq(_G.BZ, foreign, "an existing global BZ is left alone")
t.assert_eq(type(Blazon.Config), "table", "the library itself still loads")

t.finish()
