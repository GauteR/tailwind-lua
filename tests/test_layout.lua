local here = arg and arg[0] or "tests/test_layout.lua"
local t = dofile((here:match("^(.*)[/\\]") or ".") .. "/helper.lua").new(here)

local BZ = t.load({ "Config.lua", "Tokens.lua", "Values.lua", "Parser.lua", "Layout.lua" })
local L = BZ.Layout

local function compute(classes, sizes)
  return L.Compute(BZ.Parser.Parse(classes).base, sizes)
end
local function pos(r)
  local out = {}
  for i, it in ipairs(r.items) do out[i] = string.format("%g,%g,%g,%g", it.x, it.y, it.w, it.h) end
  return table.concat(out, " ")
end
local function size(r) return r.width .. "x" .. r.height end

local A, B, C = { 10, 20 }, { 30, 40 }, { 50, 10 }

-- row with gap; the container fits its content
local r = compute("flex gap-2", { A, B })
t.assert_eq(pos(r), "0,0,10,20 18,0,30,40", "row with gap-2 (8px)")
t.assert_eq(size(r), "48x40", "auto size = 10+8+30 wide, tallest item high")

-- column
r = compute("flex flex-col gap-1", { A, B })
t.assert_eq(pos(r), "0,0,10,20 0,24,30,40", "column with gap-1 (4px)")
t.assert_eq(size(r), "30x64", "column auto size")

-- padding offsets everything and grows the auto size
r = compute("flex p-2", { A })
t.assert_eq(pos(r), "8,8,10,20", "padding offsets the first item")
t.assert_eq(size(r), "26x36", "padding is added to the auto size")
t.assert_eq(pos(compute("flex pl-4 pt-1", { A })), "16,4,10,20", "per-side padding")

-- explicit size wins over content size
t.assert_eq(size(compute("flex w-32 h-16", { A })), "128x64", "explicit container size")

-- justify on the main axis: container 100 wide (w-25), A+B = 40, free = 60
t.assert_eq(pos(compute("flex w-25", { A, B })), "0,0,10,20 10,0,30,40", "justify defaults to start")
t.assert_eq(pos(compute("flex justify-center w-25", { A, B })), "30,0,10,20 40,0,30,40", "justify-center")
t.assert_eq(pos(compute("flex justify-end w-25", { A, B })), "60,0,10,20 70,0,30,40", "justify-end")
-- between: A+B+C = 90, free 10, two gaps => 5 each
t.assert_eq(pos(compute("flex justify-between w-25", { A, B, C })), "0,0,10,20 15,0,30,40 50,0,50,10", "justify-between")
-- between with a single item behaves like start
t.assert_eq(pos(compute("flex justify-between w-25", { A })), "0,0,10,20", "justify-between with one item")
-- between never goes below the gap when content overflows
t.assert_eq(pos(compute("flex justify-between gap-1 w-10", { A, B })), "0,0,10,20 14,0,30,40", "justify-between keeps gap on overflow")
-- center with overflow centres around the middle (like CSS)
t.assert_eq(pos(compute("flex justify-center w-2", { A })), "-1,0,10,20", "justify-center with overflow goes negative (w-2 = 8px, item 10px)")

-- justify in a column uses the height: container 64 high (h-16), A+B = 60 + 0 gap, free 4
t.assert_eq(pos(compute("flex flex-col justify-end h-16", { A, B })), "0,4,10,20 0,24,30,40", "column justify-end")

-- items on the cross axis: row container 100 high (h-25)
t.assert_eq(pos(compute("flex h-25", { A, B })), "0,0,10,20 10,0,30,40", "items defaults to start")
t.assert_eq(pos(compute("flex items-center h-25", { A, B })), "0,40,10,20 10,30,30,40", "items-center")
t.assert_eq(pos(compute("flex items-end h-25", { A, B })), "0,80,10,20 10,60,30,40", "items-end")
t.assert_eq(pos(compute("flex items-stretch h-25", { A, B })), "0,0,10,100 10,0,30,100", "items-stretch fills the cross axis")
-- stretch with an auto-sized container stretches to the tallest item
t.assert_eq(pos(compute("flex items-stretch", { A, B })), "0,0,10,40 10,0,30,40", "items-stretch to the tallest item")
-- stretch in a column changes widths
t.assert_eq(pos(compute("flex flex-col items-stretch w-20", { A, B })), "0,0,80,20 0,20,80,40", "column items-stretch sets widths")

