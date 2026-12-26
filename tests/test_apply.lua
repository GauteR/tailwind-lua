local here = arg and arg[0] or "tests/test_apply.lua"
local dir = here:match("^(.*)[/\\]") or "."
local t = dofile(dir .. "/helper.lua").new(here)
local fakes = dofile(dir .. "/fakes.lua")

local FILES = { "Config.lua", "Tokens.lua", "Values.lua", "Size.lua", "Parser.lua", "Style.lua", "Position.lua", "Case.lua", "Apply.lua" }

local function resolved(BZ, classes, state)
  return BZ.Style.Resolve(BZ.Parser.Parse(classes), state)
end

---------------------------------------------------------------------------
-- With BackdropTemplate
---------------------------------------------------------------------------
local env = fakes.install()
local BZ = t.load(FILES)
local A = BZ.Apply

local f = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
t.assert_eq(A.Frame(f, resolved(BZ, "w-16 h-8 bg-slate-800 border border-slate-600")), true, "Frame returns true when applied")
t.assert_eq(f.width .. "x" .. f.height, "64x32", "size applied")
t.assert_eq(f.backdrop.bgFile, "Interface\\Buttons\\WHITE8X8", "backdrop fill uses WHITE8X8")
t.assert_eq(f.backdrop.edgeSize, 1, "border width becomes edgeSize")
t.assert_eq(f.backdrop.insets.left, 1, "insets follow border width")
t.assert_eq(math.floor(f.backdropColor[1] * 255 + 0.5), 0x1e, "backdrop colour from bg-slate-800")
t.assert_eq(math.floor(f.backdropBorderColor[1] * 255 + 0.5), 0x47, "border colour from border-slate-600")

-- re-applying with the same border width does not reset the backdrop (no flicker on hover)
A.Frame(f, resolved(BZ, "w-16 h-8 bg-slate-700 border border-slate-600"))
t.assert_eq(f.backdropSets, 1, "SetBackdrop only called when the border geometry changes")
t.assert_eq(math.floor(f.backdropColor[1] * 255 + 0.5), 0x33, "colour still updates")

-- no border: no edge file
f = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
A.Frame(f, resolved(BZ, "bg-black"))
t.assert_eq(f.backdrop.edgeFile, nil, "no border means no edgeFile")
t.assert_eq(f.backdrop.edgeSize, nil, "no border means no edgeSize")

-- border without a colour falls back to the default border colour
f = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
A.Frame(f, resolved(BZ, "border"))
t.assert_eq(f.backdropBorderColor ~= nil, true, "default border colour is set")

-- no bg class: transparent fill
f = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
A.Frame(f, resolved(BZ, "border"))
t.assert_eq(f.backdropColor[4], 0, "missing bg is fully transparent")

-- text styling on frame.label
f = CreateFrame("Button", nil, UIParent, "BackdropTemplate")
f.label = f:CreateFontString()
A.Frame(f, resolved(BZ, "text-sm text-amber-400"))
t.assert_eq(f.label.font[2], 14, "text-sm sets the font size")
t.assert_eq(f.label.font[1], "Fonts\\FRIZQT__.TTF", "font path is kept")
t.assert_eq(math.floor(f.label.textColor[1] * 255 + 0.5), 0xfb, "text-amber-400 sets the text colour")

-- Text helper for bare font strings
local fs = CreateFrame("Frame"):CreateFontString()
A.Text(fs, resolved(BZ, "text-lg text-white"))
t.assert_eq(fs.font[2], 18, "Text applies the font size")
t.assert_eq(fs.textColor[1], 1, "Text applies the colour")

