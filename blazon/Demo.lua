-- Development aid and kitchen sink: /bzdemo toggles a window that shows what the library can do.
-- Every page is built with the library itself, and each sample shows the classes it uses.
-- Only registered when Config.DEMO is true (default false). UI text is ASCII only, except one
-- Norwegian word that exercises the case transforms.
--
--   /bzdemo            toggle the window
--   /bzdemo text       open it on a page (colours, buttons, layout, text, position, contrast, flex)
Blazon = Blazon or {}
local BZ = Blazon

local cfg = BZ.Config
if not (cfg and cfg.DEMO and BZ.Window) then return end

local Demo = {}
BZ.Demo = Demo

local WIDTH, HEIGHT = 680, 620
local PAGE_TOP = 34
local COL2 = 330

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
local function put(parent, x, y, classes)
  return BZ.Box(parent, string.format("absolute left-[%dpx] top-[%dpx] %s", x, y, classes))
end

local function say(parent, x, y, classes, text)
  return BZ.Text(parent, string.format("absolute left-[%dpx] top-[%dpx] %s", x, y, classes), text)
end

-- A heading, with a thin line above it (it groups the heading with the samples below it). The lines are drawn once the page is built (addRules),
-- because their width depends on whether another heading shares the row.
local heads = {}
local function head(page, x, y, text)
  heads[page] = heads[page] or {}
  table.insert(heads[page], { x = x, y = y })
  return say(page, x, y, "text-xs text-amber-400", text)
end

-- Full width, but one column wide when a heading sits beside it in the other column.
local function addRules(page)
  local list = heads[page] or {}
  local rightAt = {}
  for _, h in ipairs(list) do
    if h.x >= COL2 then rightAt[h.y] = true end
  end
  for _, h in ipairs(list) do
    local right = (h.x >= COL2) and (WIDTH - 12) or (rightAt[h.y] and (COL2 - 12) or (WIDTH - 12))
    put(page, h.x, h.y - 4, string.format("w-[%dpx] h-px bg-slate-700", right - h.x))
  end
end
local function cap(page, x, y, text) return say(page, x, y, "text-xs text-slate-400", text) end

-- Text that fills its parent and centres itself in it.
local function centred(box, classes, text)
  return BZ.Text(box, "absolute inset-0 text-center align-middle " .. classes, text)
end

local BUTTON = "w-24 h-8 bg-slate-700 border border-slate-500 text-white "
  .. "hover:bg-slate-600 active:bg-slate-500 disabled:bg-slate-900 disabled:text-slate-500"
local TAB = "w-[80px] h-[22px] bg-slate-800 border border-slate-600 text-white text-xs "
  .. "hover:bg-slate-700 active:bg-slate-500"
local CHIP = "w-8 h-5 bg-blue-500"

local function button(parent, text)
  return BZ.Button(parent, BUTTON, { text = text })
end

-- Complementary colour: the same saturation and lightness with the hue turned 180 degrees.
-- Takes and returns {r, g, b} in 0..1. Greys are their own complement.
function Demo.Complement(c)
  local r, g, b = c[1], c[2], c[3]
  local max, min = math.max(r, g, b), math.min(r, g, b)
  local l = (max + min) / 2
  if max == min then return { r, g, b } end
  local d = max - min
  local sat = l > 0.5 and d / (2 - max - min) or d / (max + min)
  local h
  if max == r then h = (g - b) / d + (g < b and 6 or 0)
  elseif max == g then h = (b - r) / d + 2
  else h = (r - g) / d + 4 end
  h = (h / 6 + 0.5) % 1
  local function hue(p, q, t)
    t = t % 1
    if t < 1 / 6 then return p + (q - p) * 6 * t end
    if t < 1 / 2 then return q end
    if t < 2 / 3 then return p + (q - p) * (2 / 3 - t) * 6 end
    return p
  end
  local q = l < 0.5 and l * (1 + sat) or l + sat - l * sat
  local p = 2 * l - q
  return { hue(p, q, h + 1 / 3), hue(p, q, h), hue(p, q, h - 1 / 3) }
end

---------------------------------------------------------------------------
-- Pages
---------------------------------------------------------------------------
local pages = {}

