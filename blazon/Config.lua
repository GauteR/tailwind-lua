Blazon = Blazon or {}

Blazon.Config = {
  ADDON_NAME = "Blazon",
  VERSION = "0.2.0",
  DEMO = false, -- true = register /bzdemo, a window showing the library (development aid)
  STRICT = false, -- true = report unknown class names in chat (development aid)
}

-- Short alias for the global. Only set when the name is free: another addon's global BZ is never
-- overwritten. Use `local BZ = Blazon` in your own code to be independent of this.
if BZ == nil then
  BZ = Blazon
end
