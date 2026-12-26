-- Arbitrary values, the [..] part of Tailwind classes such as w-[13px] or bg-[#1e293b]. Pure Lua.
--
-- Lengths: px and rem (1rem = 16px, the browser default); a bare 0 is allowed. Not supported: em,
-- calc(), negative values. Percentages are read by Percent (only sizes and insets take them).
-- Colours: #rgb, #rgba, #rrggbb, #rrggbbaa and rgb()/rgba() with comma separated parts.
Blazon = Blazon or {}
local BZ = Blazon

BZ.Values = BZ.Values or {}
local V = BZ.Values

local REM = 16

-- Whole numbers as integers, so 0.5rem is 8 and not 8.0 (Lua 5.4 prints floats with ".0").
local function clean(n)
  if n == math.floor(n) then return math.floor(n) end
  return n
end

--- "[13px]" -> "13px". nil when the token is not a non-empty [..] wrapper.
function V.Bracket(token)
  if type(token) ~= "string" then return nil end
  return token:match("^%[(.+)%]$")
end

--- "13px" / "0.5rem" / "0" -> pixels, or nil.
function V.Length(text)
  if type(text) ~= "string" then return nil end
  local num, unit = text:match("^(%d*%.?%d+)(%a*)$")
  if not num then return nil end
  local n = tonumber(num)
  if unit == "px" then return clean(n) end
  if unit == "rem" then return clean(n * REM) end
  if unit == "" and n == 0 then return 0 end
  return nil
end

--- "50%" -> 0.5 (a fraction of the parent), or nil. Over 100% is allowed, as in CSS.
function V.Percent(text)
  if type(text) ~= "string" then return nil end
  local num = text:match("^(%d*%.?%d+)%%$")
  if not num then return nil end
  return clean(tonumber(num) / 100)
end

--- "1.4" -> 1.4 (no unit), or nil.
function V.Number(text)
  if type(text) ~= "string" or not text:match("^%d*%.?%d+$") then return nil end
  return clean(tonumber(text))
end

local function hexByte(s) return tonumber(s, 16) / 255 end

--- "#1e293b" / "rgb(30,41,59)" -> { r, g, b, a } in 0..1, or nil.
function V.Color(text)
  if type(text) ~= "string" then return nil end

  local hex = text:match("^#(%x+)$")
  if hex then
    local n = #hex
    if n == 3 or n == 4 then
      local c = {}
      for i = 1, n do c[i] = hexByte(hex:sub(i, i):rep(2)) end
      return { c[1], c[2], c[3], c[4] or 1 }
    elseif n == 6 or n == 8 then
      return {
        hexByte(hex:sub(1, 2)), hexByte(hex:sub(3, 4)), hexByte(hex:sub(5, 6)),
        n == 8 and hexByte(hex:sub(7, 8)) or 1,
      }
    end
    return nil
  end

  local body = text:match("^rgba?%(([%d%.,]+)%)$")
  if body then
    local parts = {}
    for part in (body .. ","):gmatch("([^,]*),") do parts[#parts + 1] = tonumber(part) end
    if #parts ~= 3 and #parts ~= 4 then return nil end
    for i = 1, 3 do
      if not parts[i] or parts[i] > 255 then return nil end
    end
    local alpha = parts[4] or 1
    if alpha > 1 then return nil end
    return { parts[1] / 255, parts[2] / 255, parts[3] / 255, alpha }
  end
  return nil
end
