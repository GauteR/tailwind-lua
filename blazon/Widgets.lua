-- Public widget API: Blazon.Box, Blazon.Text, Blazon.Button.
-- Always created. Addons that treat Blazon as optional check for Blazon.Box (nil when not installed).
--
--   local box = Blazon.Box(UIParent, "w-64 h-32 bg-slate-800 border border-slate-600 hover:bg-slate-700")
--   box:SetClasses("w-64 h-32 bg-slate-900")
--   local btn = Blazon.Button(box, "w-24 h-6 bg-slate-700 text-white hover:bg-slate-600 disabled:bg-slate-900", { text = "OK" })
Blazon = Blazon or {}
local BZ = Blazon

local P, S, A, L, K = BZ.Parser, BZ.Style, BZ.Apply, BZ.Layout, BZ.Contrast

-- Sizes Blazon gave a child (flex grow/shrink/stretch), with the natural size it had before. They
-- are not read back as the child's content size on the next layout.
local assigned = setmetatable({}, { __mode = "k" })

-- Size of a child for layout. FontStrings report their text size through GetStringWidth/Height
-- until they get an explicit size.
local function measure(child)
  local w, h = child:GetWidth(), child:GetHeight()
  local given = assigned[child]
  if given then
    if given.w and w == given.w then w = given.natW end
    if given.h and h == given.h then h = given.natH end
  end
  if (not w or w == 0) and child.GetStringWidth then w = child:GetStringWidth() end
  if (not h or h == 0) and child.GetStringHeight then h = child:GetStringHeight() end
  return { w or 0, h or 0 }
end

