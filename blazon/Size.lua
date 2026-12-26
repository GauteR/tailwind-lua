-- Size maths. Pure Lua (no WoW API): a style table and the parent size in, pixels out.
--
--   Size.Resolve(style, parentW, parentH, curW, curH) -> w, h
--   Size.Px(style, parentW, parentH) -> { width, height, minWidth, maxWidth, minHeight, maxHeight }
--   Size.Clamp(px, w, h) -> w, h
--
-- A size is pixels (style.width) or a fraction of the parent (style.widthPct, from w-1/2, w-full,
-- w-[50%]); the same goes for height and the min/max fields (minWidthPct ...). Without a usable
-- parent size (nil or not above 0) a percentage stays unresolved, which the caller treats as auto.
-- min wins over max, as in CSS. min/max without an own size clamp the current size (curW, curH).
Blazon = Blazon or {}
local BZ = Blazon

BZ.Size = BZ.Size or {}
local Z = BZ.Size

local FIELDS = {
  { "width", "widthPct", "w" }, { "height", "heightPct", "h" },
  { "minWidth", "minWidthPct", "w" }, { "maxWidth", "maxWidthPct", "w" },
  { "minHeight", "minHeightPct", "h" }, { "maxHeight", "maxHeightPct", "h" },
}

local function usable(n) return type(n) == "number" and n > 0 end

--- All size fields of a style in pixels. A percentage without a parent size is left out.
function Z.Px(style, parentW, parentH)
  local out = {}
  if not style then return out end
  for _, f in ipairs(FIELDS) do
    local value = style[f[1]]
    if value == nil and style[f[2]] ~= nil then
      local base = f[3] == "w" and parentW or parentH
      if usable(base) then value = style[f[2]] * base end
    end
    out[f[1]] = value
  end
  return out
end

--- Clamp w and h with px.minWidth/maxWidth/minHeight/maxHeight. A nil size stays nil.
function Z.Clamp(px, w, h)
  if w ~= nil then
    if px.maxWidth and w > px.maxWidth then w = px.maxWidth end
    if px.minWidth and w < px.minWidth then w = px.minWidth end
  end
  if h ~= nil then
    if px.maxHeight and h > px.maxHeight then h = px.maxHeight end
    if px.minHeight and h < px.minHeight then h = px.minHeight end
  end
  return w, h
end

--- The width and height a style asks for, in pixels (nil = no opinion).
function Z.Resolve(style, parentW, parentH, curW, curH)
  local px = Z.Px(style, parentW, parentH)
  local w, h = px.width, px.height
  if w == nil and usable(curW) then w = curW end
  if h == nil and usable(curH) then h = curH end
  w, h = Z.Clamp(px, w, h)
  -- the current size is only an input for the clamp: report it when something changed it
  if px.width == nil and w == curW then w = nil end
  if px.height == nil and h == curH then h = nil end
  return w, h
end

--- True when the style has a size that depends on the parent.
function Z.UsesParent(style)
  if not style then return false end
  for _, f in ipairs(FIELDS) do
    if style[f[2]] ~= nil then return true end
  end
  return false
end
