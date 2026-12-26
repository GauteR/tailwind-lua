-- Rounded corners without image assets: the shape is a set of plain colour rectangles.
-- Pure geometry, no WoW API. Rects are { x, y, w, h } with the origin at the top-left corner and
-- y growing downwards. Corner rows are stepped: row d from the edge is inset by the circle's width
-- at that row's centre.
Blazon = Blazon or {}
local BZ = Blazon

BZ.Round = BZ.Round or {}
local R = BZ.Round

R.MAX_RADIUS = 12

--- Effective radius in whole pixels: capped at MAX_RADIUS and at half the short side of the frame.
function R.Radius(radius, w, h)
  if type(radius) ~= "number" or radius <= 0 then return 0 end
  w, h = math.floor(w or 0), math.floor(h or 0)
  local limit = math.floor(math.min(w, h) / 2)
  return math.max(0, math.min(math.floor(radius), R.MAX_RADIUS, limit))
end

local function inset(d, r)
  local dy = r - (d + 0.5)
  local dx = math.sqrt(r * r - dy * dy)
  return math.max(0, r - math.floor(dx + 0.5))
end

-- Horizontal span [x0, x1) of the rounded shape on row y, or nil when the shape is empty there.
local function span(y, w, h, r)
  local d
  if y < r then d = y elseif y >= h - r then d = h - 1 - y end
  local i = d and inset(d, r) or 0
  if w - 2 * i <= 0 then return nil end
  return i, w - i
end

-- Merge rows with identical spans into one rect. rowRects(y) returns { {x0, x1}, ... } for row y.
local function build(h, rowRects)
  local rects, open = {}, {}
  for y = 0, h - 1 do
    local nextOpen = {}
    for _, s in ipairs(rowRects(y)) do
      local key = s[1] .. ":" .. s[2]
      local rect = open[key]
      if rect then
        rect.h = rect.h + 1
      else
        rect = { x = s[1], y = y, w = s[2] - s[1], h = 1 }
        rects[#rects + 1] = rect
      end
      nextOpen[key] = rect
    end
    open = nextOpen
  end
  return rects
end

--- Rects of the fill: the rounded shape of a w x h frame (radius r) inset by the border width bw.
--- With bw = 0 this is the whole shape. Coordinates are relative to the frame's top-left corner.
function R.FillRects(w, h, r, bw)
  w, h, r, bw = math.floor(w), math.floor(h), r or 0, bw or 0
  local iw, ih = w - 2 * bw, h - 2 * bw
  if iw <= 0 or ih <= 0 then return {} end
  local ir = math.max(0, r - bw)
  local rects = build(ih, function(y)
    local x0, x1 = span(y, iw, ih, ir)
    if not x0 then return {} end
    return { { x0 + bw, x1 + bw } }
  end)
  for _, rect in ipairs(rects) do rect.y = rect.y + bw end
  return rects
end

--- Rects of the border: the rounded shape minus the inner fill, so border and fill never overlap
--- (a translucent fill does not blend with the border colour).
function R.BorderRects(w, h, r, bw)
  w, h, r, bw = math.floor(w), math.floor(h), r or 0, bw or 0
  if bw <= 0 then return {} end
  local iw, ih = w - 2 * bw, h - 2 * bw
  local ir = math.max(0, r - bw)
  return build(h, function(y)
    local o0, o1 = span(y, w, h, r)
    if not o0 then return {} end
    local iy = y - bw
    local i0, i1
    if iw > 0 and ih > 0 and iy >= 0 and iy < ih then
      i0, i1 = span(iy, iw, ih, ir)
    end
    if not i0 then return { { o0, o1 } } end
    i0, i1 = i0 + bw, i1 + bw
    local out = {}
    if i0 > o0 then out[#out + 1] = { o0, i0 } end
    if o1 > i1 then out[#out + 1] = { i1, o1 } end
    return out
  end)
end