-- Position the children of a flex container, and fit the container to its content when it has no
-- width/height class.
local function relayout(frame)
  local bz = frame.bz
  local style = bz.style
  if not style or style.display ~= "flex" then return end

  -- absolute children position themselves and hidden ones take no space: neither is in the flow
  local flow = {}
  for _, child in ipairs(bz.children) do
    local cs = child.bz and child.bz.style
    if not (cs and (cs.position == "absolute" or cs.hidden == true)) then flow[#flow + 1] = child end
  end

  local sizes = {}
  for i, child in ipairs(flow) do
    sizes[i] = measure(child)
    local cs = child.bz and child.bz.style
    if cs then
      sizes[i].margin = cs.margin
      sizes[i].auto = cs.marginAuto
      sizes[i].grow, sizes[i].shrink, sizes[i].basis = cs.grow, cs.shrink, cs.basis
    end
    -- a child without a size class is never squeezed below its content
    if not (cs and cs.width) then sizes[i].minW = sizes[i][1] end
    if not (cs and cs.height) then sizes[i].minH = sizes[i][2] end
  end
  local result = L.Compute(style, sizes)

  for i, child in ipairs(flow) do
    local item = result.items[i]
    child:ClearAllPoints()
    child:SetPoint("TOPLEFT", frame, "TOPLEFT", item.x, -item.y)
    local given = assigned[child] or {}
    if item.w ~= sizes[i][1] then
      child:SetWidth(item.w)
      given.w, given.natW = item.w, sizes[i][1]
    else
      given.w = nil
    end
    if item.h ~= sizes[i][2] then
      child:SetHeight(item.h)
      given.h, given.natH = item.h, sizes[i][2]
    else
      given.h = nil
    end
    assigned[child] = given
  end
  if not style.width then frame:SetWidth(result.width) end
  if not style.height then frame:SetHeight(result.height) end
end

-- Config.STRICT: report text/background pairs below WCAG AA, once per classes + colours.
local reported = {}
local function colourKey(c) return c and (c[1] .. "," .. c[2] .. "," .. c[3] .. "," .. (c[4] or 1)) or "-" end
local function checkContrast(frame)
  if not (BZ.Config.STRICT and K and DEFAULT_CHAT_FRAME) then return end
  local style = frame.bz.style
  local verdict = K.Check(style)
  if not verdict or verdict.ok then return end
  local key = (frame.bz.classes or "") .. "|" .. colourKey(style.textColor) .. "|" .. colourKey(style.bg)
  if reported[key] then return end
  reported[key] = true
  DEFAULT_CHAT_FRAME:AddMessage(string.format(
    "Blazon: low contrast %.2f:1 (needs %.1f:1) in '%s'", verdict.ratio, verdict.required, frame.bz.classes or ""))
end

local function repaint(frame)
  local bz = frame.bz
  local s = bz.state
  bz.style = S.Resolve(bz.parsed, {
    hover = s.hover,
    active = s.pressed or s.locked,
    disabled = s.disabled,
  })
  if A.Frame(frame, bz.style) then relayout(frame) end
  checkContrast(frame)
end

local function hasStateVariants(parsed)
  local v = parsed.variants
  return v.hover ~= nil or v.active ~= nil or v.disabled ~= nil
end

-- HookScript keeps these handlers when callers later SetScript their own OnEnter/OnLeave.
local function ensureHooks(frame)
  local bz = frame.bz
  if bz.hooked then return end
  bz.hooked = true
  frame:EnableMouse(true)
  frame:HookScript("OnEnter", function()
    bz.state.hover = true
    repaint(frame)
  end)
  frame:HookScript("OnLeave", function()
    bz.state.hover = false
    bz.state.pressed = false
    repaint(frame)
  end)
  frame:HookScript("OnMouseDown", function()
    if not bz.state.disabled then
      bz.state.pressed = true
      repaint(frame)
    end
  end)
  frame:HookScript("OnMouseUp", function()
    bz.state.pressed = false
    repaint(frame)
  end)
end

local function attach(frame, classes, alwaysHook)
  frame.bz = { parsed = P.Parse(classes), classes = classes, state = {}, children = {} }
  -- Flex containers position the children added with Add (they must already be children of this
  -- frame). Without a flex class nothing is positioned.
  function frame:Add(child)
    table.insert(self.bz.children, child)
    relayout(self)
    return self
  end
  function frame:Relayout() relayout(self) end
  function frame:SetClasses(newClasses)
    self.bz.parsed = P.Parse(newClasses)
    self.bz.classes = newClasses
    if alwaysHook or hasStateVariants(self.bz.parsed) then ensureHooks(self) end
    repaint(self)
  end
  if alwaysHook or hasStateVariants(frame.bz.parsed) then ensureHooks(frame) end
  repaint(frame)
end

local function createFrame(kind, name, parent)
  local ok, frame = pcall(CreateFrame, kind, name, parent, "BackdropTemplate")
  if not ok or not frame then
    frame = CreateFrame(kind, name, parent)
  end
  return frame
end

--- Plain styled frame. opts: name.
function BZ.Box(parent, classes, opts)
  local frame = createFrame("Frame", opts and opts.name, parent)
  attach(frame, classes, false)
  return frame
end

--- Styled text. Takes the text classes plus w-* and h-* (needed for alignment). fs:SetClasses(classes)
--- restyles it. opts: font (font object name, default "GameFontHighlight").
function BZ.Text(parent, classes, text, opts)
  local fs = parent:CreateFontString(nil, "OVERLAY", (opts and opts.font) or "GameFontHighlight")
  A.WrapSetText(fs)
  fs:SetText(text or "")
  local function style(c)
    local resolved = S.Resolve(P.Parse(c), nil)
    fs.bz = { style = resolved } -- lets a flex parent see that this text is absolutely positioned
    return resolved
  end
  A.Text(fs, style(classes), true)
  function fs:SetClasses(newClasses)
    A.Text(self, style(newClasses), true)
  end
  return fs
end

--- Styled button with hover, pressed (active:) and disabled states. opts: name, text.
--- Keeps the usual Button API: SetText/GetText, Enable/Disable/SetEnabled, LockHighlight/
--- UnlockHighlight (marks a selected button through active:) and SetScript("OnClick").
function BZ.Button(parent, classes, opts)
  opts = opts or {}
  local btn = createFrame("Button", opts.name, parent)
  btn:RegisterForClicks("LeftButtonUp")

  local label = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  label:SetPoint("CENTER", 0, 0)
  A.WrapSetText(label)
  label:SetText(opts.text or "")
  btn.label = label

  local nativeEnable, nativeDisable = btn.Enable, btn.Disable
  function btn:Enable()
    nativeEnable(self)
    self.bz.state.disabled = false
    repaint(self)
  end
  function btn:Disable()
    nativeDisable(self)
    self.bz.state.disabled = true
    self.bz.state.pressed = false
    repaint(self)
  end
  function btn:SetEnabled(enabled)
    if enabled then self:Enable() else self:Disable() end
  end
  function btn:LockHighlight()
    self.bz.state.locked = true
    repaint(self)
  end
  function btn:UnlockHighlight()
    self.bz.state.locked = false
    repaint(self)
  end
  function btn:SetText(text) label:SetText(text or "") end
  function btn:GetText() return label:GetText() end

  attach(btn, classes, true)
  return btn
end
