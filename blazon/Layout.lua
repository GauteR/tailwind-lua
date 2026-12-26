-- Flex layout maths. Pure Lua (no WoW API): sizes in, positions out.
--
--   Layout.Compute(style, sizes) -> { items = { {x, y, w, h}, ... }, width, height }
--
-- style: a resolved style table (direction, gap, justify, items, padding, width, height).
-- sizes: array of { width, height } for the children, in order. An entry may also carry
--   margin = { top, right, bottom, left } and auto = { top =, right =, bottom =, left = true } (auto margins).
--   Margins count towards the outer size (so does style.spaceX / spaceY, a margin on all but the first child); auto margins take the free space and win over justify/items.
--   grow / shrink / basis (from flex-1, grow, shrink ...) share free space or take overflow on the main axis, but only
--   when the container has an explicit main size. minW / minH are the smallest size such a child may get.
-- Positions are offsets from the container's top-left corner, y growing downwards.
-- Without an explicit width or height the container fits its content plus padding.
Blazon = Blazon or {}
local BZ = Blazon

BZ.Layout = BZ.Layout or {}
local L = BZ.Layout

local NO_PADDING = { top = 0, right = 0, bottom = 0, left = 0 }
local EPS = 1e-9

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
      grow = e.grow, shrink = e.shrink, basis = e.basis, minW = e.minW, minH = e.minH,
      margin = { top = m.top + sy, right = m.right, bottom = m.bottom, left = m.left + sx },
    }
  end
  return out
end

-- Flex grow / shrink on the main axis (like CSS flex-grow, flex-shrink and flex-basis).
-- base: starting main sizes, floor: the smallest size each may get, grow / shrink: factors.
-- avail: the main space for the sizes alone (margins and gaps are already taken out).
-- Free space is shared by grow; overflow is taken by shrink x base. A child that would end up
-- below its floor is fixed at the floor and the rest share what is left.
-- gap-x is the space between items in a row (columns in a column), gap-y the other one; both fall
-- back to gap.
local function mainGap(style, row)
  local g = style.gapY
  if row then g = style.gapX end
  return g or style.gap or 0
end
local function crossGap(style, row)
  local g = style.gapX
  if row then g = style.gapY end
  return g or style.gap or 0
end

local function flexSizes(base, floor, grow, shrink, avail)
  local n = #base
  local sizes, used = {}, 0
  for i = 1, n do
    sizes[i] = math.max(base[i], floor[i])
    used = used + base[i]
  end
  local free = avail - used
  local factor, active, any = {}, {}, false
  for i = 1, n do
    if free > EPS then
      factor[i] = grow[i]
    elseif free < -EPS then
      factor[i] = shrink[i] * base[i]
    else
      factor[i] = 0
    end
    if factor[i] > 0 then active[i] = true; any = true end
  end
  while any do
    local sum, frozen, activeBase = 0, 0, 0
    for i = 1, n do
      if active[i] then
        sum = sum + factor[i]
        activeBase = activeBase + base[i]
      else
        frozen = frozen + sizes[i]
      end
    end
    local space = avail - frozen - activeBase
    local violated = false
    for i = 1, n do
      if active[i] then
        local target = base[i] + space * factor[i] / sum
        if target < floor[i] then
          sizes[i] = floor[i]
          active[i] = nil
          violated = true
        else
          sizes[i] = target
        end
      end
    end
    if not violated then break end
    any = next(active) ~= nil
  end
  return sizes
end

