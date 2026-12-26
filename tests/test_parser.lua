local here = arg and arg[0] or "tests/test_parser.lua"
local t = dofile((here:match("^(.*)[/\\]") or ".") .. "/helper.lua").new(here)

local BZ = t.load({ "Config.lua", "Tokens.lua", "Values.lua", "Parser.lua" })
local P = BZ.Parser

local function box(c) return { c[1], c[2], c[3], c[4] } end
local function sides(s) return s and (s.top .. "," .. s.right .. "," .. s.bottom .. "," .. s.left) or "nil" end

-- empty / non-string input
local r = P.Parse("")
t.assert_eq(next(r.base), nil, "empty string gives empty base style")
t.assert_eq(#r.unknown, 0, "empty string has no unknown classes")
t.assert_eq(next(P.Parse(nil).base), nil, "nil input gives empty base style")

-- padding
r = P.Parse("p-4")
t.assert_eq(sides(r.base.padding), "16,16,16,16", "p-4")
r = P.Parse("px-2 py-1")
t.assert_eq(sides(r.base.padding), "4,8,4,8", "px-2 py-1")
r = P.Parse("p-4 pt-0")
t.assert_eq(sides(r.base.padding), "0,16,16,16", "later pt-0 overrides p-4 top")

-- size
r = P.Parse("w-64 h-8")
t.assert_eq(r.base.width, 256, "w-64")
t.assert_eq(r.base.height, 32, "h-8")
r = P.Parse("size-10")
t.assert_eq(r.base.width .. "x" .. r.base.height, "40x40", "size-10")

-- colours
r = P.Parse("bg-slate-800")
t.assert_color(r.base.bg, { 0x1e / 255, 0x29 / 255, 0x3b / 255, 1 }, "bg-slate-800")
r = P.Parse("bg-black/50")
t.assert_color(r.base.bg, { 0, 0, 0, 0.5 }, "bg-black/50")
r = P.Parse("text-white")
t.assert_color(r.base.textColor, { 1, 1, 1, 1 }, "text-white")
r = P.Parse("text-sm")
t.assert_eq(r.base.fontSize, 14, "text-sm is a font size")
t.assert_eq(r.base.textColor, nil, "text-sm is not a colour")

-- border
r = P.Parse("border border-slate-600")
t.assert_eq(r.base.borderWidth, 1, "border = 1px")
t.assert_color(r.base.borderColor, { 0x47 / 255, 0x55 / 255, 0x69 / 255, 1 }, "border-slate-600")
r = P.Parse("border-2")
t.assert_eq(r.base.borderWidth, 2, "border-2")

-- radius
t.assert_eq(P.Parse("rounded").base.radius, 4, "rounded")
t.assert_eq(P.Parse("rounded-lg").base.radius, 8, "rounded-lg")

-- flex
r = P.Parse("flex flex-col gap-2 justify-between items-center")
t.assert_eq(r.base.display, "flex", "flex")
t.assert_eq(r.base.direction, "column", "flex-col")
t.assert_eq(r.base.gap, 8, "gap-2")
t.assert_eq(r.base.justify, "between", "justify-between")
t.assert_eq(r.base.items, "center", "items-center")
t.assert_eq(P.Parse("flex").base.direction, "row", "flex defaults to row")

-- variants
r = P.Parse("bg-slate-800 hover:bg-slate-700 disabled:bg-slate-900")
t.assert_color(r.base.bg, { 0x1e / 255, 0x29 / 255, 0x3b / 255, 1 }, "base bg unaffected by variants")
t.assert_color(r.variants.hover.bg, { 0x33 / 255, 0x41 / 255, 0x55 / 255, 1 }, "hover:bg-slate-700")
t.assert_color(r.variants.disabled.bg, { 0x0f / 255, 0x17 / 255, 0x2a / 255, 1 }, "disabled:bg-slate-900")
t.assert_eq(r.variants.active, nil, "no active variant when not used")

-- unknown classes are reported, valid ones still apply
r = P.Parse("p-4 banana bg-nope-500 hover:wat")
t.assert_eq(sides(r.base.padding), "16,16,16,16", "valid class still applied next to unknown ones")
t.assert_eq(table.concat(r.unknown, " "), "banana bg-nope-500 hover:wat", "unknown classes reported in order")

-- unknown variant prefix is unknown
r = P.Parse("sm:p-4")
t.assert_eq(r.unknown[1], "sm:p-4", "unsupported variant prefix reported")

-- whitespace tolerance
r = P.Parse("  p-1   w-8\tflex ")
t.assert_eq(r.base.width, 32, "extra whitespace is ignored")

-- cache returns the same table for the same string
t.assert_eq(P.Parse("p-4 w-8"), P.Parse("p-4 w-8"), "result is cached per class string")

-- strict mode calls the handler once per unknown class on first parse only
local seen = {}
P.SetUnknownHandler(function(cls) seen[#seen + 1] = cls end)
P.Parse("zzz-1 p-2")
P.Parse("zzz-1 p-2")
P.SetUnknownHandler(nil)
t.assert_eq(table.concat(seen, ","), "zzz-1", "unknown handler fires once (cached afterwards)")

-- STRICT config reports unknown classes to chat when no handler is set
local lines = {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, msg) lines[#lines + 1] = msg end }
P.Parse("strict-off-1")
t.assert_eq(#lines, 0, "STRICT = false stays silent")
BZ.Config.STRICT = true
P.Parse("strict-on-1 p-2")
t.assert_eq(#lines, 1, "STRICT = true reports one line per unknown class")
t.assert_eq(lines[1]:find("strict-on-1", 1, true) ~= nil, true, "report names the unknown class")
BZ.Config.STRICT = false
DEFAULT_CHAT_FRAME = nil

-- text alignment
t.assert_eq(P.Parse("text-left").base.textAlign, "left", "text-left")
t.assert_eq(P.Parse("text-center").base.textAlign, "center", "text-center")
t.assert_eq(P.Parse("text-right").base.textAlign, "right", "text-right")
t.assert_eq(P.Parse("align-top").base.verticalAlign, "top", "align-top")
t.assert_eq(P.Parse("align-middle").base.verticalAlign, "middle", "align-middle")
t.assert_eq(P.Parse("align-bottom").base.verticalAlign, "bottom", "align-bottom")
r = P.Parse("text-center text-sm text-white")
t.assert_eq(r.base.textAlign .. r.base.fontSize, "center14", "alignment does not disturb size and colour")
t.assert_eq(#r.unknown, 0, "text-center is not reported as unknown")

-- line height
t.assert_eq(P.Parse("leading-none").base.leading.mult, 1, "leading-none")
t.assert_eq(P.Parse("leading-tight").base.leading.mult, 1.25, "leading-tight")
t.assert_eq(P.Parse("leading-snug").base.leading.mult, 1.375, "leading-snug")
t.assert_eq(P.Parse("leading-normal").base.leading.mult, 1.5, "leading-normal")
t.assert_eq(P.Parse("leading-relaxed").base.leading.mult, 1.625, "leading-relaxed")
t.assert_eq(P.Parse("leading-loose").base.leading.mult, 2, "leading-loose")
t.assert_eq(P.Parse("leading-6").base.leading.px, 24, "leading-6 is 24px")
t.assert_eq(#P.Parse("leading-banana").unknown, 1, "unknown leading value")

-- wrapping and truncation
t.assert_eq(P.Parse("truncate").base.wrap, false, "truncate turns wrapping off")
t.assert_eq(P.Parse("whitespace-nowrap").base.wrap, false, "whitespace-nowrap")
t.assert_eq(P.Parse("whitespace-normal").base.wrap, true, "whitespace-normal")
t.assert_eq(P.Parse("line-clamp-3").base.maxLines, 3, "line-clamp-3")
t.assert_eq(P.Parse("line-clamp-none").base.maxLines, 0, "line-clamp-none")
t.assert_eq(#P.Parse("line-clamp-x").unknown, 1, "bad line-clamp value")

-- text shadow (Tailwind v4.1 names)
r = P.Parse("text-shadow-md")
t.assert_eq(r.base.shadowOffset.x .. "," .. r.base.shadowOffset.y, "2,-2", "text-shadow-md offset (y negative = down in WoW)")
t.assert_eq(P.Parse("text-shadow-sm").base.shadowOffset.x, 1, "text-shadow-sm")
t.assert_eq(P.Parse("text-shadow-lg").base.shadowOffset.x, 3, "text-shadow-lg")
t.assert_eq(P.Parse("text-shadow-none").base.shadowOffset.x, 0, "text-shadow-none")
r = P.Parse("text-shadow-red-500")
t.assert_color(r.base.shadowColor, { 0xef / 255, 0x44 / 255, 0x44 / 255, 1 }, "text-shadow-<colour> sets only the colour")
t.assert_eq(r.base.shadowOffset, nil, "colour alone leaves the offset to the default")
t.assert_eq(#P.Parse("text-shadow-banana").unknown, 1, "unknown shadow value")

-- case
t.assert_eq(P.Parse("uppercase").base.transform, "uppercase", "uppercase")
t.assert_eq(P.Parse("lowercase").base.transform, "lowercase", "lowercase")
t.assert_eq(P.Parse("capitalize").base.transform, "capitalize", "capitalize")
t.assert_eq(P.Parse("normal-case").base.transform, "none", "normal-case")

-- accepted no-ops: Tailwind defaults that WoW text already has
r = P.Parse("font-normal not-italic")
t.assert_eq(#r.unknown + #r.unsupported, 0, "font-normal and not-italic are accepted")
t.assert_eq(next(r.base), nil, "and change nothing")

-- valid Tailwind that WoW cannot do: reported as unsupported with a reason, not as unknown
r = P.Parse("font-bold italic tracking-wide font-mono p-2")
t.assert_eq(table.concat(r.unsupported, " "), "font-bold italic tracking-wide font-mono", "unsupported classes are listed in order")
t.assert_eq(#r.unknown, 0, "unsupported classes are not unknown")
t.assert_eq(r.base.padding ~= nil, true, "supported classes next to them still apply")
t.assert_eq(type(P.UnsupportedReason("tracking-widest")), "string", "unsupported classes have a reason")
t.assert_eq(P.UnsupportedReason("p-2"), nil, "supported classes have no reason")
t.assert_eq(P.UnsupportedReason("banana"), nil, "unknown classes have no reason")
t.assert_eq(P.Parse("hover:italic").unsupported[1], "hover:italic", "unsupported class behind a variant")

-- handler gets the reason for unsupported classes only
local got = {}
P.SetUnknownHandler(function(cls, reason) got[#got + 1] = cls .. "=" .. tostring(reason ~= nil) end)
P.Parse("zzz-handler font-black")
P.SetUnknownHandler(nil)
t.assert_eq(table.concat(got, ","), "zzz-handler=false,font-black=true", "handler: reason only for unsupported")

-- strict mode words the two cases differently
lines = {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, msg) lines[#lines + 1] = msg end }
BZ.Config.STRICT = true
P.Parse("strict-unknown-2 tracking-tight")
BZ.Config.STRICT = false
DEFAULT_CHAT_FRAME = nil
t.assert_eq(#lines, 2, "strict reports unknown and unsupported")
t.assert_eq(lines[1]:find("unknown class", 1, true) ~= nil, true, "unknown wording")
t.assert_eq(lines[2]:find("not supported", 1, true) ~= nil, true, "unsupported wording")

-- arbitrary values (Tailwind [..] syntax): px and rem lengths, hex and rgb colours
local function sides2(s) return s and (s.top .. "," .. s.right .. "," .. s.bottom .. "," .. s.left) or "nil" end
r = P.Parse("w-[13px] h-[2rem]")
t.assert_eq(r.base.width .. "x" .. r.base.height, "13x32", "w-[13px] h-[2rem]")
t.assert_eq(sides2(P.Parse("p-[6px] px-[0.5rem]").base.padding), "6,8,6,8", "p-[6px] px-[0.5rem]")
t.assert_eq(P.Parse("gap-[6px]").base.gap, 6, "gap-[6px]")
r = P.Parse("size-[10px]")
t.assert_eq(r.base.width .. "x" .. r.base.height, "10x10", "size-[10px]")
t.assert_color(P.Parse("bg-[#1e293b]").base.bg, { 0x1e / 255, 0x29 / 255, 0x3b / 255, 1 }, "bg-[#hex]")
t.assert_color(P.Parse("bg-[#1e293b]/50").base.bg, { 0x1e / 255, 0x29 / 255, 0x3b / 255, 0.5 }, "bg-[#hex]/50 sets the alpha")
t.assert_color(P.Parse("bg-[rgb(30,41,59)]").base.bg, { 30 / 255, 41 / 255, 59 / 255, 1 }, "bg-[rgb()]")
t.assert_color(P.Parse("bg-[#12345678]").base.bg, { 0x12 / 255, 0x34 / 255, 0x56 / 255, 0x78 / 255 }, "bg-[#rrggbbaa]")
t.assert_eq(P.Parse("border-[3px]").base.borderWidth, 3, "border-[3px]")
t.assert_color(P.Parse("border-[#ff0000]").base.borderColor, { 1, 0, 0, 1 }, "border-[#hex] is a colour")
t.assert_eq(P.Parse("rounded-[5px]").base.radius, 5, "rounded-[5px]")
t.assert_eq(P.Parse("text-[18px]").base.fontSize, 18, "text-[18px] is a size")
t.assert_color(P.Parse("text-[#ff0000]").base.textColor, { 1, 0, 0, 1 }, "text-[#hex] is a colour")
t.assert_eq(P.Parse("text-[length:18px]").base.fontSize, 18, "text-[length:..] hint")
t.assert_color(P.Parse("text-[color:#fff]").base.textColor, { 1, 1, 1, 1 }, "text-[color:..] hint")
t.assert_eq(P.Parse("leading-[1.4]").base.leading.mult, 1.4, "leading-[1.4] is a multiplier")
t.assert_eq(P.Parse("leading-[20px]").base.leading.px, 20, "leading-[20px] is pixels")
t.assert_eq(P.Parse("line-clamp-[4]").base.maxLines, 4, "line-clamp-[4]")
t.assert_color(P.Parse("text-shadow-[#ff0000]").base.shadowColor, { 1, 0, 0, 1 }, "text-shadow-[#hex]")
t.assert_color(P.Parse("hover:bg-[#fff]").variants.hover.bg, { 1, 1, 1, 1 }, "arbitrary values work behind a variant")

-- font files: forward slashes become backslashes, the file must be .ttf or .otf
t.assert_eq(P.Parse("font-[Fonts/ARIALN.TTF]").base.fontFile, "Fonts\\ARIALN.TTF", "font-[path] with forward slashes")
t.assert_eq(P.Parse("font-[Fonts\\FRIZQT__.TTF]").base.fontFile, "Fonts\\FRIZQT__.TTF", "font-[path] keeps backslashes and underscores")
t.assert_eq(#P.Parse("font-[Fonts/readme.txt]").unknown, 1, "font-[..] needs a .ttf or .otf file")
t.assert_eq(#P.Parse("font-[nope]").unknown, 1, "font-[nope] is unknown")

-- invalid arbitrary values are unknown, and do not hide the valid classes beside them
r = P.Parse("w-[13em] w-[x%] bg-[red] w-[] w-[13px p-2")
t.assert_eq(#r.unknown, 5, "five invalid arbitrary values reported")
t.assert_eq(r.base.width, nil, "none of them set a width")
t.assert_eq(r.base.padding ~= nil, true, "valid classes still apply")

-- position, insets, auto margins, layers
r = P.Parse("absolute top-2 right-4 bottom-1 left-0")
t.assert_eq(r.base.position .. ":" .. r.base.top .. "," .. r.base.right .. "," .. r.base.bottom .. "," .. r.base.left, "absolute:8,16,4,0", "absolute with four insets")
r = P.Parse("inset-2")
t.assert_eq(r.base.top .. "," .. r.base.right .. "," .. r.base.bottom .. "," .. r.base.left, "8,8,8,8", "inset-2 sets all four")
r = P.Parse("inset-x-1 inset-y-2")
t.assert_eq(r.base.left .. "," .. r.base.right .. "," .. r.base.top .. "," .. r.base.bottom, "4,4,8,8", "inset-x and inset-y")
r = P.Parse("-top-2 -left-[3px]")
t.assert_eq(r.base.top .. "," .. r.base.left, "-8,-3", "negative insets, including arbitrary ones")
t.assert_eq(P.Parse("relative").base.position, "relative", "relative")
t.assert_eq(P.Parse("static").base.position, "static", "static")
r = P.Parse("m-auto")
t.assert_eq(tostring(r.base.autoX) .. tostring(r.base.autoY), "truetrue", "m-auto")
r = P.Parse("mx-auto")
t.assert_eq(tostring(r.base.autoX) .. tostring(r.base.autoY), "truenil", "mx-auto")
r = P.Parse("my-auto")
t.assert_eq(tostring(r.base.autoX) .. tostring(r.base.autoY), "niltrue", "my-auto")
t.assert_eq(P.Parse("z-10").base.zIndex, 10, "z-10")
t.assert_eq(P.Parse("z-0").base.zIndex, 0, "z-0")
t.assert_eq(P.Parse("-z-10").base.zIndex, -10, "-z-10")
t.assert_eq(P.Parse("z-[5]").base.zIndex, 5, "z-[5]")
t.assert_eq(P.Parse("z-[high]").base.strata, "HIGH", "z-[high] is a frame strata")
t.assert_eq(P.Parse("z-[DIALOG]").base.strata, "DIALOG", "strata names are case-insensitive")
t.assert_eq(P.Parse("z-[fullscreen_dialog]").base.strata, "FULLSCREEN_DIALOG", "z-[fullscreen_dialog]")
r = P.Parse("z-auto")
t.assert_eq(#r.unknown + #r.unsupported, 0, "z-auto is accepted")
r = P.Parse("top-banana z-banana z-[banana] inset-[x] m-banana top-2")
t.assert_eq(#r.unknown, 5, "invalid position classes are unknown")
t.assert_eq(r.base.top, 8, "and the valid one still applies")
t.assert_eq(P.Parse("hover:absolute").variants.hover.position, "absolute", "position behind a variant parses")

-- frame behaviour: visibility, opacity, pointer events, clipping
t.assert_eq(P.Parse("hidden").base.hidden, true, "hidden")
t.assert_eq(P.Parse("block").base.hidden, false, "block shows")
r = P.Parse("hidden hover:flex")
t.assert_eq(r.variants.hover.hidden, false, "hover:flex shows a hidden element, as display does in CSS")
t.assert_eq(r.variants.hover.display, "flex", "and still sets display flex")
t.assert_eq(P.Parse("invisible").base.opacity, 0, "invisible = opacity 0")
t.assert_eq(#P.Parse("visible").unknown, 0, "visible is accepted")
t.assert_eq(P.Parse("opacity-50").base.opacity, 0.5, "opacity-50")
t.assert_eq(P.Parse("opacity-0").base.opacity, 0, "opacity-0")
t.assert_eq(P.Parse("opacity-100").base.opacity, 1, "opacity-100")
t.assert_eq(P.Parse("opacity-[0.3]").base.opacity, 0.3, "opacity-[0.3]")
t.assert_eq(#P.Parse("opacity-101 opacity-[1.5] opacity-x").unknown, 3, "invalid opacity values are unknown")
t.assert_eq(P.Parse("pointer-events-none").base.pointerEvents, "none", "pointer-events-none")
t.assert_eq(P.Parse("pointer-events-auto").base.pointerEvents, "auto", "pointer-events-auto")
t.assert_eq(P.Parse("overflow-hidden").base.clip, true, "overflow-hidden")
t.assert_eq(P.Parse("overflow-visible").base.clip, false, "overflow-visible")
t.assert_eq(#P.Parse("overflow-scroll").unknown, 1, "overflow-scroll is unknown")

-- margin
r = P.Parse("m-4")
t.assert_eq(sides(r.base.margin), "16,16,16,16", "m-4")
r = P.Parse("mx-2 my-1")
t.assert_eq(sides(r.base.margin), "4,8,4,8", "mx-2 my-1")
r = P.Parse("mt-1 mr-2 mb-3 ml-4")
t.assert_eq(sides(r.base.margin), "4,8,12,16", "per-side margins")
r = P.Parse("m-4 mt-0")
t.assert_eq(sides(r.base.margin), "0,16,16,16", "later mt-0 overrides m-4 top")
t.assert_eq(sides(P.Parse("-ml-2").base.margin), "0,0,0,-8", "negative margin")
t.assert_eq(sides(P.Parse("-m-0").base.margin), "0,0,0,0", "-m-0 stays 0")
t.assert_eq(sides(P.Parse("m-[13px]").base.margin), "13,13,13,13", "m-[13px]")
t.assert_eq(sides(P.Parse("-mt-[3px]").base.margin), "-3,0,0,0", "-mt-[3px]")
t.assert_eq(sides(P.Parse("hover:m-2").variants.hover.margin), "8,8,8,8", "hover:m-2")
t.assert_eq(#P.Parse("m-foo").unknown, 1, "m-foo is unknown")
t.assert_eq(#P.Parse("m-[abc]").unknown, 1, "m-[abc] is unknown")
t.assert_eq(#P.Parse("m-[-3px]").unknown, 1, "negative brackets are not Tailwind syntax")
t.assert_eq(P.Parse("m-4").base.margin ~= nil and P.Parse("m-4").base.padding == nil, true, "margin does not set padding")
-- space-x / space-y
t.assert_eq(P.Parse("space-x-2").base.spaceX, 8, "space-x-2")
t.assert_eq(P.Parse("space-y-4").base.spaceY, 16, "space-y-4")
t.assert_eq(P.Parse("space-x-2").base.spaceY, nil, "space-x leaves space-y alone")
t.assert_eq(P.Parse("-space-x-1").base.spaceX, -4, "negative space-x")
t.assert_eq(P.Parse("space-x-[6px]").base.spaceX, 6, "space-x-[6px]")
t.assert_eq(P.Parse("-space-y-[0.5rem]").base.spaceY, -8, "-space-y-[0.5rem]")
t.assert_eq(P.Parse("space-x-0").base.spaceX, 0, "space-x-0")
t.assert_eq(P.Parse("space-x-px").base.spaceX, 1, "space-x-px")
t.assert_eq(P.Parse("hover:space-x-4").variants.hover.spaceX, 16, "hover:space-x-4")
t.assert_eq(#P.Parse("space-x-foo").unknown, 1, "space-x-foo is unknown")
t.assert_eq(#P.Parse("space-z-2").unknown, 1, "space-z-2 is unknown")
t.assert_eq(#P.Parse("space-x-reverse").unknown, 1, "space-x-reverse is not supported yet")
t.assert_eq(P.Parse("space-x-2").base.margin, nil, "space-x is not a margin")

-- auto margins
r = P.Parse("ml-auto")
t.assert_eq(r.base.marginAuto.left, true, "ml-auto")
t.assert_eq(r.base.marginAuto.right, nil, "ml-auto leaves right alone")
t.assert_eq(#r.unknown, 0, "ml-auto is known")
r = P.Parse("mt-auto mb-auto mr-auto")
t.assert_eq(r.base.marginAuto.top and r.base.marginAuto.bottom and r.base.marginAuto.right, true, "mt/mb/mr-auto")
r = P.Parse("mx-auto")
t.assert_eq(r.base.autoX and r.base.marginAuto.left and r.base.marginAuto.right, true, "mx-auto keeps autoX and sets both sides")
t.assert_eq(r.base.marginAuto.top, nil, "mx-auto leaves top alone")
r = P.Parse("m-auto")
t.assert_eq(r.base.autoX and r.base.autoY, true, "m-auto keeps autoX and autoY")
t.assert_eq(r.base.marginAuto.top and r.base.marginAuto.bottom and r.base.marginAuto.left and r.base.marginAuto.right, true, "m-auto sets all sides")
r = P.Parse("ml-auto ml-2")
t.assert_eq(r.base.marginAuto.left, nil, "a later fixed margin replaces auto")
t.assert_eq(r.base.margin.left, 8, "and sets the value")
r = P.Parse("ml-2 ml-auto")
t.assert_eq(r.base.marginAuto.left, true, "a later auto replaces the fixed margin")
t.assert_eq(r.base.margin.left, 0, "which counts as 0")

-- full, fraction and percentage sizes, min/max sizes
r = P.Parse("w-full h-1/2")
t.assert_eq(r.base.widthPct, 1, "w-full")
t.assert_eq(r.base.width, nil, "w-full has no pixel width")
t.assert_eq(r.base.heightPct, 0.5, "h-1/2")
r = P.Parse("w-1/3")
t.assert_eq(math.abs(r.base.widthPct - 1 / 3) < 1e-9, true, "w-1/3")
r = P.Parse("w-[50%] h-[25%]")
t.assert_eq(r.base.widthPct .. "," .. r.base.heightPct, "0.5,0.25", "arbitrary percentages")
r = P.Parse("size-full")
t.assert_eq(r.base.widthPct .. "," .. r.base.heightPct, "1,1", "size-full")
r = P.Parse("size-1/2")
t.assert_eq(r.base.widthPct .. "," .. r.base.heightPct, "0.5,0.5", "size-1/2")
r = P.Parse("w-64 w-1/2")
t.assert_eq(r.base.width, nil, "a later fraction replaces the pixel width")
t.assert_eq(r.base.widthPct, 0.5, "later fraction wins")
r = P.Parse("w-1/2 w-64")
t.assert_eq(r.base.widthPct, nil, "a later pixel width replaces the fraction")
t.assert_eq(r.base.width, 256, "later pixel width wins")
r = P.Parse("w-3/2 w-1/0 w-full/2 w-[abc%] w-1/")
t.assert_eq(#r.unknown, 5, "invalid fractions are unknown classes")
r = P.Parse("min-w-0 max-w-[200px] min-h-8 max-h-full")
t.assert_eq(r.base.minWidth, 0, "min-w-0")
t.assert_eq(r.base.maxWidth, 200, "max-w-[200px]")
t.assert_eq(r.base.minHeight, 32, "min-h-8")
t.assert_eq(r.base.maxHeightPct, 1, "max-h-full")
t.assert_eq(r.base.maxHeight, nil, "max-h-full has no pixel value")
r = P.Parse("min-w-1/2")
t.assert_eq(r.base.minWidthPct, 0.5, "min-w-1/2")
r = P.Parse("min-w-foo max-h-min")
t.assert_eq(#r.unknown, 2, "unknown min/max values")
r = P.Parse("hover:w-full")
t.assert_eq(r.variants.hover.widthPct, 1, "hover:w-full")

-- fractional and full insets
r = P.Parse("absolute left-1/2 top-full right-[25%] -bottom-1/4")
t.assert_eq(r.base.leftPct .. "," .. r.base.topPct .. "," .. r.base.rightPct .. "," .. r.base.bottomPct, "0.5,1,0.25,-0.25", "fractions, full, arbitrary percentages and negatives")
t.assert_eq(r.base.left, nil, "a percentage inset has no pixel value")
r = P.Parse("inset-full")
t.assert_eq(r.base.leftPct .. "," .. r.base.rightPct .. "," .. r.base.topPct .. "," .. r.base.bottomPct, "1,1,1,1", "inset-full sets all four")
r = P.Parse("inset-x-1/2 inset-y-[10%]")
t.assert_eq(r.base.leftPct .. "," .. r.base.rightPct .. "," .. r.base.topPct .. "," .. r.base.bottomPct, "0.5,0.5,0.1,0.1", "inset-x and inset-y")
r = P.Parse("left-1/2 left-4")
t.assert_eq(r.base.leftPct, nil, "a later pixel inset replaces the percentage")
t.assert_eq(r.base.left, 16, "later pixel inset wins")
r = P.Parse("left-4 left-1/2")
t.assert_eq(r.base.left, nil, "a later percentage replaces the pixel inset")
r = P.Parse("left-3/2 top-1/0 right-[x%]")
t.assert_eq(#r.unknown, 3, "invalid fractional insets are unknown")
r = P.Parse("hover:left-1/2")
t.assert_eq(r.variants.hover.leftPct, 0.5, "hover:left-1/2")

-- translate
r = P.Parse("translate-x-4 -translate-y-2 translate-y-[10px]")
t.assert_eq(r.base.translateX, 16, "translate-x-4")
t.assert_eq(r.base.translateY, 10, "later translate-y-[10px] replaces -translate-y-2")
r = P.Parse("-translate-x-1/2 translate-y-full")
t.assert_eq(r.base.translateXPct .. "," .. r.base.translateYPct, "-0.5,1", "fractions of the own size")
t.assert_eq(r.base.translateX, nil, "no pixel translation")
r = P.Parse("-translate-x-[3px] translate-x-px")
t.assert_eq(r.base.translateX, 1, "translate-x-px")
r = P.Parse("translate-x-3/2 translate-z-1 translate-x-foo translate-1")
t.assert_eq(#r.unknown, 4, "invalid translate classes are unknown")
r = P.Parse("hover:-translate-y-1/2")
t.assert_eq(r.variants.hover.translateYPct, -0.5, "hover:-translate-y-1/2")

t.finish()
