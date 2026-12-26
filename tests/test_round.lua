local here = arg and arg[0] or "tests/test_round.lua"
local dir = here:match("^(.*)[/\\]") or "."
local t = dofile(dir .. "/helper.lua").new(here)

local BZ = t.load({ "Config.lua", "Round.lua" })
local R = BZ.Round

local function area(rects)
  local sum = 0
  for _, r in ipairs(rects) do sum = sum + r.w * r.h end
  return sum
end

local function covers(rects, x, y)
  for _, r in ipairs(rects) do
    if x >= r.x and x < r.x + r.w and y >= r.y and y < r.y + r.h then return true end
  end
  return false
end

-- radius clamp: cap 12, at most half the short side, never negative
t.assert_eq(R.Radius(4, 100, 50), 4, "small radius is kept")
t.assert_eq(R.Radius(8, 100, 50), 8, "rounded-lg is kept")
t.assert_eq(R.Radius(9999, 200, 100), 12, "rounded-full is capped at 12")
t.assert_eq(R.Radius(9999, 20, 10), 5, "rounded-full on a 20x10 frame is half the short side")
t.assert_eq(R.Radius(8, 6, 40), 3, "radius is limited by the short side")
t.assert_eq(R.Radius(0, 100, 50), 0, "no radius")
t.assert_eq(R.Radius(nil, 100, 50), 0, "missing radius")
t.assert_eq(R.Radius(4.7, 100, 50), 4, "radius is floored")

-- no radius: one rect that is the whole frame
local flat = R.FillRects(20, 10, 0, 0)
t.assert_eq(#flat, 1, "flat fill is one rect")
t.assert_eq(flat[1].x .. "," .. flat[1].y .. "," .. flat[1].w .. "," .. flat[1].h, "0,0,20,10", "flat fill covers the frame")

-- radius 4 on 20x20: corner rows inset 2,1,0,0
local fill = R.FillRects(20, 20, 4, 0)
t.assert_eq(covers(fill, 0, 0), false, "top-left pixel is cut")
t.assert_eq(covers(fill, 19, 0), false, "top-right pixel is cut")
t.assert_eq(covers(fill, 0, 19), false, "bottom-left pixel is cut")
t.assert_eq(covers(fill, 19, 19), false, "bottom-right pixel is cut")
t.assert_eq(covers(fill, 2, 0), true, "top row starts after the inset of 2")
t.assert_eq(covers(fill, 1, 1), true, "second row starts after the inset of 1")
t.assert_eq(covers(fill, 0, 2), true, "third row is full width")
t.assert_eq(covers(fill, 10, 10), true, "centre is filled")
t.assert_eq(area(fill), 400 - 4 * 3, "radius 4 removes 3 pixels per corner")
t.assert_eq(#fill, 5, "identical consecutive rows are merged into one rect")

-- border ring + inner fill cover the outline without overlapping
local ring = R.BorderRects(20, 20, 4, 1)
local inner = R.FillRects(20, 20, 4, 1)
local overlap = false
for y = 0, 19 do
  for x = 0, 19 do
    if covers(ring, x, y) and covers(inner, x, y) then overlap = true end
  end
end
t.assert_eq(overlap, false, "border and inner fill never overlap")
local outer = R.FillRects(20, 20, 4, 0)
for y = 0, 19 do
  for x = 0, 19 do
    local both = covers(ring, x, y) or covers(inner, x, y)
    if both ~= covers(outer, x, y) then overlap = true end
  end
end
t.assert_eq(overlap, false, "border plus inner fill equals the outer shape")
t.assert_eq(covers(ring, 10, 0), true, "top edge is border")
t.assert_eq(covers(ring, 10, 10), false, "centre is not border")
t.assert_eq(covers(inner, 10, 0), false, "inner fill is inset by the border width")
t.assert_eq(covers(inner, 10, 1), true, "inner fill starts below the border")

-- border without radius is a plain frame
ring = R.BorderRects(10, 10, 0, 1)
t.assert_eq(area(ring), 100 - 64, "square border ring area")

-- border thicker than half the frame: ring covers everything, no inner fill
t.assert_eq(#R.FillRects(4, 4, 0, 2), 0, "no inner fill when the border eats the frame")
t.assert_eq(area(R.BorderRects(4, 4, 0, 2)), 16, "ring fills the frame")

t.finish()