-- Every family of the palette, 50 to 950. Click a swatch for its details on the right.
pages[1] = { name = "Colours", build = function(page)
  local families = { "slate", "gray", "zinc", "neutral", "stone", "red", "orange", "amber", "yellow", "lime", "green",
    "emerald", "teal", "cyan", "sky", "blue", "indigo", "violet", "purple", "fuchsia", "pink", "rose" }
  local shades = { "50", "100", "200", "300", "400", "500", "600", "700", "800", "900", "950" }

  -- details on the right
  local title = say(page, COL2, 8, "text-sm text-amber-400", "")
  local strip, labels = {}, {}
  for i = 1, 5 do
    strip[i] = put(page, COL2 + (i - 1) * 50, 28, "w-[46px] h-[46px]")
    labels[i] = say(page, COL2 + (i - 1) * 50, 78, "w-[46px] h-[12px] text-xs text-slate-400 text-center", "")
  end
  local classesLine = cap(page, COL2, 96, "")
  head(page, COL2, 120, "Opacity: 100, 75, 50, 25 percent over white")
  -- the boxes are children of the white strip, so they are drawn above it and the strip shows through
  local strip2 = put(page, COL2, 136, "w-[250px] h-[40px] bg-white")
  local alphas, alphaBoxes = { 100, 75, 50, 25 }, {}
  for i = 1, #alphas do
    alphaBoxes[i] = BZ.Box(strip2, "absolute w-[54px] h-[30px]")
  end
  head(page, COL2, 192, "Arbitrary values for the same colour")
  -- the same colour written as arbitrary values: hex, and rgba with an alpha
  local arbHex = put(page, COL2, 208, "w-[120px] h-[28px]")
  local arbRgba = put(page, COL2 + 130, 208, "w-[120px] h-[28px]")
  local arbHexCap = cap(page, COL2, 240, "")
  local arbRgbaCap = cap(page, COL2 + 130, 240, "")
  head(page, COL2, 264, "Complementary colour")
  local compSelected = put(page, COL2, 280, "w-[120px] h-[28px]")
  local compOpposite = put(page, COL2 + 130, 280, "w-[120px] h-[28px]")
  local compSelectedCap = cap(page, COL2, 312, "")
  local compOppositeCap = cap(page, COL2 + 130, 312, "")
  cap(page, COL2, 380, "Tailwind v3 palette: 22 families, 50 to 950.")

  local buttons = {}
  local current
  local function hex(name)
    local c = BZ.Tokens.Color(name)
    return string.format("#%02x%02x%02x", math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5))
  end
  local function select(family, index)
    if current then current:UnlockHighlight() end
    current = buttons[family .. index]
    current:LockHighlight()
    local name = family .. "-" .. shades[index]
    title:SetText(name .. "   " .. hex(name))
    -- two shades before and two after the selected one; nothing past the ends of the scale
    for i = 1, 5 do
      local at = index + i - 3
      local pos = string.format("absolute left-[%dpx] top-[28px] w-[46px] h-[46px] ", COL2 + (i - 1) * 50)
      if shades[at] then
        strip[i]:SetClasses(pos .. "bg-" .. family .. "-" .. shades[at] .. (i == 3 and " border-2 border-white" or ""))
        labels[i]:SetText(shades[at])
      else
        strip[i]:SetClasses(pos .. "bg-transparent")
        labels[i]:SetText("")
      end
    end
    local c = BZ.Tokens.Color(name)
    local r, g, b = math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5)
    local hexValue = hex(name)
    local rgba = string.format("rgba(%d,%d,%d,0.5)", r, g, b)
    arbHex:SetClasses(string.format("absolute left-[%dpx] top-[208px] w-[120px] h-[28px] border border-slate-400 bg-[%s]", COL2, hexValue))
    arbRgba:SetClasses(string.format("absolute left-[%dpx] top-[208px] w-[120px] h-[28px] border border-slate-400 bg-[%s]", COL2 + 130, rgba))
    arbHexCap:SetText("bg-[" .. hexValue .. "]")
    arbRgbaCap:SetText("bg-[" .. rgba .. "]")
    local opposite = Demo.Complement(c)
    local oppositeHex = string.format("#%02x%02x%02x", math.floor(opposite[1] * 255 + 0.5),
      math.floor(opposite[2] * 255 + 0.5), math.floor(opposite[3] * 255 + 0.5))
    compSelected:SetClasses(string.format("absolute left-[%dpx] top-[280px] w-[120px] h-[28px] border border-slate-400 bg-%s", COL2, name))
    compOpposite:SetClasses(string.format("absolute left-[%dpx] top-[280px] w-[120px] h-[28px] border border-slate-400 bg-[%s]", COL2 + 130, oppositeHex))
    compSelectedCap:SetText("bg-" .. name)
    compOppositeCap:SetText("bg-[" .. oppositeHex .. "]")
    classesLine:SetText("bg-" .. name .. "   text-" .. name .. "   border-" .. name)
    for i, a in ipairs(alphas) do
      alphaBoxes[i]:SetClasses(string.format("absolute left-[%dpx] top-[5px] w-[54px] h-[30px] bg-%s/%d",
        5 + (i - 1) * 61, name, a))
    end
  end

  local column = put(page, 12, 8, "flex flex-col gap-px")
  for _, family in ipairs(families) do
    local row = BZ.Box(column, "flex gap-px items-center")
    row:Add(BZ.Text(row, "w-[64px] h-[14px] text-xs text-slate-400 align-middle", family))
    for index, shade in ipairs(shades) do
      local swatch = BZ.Button(row, "w-[14px] h-[14px] border border-transparent hover:border-slate-400 active:border-white bg-"
        .. family .. "-" .. shade, { text = "" })
      swatch:SetScript("OnClick", function() select(family, index) end)
      buttons[family .. index] = swatch
      row:Add(swatch)
    end
    column:Add(row)
  end
  select("blue", 6)