-- stretch respects padding
t.assert_eq(pos(compute("flex items-stretch h-25 p-2", { A })), "8,8,10,84", "stretch fills the padded inner height")

-- empty container: just padding / explicit size
r = compute("flex p-2", {})
t.assert_eq(#r.items, 0, "no items")
t.assert_eq(size(r), "16x16", "empty container is padding only")

-- non-flex style is treated as the default row layout (callers decide whether to lay out)
t.assert_eq(pos(L.Compute({}, { A, B })), "0,0,10,20 10,0,30,40", "empty style behaves like a plain row")

-- sizes are not mutated
local input = { A }
compute("flex items-stretch h-25", input)
t.assert_eq(input[1][2], 20, "input sizes are not mutated")


-- margins: a size entry carries an optional margin (and auto flags), taken from the child's classes
local function withMargin(size, classes)
  local st = BZ.Parser.Parse(classes).base
  return { size[1], size[2], margin = st.margin, auto = st.marginAuto }
end
local MA = withMargin(A, "ml-2 mr-4") -- 10x20, 8 left, 16 right
local MB = withMargin(B, "mt-1 mb-3") -- 30x40, 4 top, 12 bottom

-- margin grows the outer size on the main axis
r = compute("flex", { MA, B })
t.assert_eq(pos(r), "8,0,10,20 34,0,30,40", "row: margins offset the item and the next one")
t.assert_eq(size(r), "64x40", "row: auto size includes margins (8+10+16+30)")
-- gap and margin add up
t.assert_eq(pos(compute("flex gap-2", { MA, B })), "8,0,10,20 42,0,30,40", "gap adds to margins")
-- cross-axis margin grows the cross size and offsets the item
r = compute("flex", { MB, A })
t.assert_eq(pos(r), "0,4,30,40 30,0,10,20", "row: top margin offsets the item")
t.assert_eq(size(r), "40x56", "row: auto height = tallest outer box (4+40+12)")
-- column
r = compute("flex flex-col", { MB, A })
t.assert_eq(pos(r), "0,4,30,40 0,56,10,20", "column: vertical margins on the main axis")
t.assert_eq(size(r), "30x76", "column: auto size")
r = compute("flex flex-col", { MA, B })
t.assert_eq(pos(r), "8,0,10,20 0,20,30,40", "column: left margin offsets on the cross axis")
t.assert_eq(size(r), "34x60", "column: auto width = widest outer box (8+10+16)")
-- padding plus margin
t.assert_eq(pos(compute("flex p-2", { MA })), "16,8,10,20", "padding and margin add up")
-- negative margin overlaps and shrinks the outer size
local NEG = withMargin(A, "-ml-2")
r = compute("flex", { A, NEG })
t.assert_eq(pos(r), "0,0,10,20 2,0,10,20", "negative margin pulls the item back")
t.assert_eq(size(r), "12x20", "negative margin shrinks the auto size")
-- justify uses outer sizes: container 100 wide, MA outer 34, B 30, free 36
t.assert_eq(pos(compute("flex justify-end w-25", { MA, B })), "44,0,10,20 70,0,30,40", "justify-end with margins")
t.assert_eq(pos(compute("flex justify-center w-25", { MA, B })), "26,0,10,20 52,0,30,40", "justify-center with margins")
t.assert_eq(pos(compute("flex justify-between w-25", { MA, B })), "8,0,10,20 70,0,30,40", "justify-between with margins")
-- items on the cross axis use the outer box: container 100 high, MB outer 56
t.assert_eq(pos(compute("flex items-center h-25", { MB })), "0,26,30,40", "items-center centres the outer box (4 + (100-56)/2)")
t.assert_eq(pos(compute("flex items-end h-25", { MB })), "0,48,30,40", "items-end puts the outer box at the end")
t.assert_eq(pos(compute("flex items-stretch h-25", { MB })), "0,4,30,84", "items-stretch fills what the margins leave")

-- auto margins
local AUTO_L = withMargin(A, "ml-auto")
local AUTO_LR = withMargin(A, "mx-auto")
-- container 100 wide: A is 10, so 90 is free
t.assert_eq(pos(compute("flex w-25", { AUTO_L })), "90,0,10,20", "ml-auto pushes the item to the end")
t.assert_eq(pos(compute("flex w-25", { AUTO_LR })), "45,0,10,20", "mx-auto centres the item")
t.assert_eq(pos(compute("flex w-25", { A, AUTO_L })), "0,0,10,20 90,0,10,20", "ml-auto on the last item pushes only it")
t.assert_eq(pos(compute("flex w-25", { AUTO_L, AUTO_L })), "40,0,10,20 90,0,10,20", "two auto margins share the free space")
t.assert_eq(pos(compute("flex justify-center w-25", { AUTO_L })), "90,0,10,20", "auto margins win over justify")
t.assert_eq(pos(compute("flex w-2", { AUTO_L })), "0,0,10,20", "auto margins are 0 without free space")
t.assert_eq(size(compute("flex", { AUTO_L })), "10x20", "auto margins add nothing to the auto size")
-- fixed margins are taken out before the free space is shared
local AUTO_LM = withMargin(A, "ml-auto mr-2")
t.assert_eq(pos(compute("flex w-25", { AUTO_LM })), "82,0,10,20", "ml-auto with mr-2")
-- cross axis: container 100 high
local AUTO_T = withMargin(A, "mt-auto")
local AUTO_Y = withMargin(A, "my-auto")
t.assert_eq(pos(compute("flex h-25", { AUTO_T })), "0,80,10,20", "mt-auto pushes the item down")
t.assert_eq(pos(compute("flex h-25", { AUTO_Y })), "0,40,10,20", "my-auto centres vertically")
t.assert_eq(pos(compute("flex items-stretch h-25", { AUTO_Y })), "0,40,10,20", "auto margins prevent stretch")
-- column main axis
t.assert_eq(pos(compute("flex flex-col h-25", { AUTO_T })), "0,80,10,20", "column: mt-auto pushes down")

-- a width without a height fits the height to the content (and the other way round)
t.assert_eq(size(compute("flex w-32", { A })), "128x20", "row with only a width: height fits the content")
t.assert_eq(size(compute("flex flex-col h-32", { A })), "10x128", "column with only a height: width fits the content")

-- space-x / space-y: added before every child but the first, on that axis
t.assert_eq(pos(compute("flex space-x-2", { A, B })), "0,0,10,20 18,0,30,40", "row with space-x-2")
t.assert_eq(size(compute("flex space-x-2", { A, B })), "48x40", "space-x grows the auto size")
t.assert_eq(pos(compute("flex flex-col space-y-1", { A, B })), "0,0,10,20 0,24,30,40", "column with space-y-1")
t.assert_eq(size(compute("flex flex-col space-y-1", { A, B })), "30x64", "space-y grows the auto size")
t.assert_eq(pos(compute("flex space-x-2", { A })), "0,0,10,20", "a single child gets no space")
t.assert_eq(pos(compute("flex space-x-2", { A, B, C })), "0,0,10,20 18,0,30,40 56,0,50,10", "the space is added before each child after the first")
-- the other axis: space-y in a row offsets every child but the first downwards
r = compute("flex space-y-2", { A, B })
t.assert_eq(pos(r), "0,0,10,20 10,8,30,40", "space-y in a row")
t.assert_eq(size(r), "40x48", "space-y in a row grows the height")
r = compute("flex flex-col space-x-2", { A, B })
t.assert_eq(pos(r), "0,0,10,20 8,20,30,40", "space-x in a column")
t.assert_eq(size(r), "38x60", "space-x in a column grows the width")
-- negative
t.assert_eq(pos(compute("flex -space-x-2", { A, B })), "0,0,10,20 2,0,30,40", "negative space overlaps")
-- adds to gap and margins
t.assert_eq(pos(compute("flex gap-2 space-x-2", { A, B })), "0,0,10,20 26,0,30,40", "space-x adds to gap")
t.assert_eq(pos(compute("flex space-x-2", { MA, B })), "8,0,10,20 42,0,30,40", "space-x adds to margins")
-- padding and justify
t.assert_eq(pos(compute("flex p-2 space-x-2", { A, B })), "8,8,10,20 26,8,30,40", "padding and space-x")
t.assert_eq(pos(compute("flex justify-end w-25 space-x-2", { A, B })), "52,0,10,20 70,0,30,40", "justify-end counts the space")
t.assert_eq(pos(compute("flex justify-between space-x-1 w-25", { A, B, C })), "0,0,10,20 15,0,30,40 50,0,50,10", "justify-between spreads what space-x leaves")
-- an explicit margin on the same axis is kept
t.assert_eq(pos(compute("flex space-x-2", { withMargin(A, "ml-1"), withMargin(B, "ml-1") })), "4,0,10,20 26,0,30,40", "space-x and ml-1 add up")

-- flex grow and shrink: a size entry carries grow / shrink / basis from the child's classes, and
-- optionally minW / minH (the smallest size it may be squeezed to)
local function child(size, classes, min)
  local st = BZ.Parser.Parse(classes).base
  return {
    size[1], size[2], margin = st.margin, auto = st.marginAuto,
    grow = st.grow, shrink = st.shrink, basis = st.basis, minW = min and min[1], minH = min and min[2],
  }
end
local G = function(sz, cls, min) return child(sz, cls or "flex-1", min) end

-- grow: free space is shared by grow factor (container 100 wide)
t.assert_eq(pos(compute("flex w-25", { G(A) })), "0,0,100,20", "flex-1 fills the container")
t.assert_eq(pos(compute("flex w-25", { G(A), G(B) })), "0,0,50,20 50,0,50,40", "two flex-1 split equally (basis 0)")
t.assert_eq(pos(compute("flex w-25", { A, G(B) })), "0,0,10,20 10,0,90,40", "a fixed child keeps its size, flex-1 takes the rest")
t.assert_eq(pos(compute("flex w-25", { child(A, "grow"), child(B, "grow-2") })), "0,0,30,20 30,0,70,40", "grow factors share the free space on top of the content size")
t.assert_eq(pos(compute("flex w-25", { child(A, "flex-auto"), B })), "0,0,70,20 70,0,30,40", "flex-auto grows from its content size")
t.assert_eq(pos(compute("flex w-25", { child(A, "grow-0"), B })), "0,0,10,20 10,0,30,40", "grow-0 does not grow")
t.assert_eq(pos(compute("flex w-25", { G(A, "flex-none"), G(B) })), "0,0,10,20 10,0,90,40", "flex-none stays at its size")
t.assert_eq(pos(compute("flex w-25", { A, B })), "0,0,10,20 10,0,30,40", "without grow nothing changes")
-- gap, margins, padding and space-x are taken out first
t.assert_eq(pos(compute("flex w-25 gap-2", { G(A), G(B) })), "0,0,46,20 54,0,46,40", "gap is taken out before sharing")
t.assert_eq(pos(compute("flex w-25", { G(A, "flex-1 ml-2 mr-4") })), "8,0,76,20", "margins (8 + 16) are taken out before sharing")
t.assert_eq(pos(compute("flex w-25 p-2", { G(A) })), "8,8,84,20", "padding is taken out before sharing")
t.assert_eq(pos(compute("flex w-25 space-x-2", { G(A), G(B) })), "0,0,46,20 54,0,46,40", "space-x is taken out before sharing")
-- column: the height is the main axis
t.assert_eq(pos(compute("flex flex-col h-25", { G(A), G(B) })), "0,0,10,50 0,50,30,50", "column grows the heights")
-- grow wins over justify and auto margins
t.assert_eq(pos(compute("flex w-25 justify-end", { G(A), B })), "0,0,70,20 70,0,30,40", "no free space is left for justify")
t.assert_eq(pos(compute("flex w-25", { G(A), child(B, "ml-auto") })), "0,0,70,20 70,0,30,40", "auto margins get 0 when a child grows")
-- an auto-sized container fits the content: nothing to grow into
r = compute("flex", { G(A), B })
t.assert_eq(pos(r), "0,0,10,20 10,0,30,40", "no grow without an explicit size")
t.assert_eq(size(r), "40x40", "the auto size uses the content size, not the basis")
-- the floor: a growing child is never squeezed below minW
t.assert_eq(pos(compute("flex w-25", { G(A, nil, { 10, 0 }), G(B, nil, { 70, 0 }) })), "0,0,30,20 30,0,70,40", "a child at its floor takes its size, the rest shares what is left")
t.assert_eq(pos(compute("flex w-5", { G(A, nil, { 10, 0 }), G(B, nil, { 30, 0 }) })), "0,0,10,20 10,0,30,40", "floors win when the container is too small")
t.assert_eq(pos(compute("flex w-25", { G(A, "flex-1 grow-0", { 12, 0 }) })), "0,0,12,20", "a basis-0 child that does not grow gets its floor")
t.assert_eq(pos(compute("flex flex-col h-25", { G(A, nil, { 0, 70 }), G(B) })), "0,0,10,70 0,70,30,30", "column floors use minH")

-- shrink: overflow is taken in proportion to shrink x size (container 20 wide)
t.assert_eq(pos(compute("flex w-5", { child(A, "shrink"), child(B, "shrink") })), "0,0,5,20 5,0,15,40", "shrink in proportion to the size")
t.assert_eq(pos(compute("flex w-5", { A, B })), "0,0,10,20 10,0,30,40", "without shrink overflow stays")
t.assert_eq(pos(compute("flex w-5", { child(A, "shrink"), child(B, "shrink-0") })), "0,0,0,20 0,0,30,40", "shrink-0 keeps its size; the other gives up to 0")
t.assert_eq(pos(compute("flex w-5", { child(A, "shrink", { 8, 0 }), child(B, "shrink-0") })), "0,0,8,20 8,0,30,40", "shrink stops at the floor")
t.assert_eq(pos(compute("flex w-5 gap-2", { child(A, "shrink"), child(B, "shrink") })), "0,0,3,20 11,0,9,40", "gap is taken out before shrinking")
t.assert_eq(pos(compute("flex w-5", { child(A, "flex-initial"), child(B, "flex-initial") })), "0,0,5,20 5,0,15,40", "flex-initial shrinks")
t.assert_eq(pos(compute("flex w-25", { child(A, "shrink"), child(B, "shrink") })), "0,0,10,20 10,0,30,40", "shrink does not grow")
t.assert_eq(pos(compute("flex flex-col h-[30px]", { child(A, "shrink"), child(B, "shrink") })), "0,0,10,10 0,10,30,20", "column shrinks the heights")
-- sizes are not mutated
local flexInput = { G(A) }
compute("flex w-25", flexInput)
t.assert_eq(flexInput[1][1], 10, "grow does not mutate the input sizes")

-- gap-x / gap-y without wrapping: gap-x is the space between items in a row, gap-y in a column
t.assert_eq(pos(compute("flex gap-x-2", { A, B })), "0,0,10,20 18,0,30,40", "gap-x in a row")
t.assert_eq(pos(compute("flex gap-y-2", { A, B })), "0,0,10,20 10,0,30,40", "gap-y has no effect in a one-line row")
t.assert_eq(pos(compute("flex flex-col gap-y-1", { A, B })), "0,0,10,20 0,24,30,40", "gap-y in a column")
t.assert_eq(pos(compute("flex flex-col gap-x-2", { A, B })), "0,0,10,20 0,20,30,40", "gap-x has no effect in a one-line column")
t.assert_eq(pos(compute("flex gap-4 gap-x-1", { A, B })), "0,0,10,20 14,0,30,40", "gap-x overrides gap on its axis")

-- flex-wrap: lines break when the next item does not fit the inner main size
r = compute("flex flex-wrap w-25", { A, B, C })
t.assert_eq(pos(r), "0,0,10,20 10,0,30,40 40,0,50,10", "everything fits on one line (90 of 100)")
t.assert_eq(size(r), "100x40", "one line: the height is the tallest item")
r = compute("flex flex-wrap w-10", { A, B, C })
t.assert_eq(pos(r), "0,0,10,20 10,0,30,40 0,40,50,10", "C does not fit next to A and B (40 wide) and starts a new line")
t.assert_eq(size(r), "40x50", "the auto height is the lines stacked (40 + 10)")
r = compute("flex flex-wrap w-10 gap-x-1 gap-y-2", { A, B, C })
t.assert_eq(pos(r), "0,0,10,20 0,28,30,40 0,76,50,10", "gap-x counts when breaking, gap-y goes between the lines")
t.assert_eq(size(r), "40x86", "20 + 8 + 40 + 8 + 10")
t.assert_eq(pos(compute("flex flex-wrap w-10 gap-4 gap-x-0", { A, B, C })), "0,0,10,20 10,0,30,40 0,56,50,10", "gap-x overrides gap between items; gap still separates the lines")
t.assert_eq(pos(compute("flex flex-wrap w-10 gap-4 gap-y-0", { A, B, C })), "0,0,10,20 0,20,30,40 0,60,50,10", "gap-y overrides gap between the lines")
r = compute("flex flex-wrap w-5", { A, B, C })
t.assert_eq(pos(r), "0,0,10,20 0,20,30,40 0,60,50,10", "an item wider than the line gets a line of its own")
t.assert_eq(size(r), "20x70", "the container keeps its explicit width")
t.assert_eq(pos(compute("flex flex-wrap w-[60px]", { A, B, C })), "0,0,10,20 10,0,30,40 0,40,50,10", "a w-[60px] row: A + B on the first line, C on the second")
-- per line justify and items
t.assert_eq(pos(compute("flex flex-wrap justify-end w-[60px]", { A, B, C })), "20,0,10,20 30,0,30,40 10,40,50,10", "justify-end works per line")
t.assert_eq(pos(compute("flex flex-wrap justify-between w-[60px]", { A, B, C })), "0,0,10,20 30,0,30,40 0,40,50,10", "justify-between works per line")
t.assert_eq(pos(compute("flex flex-wrap items-center w-[60px]", { A, B, C })), "0,10,10,20 10,0,30,40 0,40,50,10", "items-center centres in the height of its own line")
t.assert_eq(pos(compute("flex flex-wrap items-stretch w-[60px]", { A, B, C })), "0,0,10,40 10,0,30,40 0,40,50,10", "items-stretch fills the height of its own line")
t.assert_eq(pos(compute("flex flex-wrap items-end w-[60px]", { A, B, C })), "0,20,10,20 10,0,30,40 0,40,50,10", "items-end aligns to the bottom of its own line")
-- padding, explicit height, margins
r = compute("flex flex-wrap w-[60px] p-2", { A, B, C })
t.assert_eq(pos(r), "8,8,10,20 18,8,30,40 8,48,50,10", "padding offsets the lines and narrows the inner width (44)")
t.assert_eq(size(r), "60x66", "padding is added to the stacked lines")
t.assert_eq(size(compute("flex flex-wrap w-10 h-[100px]", { A, B, C })), "40x100", "an explicit height is kept")
t.assert_eq(pos(compute("flex flex-wrap w-[60px]", { MA, B })), "8,0,10,20 0,20,30,40", "margins count towards the line width (34 + 30 > 60): B goes to the next line")
-- column: lines are columns, the height is the main axis
r = compute("flex flex-col flex-wrap h-[60px]", { A, B, C })
t.assert_eq(pos(r), "0,0,10,20 0,20,30,40 30,0,50,10", "column wrap starts a new column; it sits after the widest item of the first")
t.assert_eq(size(r), "80x60", "auto width = the columns side by side")
t.assert_eq(pos(compute("flex flex-col flex-wrap h-[60px] gap-x-2", { A, B, C })), "0,0,10,20 0,20,30,40 38,0,50,10", "gap-x is the space between columns")
-- no explicit main size: one line, like a plain flex
r = compute("flex flex-wrap", { A, B, C })
t.assert_eq(pos(r), "0,0,10,20 10,0,30,40 40,0,50,10", "an auto-sized box does not wrap")
t.assert_eq(size(r), "90x40", "and fits its content")
-- empty and single
t.assert_eq(size(compute("flex flex-wrap w-25", {})), "100x0", "empty wrap container")
t.assert_eq(pos(compute("flex flex-wrap w-25", { A })), "0,0,10,20", "one item")
-- grow works per line
t.assert_eq(pos(compute("flex flex-wrap w-[60px]", { G(A, nil, { 10, 0 }), B, C })), "0,0,30,20 30,0,30,40 0,40,50,10", "flex-1 fills the rest of its own line")
t.assert_eq(pos(compute("flex flex-wrap w-[60px]", { G(A, nil, { 10, 0 }), G(B, "flex-1", { 30, 0 }), G(C, "flex-1", { 50, 0 }) })), "0,0,30,20 30,0,30,40 0,40,60,10", "floors decide where lines break (10 + 30, then 50), and each line then fills its width")

t.finish()
