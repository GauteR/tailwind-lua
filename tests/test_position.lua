local here = arg and arg[0] or "tests/test_position.lua"
local t = dofile((here:match("^(.*)[/\\]") or ".") .. "/helper.lua").new(here)

local BZ = t.load({ "Config.lua", "Tokens.lua", "Values.lua", "Parser.lua", "Style.lua", "Position.lua" })

local function anchors(classes)
  local list = BZ.Position.Anchors(BZ.Parser.Parse(classes).base)
  if not list then return "nil" end
  local out = {}
  for i, a in ipairs(list) do out[i] = string.format("%s %g,%g", a.point, a.x, a.y) end
  return table.concat(out, " | ")
end

-- only absolute elements are positioned
t.assert_eq(anchors("top-2 left-4"), "nil", "no position class: not positioned")
t.assert_eq(anchors("relative top-2"), "nil", "relative: not positioned")
t.assert_eq(anchors("static top-2"), "nil", "static: not positioned")

-- single anchors (y grows upwards in WoW, so top insets are negative)
t.assert_eq(anchors("absolute"), "TOPLEFT 0,0", "absolute alone sits at the top left")
t.assert_eq(anchors("absolute top-2 left-4"), "TOPLEFT 16,-8", "top-2 left-4")
t.assert_eq(anchors("absolute right-2 bottom-2"), "BOTTOMRIGHT -8,8", "right-2 bottom-2")
t.assert_eq(anchors("absolute top-2 right-4"), "TOPRIGHT -16,-8", "top-2 right-4")
t.assert_eq(anchors("absolute left-2"), "TOPLEFT 8,0", "left only defaults the top to 0")
t.assert_eq(anchors("absolute bottom-1"), "BOTTOMLEFT 0,4", "bottom only defaults the left to 0")
t.assert_eq(anchors("absolute right-1"), "TOPRIGHT -4,0", "right only defaults the top to 0")

-- stretching between two edges
t.assert_eq(anchors("absolute inset-0"), "TOPLEFT 0,0 | BOTTOMRIGHT 0,0", "inset-0 fills the parent")
t.assert_eq(anchors("absolute inset-1"), "TOPLEFT 4,-4 | BOTTOMRIGHT -4,4", "inset-1")
t.assert_eq(anchors("absolute inset-x-0 top-[26px] bottom-0"), "TOPLEFT 0,-26 | BOTTOMRIGHT 0,0", "inset-x-0 with top and bottom")
t.assert_eq(anchors("absolute inset-x-1 top-2"), "TOPLEFT 4,-8 | TOPRIGHT -4,-8", "inset-x-1 top-2 stretches the width only")
t.assert_eq(anchors("absolute inset-y-1 left-2"), "TOPLEFT 8,-4 | BOTTOMLEFT 8,4", "inset-y-1 left-2 stretches the height only")
t.assert_eq(anchors("absolute inset-0 left-2"), "TOPLEFT 8,0 | BOTTOMRIGHT 0,0", "a later single edge overrides inset-0")

-- negative and arbitrary values
t.assert_eq(anchors("absolute -top-2 -left-2"), "TOPLEFT -8,8", "negative insets move outside the parent")
t.assert_eq(anchors("absolute top-[3px] left-[0.5rem]"), "TOPLEFT 8,-3", "arbitrary insets")
t.assert_eq(anchors("absolute -top-[1px] -right-[1px]"), "TOPRIGHT 1,1", "negative arbitrary insets")

