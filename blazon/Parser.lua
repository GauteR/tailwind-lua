-- Class string -> style table. Pure Lua (no WoW API).
--
--   local r = Blazon.Parser.Parse("p-4 bg-slate-800 hover:bg-slate-700")
--   r.base      style applied always
--   r.variants  { hover = style, disabled = style, active = style }
--   r.unknown   class names that were not recognised, in order
--
-- Results are cached per class string and shared: do not mutate them.
Blazon = Blazon or {}
local BZ = Blazon
local T = BZ.Tokens
local V = BZ.Values

BZ.Parser = BZ.Parser or {}
local P = BZ.Parser

local VARIANTS = { hover = true, disabled = true, active = true }
local JUSTIFY = { start = true, center = true, ["end"] = true, between = true }
local ITEMS = { start = true, center = true, ["end"] = true, stretch = true }
local BORDER_WIDTH = { ["0"] = 0, ["2"] = 2, ["4"] = 4, ["8"] = 8 }
local ALIGN_H = { left = true, center = true, right = true }
local ALIGN_V = { top = true, middle = true, bottom = true }
local LEADING = { none = 1, tight = 1.25, snug = 1.375, normal = 1.5, relaxed = 1.625, loose = 2 }
-- Text shadow offsets in WoW's coordinate system (negative y is down).
local SHADOW = { sm = { 1, -1 }, md = { 2, -2 }, lg = { 3, -3 }, none = { 0, 0 } }
local TRANSFORM = { uppercase = "uppercase", lowercase = "lowercase", capitalize = "capitalize", ["normal-case"] = "none" }

-- Valid Tailwind classes that WoW cannot do. They are reported as unsupported (with a reason),
-- not as unknown. font-normal and not-italic are accepted as no-ops: WoW text already is that.
local NO_OP = { ["font-normal"] = true, ["not-italic"] = true }
local WEIGHTS = {
  thin = true, extralight = true, light = true, medium = true, semibold = true,
  bold = true, extrabold = true, black = true,
}
local REASON_WEIGHT = "WoW fonts have no weights or synthetic bold, and this library bundles no fonts"
local REASON_ITALIC = "WoW has no synthetic italic, and this library bundles no fonts"
local REASON_TRACKING = "WoW has no letter-spacing API"
local REASON_MONO = "the client ships no monospace font"

-- Frame strata names for z-[name]. A WoW extension: Tailwind's z-index is a number.
local STRATA = {
  background = "BACKGROUND", low = "LOW", medium = "MEDIUM", high = "HIGH", dialog = "DIALOG",
  fullscreen = "FULLSCREEN", fullscreen_dialog = "FULLSCREEN_DIALOG", tooltip = "TOOLTIP",
}

-- Inset classes, longest names first so "inset-x" is tried before "inset".
local INSETS = {
  { "inset-x", { "left", "right" } }, { "inset-y", { "top", "bottom" } },
  { "inset", { "top", "right", "bottom", "left" } },
  { "top", { "top" } }, { "right", { "right" } }, { "bottom", { "bottom" } }, { "left", { "left" } },
}
local POSITIONS = { absolute = true, relative = true, static = true }

local cache = {}
local unknownHandler = nil

function P.SetUnknownHandler(fn)
  unknownHandler = fn
end

--- Why a class that is valid Tailwind cannot work on WoW, or nil when it is supported or unknown.
--- A variant prefix ("hover:italic") is ignored.
function P.UnsupportedReason(cls)
  if type(cls) ~= "string" then return nil end
  local utility = cls:match("^%a+:(.+)$") or cls
  if utility == "italic" then return REASON_ITALIC end
  if utility == "font-mono" then return REASON_MONO end
  if utility:match("^tracking%-") then return REASON_TRACKING end
  local weight = utility:match("^font%-(%a+)$")
  if weight and WEIGHTS[weight] then return REASON_WEIGHT end
  return nil
end

-- A spacing value: a Tailwind step ("4", "0.5", "px") or an arbitrary length ("[13px]", "[2rem]").
local function spacingValue(token)
  local inner = V.Bracket(token)
  if inner then return V.Length(inner) end
  return T.Spacing(token)
end

-- Size token: "full", "1/2", "[50%]", "[13px]" or a spacing step -> px, pct (a fraction of the
-- parent). Exactly one is set; both nil means the token is invalid.
local function sizeToken(token)
  if token == "full" then return nil, 1 end
  local n, d = token:match("^(%d+)/(%d+)$")
  if n then
    n, d = tonumber(n), tonumber(d)
    if d == 0 or n > d then return nil, nil end
    return nil, n / d
  end
  local inner = V.Bracket(token)
  if inner then
    local pct = V.Percent(inner)
    if pct then return nil, pct end
    return V.Length(inner), nil
  end
  return T.Spacing(token), nil