end }

pages[2] = { name = "Buttons", build = function(page)
  head(page, 12, 8, "Buttons: hover, press, selected, disabled")
  local row = put(page, 12, 24, "flex gap-2")
  row:Add(button(row, "Normal"))
  local selected = button(row, "Selected")
  selected:LockHighlight()
  row:Add(selected)
  local off = button(row, "Disabled")
  off:Disable()
  row:Add(off)
  local counter = button(row, "Clicked 0")
  local clicks = 0
  counter:SetScript("OnClick", function()
    clicks = clicks + 1
    counter:SetText("Clicked " .. clicks)
  end)
  row:Add(counter)

  head(page, 12, 68, "State variants on any box")
  local a = put(page, 12, 84, "w-[130px] h-[40px] bg-slate-800 border border-slate-600 hover:border-amber-400")
  centred(a, "text-xs text-white", "hover:border")
  local b = put(page, 152, 84, "w-[130px] h-[40px] bg-blue-600 hover:bg-blue-500 active:bg-blue-800")
  centred(b, "text-xs text-white", "hover and press")
  local c = put(page, 292, 84, "w-[130px] h-[40px] bg-slate-800 border border-slate-600 pointer-events-none hover:bg-red-500")
  centred(c, "text-xs text-white", "pointer-events-none")

  head(page, 12, 136, "Border widths and arbitrary values")
  for i, w in ipairs({ "border-0", "border", "border-2", "border-4" }) do
    put(page, 12 + (i - 1) * 70, 152, "w-[60px] h-[34px] bg-slate-800 border-blue-400 " .. w)
  end
  put(page, 300, 152, "w-[120px] h-[2rem] bg-[#1e3a8a] border-[3px] border-[#fbbf24]")
  cap(page, 12, 190, "border-0   border   border-2   border-4")
  cap(page, 300, 190, "w-[120px] h-[2rem] border-[3px]")

  head(page, 12, 212, "Opacity of the whole box")
  for i, o in ipairs({ 100, 75, 50, 25 }) do
    put(page, 12 + (i - 1) * 70, 228, string.format("w-[60px] h-[30px] bg-green-500 opacity-%d", o))
  end
  cap(page, 12, 262, "opacity-100   opacity-75   opacity-50   opacity-25")

  head(page, 12, 284, "Show and hide with a class")
  local sample = put(page, 12, 300, "w-[100px] h-[28px] bg-red-500")
  local isHidden = false
  local toggle = button(page, "hidden")
  toggle:SetPoint("TOPLEFT", page, "TOPLEFT", 130, -296)
  toggle:SetScript("OnClick", function()
    isHidden = not isHidden
    sample:SetClasses("absolute left-[12px] top-[300px] w-[100px] h-[28px] bg-red-500" .. (isHidden and " hidden" or ""))
  end)
end }

