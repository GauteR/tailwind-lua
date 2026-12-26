-- Flex layout maths. Pure Lua (no WoW API): sizes in, positions out.
--
--   Layout.Compute(style, sizes) -> { items = { {x, y, w, h}, ... }, width, height }
--
-- style: a resolved style table (direction, gap, justify, items, padding, width, height).
-- sizes: array of { width, height } for the children, in order. An entry may also carry
--   margin = { top, right, bottom, left } and auto = { top =, right =, bottom =, left = true } (auto margins).
--   Margins count towards the outer size (so does style.spaceX / spaceY, a margin on all but the first child); auto margins take the free space and win over justify/items.
-- Positions are offsets from the container's top-left corner, y growing downwards.
-- Without an explicit width or height the container fits its content plus padding. minWidth, maxWidth,
-- minHeight and maxHeight (pixels) clamp the container either way; min wins over max.
Blazon = Blazon or {}
local BZ = Blazon

BZ.Layout = BZ.Layout or {}
local L = BZ.Layout

local NO_PADDING = { top = 0, right = 0, bottom = 0, left = 0 }

-- Margin and auto-margin sides of one size entry on each axis. A size entry is { w, h } with an
-- optional margin = { top, right, bottom, left } and auto = { top =, right =, bottom =, left = true }.
local function axisMargins(entry, row)
  local m = entry.margin or NO_PADDING
  local a = entry.auto or {}
  if row then
    return m.left, m.right, a.left, a.right, m.top, m.bottom, a.top, a.bottom
  end
  return m.top, m.bottom, a.top, a.bottom, m.left, m.right, a.left, a.right
end

-- space-x / space-y: like Tailwind, a left / top margin on every child but the first. The sizes
-- are copied so the caller's tables (and their margin tables) are never changed.
local function withSpace(style, sizes)
  local sx, sy = style.spaceX or 0, style.spaceY or 0
  if (sx == 0 and sy == 0) or #sizes < 2 then return sizes end
  local out = { sizes[1] }
  for i = 2, #sizes do
    local e = sizes[i]
    local m = e.margin or NO_PADDING
    out[i] = {
      e[1], e[2], auto = e.auto,
      margin = { top = m.top + sy, right = m.right, bottom = m.bottom, left = m.left + sx },
    }
  end
  return out
end

local function clamp(value, lo, hi)
  if hi and value > hi then value = hi end
  if lo and value < lo then value = lo end
  return value
end

function L.Compute(style, sizes)
  style = style or {}
  sizes = withSpace(style, sizes)
  local pad = style.padding or NO_PADDING
  local gap = style.gap or 0
  local row = (style.direction or "row") == "row"
  local n = #sizes

  -- main axis = the direction children flow in, cross axis = the other one. Margins count towards
  -- the outer size of a child; auto margins count as 0 until the free space is known.
  local mainTotal, crossMax, autoMain = 0, 0, 0
  for i = 1, n do
    local w, h = sizes[i][1], sizes[i][2]
    local main, cross = w, h
    if not row then main, cross = h, w end
    local ms, me, as, ae, cs, ce = axisMargins(sizes[i], row)
    mainTotal = mainTotal + main + ms + me
    if as then autoMain = autoMain + 1 end
    if ae then autoMain = autoMain + 1 end
    local outerCross = cross + cs + ce
    if outerCross > crossMax then crossMax = outerCross end
  end
  if n > 1 then mainTotal = mainTotal + gap * (n - 1) end

  local padMain = row and (pad.left + pad.right) or (pad.top + pad.bottom)
  local padCross = row and (pad.top + pad.bottom) or (pad.left + pad.right)
  local padMainStart = row and pad.left or pad.top
  local padCrossStart = row and pad.top or pad.left

  -- not `row and style.height or style.width`: a nil height would fall through to the width
  local explicitMain, explicitCross = style.height, style.width
  if row then explicitMain, explicitCross = style.width, style.height end
  local containerMain = explicitMain or (mainTotal + padMain)
  local containerCross = explicitCross or (crossMax + padCross)
  local minMain, maxMain, minCross, maxCross = style.minWidth, style.maxWidth, style.minHeight, style.maxHeight
  if not row then minMain, maxMain, minCross, maxCross = minCross, maxCross, minMain, maxMain end
  containerMain = clamp(containerMain, minMain, maxMain)
  containerCross = clamp(containerCross, minCross, maxCross)
  local innerMain = containerMain - padMain
  local innerCross = containerCross - padCross

  local free = innerMain - mainTotal
  local offset, spacing = 0, gap
  local autoShare = 0
  local justify = style.justify or "start"
  if autoMain > 0 and free > 0 then
    -- auto margins take the free space and win over justify-*
    autoShare = free / autoMain
  elseif justify == "center" then
    offset = free / 2
  elseif justify == "end" then
    offset = free
  elseif justify == "between" and n > 1 and free > 0 then
    spacing = gap + free / (n - 1)
  end

  local align = style.items or "start"
  local items = {}
  local cursor = padMainStart + offset
  for i = 1, n do
    local w, h = sizes[i][1], sizes[i][2]
    local main, cross = w, h
    if not row then main, cross = h, w end
    local ms, me, as, ae, cs, ce, acs, ace = axisMargins(sizes[i], row)

    local outerCross = cross + cs + ce
    local crossFree = innerCross - outerCross
    local crossPos = padCrossStart + cs
    if (acs or ace) and crossFree > 0 then
      -- auto margins on the cross axis win over items-* and prevent stretching
      if acs and ace then
        crossPos = crossPos + crossFree / 2
      elseif acs then
        crossPos = crossPos + crossFree
      end
    elseif align == "stretch" and not (acs or ace) then
      cross = innerCross - cs - ce
    elseif align == "center" then
      crossPos = crossPos + crossFree / 2
    elseif align == "end" then
      crossPos = crossPos + crossFree
    end

    local mainPos = cursor + ms + (as and autoShare or 0)
    if row then
      items[i] = { x = mainPos, y = crossPos, w = main, h = cross }
    else
      items[i] = { x = crossPos, y = mainPos, w = cross, h = main }
    end
    cursor = mainPos + main + me + (ae and autoShare or 0) + spacing
  end

  local width, height = containerMain, containerCross
  if not row then width, height = containerCross, containerMain end
  return { items = items, width = width, height = height }
end