end

-- Set a size field (width, minHeight ...) and its percentage twin; one replaces the other.
local function setSize(style, key, token)
  local px, pct = sizeToken(token)
  if px == nil and pct == nil then return false end
  style[key], style[key .. "Pct"] = px, pct
  return true
end

-- "slate-800/50", "[#1e293b]" or "[#1e293b]/50" -> colour table (or nil)
local function parseColor(spec)
  local name, opacity = spec:match("^(.-)/(%d+)$")
  local base = name or spec
  local inner = V.Bracket(base)
  local color
  if inner then
    color = V.Color(inner:match("^color:(.+)$") or inner)
  else
    color = T.Color(base)
  end
  if color and opacity then color[4] = tonumber(opacity) / 100 end
  return color
end

-- "[18px]" or "[length:18px]" -> pixels (or nil)
local function bracketLength(token)
  local inner = V.Bracket(token)
  if not inner then return nil end
  return V.Length(inner:match("^length:(.+)$") or inner)
end

-- top-2, -left-[3px], left-1/2, inset-full, inset-x-1 ...: returns true/false when the class is an inset class, nil if not.
local function applyInset(style, cls)
  for _, entry in ipairs(INSETS) do
    local name, sides = entry[1], entry[2]
    local neg, token = cls:match("^(%-?)" .. name:gsub("%-", "%%-") .. "%-(.+)$")
    if token then
      local px, pct = sizeToken(token)
      if px == nil and pct == nil then return false end
      if neg == "-" then
        if px and px ~= 0 then px = -px end
        if pct and pct ~= 0 then pct = -pct end
      end
      for _, side in ipairs(sides) do style[side], style[side .. "Pct"] = px, pct end
      return true
    end
  end
  return nil
end

-- translate-x-2, -translate-y-1/2, translate-x-full, translate-y-[10px]: moves an absolute element
-- by pixels or by a share of its own size. Returns true/false when the class is a translate class,
-- nil if not.
local function applyTranslate(style, cls)
  local neg, axis, token = cls:match("^(%-?)translate%-([xy])%-(.+)$")
  if not token then return nil end
  local px, pct = sizeToken(token)
  if px == nil and pct == nil then return false end
  if neg == "-" then
    if px and px ~= 0 then px = -px end
    if pct and pct ~= 0 then pct = -pct end
  end
  local key = axis == "x" and "translateX" or "translateY"
  style[key], style[key .. "Pct"] = px, pct
  return true
end

-- z-10, -z-10, z-[5], z-[high]
local function applyLayer(style, cls)
  local neg, token = cls:match("^(%-?)z%-(.+)$")
  if not token then return nil end
  if token == "auto" then return true end
  local inner = V.Bracket(token)
  local n = tonumber((inner or token):match("^%d+$") or "")
  if n then
    style.zIndex = neg == "-" and -n or n
    return true
  end
  if inner and STRATA[inner:lower()] and neg == "" then
    style.strata = STRATA[inner:lower()]
    return true
  end
  return false
end

local function setSides(style, which, value)
  local p = style.padding
  if not p then
    p = { top = 0, right = 0, bottom = 0, left = 0 }
    style.padding = p
  end
  if which == "" or which == "x" or which == "l" then p.left = value end
  if which == "" or which == "x" or which == "r" then p.right = value end
  if which == "" or which == "y" or which == "t" then p.top = value end
  if which == "" or which == "y" or which == "b" then p.bottom = value end
end

local SIDE_NAMES = { l = "left", r = "right", t = "top", b = "bottom" }