---------------------------------------------------------------------------
-- Without BackdropTemplate: texture fallback
---------------------------------------------------------------------------
env = fakes.install({ noBackdrop = true })
BZ = t.load(FILES)
A = BZ.Apply
f = CreateFrame("Frame", nil, UIParent)
A.Frame(f, resolved(BZ, "bg-slate-800/50"))
t.assert_eq(#f.textures, 1, "fallback creates one background texture")
t.assert_eq(f.textures[1].allPoints, true, "fallback texture fills the frame")
t.assert_eq(f.textures[1].color[4], 0.5, "fallback texture keeps the opacity")
A.Frame(f, resolved(BZ, "bg-slate-700"))
t.assert_eq(#f.textures, 1, "fallback texture is reused")

---------------------------------------------------------------------------
-- Combat guard: protected frames are deferred until combat ends
---------------------------------------------------------------------------
env = fakes.install()
BZ = t.load(FILES)
A = BZ.Apply
f = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
f.protected = true
env.inCombat = true
t.assert_eq(A.Frame(f, resolved(BZ, "w-8")), false, "protected frame in combat is deferred")
t.assert_eq(f.width, nil, "nothing applied during combat")
A.Frame(f, resolved(BZ, "w-16"))
env.inCombat = false
A.FlushPending()
t.assert_eq(f.width, 64, "latest deferred style applied after combat")

-- unprotected frames are never deferred
f = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
env.inCombat = true
t.assert_eq(A.Frame(f, resolved(BZ, "w-8")), true, "unprotected frame is applied in combat")
t.assert_eq(f.width, 32, "unprotected frame width applied in combat")

-- the flush runs on PLAYER_REGEN_ENABLED
f = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
f.protected = true
A.Frame(f, resolved(BZ, "w-4"))
local watcher
for i = 1, #env.frames do
  if env.frames[i].events.PLAYER_REGEN_ENABLED then watcher = env.frames[i] end
end
t.assert_eq(watcher ~= nil, true, "an event frame listens for PLAYER_REGEN_ENABLED")
env.inCombat = false
if watcher then watcher:Fire("OnEvent", "PLAYER_REGEN_ENABLED") end
t.assert_eq(f.width, 16, "event flushes deferred styles")

---------------------------------------------------------------------------
-- Text fields: apply, restore defaults, missing APIs, case transform
---------------------------------------------------------------------------
fakes.install()
BZ = t.load(FILES)
A = BZ.Apply
local function newFs() return CreateFrame("Frame"):CreateFontString() end
local function rgba(c) return string.format("%d,%d,%d,%g", math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5), math.floor(c[4] * 100 + 0.5) / 100) end

fs = newFs()
A.Text(fs, resolved(BZ, "text-right align-bottom"))
t.assert_eq(fs.justifyH .. "/" .. fs.justifyV, "RIGHT/BOTTOM", "text-right align-bottom")
A.Text(fs, resolved(BZ, ""))
t.assert_eq(fs.justifyH .. "/" .. fs.justifyV, "CENTER/MIDDLE", "alignment returns to the client default when the class goes away")

A.Text(fs, resolved(BZ, "truncate line-clamp-2"))
t.assert_eq(tostring(fs.wordWrap) .. "/" .. fs.maxLines, "false/2", "truncate and line-clamp-2")
A.Text(fs, resolved(BZ, ""))
t.assert_eq(tostring(fs.wordWrap) .. "/" .. fs.maxLines, "true/0", "wrapping and line count return to the defaults")

-- leading: extra line spacing = line height - font size
A.Text(fs, resolved(BZ, "text-sm leading-6"))
t.assert_eq(fs.font[2] .. "/" .. fs.spacing, "14/10", "leading-6 (24px) on 14px text")
A.Text(fs, resolved(BZ, "text-sm leading-normal"))
t.assert_eq(fs.spacing, 7, "leading-normal = 1.5 x 14 = 21, so 7 extra")
A.Text(fs, resolved(BZ, "text-sm leading-none"))
t.assert_eq(fs.spacing, 0, "leading-none never gives negative spacing")
A.Text(fs, resolved(BZ, "leading-6"))
t.assert_eq(fs.spacing, 12, "without a size class the current font size (12) is used")
A.Text(fs, resolved(BZ, ""))
t.assert_eq(fs.spacing .. "/" .. fs.font[2], "0/12", "spacing and size return to the defaults")

-- shadow
A.Text(fs, resolved(BZ, "text-shadow-md"))
t.assert_eq(fs.shadowOffset[1] .. "," .. fs.shadowOffset[2] .. " " .. rgba(fs.shadowColor), "2,-2 0,0,0,0.75", "text-shadow-md: offset and default black shadow")
A.Text(fs, resolved(BZ, "text-shadow-sm text-shadow-red-500"))
t.assert_eq(fs.shadowOffset[1] .. "," .. fs.shadowOffset[2] .. " " .. rgba(fs.shadowColor), "1,-1 239,68,68,1", "text-shadow-sm with a colour")
A.Text(fs, resolved(BZ, "text-shadow-red-500"))
t.assert_eq(fs.shadowOffset[1] .. "," .. fs.shadowOffset[2], "1,-1", "a shadow colour alone gets the small offset")
A.Text(fs, resolved(BZ, "text-shadow-none"))
t.assert_eq(fs.shadowOffset[1] .. "," .. fs.shadowOffset[2] .. " " .. rgba(fs.shadowColor), "0,0 0,0,0,0", "text-shadow-none")
A.Text(fs, resolved(BZ, "text-shadow-md"))
A.Text(fs, resolved(BZ, ""))
t.assert_eq(fs.shadowOffset[1] .. "," .. fs.shadowOffset[2] .. " " .. rgba(fs.shadowColor), "0,0 0,0,0,0", "shadow returns to the default")

-- colour and size return to the client's own values (not stuck on a hover colour)
fs = newFs()
A.Text(fs, resolved(BZ, "text-amber-400 text-lg"))
t.assert_eq(rgba(fs.textColor) .. "/" .. fs.font[2], "251,191,36,1/18", "amber, large")
A.Text(fs, resolved(BZ, ""))
t.assert_eq(rgba(fs.textColor) .. "/" .. fs.font[2], "255,209,0,1/12", "colour and size restored to the font object's values")

-- APIs the client may lack are skipped without errors
local bare = newFs()
bare.SetMaxLines, bare.SetSpacing, bare.SetJustifyV, bare.SetShadowOffset = nil, nil, nil, nil
local ok = pcall(A.Text, bare, resolved(BZ, "text-right line-clamp-2 leading-6 align-top text-shadow-md"))
t.assert_eq(ok, true, "missing text APIs do not raise")
t.assert_eq(bare.justifyH, "RIGHT", "the available fields are still applied")

-- case transform
local tf = newFs()
tf:SetText("xyz")
A.Text(tf, resolved(BZ, "uppercase"))
t.assert_eq(tf.text, "XYZ", "uppercase transforms text that was set before")
A.Text(tf, resolved(BZ, ""))
t.assert_eq(tf.text, "xyz", "and gives the original back")
A.WrapSetText(tf)
tf:SetText("abc")
t.assert_eq(tf.text, "abc", "SetText passes through with no transform")
A.Text(tf, resolved(BZ, "uppercase"))
t.assert_eq(tf.text, "ABC", "uppercase applies to existing text")
tf:SetText("def")
t.assert_eq(tf.text, "DEF", "new text is transformed")
A.Text(tf, resolved(BZ, "capitalize"))
t.assert_eq(tf.text, "Def", "capitalize")
A.Text(tf, resolved(BZ, ""))
t.assert_eq(tf.text, "def", "removing the class restores the raw text")
A.WrapSetText(tf)
tf:SetText("again")
t.assert_eq(tf.text, "again", "wrapping twice does not double wrap")

-- font files through classes: applied, restored, and a bad path does not raise
fakes.install()
BZ = t.load(FILES)
A = BZ.Apply
fs = CreateFrame("Frame"):CreateFontString()
A.Text(fs, resolved(BZ, "font-[Fonts/ARIALN.TTF] text-lg"))
t.assert_eq(fs.font[1] .. "|" .. fs.font[2], "Fonts\\ARIALN.TTF|18", "font file and size from classes")
A.Text(fs, resolved(BZ, "font-[Fonts/ARIALN.TTF]"))
t.assert_eq(fs.font[1] .. "|" .. fs.font[2], "Fonts\\ARIALN.TTF|12", "font file alone keeps the default size")
A.Text(fs, resolved(BZ, "text-sm"))
t.assert_eq(fs.font[1] .. "|" .. fs.font[2], "Fonts\\FRIZQT__.TTF|14", "size alone keeps (restores) the default font file")
A.Text(fs, resolved(BZ, ""))
t.assert_eq(fs.font[1] .. "|" .. fs.font[2], "Fonts\\FRIZQT__.TTF|12", "font returns to the defaults")
local bad = CreateFrame("Frame"):CreateFontString()
bad.failFont = true
ok = pcall(A.Text, bad, resolved(BZ, "font-[Fonts/Missing.ttf]"))
t.assert_eq(ok, true, "a font path the client rejects does not raise")
t.assert_eq(bad.font[1], "Fonts\\FRIZQT__.TTF", "and the font is unchanged")

-- positioning and layers from classes
fakes.install()
BZ = t.load(FILES)
A = BZ.Apply
local host = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
host.level = 5
local kid = CreateFrame("Frame", nil, host, "BackdropTemplate")
local function pts(f)
  local out = {}
  for i, p in ipairs(f.points) do out[i] = p[1] .. ":" .. tostring(p[4]) .. "," .. tostring(p[5]) .. (p[2] == host and "@host" or "@other") end
  return table.concat(out, " ")
end
A.Frame(kid, resolved(BZ, "absolute top-2 left-4 w-8 h-8"))
t.assert_eq(pts(kid), "TOPLEFT:16,-8@host", "absolute child is anchored to its parent")
t.assert_eq(kid.width, 32, "size still applies")
local sets = kid.anchorSets
A.Frame(kid, resolved(BZ, "absolute top-2 left-4 w-8 h-8 bg-black"))
t.assert_eq(kid.anchorSets, sets, "the same position is not re-anchored on every repaint")
A.Frame(kid, resolved(BZ, "absolute top-4 left-4 w-8 h-8"))
t.assert_eq(pts(kid), "TOPLEFT:16,-16@host", "a changed inset re-anchors (and clears the old anchor)")

A.Frame(kid, resolved(BZ, "absolute inset-0"))
t.assert_eq(pts(kid), "TOPLEFT:0,0@host BOTTOMRIGHT:0,0@host", "inset-0 anchors two corners")

local orphan = CreateFrame("Frame", nil, nil, "BackdropTemplate")
A.Frame(orphan, resolved(BZ, "absolute top-1"))
t.assert_eq(orphan.points[1][2], UIParent, "a frame without a parent is anchored to UIParent")

local plainKid = CreateFrame("Frame", nil, host, "BackdropTemplate")
A.Frame(plainKid, resolved(BZ, "top-2 w-8"))
t.assert_eq(#plainKid.points, 0, "no absolute class: position classes do nothing")

-- layers: z-N is the frame level above the parent, z-[name] the strata
A.Frame(kid, resolved(BZ, "z-10"))
t.assert_eq(kid.level, 16, "z-10 = parent level 5 + 1 + 10")
A.Frame(kid, resolved(BZ, "z-0"))
t.assert_eq(kid.level, 6, "z-0 = one above the parent")
A.Frame(kid, resolved(BZ, "-z-100"))
t.assert_eq(kid.level, 0, "the frame level never goes below 0")
A.Frame(kid, resolved(BZ, "z-[dialog]"))
t.assert_eq(kid.strata, "DIALOG", "z-[dialog] sets the strata")

-- text positioned by classes (standalone text only)
local label = host:CreateFontString()
A.Text(label, resolved(BZ, "absolute top-1 right-2"), true)
t.assert_eq(label.points[1][1] .. ":" .. label.points[1][4] .. "," .. label.points[1][5], "TOPRIGHT:-8,-4", "a font string is anchored to its frame")
local btnLabel = host:CreateFontString()
A.Text(btnLabel, resolved(BZ, "absolute top-1 right-2"))
t.assert_eq(#btnLabel.points, 0, "a button label is not positioned by the button's own classes")

-- frame behaviour from classes
fakes.install()
BZ = t.load(FILES)
A = BZ.Apply
local bf = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
A.Frame(bf, resolved(BZ, "opacity-50"))
t.assert_eq(bf.alpha, 0.5, "opacity-50 sets the alpha")
A.Frame(bf, resolved(BZ, ""))
t.assert_eq(bf.alpha, 1, "alpha returns to the default when the class goes away")

bf:Show()
A.Frame(bf, resolved(BZ, "hidden"))
t.assert_eq(bf:IsShown(), false, "hidden hides the frame")
A.Frame(bf, resolved(BZ, "w-4"))
t.assert_eq(bf:IsShown(), true, "and showing it again when the class goes away")
bf:Hide()
A.Frame(bf, resolved(BZ, "w-4"))
t.assert_eq(bf:IsShown(), false, "a frame hidden by other code is not shown by an unrelated repaint")

bf:EnableMouse(true)
A.Frame(bf, resolved(BZ, "pointer-events-none"))
t.assert_eq(bf.mouse, false, "pointer-events-none turns the mouse off")
A.Frame(bf, resolved(BZ, ""))
t.assert_eq(bf.mouse, true, "and back to the previous state")
A.Frame(bf, resolved(BZ, "pointer-events-auto"))
t.assert_eq(bf.mouse, true, "pointer-events-auto turns the mouse on")

A.Frame(bf, resolved(BZ, "overflow-hidden"))
t.assert_eq(bf.clips, true, "overflow-hidden clips children")
A.Frame(bf, resolved(BZ, ""))
t.assert_eq(bf.clips, false, "and stops when the class goes away")

-- a client without these methods is skipped quietly
local old = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
old.SetClipsChildren, old.SetAlpha = nil, nil
t.assert_eq(pcall(A.Frame, old, resolved(BZ, "overflow-hidden opacity-50 hidden")), true, "missing behaviour APIs do not raise")
t.assert_eq(old:IsShown(), false, "the available ones still apply")

-- standalone text takes opacity and hidden too
local ts = CreateFrame("Frame"):CreateFontString()
A.Text(ts, resolved(BZ, "opacity-25 hidden"), true)
t.assert_eq(ts.alpha .. "/" .. tostring(ts.shown), "0.25/false", "text: opacity and hidden")
A.Text(ts, resolved(BZ, ""), true)
t.assert_eq(ts.alpha .. "/" .. tostring(ts.shown), "1/true", "text: restored")

---------------------------------------------------------------------------
-- Percentage sizes follow the parent
---------------------------------------------------------------------------
do
  fakes.install()
  local BZ = t.load(FILES)
  local A = BZ.Apply
  local parent = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
  parent.width, parent.height = 200, 100
  local child = CreateFrame("Frame", nil, parent, "BackdropTemplate")

  A.Frame(child, resolved(BZ, "w-1/2 h-full"))
  t.assert_eq(child.width .. "x" .. child.height, "100.0x100", "percent size uses the parent size")
  t.assert_eq(#parent.hooks.OnSizeChanged, 1, "one OnSizeChanged hook on the parent")

  parent.width = 300
  parent:Fire("OnSizeChanged", 300, 100)
  t.assert_eq(child.width, 150, "child follows when the parent grows")

  local sibling = CreateFrame("Frame", nil, parent, "BackdropTemplate")
  A.Frame(sibling, resolved(BZ, "w-full"))
  A.Frame(child, resolved(BZ, "w-1/2 h-full"))
  t.assert_eq(#parent.hooks.OnSizeChanged, 1, "siblings and re-applies share one hook")
  parent.width = 100
  parent:Fire("OnSizeChanged", 100, 100)
  t.assert_eq(child.width .. "/" .. sibling.width, "50.0/100", "all percent children follow")

  -- a pixel size drops the child from the watch list
  A.Frame(child, resolved(BZ, "w-4 h-4"))
  parent.width = 400
  parent:Fire("OnSizeChanged", 400, 100)
  t.assert_eq(child.width .. "x" .. child.height, "16x16", "pixel sizes ignore the parent")
  t.assert_eq(sibling.width, 400, "the other child still follows")

  -- hover swaps pixel and percentage
  A.Frame(child, resolved(BZ, "w-4 hover:w-1/2", { hover = true }))
  t.assert_eq(child.width, 200, "hover percentage width")
  A.Frame(child, resolved(BZ, "w-4 hover:w-1/2"))
  t.assert_eq(child.width, 16, "back to pixels without hover")

  -- min/max
  A.Frame(child, resolved(BZ, "w-1/2 max-w-[50px] min-h-[30px] h-4"))
  t.assert_eq(child.width .. "x" .. child.height, "50x30", "max-w and min-h clamp")
  child.width, child.height = 10, 10
  A.Frame(child, resolved(BZ, "min-w-[40px] max-h-[5px]"))
  t.assert_eq(child.width .. "x" .. child.height, "40x5", "min/max clamp the current size without an own size")

  -- a parent without a size resolves nothing
  local empty = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
  local kid = CreateFrame("Frame", nil, empty, "BackdropTemplate")
  A.Frame(kid, resolved(BZ, "w-full h-8"))
  t.assert_eq(tostring(kid.width) .. "x" .. kid.height, "nilx32", "unsized parent: percentage ignored")

  -- flex parents: inner size when sized, nothing when auto-sized
  local flex = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
  flex.width, flex.height = 200, 100
  flex.bz = { style = { display = "flex", width = 200, padding = { top = 5, right = 10, bottom = 5, left = 10 } } }
  local item = CreateFrame("Frame", nil, flex, "BackdropTemplate")
  A.Frame(item, resolved(BZ, "w-full h-full"))
  t.assert_eq(item.width, 180, "flex parent: width is the inner width")
  t.assert_eq(item.height, nil, "flex parent without a height is auto on that axis")
  flex.bz.style.height = 100
  A.Frame(item, resolved(BZ, "w-full h-full"))
  t.assert_eq(item.width .. "x" .. item.height, "180x90", "flex parent with both sizes: inner size")

  -- percentage insets follow the parent
  local host = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
  host.width, host.height = 200, 100
  local pin = CreateFrame("Frame", nil, host, "BackdropTemplate")
  A.Frame(pin, resolved(BZ, "absolute left-1/2 top-1/4 w-4 h-4"))
  local p1 = pin.points[1]
  t.assert_eq(p1[1] .. ":" .. p1[4] .. "," .. p1[5], "TOPLEFT:100.0,-25.0", "percentage insets use the parent size")
  t.assert_eq(#host.hooks.OnSizeChanged, 1, "the parent is watched")
  host.width, host.height = 400, 100
  host:Fire("OnSizeChanged", 400, 100)
  t.assert_eq(pin.points[1][4], 200, "re-anchored when the parent resizes")
  t.assert_eq(#pin.points, 1, "one anchor, not stacked")
  A.Frame(pin, resolved(BZ, "absolute left-2 top-2 w-4 h-4"))
  host.width = 800
  host:Fire("OnSizeChanged", 800, 100)
  t.assert_eq(pin.points[1][4], 8, "pixel insets are no longer watched")

  -- translate: centring with half of the own size, redone when the own size changes
  local mid = CreateFrame("Frame", nil, host, "BackdropTemplate")
  host.width, host.height = 200, 100
  A.Frame(mid, resolved(BZ, "absolute left-1/2 top-1/2 w-10 h-4 -translate-x-1/2 -translate-y-1/2"))
  t.assert_eq(mid.points[1][4] .. "," .. mid.points[1][5], "80.0,-42.0", "translate uses the own size")
  A.Frame(mid, resolved(BZ, "absolute left-1/2 top-1/2 w-20 h-4 -translate-x-1/2 -translate-y-1/2"))
  t.assert_eq(mid.points[1][4], 60, "re-anchored when the own size changed")
  mid.width = 80
  mid:Fire("OnSizeChanged", 80, 16)
  t.assert_eq(mid.points[1][4], 60, "an own size change re-anchors")
  t.assert_eq(#mid.points, 1, "one anchor")

  -- standalone text
  local fsParent = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
  fsParent.width, fsParent.height = 120, 40
  local fs = fsParent:CreateFontString()
  A.Text(fs, resolved(BZ, "w-1/2 h-full"), true)
  t.assert_eq(fs.width .. "x" .. fs.height, "60.0x40", "text: percent size")
  fsParent.width = 200
  fsParent:Fire("OnSizeChanged", 200, 40)
  t.assert_eq(fs.width, 100, "text follows the parent")
end

t.finish()
