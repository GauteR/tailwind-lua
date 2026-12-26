local here = arg and arg[0] or "tests/test_size.lua"
local t = dofile((here:match("^(.*)[/\\]") or ".") .. "/helper.lua").new(here)

local BZ = t.load({ "Config.lua", "Tokens.lua", "Values.lua", "Parser.lua", "Size.lua" })
local Z = BZ.Size

local function px(classes, pw, ph) return Z.Px(BZ.Parser.Parse(classes).base, pw, ph) end
local function resolve(classes, pw, ph, cw, ch)
  return Z.Resolve(BZ.Parser.Parse(classes).base, pw, ph, cw, ch)
end

-- pixels pass through, percentages use the parent size
local w, h = resolve("w-16 h-8", 200, 100)
t.assert_eq(string.format("%g,%g", w, h), "64,32", "pixel sizes are unchanged")
w, h = resolve("w-1/2 h-full", 200, 100)
t.assert_eq(string.format("%g,%g", w, h), "100,100", "fraction and full use the parent size")
w, h = resolve("w-[25%]", 200, 100)
t.assert_eq(w, 50, "arbitrary percentage")
t.assert_eq(h, nil, "no height class gives no height")

-- an unknown parent size leaves the percentage unresolved (treated as auto)
w, h = resolve("w-1/2 h-8", nil, nil)
t.assert_eq(w, nil, "percent width needs a parent width")
t.assert_eq(h, 32, "pixel height needs no parent")
w = resolve("w-full", 0, 0)
t.assert_eq(w, nil, "a parent with no size resolves nothing")

-- min and max clamp, min wins over max
w, h = resolve("w-1/2 max-w-[60px] min-h-[150px] h-8", 200, 100)
t.assert_eq(w, 60, "max-w clamps a percentage")
t.assert_eq(h, 150, "min-h raises a pixel height")
w = resolve("w-full min-w-[300px] max-w-[250px]", 200, 100)
t.assert_eq(w, 300, "min wins over max")
w = resolve("w-1/2 min-w-1/2 max-w-1/4", 200, 100)
t.assert_eq(w, 100, "percentage min and max")

-- without an own size, min/max clamp the current size
w, h = resolve("min-w-[100px] max-h-[10px]", 200, 100, 40, 50)
t.assert_eq(string.format("%g,%g", w, h), "100,10", "current size is clamped")
w = resolve("min-w-[100px]", 200, 100, 0, 0)
t.assert_eq(w, nil, "no own size and no current size gives nothing")
w = resolve("min-w-[100px]", 200, 100, nil, nil)
t.assert_eq(w, nil, "nil current size")

-- Px: every field in pixels, for the layout
local p = px("w-1/2 min-w-1/4 max-h-[20px]", 200, 100)
t.assert_eq(p.width, 100, "Px width")
t.assert_eq(p.minWidth, 50, "Px minWidth")
t.assert_eq(p.maxHeight, 20, "Px maxHeight")
t.assert_eq(p.height, nil, "Px height unset")

-- Clamp on its own
local cw, ch = Z.Clamp({ minWidth = 10, maxHeight = 5 }, 3, 9)
t.assert_eq(string.format("%g,%g", cw, ch), "10,5", "Clamp")
t.assert_eq(Z.Clamp({}, nil, nil), nil, "Clamp keeps nil")

-- UsesParent
t.assert_eq(Z.UsesParent(BZ.Parser.Parse("w-1/2").base), true, "w-1/2 uses the parent")
t.assert_eq(Z.UsesParent(BZ.Parser.Parse("min-h-full").base), true, "min-h-full uses the parent")
t.assert_eq(Z.UsesParent(BZ.Parser.Parse("w-4 max-w-[9px]").base), false, "pixels do not")
t.assert_eq(Z.UsesParent(nil), false, "nil style")

t.finish()
