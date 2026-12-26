local here = arg and arg[0] or "tests/test_demo.lua"
local dir = here:match("^(.*)[/\\]") or "."
local t = dofile(dir .. "/helper.lua").new(here)
local fakes = dofile(dir .. "/fakes.lua")

local FILES = { "Config.lua", "Tokens.lua", "Values.lua", "Parser.lua", "Style.lua", "Layout.lua", "Position.lua", "Case.lua", "Contrast.lua", "Round.lua", "Apply.lua", "Widgets.lua", "Presets.lua", "Demo.lua" }

-- DEMO = false (default): nothing registered
fakes.install()
local BZ = t.load(FILES)
t.assert_eq(BZ.Config.DEMO, false, "DEMO is off by default")
t.assert_eq(SlashCmdList.BZDEMO, nil, "no slash command when DEMO is off")

-- DEMO = true: slash command toggles a window that Escape can close
local env = fakes.install()
Blazon = nil
dofile(dir .. "/../blazon/Config.lua")
Blazon.Config.DEMO = true
for i = 2, #FILES do dofile(dir .. "/../blazon/" .. FILES[i]) end
t.assert_eq(type(SlashCmdList.BZDEMO), "function", "slash handler registered when DEMO is on")
t.assert_eq(SLASH_BZDEMO1, "/bzdemo", "slash command is /bzdemo")

local before = #UISpecialFrames
SlashCmdList.BZDEMO("")
t.assert_eq(#UISpecialFrames, before + 1, "demo window registered for Escape")
local win = Blazon.Demo.frame
t.assert_eq(win ~= nil and win:IsShown(), true, "first call shows the window")
SlashCmdList.BZDEMO("")
t.assert_eq(win:IsShown(), false, "second call hides it")
SlashCmdList.BZDEMO("")
t.assert_eq(#UISpecialFrames, before + 1, "window is built only once")

-- Kitchen sink: tabs switch pages, /bzdemo <page> opens a page
local Demo = Blazon.Demo
t.assert_eq(Demo.current, 1, "the first page is selected")
t.assert_eq(Demo.frame.content ~= nil, true, "window has content")
local pagesCount = 0
for i = 1, 20 do
  local ok = Demo.Select(i)
  if ok then pagesCount = pagesCount + 1 end
end
t.assert_eq(pagesCount, 6, "six pages")
t.assert_eq(Demo.Select(99), false, "an unknown page index is refused")
t.assert_eq(Demo.Select("text"), true, "pages can be selected by name")
t.assert_eq(Demo.current, 4, "text is page 4")
SlashCmdList.BZDEMO("position")
t.assert_eq(Demo.current, 5, "/bzdemo position opens that page")
t.assert_eq(Demo.frame:IsShown(), true, "and shows the window")
SlashCmdList.BZDEMO("")
t.assert_eq(Demo.frame:IsShown(), false, "no argument toggles")
SlashCmdList.BZDEMO("")

-- Every sample on every page stays inside the page. Pages clip their children (overflow-hidden),
-- so a sample that is too big or too low would be cut off in the client without any error.
local D = Blazon.Demo
local BOTTOM_ROOM = 12 -- samples keep some air above the bottom edge
SlashCmdList.BZDEMO("") -- builds the window
t.assert_eq(D.PAGE_HEIGHT > 0, true, "the page has a height")
for i, page in ipairs(D.pages) do
  t.assert_eq(page.frame:DoesClipChildren(), true, page.name .. " page clips its children")
  local function check(child, w, h)
    local pt = child.points[1]
    if not (pt and pt[1] == "TOPLEFT") then return end
    local right, bottom = pt[4] + w, -pt[5] + h
    if bottom > D.PAGE_HEIGHT - BOTTOM_ROOM or (w > 0 and right > D.PAGE_WIDTH) then
      t.assert_eq(false, true, string.format("%s page: a sample ends at %gx%g, outside the %gx%g page", page.name, right, bottom, D.PAGE_WIDTH, D.PAGE_HEIGHT))
    end
  end
  for _, f in ipairs(env.frames) do
    if f.parent == page.frame then check(f, f:GetWidth(), f:GetHeight()) end
  end
  for _, fs in ipairs(env.fontStrings) do
    if fs.parent == page.frame then check(fs, 0, (fs.height and fs.height > 0) and fs.height or fs.font[2]) end
  end
end
t.assert_eq(true, true, "all demo samples fit their page")

-- Complementary colour (hue + 180 degrees)
local function hex(c) return string.format("%02x%02x%02x", math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5)) end
t.assert_eq(hex(Demo.Complement({ 1, 0, 0 })), "00ffff", "red <-> cyan")
t.assert_eq(hex(Demo.Complement({ 0, 0, 1 })), "ffff00", "blue <-> yellow")
t.assert_eq(hex(Demo.Complement({ 1, 1, 1 })), "ffffff", "white is its own complement")
t.assert_eq(hex(Demo.Complement({ 0.5, 0.5, 0.5 })), "808080", "grey is its own complement")
t.assert_eq(hex(Demo.Complement(Demo.Complement({ 59 / 255, 130 / 255, 246 / 255 }))), "3b82f6", "the complement of the complement is the colour")

t.finish()