pages[3] = { name = "Layout", build = function(page)
  head(page, 12, 8, "justify-start, center, end, between")
  local function justify(x, y, mode)
    local box = put(page, x, y, "w-[260px] h-[30px] bg-slate-800 border border-slate-600 flex gap-1 p-1 items-center justify-" .. mode)
    for _ = 1, 3 do box:Add(BZ.Box(box, CHIP)) end
    cap(page, x, y + 32, "flex gap-1 p-1 justify-" .. mode)
  end
  justify(12, 24, "start")
  justify(COL2, 24, "center")
  justify(12, 76, "end")
  justify(COL2, 76, "between")

  head(page, 12, 128, "items-start, center, end, stretch")
  local function items(x, y, mode)
    local box = put(page, x, y, "w-[260px] h-[48px] bg-slate-800 border border-slate-600 flex gap-1 p-1 items-" .. mode)
    box:Add(BZ.Box(box, "w-6 h-3 bg-amber-500"))
    box:Add(BZ.Box(box, "w-6 h-6 bg-amber-500"))
    box:Add(BZ.Box(box, "w-6 h-9 bg-amber-500"))
    cap(page, x, y + 50, "items-" .. mode)
  end
  items(12, 144, "start")
  items(COL2, 144, "center")
  items(12, 212, "end")
  items(COL2, 212, "stretch")

  head(page, 12, 282, "flex-col, and hover:gap-4 (hover the row)")
  local col = put(page, 12, 298, "flex flex-col gap-1 p-1 bg-slate-800 border border-slate-600")
  for _, w in ipairs({ 40, 80, 120 }) do col:Add(BZ.Box(col, string.format("w-[%dpx] h-4 bg-green-500", w))) end
  local hover = put(page, COL2, 298, "flex gap-1 hover:gap-4 p-1 bg-slate-800 border border-slate-600")
  for _ = 1, 4 do hover:Add(BZ.Box(hover, "w-8 h-5 bg-violet-500")) end
  cap(page, 12, 368, "flex-col gap-1 p-1 (fits its content)")
  cap(page, COL2, 368, "flex gap-1 hover:gap-4")

  head(page, 12, 392, "margins: mx-2 / -ml-2 (overlap) and ml-auto")
  local margins = put(page, 12, 408, "flex p-1 bg-slate-800 border border-slate-600")
  margins:Add(BZ.Box(margins, "w-8 h-5 mx-2 bg-green-500"))
  margins:Add(BZ.Box(margins, "w-8 h-5 -ml-2 bg-amber-500"))
  local pushed = put(page, COL2, 408, "flex w-[260px] p-1 bg-slate-800 border border-slate-600")
  pushed:Add(BZ.Box(pushed, "w-8 h-5 bg-violet-500"))
  pushed:Add(BZ.Box(pushed, "w-8 h-5 ml-auto bg-violet-500"))
  cap(page, 12, 440, "mx-2, then -ml-2 pulls the second one back")
  cap(page, COL2, 440, "the second box has ml-auto")

  head(page, 12, 460, "space-x-3 and space-y-2")
  local spaceX = put(page, 12, 476, "flex space-x-3 p-1 bg-slate-800 border border-slate-600")
  for _ = 1, 3 do spaceX:Add(BZ.Box(spaceX, "w-8 h-5 bg-green-500")) end
  local spaceY = put(page, COL2, 476, "flex flex-col space-y-2 p-1 bg-slate-800 border border-slate-600")
  for _ = 1, 3 do spaceY:Add(BZ.Box(spaceY, "w-8 h-2 bg-green-500")) end
  cap(page, 12, 532, "flex space-x-3 p-1 (no gap class)")
  cap(page, COL2, 532, "flex flex-col space-y-2 p-1")
end }