-- centring: inset on both sides plus auto margins (as in CSS)
t.assert_eq(anchors("absolute inset-0 m-auto"), "CENTER 0,0", "inset-0 m-auto centres")
t.assert_eq(anchors("absolute inset-0 mx-auto"), "TOP 0,0 | BOTTOM 0,0", "mx-auto centres horizontally only")
t.assert_eq(anchors("absolute inset-y-0 my-auto left-2"), "LEFT 8,0", "my-auto with a left edge anchors at the left middle")
t.assert_eq(anchors("absolute inset-0 my-auto left-2"), "LEFT 8,0 | RIGHT 0,0", "inset-0 keeps the right edge, so the width still stretches")
t.assert_eq(anchors("absolute left-4 right-0 top-0 bottom-0 m-auto"), "CENTER 8,0", "offsets shift the centre by half the difference")
t.assert_eq(anchors("absolute top-2 bottom-0 my-auto left-0"), "LEFT 0,-4", "vertical offsets shift the middle")
t.assert_eq(anchors("absolute m-auto"), "TOPLEFT 0,0", "auto margins need insets on both sides, as in CSS")
t.assert_eq(anchors("absolute left-2 m-auto"), "TOPLEFT 8,0", "auto margins with a single edge do nothing")

-- margins are added to the inset of the edge that is used
t.assert_eq(anchors("absolute left-4 ml-2"), "TOPLEFT 24,0", "left-4 ml-2")
t.assert_eq(anchors("absolute right-4 mr-2"), "TOPRIGHT -24,0", "right-4 mr-2")
t.assert_eq(anchors("absolute top-2 -mt-1"), "TOPLEFT 0,-4", "a negative top margin moves the element up")
t.assert_eq(anchors("absolute bottom-2 mb-1"), "BOTTOMLEFT 0,12", "bottom-2 mb-1")
t.assert_eq(anchors("absolute -ml-2"), "TOPLEFT -8,0", "a negative margin without an inset moves it out of the parent")
t.assert_eq(anchors("absolute ml-2 mt-1"), "TOPLEFT 8,-4", "margins shift the default top-left position")
t.assert_eq(anchors("absolute right-1 ml-2 mt-1"), "TOPRIGHT -4,-4", "only the margin of the edge in use counts (ml is ignored with right-1)")
t.assert_eq(anchors("absolute inset-0 m-2"), "TOPLEFT 8,-8 | BOTTOMRIGHT -8,8", "margins pull a stretched element in from all edges")
t.assert_eq(anchors("absolute inset-x-0 top-0 mx-2"), "TOPLEFT 8,0 | TOPRIGHT -8,0", "mx-2 on a horizontal stretch")
t.assert_eq(anchors("absolute inset-0 -m-1"), "TOPLEFT -4,4 | BOTTOMRIGHT 4,-4", "negative margins grow a stretched element")
t.assert_eq(anchors("absolute left-[3px] ml-[2px]"), "TOPLEFT 5,0", "arbitrary values")

-- auto margins still centre; a fixed margin on one side replaces auto there
t.assert_eq(anchors("absolute inset-0 m-auto"), "CENTER 0,0", "m-auto is unchanged")
t.assert_eq(anchors("absolute inset-0 m-auto ml-2"), "LEFT 8,0 | RIGHT 0,0", "a fixed ml-2 makes the horizontal axis stretch again, vertical still centres")
t.assert_eq(anchors("absolute inset-0 ml-2 m-auto"), "CENTER 0,0", "a later m-auto wins over ml-2")

-- state variants can change the insets
local parsed = BZ.Parser.Parse("absolute top-2 hover:top-4")
local function resolvedAnchors(state)
  local a = BZ.Position.Anchors(BZ.Style.Resolve(parsed, state))
  return a[1].point .. " " .. a[1].x .. "," .. a[1].y
end
t.assert_eq(resolvedAnchors({}), "TOPLEFT 0,-8", "base inset")
t.assert_eq(resolvedAnchors({ hover = true }), "TOPLEFT 0,-16", "hover:top-4 changes the inset")

-- fractional and full insets need the parent size
local function at(classes, pw, ph)
  local list = BZ.Position.Anchors(BZ.Parser.Parse(classes).base, pw, ph)
  if not list then return "nil" end
  local out = {}
  for i, a in ipairs(list) do out[i] = string.format("%s %g,%g", a.point, a.x, a.y) end
  return table.concat(out, " | ")
