local here = arg and arg[0] or "tests/test_presets.lua"
local dir = here:match("^(.*)[/\\]") or "."
local t = dofile(dir .. "/helper.lua").new(here)
local fakes = dofile(dir .. "/fakes.lua")

local FILES = { "Config.lua", "Tokens.lua", "Values.lua", "Parser.lua", "Style.lua", "Layout.lua", "Position.lua", "Case.lua", "Contrast.lua", "Round.lua", "Apply.lua", "Widgets.lua", "Presets.lua" }
local function r(c) return math.floor(c * 255 + 0.5) end

fakes.install()
local BZ = t.load(FILES)

local win = BZ.Window({ name = "BZTestWindow", title = "Planner", width = 300, height = 200 })
t.assert_eq(win.name, "BZTestWindow", "window uses the given global name")
t.assert_eq(win.width .. "x" .. win.height, "300x200", "window size from opts")
t.assert_eq(win:IsShown(), false, "window starts hidden")
t.assert_eq(win.strata, "HIGH", "window is on the HIGH strata")
t.assert_eq(r(win.backdropColor[1]), 0x0f, "default window fill is slate-900")
t.assert_eq(win.backdrop.edgeSize, 1, "default window has a 1px border")
t.assert_eq(win.titleText:GetText(), "Planner", "title text is set")

-- Escape closes the window: registered once, by name
local count = 0
for _, n in ipairs(UISpecialFrames) do if n == "BZTestWindow" then count = count + 1 end end
t.assert_eq(count, 1, "window is registered in UISpecialFrames once")

-- title can change
win:SetWindowTitle("Other")
t.assert_eq(win.titleText:GetText(), "Other", "SetWindowTitle updates the title")
win:SetWindowTitle(nil)
t.assert_eq(win.titleText:GetText(), "", "SetWindowTitle(nil) clears the title")

-- drag to move
t.assert_eq(type(win.scripts.OnDragStart), "function", "window can be dragged")
t.assert_eq(win.mouse, true, "window captures the mouse so dragging works")

-- close button hides the window; its hover is red
win:Show()
t.assert_eq(win:IsShown(), true, "window shows")
win.closeButton:Fire("OnClick")
t.assert_eq(win:IsShown(), false, "close button hides the window")
win.closeButton:Fire("OnEnter")
t.assert_eq(r(win.closeButton.backdropColor[1]), 0xdc, "close button turns red on hover")
win.closeButton:Fire("OnLeave")
t.assert_eq(win.closeButton.backdropColor[4], 0, "close button is transparent when idle")

-- content frame sits below the title bar
t.assert_eq(win.content ~= nil, true, "window has a content frame")
local p = win.content.points
t.assert_eq(p[1][1] .. ":" .. p[1][4] .. "," .. p[1][5], "TOPLEFT:0,-26", "content starts below the title bar")
t.assert_eq(p[2][1], "BOTTOMRIGHT", "content fills the rest of the window")
t.assert_eq(BZ.Window.TITLE_HEIGHT, 26, "title height constant")

-- no name: no Escape registration, no crash
local before = #UISpecialFrames
local anon = BZ.Window({ title = "Anon" })
t.assert_eq(#UISpecialFrames, before, "unnamed window is not registered for Escape")
t.assert_eq(anon.width .. "x" .. anon.height, "640x460", "default window size")

-- custom classes replace the default look
local custom = BZ.Window({ name = "TWCustom", classes = "bg-black border-0" })
t.assert_eq(r(custom.backdropColor[1]), 0, "custom classes change the fill")

-- Panel: a flat box with the default panel look
local panel = BZ.Panel(UIParent, "w-10 h-10")
t.assert_eq(r(panel.backdropColor[1]), 0x0f, "Panel has the slate-900 fill")
t.assert_eq(panel.width, 40, "Panel takes extra classes")
local override = BZ.Panel(UIParent, "bg-black")
t.assert_eq(r(override.backdropColor[1]), 0, "later classes override the panel defaults")

t.finish()