pages[4] = { name = "Text", build = function(page)
  head(page, 12, 8, "Sizes")
  local sizes = put(page, 12, 22, "flex gap-3 items-end")
  for _, s in ipairs({ "xs", "sm", "base", "lg", "xl", "2xl", "3xl" }) do
    sizes:Add(BZ.Text(sizes, "text-white text-" .. s, "Aa " .. s))
  end

  head(page, 12, 62, "Colours")
  local colours = put(page, 12, 76, "flex gap-3")
  for _, c in ipairs({ "text-red-400", "text-amber-400", "text-green-400", "text-sky-400", "text-violet-400", "text-[#ff8800]" }) do
    colours:Add(BZ.Text(colours, "text-sm " .. c, (c:gsub("^text%-", ""))))
  end

  head(page, 12, 100, "Horizontal: text-left, text-center, text-right")
  for i, m in ipairs({ "left", "center", "right" }) do
    local bar = put(page, 12 + (i - 1) * 184, 114, "w-[170px] h-[22px] bg-slate-800")
    BZ.Text(bar, "absolute inset-x-[4px] inset-y-0 align-middle text-xs text-white text-" .. m, "text-" .. m)
  end

  head(page, 12, 144, "Vertical: align-top, align-middle, align-bottom")
  for i, m in ipairs({ "top", "middle", "bottom" }) do
    local box = put(page, 12 + (i - 1) * 184, 158, "w-[170px] h-[44px] bg-slate-800")
    BZ.Text(box, "absolute inset-1 text-xs text-white align-" .. m, "align-" .. m)
  end

  head(page, 12, 210, "Case: uppercase, lowercase, capitalize")
  local case = put(page, 12, 224, "flex gap-4")
  case:Add(BZ.Text(case, "text-sm text-white uppercase", "Blåbærsyltetøy"))
  case:Add(BZ.Text(case, "text-sm text-white lowercase", "BLÅBÆRSYLTETØY"))
  case:Add(BZ.Text(case, "text-sm text-white capitalize", "blåbær og syltetøy"))

  head(page, 12, 250, "Shadow: text-shadow-sm, md, lg, none")
  local bar = put(page, 12, 264, "flex gap-6 p-[7px] w-[538px] h-[30px] bg-slate-400")
  for _, s in ipairs({ "sm", "md", "lg", "none" }) do
    bar:Add(BZ.Text(bar, "text-white text-shadow-" .. s, "shadow-" .. s))
  end

  head(page, 12, 302, "Wrapping: leading-relaxed, line-clamp-2, truncate")
  local long = "The quick brown fox jumps over the lazy dog, again and again, until the line runs out."
  say(page, 12, 316, "w-[170px] h-[64px] text-xs text-slate-200 leading-relaxed", long)
  say(page, 196, 316, "w-[170px] h-[32px] text-xs text-slate-200 line-clamp-2", long)
  say(page, 380, 316, "w-[170px] h-[16px] text-xs text-slate-200 truncate", long)

end }

pages[5] = { name = "Position", build = function(page)
  head(page, 12, 8, "absolute, inset and m-auto")
  local stage = put(page, 12, 24, "w-[260px] h-[170px] bg-slate-800 border border-slate-600")
  BZ.Box(stage, "absolute top-1 left-1 w-8 h-8 bg-red-500")
  BZ.Box(stage, "absolute top-1 right-1 w-8 h-8 bg-amber-500")
  BZ.Box(stage, "absolute bottom-1 left-1 w-8 h-8 bg-green-500")
  BZ.Box(stage, "absolute bottom-1 right-1 w-8 h-8 bg-blue-500")
  BZ.Box(stage, "absolute inset-x-[44px] top-1 h-3 bg-slate-500")
  local mid = BZ.Box(stage, "absolute inset-0 m-auto w-[80px] h-[28px] bg-violet-500")
  centred(mid, "text-xs text-white", "m-auto")
  cap(page, 12, 198, "top-1 left-1, right-1, bottom-1")
  cap(page, 12, 212, "inset-x-[44px], inset-0 m-auto")

  head(page, COL2, 8, "Layers: z-0, z-10, z-20")
  local layers = put(page, COL2, 24, "w-[260px] h-[170px] bg-slate-800 border border-slate-600")
  -- created in the opposite order of their z, so only z decides what is on top
  local top = BZ.Box(layers, "absolute left-[68px] top-[68px] w-[110px] h-[70px] bg-green-600 border border-green-400 z-20")
  centred(top, "text-xs text-white", "z-20")
  local middle = BZ.Box(layers, "absolute left-[40px] top-[40px] w-[110px] h-[70px] bg-amber-600 border border-amber-400 z-10")
  centred(middle, "text-xs text-white", "z-10")
  local back = BZ.Box(layers, "absolute left-[12px] top-[12px] w-[110px] h-[70px] bg-red-600 border border-red-400 z-0")
  centred(back, "text-xs text-white", "z-0")
  cap(page, COL2, 198, "z-20 is created first, z-0 last")
  cap(page, COL2, 212, "only the z class sets the order")

  head(page, 12, 236, "Negative offsets")
  local badgeHost = put(page, 12, 254, "w-[260px] h-[60px] bg-slate-800 border border-slate-600")
  local badge = BZ.Box(badgeHost, "absolute -top-[6px] -right-[6px] w-4 h-4 bg-red-500 border border-red-300")
  centred(badge, "text-xs text-white", "!")
  cap(page, 12, 318, "-top-[6px] -right-[6px]")

  head(page, COL2, 236, "overflow-hidden clips children")
  local clip = put(page, COL2, 254, "w-[260px] h-[60px] bg-slate-800 border border-slate-600 overflow-hidden")
  BZ.Box(clip, "absolute -top-[6px] -right-[6px] w-[40px] h-[40px] bg-red-500")
  BZ.Box(clip, "absolute left-[10px] top-[30px] w-[200px] h-[60px] bg-blue-500")
  cap(page, COL2, 318, "the same overflow, cut at the edge")

  head(page, 12, 340, "Margins add to the inset")
  local shifted = put(page, 12, 358, "w-[260px] h-[60px] bg-slate-800 border border-slate-600")
  BZ.Box(shifted, "absolute top-1 left-1 w-8 h-8 bg-slate-500")
  local moved = BZ.Box(shifted, "absolute top-1 left-[60px] ml-4 mt-2 w-8 h-8 bg-green-500")
  centred(moved, "text-xs text-white", "ml-4")
  BZ.Box(shifted, "absolute top-1 left-[140px] -ml-2 w-8 h-8 bg-amber-500")
  cap(page, 12, 422, "top-1 left-1 | left-[60px] ml-4 mt-2 | -ml-2")

  head(page, COL2, 340, "inset-0 m-2 pulls a stretched box in")
  local inset = put(page, COL2, 358, "w-[260px] h-[60px] bg-slate-800 border border-slate-600")
  BZ.Box(inset, "absolute inset-0 m-2 bg-violet-500")
  cap(page, COL2, 422, "absolute inset-0 m-2")
end }