end
t.assert_eq(at("absolute left-1/2 top-1/4", 200, 100), "TOPLEFT 100,-25", "left-1/2 top-1/4")
t.assert_eq(at("absolute right-1/4 bottom-full", 200, 100), "BOTTOMRIGHT -50,100", "right-1/4 bottom-full")
t.assert_eq(at("absolute -left-1/2", 200, 100), "TOPLEFT -100,0", "negative fraction")
t.assert_eq(at("absolute left-1/2 ml-2", 200, 100), "TOPLEFT 108,0", "margin is added to a percentage inset")
t.assert_eq(at("absolute inset-x-1/4 top-0", 200, 100), "TOPLEFT 50,0 | TOPRIGHT -50,0" == "" and "" or "TOPLEFT 50,0 | TOPRIGHT -50,0", "two percentage edges stretch")
t.assert_eq(at("absolute inset-x-1/4 inset-y-1/4 m-auto", 200, 100), "CENTER 0,0", "percentage insets and m-auto centre")
t.assert_eq(at("absolute left-1/2 top-2", nil, nil), "TOPLEFT 0,-8", "without a parent size the percentage edge counts as left out")
t.assert_eq(at("absolute left-1/2", 0, 0), "TOPLEFT 0,0", "a parent without a size resolves nothing")
t.assert_eq(at("absolute left-4", 200, 100), "TOPLEFT 16,0", "pixel insets ignore the parent")
t.assert_eq(BZ.Position.UsesParent(BZ.Parser.Parse("absolute left-1/2").base), true, "UsesParent: percentage inset")
t.assert_eq(BZ.Position.UsesParent(BZ.Parser.Parse("absolute left-2").base), false, "UsesParent: pixel inset")
t.assert_eq(BZ.Position.UsesParent(BZ.Parser.Parse("left-1/2").base), false, "UsesParent: not absolute")

-- translate: pixels or a share of the element's own size; css y grows downwards
local function moved(classes, pw, ph, ow, oh)
  local list = BZ.Position.Anchors(BZ.Parser.Parse(classes).base, pw, ph, ow, oh)
  local out = {}
  for i, a in ipairs(list) do out[i] = string.format("%s %g,%g", a.point, a.x, a.y) end
  return table.concat(out, " | ")
end
t.assert_eq(moved("absolute left-1/2 top-1/2 -translate-x-1/2 -translate-y-1/2", 200, 100, 40, 20), "TOPLEFT 80,-40", "centring with a half size translation")
t.assert_eq(moved("absolute left-2 top-2 translate-x-4 translate-y-1", nil, nil, nil, nil), "TOPLEFT 24,-12", "pixel translation needs no sizes")
t.assert_eq(moved("absolute translate-x-full translate-y-1/2", 200, 100, 40, 20), "TOPLEFT 40,-10", "full is the own width")
t.assert_eq(moved("absolute right-0 -translate-x-full", 200, 100, 40, 20), "TOPRIGHT -40,0", "moves a right anchored element left")
t.assert_eq(moved("absolute -translate-x-1/2", 200, 100, nil, nil), "TOPLEFT 0,0", "no own size: a share is ignored")
t.assert_eq(moved("absolute inset-x-0 top-0 translate-x-2", 200, 100, 40, 20), "TOPLEFT 8,0 | TOPRIGHT 8,0", "a stretched element moves as a whole")
t.assert_eq(BZ.Position.UsesSelf(BZ.Parser.Parse("absolute -translate-x-1/2").base), true, "UsesSelf: share of own size")
t.assert_eq(BZ.Position.UsesSelf(BZ.Parser.Parse("absolute translate-x-2").base), false, "UsesSelf: pixels")
t.assert_eq(BZ.Position.Anchors(BZ.Parser.Parse("translate-x-2").base, 1, 1, 1, 1), nil, "translate alone does not position")

t.finish()