-- The sides a margin class letter covers: "" = all, "x" = left and right, "y" = top and bottom.
local function marginSides(which)
  local out = {}
  for letter, name in pairs(SIDE_NAMES) do
    if which == "" or which == letter
      or (which == "x" and (letter == "l" or letter == "r"))
      or (which == "y" and (letter == "t" or letter == "b")) then
      out[#out + 1] = name
    end
  end
  return out
end

-- m-4, -mt-2, mx-[3px], ml-auto. Fixed and auto margins replace each other per side.
-- Returns true/false when the class is a margin class, nil if not.
local function applyMargin(style, cls)
  local neg, which, token = cls:match("^(%-?)m([xytrbl]?)%-(.+)$")
  if not token then return nil end
  local sides = marginSides(which)
  if token == "auto" then
    if neg == "-" then return false end
    style.marginAuto = style.marginAuto or {}
    style.margin = style.margin or { top = 0, right = 0, bottom = 0, left = 0 }
    for _, side in ipairs(sides) do
      style.marginAuto[side] = true
      style.margin[side] = 0
    end
    return true
  end
  local v = spacingValue(token)
  if v == nil then return false end
  if neg == "-" and v ~= 0 then v = -v end
  style.margin = style.margin or { top = 0, right = 0, bottom = 0, left = 0 }
  for _, side in ipairs(sides) do
    style.margin[side] = v
    if style.marginAuto then style.marginAuto[side] = nil end
  end
  return true
end

-- Apply one utility class to a style table. Returns true when recognised.
local function applyUtility(style, cls)
  if POSITIONS[cls] then
    style.position = cls
    return true
  end
  if cls == "m-auto" or cls == "mx-auto" or cls == "my-auto" then
    if cls ~= "my-auto" then style.autoX = true end
    if cls ~= "mx-auto" then style.autoY = true end
    applyMargin(style, cls) -- also the per-side flags, for flex layout
    return true
  end
  -- visibility and behaviour
  if cls == "hidden" then
    style.hidden = true
    return true
  end
  if cls == "block" then
    style.hidden = false
    return true
  end
  if cls == "invisible" then
    style.opacity = 0
    return true
  end
  if cls == "visible" then return true end
  if cls == "pointer-events-none" or cls == "pointer-events-auto" then
    style.pointerEvents = cls:match("^pointer%-events%-(.+)$")
    return true
  end
  if cls == "overflow-hidden" or cls == "overflow-visible" then
    style.clip = cls == "overflow-hidden"
    return true
  end
  local opacity = cls:match("^opacity%-(.+)$")
  if opacity then
    local inner = V.Bracket(opacity)
    local n
    if inner then
      n = V.Number(inner)
      if n and n > 1 then n = nil end
    else
      n = tonumber(opacity:match("^%d+$") or "")
      if n then
        if n > 100 then n = nil else n = n / 100 end
      end
    end
    if n == nil then return false end
    style.opacity = n
    return true
  end

  local handled = applyInset(style, cls)
  if handled ~= nil then return handled end
  handled = applyMargin(style, cls)
  if handled ~= nil then return handled end
  handled = applyLayer(style, cls)
  if handled ~= nil then return handled end
  handled = applyTranslate(style, cls)
  if handled ~= nil then return handled end

  -- padding: p-4, px-2, pt-0 ...
  local side, rest = cls:match("^p([xytrbl]?)%-(.+)$")
  if side then
    local v = spacingValue(rest)
    if v == nil then return false end
    setSides(style, side, v)
    return true
  end

  rest = cls:match("^w%-(.+)$")
  if rest then return setSize(style, "width", rest) end

  rest = cls:match("^h%-(.+)$")
  if rest then return setSize(style, "height", rest) end

  rest = cls:match("^size%-(.+)$")
  if rest then
    if not (setSize(style, "width", rest) and setSize(style, "height", rest)) then return false end
    return true
  end

  local bound, axis, token = cls:match("^(m[ia][nx])%-([wh])%-(.+)$")
  if bound == "min" or bound == "max" then
    return setSize(style, bound .. (axis == "w" and "Width" or "Height"), token)
  end

  -- space-x-2, -space-y-[3px]: space before every flow child but the first (see Layout)
  local sneg, axis, stoken = cls:match("^(%-?)space%-([xy])%-(.+)$")
  if stoken then
    local v = spacingValue(stoken)
    if v == nil then return false end
    if sneg == "-" and v ~= 0 then v = -v end
    style[axis == "x" and "spaceX" or "spaceY"] = v
    return true
  end

  rest = cls:match("^gap%-(.+)$")
  if rest then
    local v = spacingValue(rest)
    if v == nil then return false end
    style.gap = v
    return true
  end

  rest = cls:match("^bg%-(.+)$")
  if rest then
    local c = parseColor(rest)
    if not c then return false end
    style.bg = c
    return true
  end

  if cls == "border" then
    style.borderWidth = 1
    return true
  end
  rest = cls:match("^border%-(.+)$")
  if rest then
    if BORDER_WIDTH[rest] then
      style.borderWidth = BORDER_WIDTH[rest]
      return true
    end
    local width = bracketLength(rest)
    if width then
      style.borderWidth = width
      return true
    end
    local c = parseColor(rest)
    if not c then return false end
    style.borderColor = c
    return true
  end

  if cls == "rounded" then
    style.radius = T.Radius("")
    return true
  end
  rest = cls:match("^rounded%-(.+)$")
  if rest then
    local v = T.Radius(rest) or bracketLength(rest)
    if v == nil then return false end
    style.radius = v
    return true
  end

  rest = cls:match("^text%-(.+)$")
  if rest then
    if ALIGN_H[rest] then
      style.textAlign = rest
      return true
    end
    local shadow = rest:match("^shadow%-(.+)$")
    if shadow then
      if SHADOW[shadow] then
        style.shadowOffset = { x = SHADOW[shadow][1], y = SHADOW[shadow][2] }
        if shadow == "none" then style.shadowColor = { 0, 0, 0, 0 } end
        return true
      end
      local c = parseColor(shadow)
      if not c then return false end
      style.shadowColor = c
      return true
    end
    local size = T.FontSize(rest) or bracketLength(rest)
    if size then
      style.fontSize = size
      return true
    end
    local c = parseColor(rest)
    if not c then return false end
    style.textColor = c
    return true
  end

  rest = cls:match("^align%-(.+)$")
  if rest then
    if not ALIGN_V[rest] then return false end
    style.verticalAlign = rest
    return true
  end

  rest = cls:match("^leading%-(.+)$")
  if rest then
    if LEADING[rest] then
      style.leading = { mult = LEADING[rest] }
      return true
    end
    local inner = V.Bracket(rest)
    if inner then
      local mult = V.Number(inner)
      if mult then
        style.leading = { mult = mult }
        return true
      end
    end
    local v = spacingValue(rest)
    if v == nil then return false end
    style.leading = { px = v }
    return true
  end

  if cls == "truncate" or cls == "whitespace-nowrap" then
    style.wrap = false
    return true
  end
  if cls == "whitespace-normal" then
    style.wrap = true
    return true
  end

  rest = cls:match("^line%-clamp%-(.+)$")
  if rest then
    if rest == "none" then
      style.maxLines = 0
      return true
    end
    local n = rest:match("^%d+$") or (V.Bracket(rest) or ""):match("^%d+$")
    if not n then return false end
    style.maxLines = tonumber(n)
    return true
  end

  -- font-[Fonts/ARIALN.TTF]: a font file the client already has. Forward slashes become
  -- backslashes; underscores are kept as they are (unlike Tailwind, where they mean spaces).
  rest = cls:match("^font%-(.+)$")
  if rest and V.Bracket(rest) then
    local path = V.Bracket(rest):gsub("/", "\\")
    if not path:lower():match("%.[to]tf$") then return false end
    style.fontFile = path
    return true
  end

  if TRANSFORM[cls] then
    style.transform = TRANSFORM[cls]
    return true
  end
  if NO_OP[cls] then return true end

  if cls == "flex" then
    style.display = "flex"
    style.hidden = false -- like display in CSS: showing it again, e.g. "hidden hover:flex"
    style.direction = style.direction or "row"
    return true
  end
  if cls == "flex-row" then
    style.direction = "row"
    return true
  end
  if cls == "flex-col" then
    style.direction = "column"
    return true
  end

  rest = cls:match("^justify%-(.+)$")
  if rest and JUSTIFY[rest] then
    style.justify = rest
    return true
  end

  rest = cls:match("^items%-(.+)$")
  if rest and ITEMS[rest] then
    style.items = rest
    return true
  end

  return false
end

local function report(cls, reason)
  if unknownHandler then
    unknownHandler(cls, reason)
  elseif BZ.Config and BZ.Config.STRICT and DEFAULT_CHAT_FRAME then
    if reason then
      DEFAULT_CHAT_FRAME:AddMessage("Blazon: '" .. cls .. "' is valid Tailwind but not supported on WoW: " .. reason)
    else
      DEFAULT_CHAT_FRAME:AddMessage("Blazon: unknown class '" .. cls .. "'")
    end
  end
end

local function parse(input)
  local result = { base = {}, variants = {}, unknown = {}, unsupported = {} }
  if type(input) ~= "string" then return result end

  for cls in input:gmatch("%S+") do
    local variant, utility = cls:match("^(%a+):(.+)$")
    local ok
    if variant then
      if VARIANTS[variant] then
        local target = result.variants[variant]
        if not target then
          target = {}
          result.variants[variant] = target
        end
        ok = applyUtility(target, utility)
      else
        ok = false
      end
    else
      ok = applyUtility(result.base, cls)
    end

    if not ok then
      local reason = (not variant or VARIANTS[variant]) and P.UnsupportedReason(cls) or nil
      if reason then
        result.unsupported[#result.unsupported + 1] = cls
      else
        result.unknown[#result.unknown + 1] = cls
      end
      report(cls, reason)
    end
  end
  return result
end

function P.Parse(input)
  if type(input) ~= "string" then return parse(nil) end
  local hit = cache[input]
  if hit then return hit end
  hit = parse(input)
  cache[input] = hit
  return hit
end
