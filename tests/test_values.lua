local here = arg and arg[0] or "tests/test_values.lua"
local t = dofile((here:match("^(.*)[/\\]") or ".") .. "/helper.lua").new(here)

local BZ = t.load({ "Config.lua", "Values.lua" })
local V = BZ.Values

-- lengths: px and rem (1rem = 16px); bare 0 is allowed, other bare numbers are not (as in CSS)
t.assert_eq(V.Length("13px"), 13, "13px")
t.assert_eq(V.Length("0.5rem"), 8, "0.5rem")
t.assert_eq(V.Length("2rem"), 32, "2rem")
t.assert_eq(V.Length(".5rem"), 8, ".5rem")
t.assert_eq(V.Length("1.5px"), 1.5, "1.5px")
t.assert_eq(V.Length("0"), 0, "bare 0")
t.assert_eq(V.Length("13"), nil, "bare 13 is not a length")
t.assert_eq(V.Length("13em"), nil, "em is not supported")
t.assert_eq(V.Length("50%"), nil, "a percentage is not a length")
t.assert_eq(V.Length("-4px"), nil, "negative lengths are rejected")
t.assert_eq(V.Length(""), nil, "empty")
t.assert_eq(V.Length("px"), nil, "unit alone")
t.assert_eq(V.Length(nil), nil, "nil")

-- unitless numbers
t.assert_eq(V.Number("1.4"), 1.4, "1.4")
t.assert_eq(V.Number("3"), 3, "3")
t.assert_eq(V.Number("1.4px"), nil, "a length is not a plain number")
t.assert_eq(V.Number("x"), nil, "not a number")

-- colours
t.assert_color(V.Color("#fff"), { 1, 1, 1, 1 }, "#fff")
t.assert_color(V.Color("#1e293b"), { 0x1e / 255, 0x29 / 255, 0x3b / 255, 1 }, "#1e293b")
t.assert_color(V.Color("#1E293B"), { 0x1e / 255, 0x29 / 255, 0x3b / 255, 1 }, "upper case hex")
t.assert_color(V.Color("#f008"), { 1, 0, 0, 0x88 / 255 }, "#rgba short form")
t.assert_color(V.Color("#12345678"), { 0x12 / 255, 0x34 / 255, 0x56 / 255, 0x78 / 255 }, "#rrggbbaa")
t.assert_color(V.Color("rgb(30,41,59)"), { 30 / 255, 41 / 255, 59 / 255, 1 }, "rgb()")
t.assert_color(V.Color("rgba(255,0,0,0.5)"), { 1, 0, 0, 0.5 }, "rgba()")
t.assert_eq(V.Color("#ggg"), nil, "bad hex digits")
t.assert_eq(V.Color("#12345"), nil, "wrong hex length")
t.assert_eq(V.Color("rgb(1,2)"), nil, "rgb() needs three parts")
t.assert_eq(V.Color("rgb(300,0,0)"), nil, "rgb() channel out of range")
t.assert_eq(V.Color("red"), nil, "colour names are not arbitrary values")
t.assert_eq(V.Color(nil), nil, "nil")

-- percentages -> fraction of the parent
t.assert_eq(V.Percent("50%"), 0.5, "50%")
t.assert_eq(V.Percent("100%"), 1, "100%")
t.assert_eq(V.Percent("12.5%"), 0.125, "12.5%")
t.assert_eq(V.Percent("150%"), 1.5, "over 100% is allowed")
t.assert_eq(V.Percent("0%"), 0, "0%")
t.assert_eq(V.Percent("50"), nil, "no percent sign")
t.assert_eq(V.Percent("-5%"), nil, "negative percent")
t.assert_eq(V.Percent("%"), nil, "sign alone")
t.assert_eq(V.Percent(nil), nil, "nil percent")

-- the [..] wrapper
t.assert_eq(V.Bracket("[13px]"), "13px", "bracket contents")
t.assert_eq(V.Bracket("13px"), nil, "no bracket")
t.assert_eq(V.Bracket("[]"), nil, "empty bracket")
t.assert_eq(V.Bracket("[13px"), nil, "unclosed bracket")

t.finish()
