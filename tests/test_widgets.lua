local here = arg and arg[0] or "tests/test_widgets.lua"
local dir = here:match("^(.*)[/\\]") or "."
local t = dofile(dir .. "/helper.lua").new(here)
local fakes = dofile(dir .. "/fakes.lua")

local FILES = { "Config.lua", "Tokens.lua", "Values.lua", "Parser.lua", "Style.lua", "Layout.lua", "Position.lua", "Case.lua", "Contrast.lua", "Apply.lua", "Widgets.lua" }
local function r(c) return math.floor(c * 255 + 0.5) end

---------------------------------------------------------------------------
-- Box
---------------------------------------------------------------------------
local env = fakes.install()
local BZ = t.load(FILES)

local box = BZ.Box(UIParent, "w-16 h-8 bg-slate-800 border border-slate-600")
t.assert_eq(box.width .. "x" .. box.height, "64x32", "Box applies size")
t.assert_eq(r(box.backdropColor[1]), 0x1e, "Box applies bg")
t.assert_eq(box.mouse, nil, "Box without state variants does not capture the mouse")

local named = BZ.Box(UIParent, "p-1", { name = "BZTestBox" })
t.assert_eq(named.name, "BZTestBox", "Box passes the frame name")

-- hover variant
local hbox = BZ.Box(UIParent, "bg-slate-800 hover:bg-slate-700")
t.assert_eq(hbox.mouse, true, "Box with hover: enables the mouse")
hbox:Fire("OnEnter")
t.assert_eq(r(hbox.backdropColor[1]), 0x33, "hover colour on enter")
hbox:Fire("OnLeave")
t.assert_eq(r(hbox.backdropColor[1]), 0x1e, "base colour on leave")

