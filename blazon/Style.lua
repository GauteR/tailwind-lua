-- Merge a parsed class string with the active interaction states. Pure Lua (no WoW API).
--
--   Style.Resolve(parsed, { hover = true, active = false, disabled = false }) -> style table
--
-- Variant priority, lowest to highest: hover, active, disabled. A variant only overrides the
-- fields it sets. The result is a fresh table (the cached parse result is never mutated); nested
-- tables such as padding and colours are shared and must be treated as read-only.
Blazon = Blazon or {}
local BZ = Blazon

BZ.Style = BZ.Style or {}
local S = BZ.Style

local ORDER = { "hover", "active", "disabled" }

-- A size or an inset is either pixels or a percentage of the parent: a variant that sets one drops the other.
local TWINS = {
  { "width", "widthPct" }, { "height", "heightPct" },
  { "minWidth", "minWidthPct" }, { "maxWidth", "maxWidthPct" },
  { "minHeight", "minHeightPct" }, { "maxHeight", "maxHeightPct" },
  { "left", "leftPct" }, { "right", "rightPct" }, { "top", "topPct" }, { "bottom", "bottomPct" },
  { "translateX", "translateXPct" }, { "translateY", "translateYPct" },
}

function S.Resolve(parsed, state)
  local out = {}
  if not parsed then return out end
  for key, value in pairs(parsed.base) do out[key] = value end
  if not state then return out end
  for _, name in ipairs(ORDER) do
    local variant = parsed.variants[name]
    if state[name] and variant then
      for key, value in pairs(variant) do out[key] = value end
      for _, twin in ipairs(TWINS) do
        if variant[twin[1]] ~= nil then out[twin[2]] = nil end
        if variant[twin[2]] ~= nil then out[twin[1]] = nil end
      end
    end
  end
  return out
end
