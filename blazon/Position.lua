-- Absolute positioning maths (Tailwind: absolute, top-*, right-*, bottom-*, left-*, inset-*, m-auto).
-- Pure Lua (no WoW API): a style table in, a list of anchors out.
--
--   Position.Anchors(style, parentW, parentH, ownW, ownH) -> { { point = "TOPLEFT", x = 16, y = -8 }, ... } or nil
--
-- An inset can be a share of the parent (left-1/2, inset-full: style.leftPct ...), which needs the
-- parent size. Without a usable parent size (nil or not above 0) such an edge counts as left out.
--
-- translate-x-* / translate-y-* then move every anchor, by pixels or by a share of the element's own
-- size (ownW, ownH: -translate-x-1/2 centres a left-1/2 element). As in CSS, y grows downwards there.
-- A share without a usable own size is ignored.
--
-- Offsets are relative to the same point of the parent; y grows upwards in WoW, so a top inset of
-- 8 becomes y = -8. Only style.position == "absolute" is positioned. As in CSS, an edge you leave out
-- defaults to 0 on that axis, two opposite edges stretch the element, and auto margins centre it
-- only when both opposite edges are set (inset-0 m-auto). Margins (m-*, mt-* ...) are added to the
-- inset of the edge in use; a margin on an edge that is not used is ignored.
Blazon = Blazon or {}
local BZ = Blazon

BZ.Position = BZ.Position or {}
local Pos = BZ.Position

local NO_MARGIN = { top = 0, right = 0, bottom = 0, left = 0 }

-- Auto margins on both sides of an axis. A fixed margin on one side replaces auto there (the
-- parser clears that side), so m-auto ml-2 no longer centres. Hand-built styles without
-- marginAuto fall back to autoX / autoY.
local function centred(style, flag, a, b)
  local auto = style.marginAuto
  if auto then return auto[a] and auto[b] end
  return style[flag]
end

-- Horizontal and vertical choices as lists of { kind, offset }. A margin is added to the inset of
-- the edge that is used, so an edge you leave out defaults to 0 plus its margin.
-- Pixels of one edge: its pixel inset, else its share of the parent.
local function edge(style, key, base)
  local v = style[key]
  if v ~= nil then return v end
  local pct = style[key .. "Pct"]
  if pct ~= nil and type(base) == "number" and base > 0 then return pct * base end
  return nil
end

local function horizontal(style, parentW)
  local m = style.margin or NO_MARGIN
  local l, r = edge(style, "left", parentW), edge(style, "right", parentW)
  if l and r then
    if centred(style, "autoX", "left", "right") then return { { "CENTER", (l + m.left - (r + m.right)) / 2 } } end
    return { { "LEFT", l + m.left }, { "RIGHT", -(r + m.right) } }
  end
  if r then return { { "RIGHT", -(r + m.right) } } end
  return { { "LEFT", (l or 0) + m.left } }
end

local function vertical(style, parentH)
  local m = style.margin or NO_MARGIN
  local t, b = edge(style, "top", parentH), edge(style, "bottom", parentH)
  if t and b then
    if centred(style, "autoY", "top", "bottom") then return { { "MIDDLE", (b + m.bottom - (t + m.top)) / 2 } } end
    return { { "TOP", -(t + m.top) }, { "BOTTOM", b + m.bottom } }
  end
  if b then return { { "BOTTOM", b + m.bottom } } end
  return { { "TOP", -((t or 0) + m.top) } }
end

-- WoW point name for a vertical and a horizontal kind: TOP + LEFT = TOPLEFT, MIDDLE + CENTER = CENTER.
local function pointName(v, h)
  if v == "MIDDLE" and h == "CENTER" then return "CENTER" end
  if v == "MIDDLE" then return h end
  if h == "CENTER" then return v end
  return v .. h
end

--- True when the style is absolute and an inset is a share of the parent.
function Pos.UsesParent(style)
  if not style or style.position ~= "absolute" then return false end
  return style.leftPct ~= nil or style.rightPct ~= nil or style.topPct ~= nil or style.bottomPct ~= nil
end

--- True when the style is absolute and a translation is a share of the element's own size.
function Pos.UsesSelf(style)
  if not style or style.position ~= "absolute" then return false end
  return style.translateXPct ~= nil or style.translateYPct ~= nil
end

function Pos.Anchors(style, parentW, parentH, ownW, ownH)
  if not style or style.position ~= "absolute" then return nil end
  local hs, vs = horizontal(style, parentW), vertical(style, parentH)
  local tx, ty = edge(style, "translateX", ownW) or 0, edge(style, "translateY", ownH) or 0

  -- both axes stretch: two opposite corners define the whole box
  if #hs == 2 and #vs == 2 then
    return {
      { point = "TOPLEFT", x = hs[1][2] + tx, y = vs[1][2] - ty },
      { point = "BOTTOMRIGHT", x = hs[2][2] + tx, y = vs[2][2] - ty },
    }
  end

  local out = {}
  for _, v in ipairs(vs) do
    for _, h in ipairs(hs) do
      out[#out + 1] = { point = pointName(v[1], h[1]), x = h[2] + tx, y = v[2] - ty }
    end
  end
  return out
end