-- flex-wrap with an explicit main size: break the children into lines, lay each line out like a
-- one-line container, and stack the lines on the cross axis.
local function computeWrapped(style, sizes, row)
  local pad = style.padding or NO_PADDING
  local gapMain, gapCross = mainGap(style, row), crossGap(style, row)
  local padMain = row and (pad.left + pad.right) or (pad.top + pad.bottom)
  local padCross = row and (pad.top + pad.bottom) or (pad.left + pad.right)
  local containerMain = style.height
  if row then containerMain = style.width end
  local innerMain = containerMain - padMain

  -- a child counts with its basis, but not less than its floor, when deciding where a line ends
  local lines, cur, used = {}, nil, 0
  for i = 1, #sizes do
    local e = sizes[i]
    local ms, me = axisMargins(e, row)
    local natural = row and e[1] or e[2]
    local floor = (row and e.minW or e.minH) or 0
    local outer = math.max(e.basis == 0 and 0 or natural, floor) + ms + me
    if cur and used + gapMain + outer > innerMain + EPS then cur = nil end
    if cur then
      used = used + gapMain + outer
    else
      cur, used = {}, outer
      lines[#lines + 1] = cur
    end
    cur[#cur + 1] = i
  end

  local lineStyle = { direction = style.direction, gap = gapMain, justify = style.justify, items = style.items }
  if row then lineStyle.width = innerMain else lineStyle.height = innerMain end

  local items, cursor = {}, 0
  for li, line in ipairs(lines) do
    local lineSizes = {}
    for k, idx in ipairs(line) do lineSizes[k] = sizes[idx] end
    local r = L.Compute(lineStyle, lineSizes)
    for k, idx in ipairs(line) do
      local it = r.items[k]
      if row then
        items[idx] = { x = it.x + pad.left, y = it.y + pad.top + cursor, w = it.w, h = it.h }
      else
        items[idx] = { x = it.x + pad.left + cursor, y = it.y + pad.top, w = it.w, h = it.h }
      end
    end
    cursor = cursor + (row and r.height or r.width) + (li < #lines and gapCross or 0)
  end

  -- not `row and style.height or style.width`: a nil height would fall through to the width
  local explicitCross = style.width
  if row then explicitCross = style.height end
  local containerCross = explicitCross or (cursor + padCross)
  if row then return { items = items, width = containerMain, height = containerCross } end
  return { items = items, width = containerCross, height = containerMain }
end

function L.Compute(style, sizes)
  style = style or {}
  sizes = withSpace(style, sizes)
  local rowDir = (style.direction or "row") == "row"
  local explicitMainSize = style.height
  if rowDir then explicitMainSize = style.width end
  if style.flexWrap and explicitMainSize then
    return computeWrapped(style, sizes, rowDir)
  end
  local pad = style.padding or NO_PADDING
  local row = (style.direction or "row") == "row"
  local gap = mainGap(style, row)
  local n = #sizes

  -- main axis = the direction children flow in, cross axis = the other one. Margins count towards
  -- the outer size of a child; auto margins count as 0 until the free space is known.
  local mainTotal, crossMax, autoMain = 0, 0, 0
  local mainSize = {}
  for i = 1, n do
    local w, h = sizes[i][1], sizes[i][2]
    local main, cross = w, h
    if not row then main, cross = h, w end
    mainSize[i] = main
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
  local innerMain = containerMain - padMain
  local innerCross = containerCross - padCross

  -- grow / shrink only with an explicit main size: an auto-sized box fits its content
  if explicitMain then
    local base, floor, grow, shrink, flexes = {}, {}, {}, {}, false
    local measured = 0
    for i = 1, n do
      local e = sizes[i]
      grow[i], shrink[i] = e.grow or 0, e.shrink or 0
      if grow[i] > 0 or shrink[i] > 0 then flexes = true end
      base[i] = e.basis == 0 and 0 or mainSize[i]
      floor[i] = (row and e.minW or e.minH) or 0
      measured = measured + mainSize[i]
    end
    if flexes then
      local fixed = mainTotal - measured -- margins and gaps
      mainSize = flexSizes(base, floor, grow, shrink, innerMain - fixed)
      mainTotal = fixed
      for i = 1, n do mainTotal = mainTotal + mainSize[i] end
    end
  end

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
    local main, cross = mainSize[i], h
    if not row then cross = w end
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