-- SetClasses swaps styles, and hooks are not duplicated
box = BZ.Box(UIParent, "bg-slate-800")
box:SetClasses("bg-slate-700 hover:bg-slate-600")
t.assert_eq(r(box.backdropColor[1]), 0x33, "SetClasses re-applies")
box:SetClasses("bg-slate-700 hover:bg-slate-500")
t.assert_eq(#box.hooks.OnEnter, 1, "hover hooks are installed once")
box:Fire("OnEnter")
t.assert_eq(r(box.backdropColor[1]), 0x64, "latest hover class wins after SetClasses")

---------------------------------------------------------------------------
-- Text
---------------------------------------------------------------------------
local parentFrame = CreateFrame("Frame")
local fs = BZ.Text(parentFrame, "text-lg text-amber-400", "Hello")
t.assert_eq(fs:GetText(), "Hello", "Text sets the string")
t.assert_eq(fs.font[2], 18, "Text applies size")
t.assert_eq(r(fs.textColor[1]), 0xfb, "Text applies colour")

---------------------------------------------------------------------------
-- Button
---------------------------------------------------------------------------
local clicks = 0
local btn = BZ.Button(UIParent, "w-24 h-6 bg-slate-800 text-white hover:bg-slate-700 active:bg-slate-600 disabled:bg-slate-900 disabled:text-slate-500", { text = "OK" })
btn:SetScript("OnClick", function() clicks = clicks + 1 end)
t.assert_eq(btn:GetText(), "OK", "Button shows its text")
t.assert_eq(r(btn.backdropColor[1]), 0x1e, "Button base colour")

btn:Fire("OnEnter")
t.assert_eq(r(btn.backdropColor[1]), 0x33, "Button hover colour")
btn:Fire("OnMouseDown")
t.assert_eq(r(btn.backdropColor[1]), 0x47, "Button pressed uses active:")
btn:Fire("OnMouseUp")
t.assert_eq(r(btn.backdropColor[1]), 0x33, "Button back to hover after release")
btn:Fire("OnLeave")
t.assert_eq(r(btn.backdropColor[1]), 0x1e, "Button back to base after leave")

btn:Disable()
t.assert_eq(btn.enabled, false, "Disable still disables the real button")
t.assert_eq(r(btn.backdropColor[1]), 0x0f, "Disabled colour")
t.assert_eq(r(btn.label.textColor[1]), 0x64, "Disabled text colour")
btn:Fire("OnEnter")
t.assert_eq(r(btn.backdropColor[1]), 0x0f, "Disabled beats hover")
btn:Enable()
t.assert_eq(btn.enabled, true, "Enable re-enables the real button")
t.assert_eq(r(btn.backdropColor[1]), 0x33, "Enabled and hovered again")

btn:SetEnabled(false)
t.assert_eq(btn.enabled, false, "SetEnabled(false) disables")
btn:SetEnabled(true)
t.assert_eq(btn.enabled, true, "SetEnabled(true) enables")

-- LockHighlight marks a current/selected state through active:
btn:Fire("OnLeave")
btn:LockHighlight()
t.assert_eq(r(btn.backdropColor[1]), 0x47, "LockHighlight applies active:")
btn:Fire("OnMouseDown")
btn:Fire("OnMouseUp")
t.assert_eq(r(btn.backdropColor[1]), 0x47, "release does not clear a locked highlight")
btn:UnlockHighlight()
t.assert_eq(r(btn.backdropColor[1]), 0x1e, "UnlockHighlight clears active:")

btn:SetText("Cancel")
t.assert_eq(btn:GetText(), "Cancel", "SetText updates the label")

-- unknown classes do not break widgets
local ok = pcall(BZ.Box, UIParent, "banana p-2")
t.assert_eq(ok, true, "unknown classes do not raise")


---------------------------------------------------------------------------
-- Flex containers: Add, auto-fit, relayout
---------------------------------------------------------------------------
local function pt(frame)
  local p = frame.points[#frame.points]
  return p and (p[1] .. ":" .. tostring(p[4]) .. "," .. tostring(p[5])) or "none"
end

local row = BZ.Box(UIParent, "flex gap-2 p-1")
local c1 = BZ.Box(row, "w-8 h-4")
local c2 = BZ.Box(row, "w-4 h-6")
row:Add(c1)
row:Add(c2)
t.assert_eq(pt(c1), "TOPLEFT:4,-4", "first child sits at the padding offset")
t.assert_eq(pt(c2), "TOPLEFT:44,-4", "second child follows after width and gap")
t.assert_eq(#c1.points, 1, "child is re-anchored, not anchored twice")
t.assert_eq(row.width .. "x" .. row.height, "64x32", "container fits its content when it has no size classes")

-- explicit size is kept
local fixed = BZ.Box(UIParent, "flex w-32 h-16 justify-end")
local f1 = BZ.Box(fixed, "w-8 h-4")
fixed:Add(f1)
t.assert_eq(fixed.width .. "x" .. fixed.height, "128x64", "explicit size is not overwritten")
t.assert_eq(pt(f1), "TOPLEFT:96,0", "justify-end places the child at the right edge")

-- stretch sizes the children on the cross axis
local stretch = BZ.Box(UIParent, "flex items-stretch h-10")
local s1 = BZ.Box(stretch, "w-8 h-4")
stretch:Add(s1)
t.assert_eq(s1.height, 40, "items-stretch sets the child height")
t.assert_eq(s1.width, 32, "items-stretch keeps the child width")

-- non-flex boxes do not position children
local plain = BZ.Box(UIParent, "w-32 h-16 p-2")
local p1 = BZ.Box(plain, "w-8 h-4")
plain:Add(p1)
t.assert_eq(#p1.points, 0, "a box without flex does not anchor its children")

-- relayout follows SetClasses and state variants
local dyn = BZ.Box(UIParent, "flex gap-1 hover:gap-4")
local d1 = BZ.Box(dyn, "w-8 h-4")
local d2 = BZ.Box(dyn, "w-8 h-4")
dyn:Add(d1)
dyn:Add(d2)
t.assert_eq(pt(d2), "TOPLEFT:36,0", "base gap-1")
dyn:Fire("OnEnter")
t.assert_eq(pt(d2), "TOPLEFT:48,0", "hover:gap-4 re-lays out")
dyn:Fire("OnLeave")
t.assert_eq(pt(d2), "TOPLEFT:36,0", "back to the base gap on leave")
dyn:SetClasses("flex flex-col gap-2")
t.assert_eq(pt(d2), "TOPLEFT:0,-24", "SetClasses re-lays out (column, gap-2)")

-- text children are measured through their string size
local label = BZ.Box(UIParent, "flex gap-2")
local fsA = label:CreateFontString()
fsA.stringWidth, fsA.stringHeight = 30, 10
local boxB = BZ.Box(label, "w-4 h-4")
label:Add(fsA)
label:Add(boxB)
t.assert_eq(pt(boxB), "TOPLEFT:38,0", "a font string child is measured with GetStringWidth")

-- Relayout can be called after children change size
boxB:SetWidth(100)
label:Relayout()
t.assert_eq(label.width, 138, "Relayout re-measures: 30 + 8 gap + 100")

---------------------------------------------------------------------------
-- Case transform through Text and Button
---------------------------------------------------------------------------
local up = BZ.Text(CreateFrame("Frame"), "uppercase", "hello")
t.assert_eq(up:GetText(), "HELLO", "Text applies uppercase to its initial string")
up:SetText("abc")
t.assert_eq(up:GetText(), "ABC", "Text applies uppercase to later strings")

local cb = BZ.Button(UIParent, "uppercase hover:lowercase", { text = "ok" })
t.assert_eq(cb:GetText(), "OK", "Button label is uppercased")
cb:SetText("cancel")
t.assert_eq(cb:GetText(), "CANCEL", "SetText is transformed")
cb:Fire("OnEnter")
t.assert_eq(cb:GetText(), "cancel", "hover:lowercase changes the label on hover")
cb:Fire("OnLeave")
t.assert_eq(cb:GetText(), "CANCEL", "and back on leave")

-- a hover text colour does not stick after the mouse leaves
local hc = BZ.Button(UIParent, "hover:text-amber-400", { text = "x" })
local before = hc.label.textColor[1] .. "," .. hc.label.textColor[2]
hc:Fire("OnEnter")
t.assert_eq(r(hc.label.textColor[1]), 0xfb, "hover text colour applies")
hc:Fire("OnLeave")
t.assert_eq(hc.label.textColor[1] .. "," .. hc.label.textColor[2], before, "text colour returns to the font object's colour on leave")

-- Text can be sized and restyled with classes only
local sized = BZ.Text(CreateFrame("Frame"), "w-24 h-8 text-center align-middle text-sm", "x")
t.assert_eq(sized.width .. "x" .. sized.height, "96x32", "Text takes w-* and h-* classes")
t.assert_eq(sized.justifyH .. "/" .. sized.justifyV, "CENTER/MIDDLE", "alignment classes apply to Text")
sized:SetClasses("w-12 text-right")
t.assert_eq(sized.width .. "x" .. sized.height, "48x0", "SetClasses re-styles Text; a dropped size class returns to auto (0)")
t.assert_eq(sized.justifyH, "RIGHT", "SetClasses changes alignment")

-- a button's own size classes do not resize its label
local sb = BZ.Button(UIParent, "w-24 h-6", { text = "x" })
t.assert_eq(sb.label.width, nil, "Button size classes are not copied to the label")


-- margins on children of a flex container
local mrow = BZ.Box(UIParent, "flex")
local m1 = BZ.Box(mrow, "w-8 h-4 mr-2")
local m2 = BZ.Box(mrow, "w-4 h-6 ml-1 mt-2")
mrow:Add(m1)
mrow:Add(m2)
t.assert_eq(pt(m1), "TOPLEFT:0,0", "first child without a left margin stays at the edge")
t.assert_eq(pt(m2), "TOPLEFT:44,-8", "second child follows width, right margin, left margin and its top margin")
t.assert_eq(mrow.width .. "x" .. mrow.height, "60x32", "the container fits the outer sizes")
local arow = BZ.Box(UIParent, "flex w-32")
local a1 = BZ.Box(arow, "w-8 h-4 ml-auto")
arow:Add(a1)
t.assert_eq(a1.points[#a1.points][4] == 96, true, "ml-auto pushes the child to the end of the container") -- numeric: 96 may be a float
-- margins on text
local mtext = BZ.Box(UIParent, "flex")
local mt1 = BZ.Text(mtext, "w-8 h-4 ml-2", "x")
mtext:Add(mt1)
t.assert_eq(pt(mt1), "TOPLEFT:8,0", "text children respect margins too")

-- space-x skips hidden and absolute children
local sp = BZ.Box(UIParent, "flex space-x-2")
local sp1 = BZ.Box(sp, "w-8 h-4")
local sp2 = BZ.Box(sp, "w-8 h-4 hidden")
local sp3 = BZ.Box(sp, "absolute w-8 h-4")
local sp4 = BZ.Box(sp, "w-4 h-4")
for _, c in ipairs({ sp1, sp2, sp3, sp4 }) do sp:Add(c) end
t.assert_eq(pt(sp4), "TOPLEFT:40,0", "the space is added once: hidden and absolute children are not in the flow")
t.assert_eq(sp.width, 56, "and the container fits only the children in the flow")

-- absolute children are out of the flex flow
local flow = BZ.Box(UIParent, "flex gap-2")
local inFlow = BZ.Box(flow, "w-8 h-4")
local floating = BZ.Box(flow, "absolute top-1 left-1 w-20 h-20")
flow:Add(inFlow)
flow:Add(floating)
t.assert_eq(flow.width .. "x" .. flow.height, "32x16", "the container fits only the children that are in the flow")
t.assert_eq(floating.points[1][1] .. ":" .. floating.points[1][4] .. "," .. floating.points[1][5], "TOPLEFT:4,-4", "the absolute child positions itself")
t.assert_eq(#floating.points, 1, "and is not re-anchored by the flex layout")

-- hidden children are out of the flex flow (display: none)
local hflow = BZ.Box(UIParent, "flex gap-2")
local shown = BZ.Box(hflow, "w-8 h-4")
local gone = BZ.Box(hflow, "hidden w-8 h-4")
hflow:Add(shown)
hflow:Add(gone)
t.assert_eq(hflow.width, 32, "a hidden child takes no space")
t.assert_eq(gone:IsShown(), false, "and is hidden")

-- flex-1 / grow / shrink on children of a flex container
local grow = BZ.Box(UIParent, "flex w-32 gap-2")
local gText = grow:CreateFontString()
gText.stringWidth, gText.stringHeight = 30, 10
local gFill = BZ.Box(grow, "flex-1 h-4")
grow:Add(gText)
grow:Add(gFill)
t.assert_eq(gFill.width, 90, "flex-1 takes what the fixed child and the gap leave (128 - 30 - 8)")
t.assert_eq(pt(gFill), "TOPLEFT:38,0", "and sits after the text and the gap")
grow:SetClasses("flex w-16 gap-2")
t.assert_eq(gFill.width, 26, "a smaller container shrinks it again: the size it was given is not read back as its content")
grow:SetClasses("flex w-32 gap-2")
t.assert_eq(gFill.width, 90, "and a larger one grows it again")

-- a child with no width class is never squeezed below its content
local floorRow = BZ.Box(UIParent, "flex w-8")
local fText = BZ.Text(floorRow, "flex-1", "abcdef")
fText.stringWidth, fText.stringHeight = 50, 10
floorRow:Add(fText)
t.assert_eq(fText.width, nil, "flex-1 text keeps its string width when the container is too small")

-- a child with a width class may shrink
local shrinkRow = BZ.Box(UIParent, "flex w-5")
local sk1 = BZ.Box(shrinkRow, "w-8 h-4 shrink")
local sk2 = BZ.Box(shrinkRow, "w-8 h-4 shrink")
shrinkRow:Add(sk1)
shrinkRow:Add(sk2)
t.assert_eq(string.format("%g,%g", sk1.width, sk2.width), "10,10", "two w-8 children with shrink share a w-5 container")

-- flex-wrap on a Box: lines break at the container width, and SetClasses re-wraps
local wrap = BZ.Box(UIParent, "flex flex-wrap w-10 gap-1")
local w1, w2, w3 = BZ.Box(wrap, "w-4 h-4"), BZ.Box(wrap, "w-4 h-4"), BZ.Box(wrap, "w-4 h-4")
wrap:Add(w1)
wrap:Add(w2)
wrap:Add(w3)
t.assert_eq(pt(w2), "TOPLEFT:20,0", "the second child fits next to the first (16 + 4 + 16 of 40)")
t.assert_eq(pt(w3), "TOPLEFT:0,-20", "the third wraps onto a new line, 4px gap-y below")
t.assert_eq(wrap.width .. "x" .. wrap.height, "40x36", "the box keeps its width and fits the two lines")
wrap:SetClasses("flex flex-wrap w-20 gap-1")
t.assert_eq(pt(w3), "TOPLEFT:40,0", "a wider box (80) puts all three on one line")
t.assert_eq(wrap.width .. "x" .. wrap.height, "80x16", "and the height follows")

---------------------------------------------------------------------------
-- Contrast warnings (Config.STRICT only)
---------------------------------------------------------------------------
local cLines = {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, msg) cLines[#cLines + 1] = msg end }

BZ.Button(UIParent, "bg-white text-[#777777]", { text = "x" })
t.assert_eq(#cLines, 0, "STRICT off: no contrast report")
BZ.Config.STRICT = true
BZ.Button(UIParent, "bg-white text-[#777777]", { text = "x" })
t.assert_eq(#cLines, 1, "STRICT on: low contrast is reported")
t.assert_eq(cLines[1]:find("contrast", 1, true) ~= nil and cLines[1]:find("bg-white text-[#777777]", 1, true) ~= nil, true, "the report names the ratio and the classes")
BZ.Button(UIParent, "bg-white text-[#777777]", { text = "y" })
t.assert_eq(#cLines, 1, "the same classes are reported once")
BZ.Button(UIParent, "bg-white text-black", { text = "z" })
t.assert_eq(#cLines, 1, "good contrast is not reported")
local cb2 = BZ.Button(UIParent, "bg-white text-black hover:bg-black", { text = "z" })
t.assert_eq(#cLines, 1, "the base state is fine")
cb2:Fire("OnEnter")
t.assert_eq(#cLines, 2, "a state that ends in low contrast is reported when it is reached")
cb2:Fire("OnLeave")
cb2:Fire("OnEnter")
t.assert_eq(#cLines, 2, "and only once")
BZ.Config.STRICT = false
DEFAULT_CHAT_FRAME = nil

t.finish()