pages[6] = { name = "Contrast", build = function(page)
  head(page, 12, 8, "WCAG AA: 4.5:1, or 3:1 from 24px (STRICT mode warns in chat)")
  local samples = {
    "bg-white text-black",
    "bg-slate-900 text-slate-400",
    "bg-slate-900 text-slate-600",
    "bg-white text-[#777777]",
    "bg-white text-[#777777] text-3xl",
    "bg-amber-400 text-white",
    "bg-blue-600 text-white",
  }
  for i, classes in ipairs(samples) do
    local y = 26 + (i - 1) * 46
    local box = put(page, 12, y, "w-[260px] h-[38px] " .. classes)
    centred(box, classes, "Sample text")
    local verdict = BZ.Contrast.Check(BZ.Parser.Parse(classes).base)
    cap(page, COL2, y + 4, classes)
    if verdict then
      say(page, COL2, y + 20, "text-xs " .. (verdict.ok and "text-green-400" or "text-red-400"),
        string.format("%.2f:1 %s (needs %.1f)", verdict.ratio, verdict.ok and "pass" or "FAIL", verdict.required))
    end
  end
end }

---------------------------------------------------------------------------
-- Window
---------------------------------------------------------------------------
function Demo.Select(index)
  if type(index) == "string" then
    local wanted = index:lower()
    index = nil
    for i, p in ipairs(pages) do
      if p.name:lower() == wanted then index = i end
    end
  end
  if not (index and pages[index]) then return false end
  for i, p in ipairs(pages) do
    local on = i == index
    p.frame:SetClasses(p.base .. (on and "" or " hidden"))
    if on then p.tab:LockHighlight() else p.tab:UnlockHighlight() end
  end
  Demo.current = index
  return true
end

