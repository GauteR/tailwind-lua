-- Minimal fake of the WoW frame API, enough to run Apply/Widgets outside the client.
-- Not a test (name does not match test_*.lua).
local M = {}

local function newTexture()
  local tex = { color = nil, allPoints = false }
  function tex:SetAllPoints() self.allPoints = true end
  function tex:SetColorTexture(r, g, b, a) self.color = { r, g, b, a } end
  function tex:SetPoint(point, rel, relPoint, x, y) self.point = { point, rel, relPoint, x, y } end
  function tex:ClearAllPoints() self.point = nil end
  function tex:SetSize(w, h) self.w, self.h = w, h end
  function tex:Show() self.shown = true end
  function tex:Hide() self.shown = false end
  function tex:IsShown() return self.shown ~= false end
  return tex
end

local function newFontString()
  local fs = {
    text = "", textColor = { 1, 0.82, 0, 1 }, font = { "Fonts\\FRIZQT__.TTF", 12, "" },
    justifyH = "CENTER", justifyV = "MIDDLE", spacing = 0, wordWrap = true, maxLines = 0,
    shadowColor = { 0, 0, 0, 0 }, shadowOffset = { 0, 0 },
  }
  fs.points = {}
  function fs:SetPoint(point, rel, relPoint, x, y)
    self.points[#self.points + 1] = { point, rel, relPoint, x, y }
    self.anchorSets = (self.anchorSets or 0) + 1
  end
  function fs:GetParent() return self.parent end
  function fs:SetAlpha(v) self.alpha = v end
  function fs:GetAlpha() return self.alpha or 1 end
  function fs:Show() self.shown = true end
  function fs:Hide() self.shown = false end
  function fs:IsShown() return self.shown ~= false end
  function fs:ClearAllPoints() self.points = {} end
  function fs:GetWidth() return self.width or 0 end
  function fs:GetHeight() return self.height or 0 end
  function fs:GetStringWidth() return self.stringWidth or 0 end
  function fs:GetStringHeight() return self.stringHeight or 0 end
  function fs:SetWidth(w) self.width = w end
  function fs:SetHeight(h) self.height = h end
  function fs:SetText(text) self.text = text end
  function fs:GetText() return self.text end
  function fs:SetTextColor(r, g, b, a) self.textColor = { r, g, b, a } end
  function fs:GetFont() return self.font[1], self.font[2], self.font[3] end
  function fs:SetFont(path, size, flags)
    if self.failFont then error("invalid font file") end
    self.font = { path, size, flags }
  end
  function fs:GetTextColor() return self.textColor[1], self.textColor[2], self.textColor[3], self.textColor[4] end
  function fs:SetJustifyH(v) self.justifyH = v end
  function fs:GetJustifyH() return self.justifyH end
  function fs:SetJustifyV(v) self.justifyV = v end
  function fs:GetJustifyV() return self.justifyV end
  function fs:SetSpacing(v) self.spacing = v end
  function fs:GetSpacing() return self.spacing end
  function fs:SetWordWrap(v) self.wordWrap = v end
  function fs:CanWordWrap() return self.wordWrap end
  function fs:SetMaxLines(v) self.maxLines = v end
  function fs:GetMaxLines() return self.maxLines end
  function fs:SetShadowColor(r, g, b, a) self.shadowColor = { r, g, b, a or 1 } end
  function fs:GetShadowColor() return self.shadowColor[1], self.shadowColor[2], self.shadowColor[3], self.shadowColor[4] end
  function fs:SetShadowOffset(x, y) self.shadowOffset = { x, y } end
  function fs:GetShadowOffset() return self.shadowOffset[1], self.shadowOffset[2] end
  return fs
end

-- opts.noBackdrop = true: BackdropTemplate creation fails (like a client without it).
function M.install(opts)
  opts = opts or {}
  local env = { frames = {}, fontStrings = {} }

  function CreateFrame(kind, name, parent, template)
    if template == "BackdropTemplate" and opts.noBackdrop then
      error("unknown template: BackdropTemplate")
    end
    local f = { kind = kind, name = name, parent = parent, template = template, calls = {}, hooks = {},
      scripts = {}, textures = {}, points = {}, enabled = true, protected = false, events = {} }
    if template == "BackdropTemplate" then
      function f:SetBackdrop(b) self.backdrop = b; self.backdropSets = (self.backdropSets or 0) + 1 end
      function f:SetBackdropColor(r, g, b, a) self.backdropColor = { r, g, b, a } end
      function f:SetBackdropBorderColor(r, g, b, a) self.backdropBorderColor = { r, g, b, a } end
    end
    function f:SetSize(w, h) self.width, self.height = w, h end
    function f:SetWidth(w) self.width = w end
    function f:SetHeight(h) self.height = h end
    function f:SetPoint(point, rel, relPoint, x, y)
      self.points[#self.points + 1] = { point, rel, relPoint, x, y }
      self.anchorSets = (self.anchorSets or 0) + 1
    end
    function f:ClearAllPoints() self.points = {} end
    function f:GetWidth() return self.width or 0 end
    function f:GetHeight() return self.height or 0 end
    function f:EnableMouse(v) self.mouse = v end
    function f:IsMouseEnabled() return self.mouse == true end
    function f:SetAlpha(v) self.alpha = v end
    function f:GetAlpha() return self.alpha or 1 end
    function f:SetClipsChildren(v) self.clips = v end
    function f:DoesClipChildren() return self.clips == true end
    function f:SetFrameStrata(v) self.strata = v end
    function f:GetParent() return self.parent end
    function f:SetFrameLevel(v) self.level = v end
    function f:GetFrameLevel() return self.level or 1 end
    function f:SetMovable() end
    function f:RegisterForDrag() end
    function f:StartMoving() end
    function f:StopMovingOrSizing() end
    function f:Show() self.shown = true end
    function f:Hide() self.shown = false end
    function f:IsShown() return self.shown == true end
    function f:RegisterForClicks() end
    function f:IsProtected() return self.protected end
    function f:CreateTexture()
      local t = newTexture()
      self.textures[#self.textures + 1] = t
      return t
    end
    function f:CreateFontString()
      local fs = newFontString()
      fs.parent = self
      self.fontString = fs
      env.fontStrings[#env.fontStrings + 1] = fs
      return fs
    end
    function f:HookScript(name, fn)
      self.hooks[name] = self.hooks[name] or {}
      table.insert(self.hooks[name], fn)
    end
    function f:SetScript(name, fn) self.scripts[name] = fn end
    function f:Enable() self.enabled = true end
    function f:Disable() self.enabled = false end
    function f:RegisterEvent(e) self.events[e] = true end
    -- Test helper: run the hooked handlers for a script name.
    function f:Fire(name, ...)
      for _, fn in ipairs(self.hooks[name] or {}) do fn(self, ...) end
      if self.scripts[name] then self.scripts[name](self, ...) end
    end
    env.frames[#env.frames + 1] = f
    return f
  end

  UIParent = {}
  UISpecialFrames = {}
  SlashCmdList = {}
  InCombatLockdown = function() return env.inCombat == true end
  return env
end

return M