pages[7] = { name = "Flex", build = function(page)
  head(page, 12, 8, "flex-1: fills what the others leave")
  local fill = put(page, 12, 24, "flex gap-2 w-[420px] p-1 bg-slate-800 border border-slate-600")
  fill:Add(BZ.Box(fill, "w-8 h-5 bg-violet-500"))
  fill:Add(BZ.Box(fill, "flex-1 h-5 bg-green-500"))
  fill:Add(BZ.Box(fill, "w-8 h-5 bg-violet-500"))
  cap(page, 12, 58, "flex gap-2 w-[420px] p-1: w-8, flex-1, w-8")

  head(page, 12, 80, "grow: shares the free space by factor")
  local factors = put(page, 12, 96, "flex gap-2 w-[420px] p-1 bg-slate-800 border border-slate-600")
  factors:Add(BZ.Box(factors, "w-8 h-5 grow bg-green-500"))
  factors:Add(BZ.Box(factors, "w-8 h-5 grow-2 bg-amber-500"))
  factors:Add(BZ.Box(factors, "w-8 h-5 bg-violet-500"))
  cap(page, 12, 130, "grow (1), grow-2 (twice the share), none")

  head(page, 12, 152, "shrink: gives up space when there is too little")
  local squeeze = put(page, 12, 168, "flex gap-2 w-[200px] p-1 bg-slate-800 border border-slate-600")
  squeeze:Add(BZ.Box(squeeze, "w-16 h-5 shrink bg-green-500"))
  squeeze:Add(BZ.Box(squeeze, "w-16 h-5 shrink bg-amber-500"))
  squeeze:Add(BZ.Box(squeeze, "w-16 h-5 shrink-0 bg-violet-500"))
  cap(page, 12, 202, "three w-16 boxes in w-[200px]: the last one has shrink-0")

  head(page, 12, 224, "flex-1 text keeps its natural width as a minimum")
  local text = put(page, 12, 240, "flex gap-2 w-[420px] p-1 bg-slate-800 border border-slate-600 items-center")
  text:Add(BZ.Text(text, "flex-1 text-white", "Fills the row"))
  text:Add(BZ.Button(text, "w-16 h-6 bg-slate-700 text-white", { text = "OK" }))
  cap(page, 12, 274, "text-white flex-1 next to a w-16 button")
  head(page, 12, 296, "flex-wrap with gap-x-2 gap-y-1 (w-[300px])")
  local tags = put(page, 12, 312, "flex flex-wrap gap-x-2 gap-y-1 w-[300px] p-1 bg-slate-800 border border-slate-600")
  for _, name in ipairs({ "alpha", "beta", "gamma", "delta", "epsilon", "zeta", "eta", "theta" }) do
    tags:Add(BZ.Text(tags, "px-1 text-xs text-white bg-slate-700", name))
  end
  cap(page, 12, 380, "the tags wrap onto a new line when the row is full")
  local nowrap = put(page, COL2, 312, "flex gap-x-2 w-[300px] p-1 bg-slate-800 border border-slate-600 hover:gap-x-4")
  for _, name in ipairs({ "alpha", "beta", "gamma" }) do
    nowrap:Add(BZ.Text(nowrap, "px-1 text-xs text-white bg-slate-700", name))
  end
  cap(page, COL2, 346, "gap-x-2 without wrap (hover: gap-x-4)")
end }

local function build()
  local win = BZ.Window({ name = "BlazonDemoFrame", title = "Blazon demo", width = WIDTH, height = HEIGHT })
  local body = win.content

  local tabs = BZ.Box(body, "flex gap-1 absolute left-[12px] top-[6px]")
  -- overflow-hidden: a sample that is too big is cut off at the page edge, not drawn over the window
  local pageClasses = string.format("absolute inset-x-0 top-[%dpx] bottom-0 overflow-hidden", PAGE_TOP)
  for i, p in ipairs(pages) do
    p.tab = BZ.Button(tabs, TAB, { text = p.name })
    p.tab:SetScript("OnClick", function() Demo.Select(i) end)
    tabs:Add(p.tab)
    p.base = pageClasses
    p.frame = BZ.Box(body, pageClasses .. " hidden")
    p.build(p.frame)
    addRules(p.frame)
  end
  Demo.Select(1)
  return win
end

-- For tests: the pages and the size of the area each one has.
Demo.pages = pages
Demo.PAGE_WIDTH = WIDTH
Demo.PAGE_HEIGHT = HEIGHT - BZ.Window.TITLE_HEIGHT - PAGE_TOP

function Demo.Toggle(page)
  if not Demo.frame then Demo.frame = build() end
  if page and page ~= "" and Demo.Select(page) then
    Demo.frame:Show()
  elseif Demo.frame:IsShown() then
    Demo.frame:Hide()
  else
    Demo.frame:Show()
  end
end

SLASH_BZDEMO1 = "/bzdemo"
SlashCmdList.BZDEMO = function(msg) Demo.Toggle(msg and msg:match("^%s*(%S+)")) end
