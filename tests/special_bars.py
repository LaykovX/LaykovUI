"""Cooldown of the macros on the special bars (LaykovUI ActionBars). Run: py tests/special_bars.py (needs lupa)."""
from pathlib import Path

from lupa.lua51 import LuaRuntime

code = (Path(__file__).parent.parent / "LaykovUI" / "ActionBars.lua").read_text(encoding="utf-8")
code = code[:code.index("\nend\n", code.index("AB.CUSTOM = {")) + 5]   # up to the end of the special bars
lua = LuaRuntime()
lua.execute(r'''
local M = {}
M.__index = function(_, k) return M[k] or (type(k) == "string" and k:find("^[A-Z]") and function() end) or nil end
function M:SetScript(e, f) self.scripts[e] = f end
function M:Show() self.shown = true end
function M:Hide() self.shown = false end
function M:IsShown() return self.shown end
function M:GetWidth() return 36 end
function M:GetName() return self.name end
function M:CreateTexture(name) return CreateFrame(nil, name) end
M.CreateFontString = M.CreateTexture
function CreateFrame(_, name) local f = setmetatable({ scripts = {}, name = name }, M); if name then _G[name] = f end; last = f; return f end
function CooldownFrame_SetTimer(cd, start, dur, en) cd.time = start > 0 and dur > 0 and en > 0 and dur or nil end
function InCombatLockdown() end
function GetCursorInfo() end
macros = { { " ", "#showtooltip\n/cast Rake\n", "Rake" }, { " ", "#showtooltip\n/cast Nature's Swiftness\n/cast Cyclone\n", "Nature's Swiftness" },
    { "t", "/use 13\n", nil, "Trinket" } }
function GetMacroInfo(i) local m = macros[i]; if m then return m[1], "icon", m[2] end end
function GetMacroSpell(i) return macros[i][3] end
function GetMacroItem(i) return macros[i][4] end
function GetSpellCooldown(n) local c = cooldown[n]; if c then return c[1], c[2], c[3] end return 0, 0, 1 end
GetItemCooldown = GetSpellCooldown
ns = { L = {}, RegisterModule = function() end, db = {}, cdb = { custom = { [11] = {} } } }
''')
lua.eval("function(src) return assert(loadstring(src, 'ActionBars')) end")(code)("LaykovUI", lua.globals().ns)
lua.execute(r'''
local function on(i) return { t = "macro", name = macros[i][1], icon = "icon", body = macros[i][2] } end
ns.cdb.custom[11] = { on(1), on(2), on(3) }
local AB, B = ns.ActionBars, "EMLActionBar11Button"
local function time(i) AB:CustomRefresh(); return _G[B .. i .. "Cooldown"].time end
cooldown = { ["Nature's Swiftness"] = { 5, 0, 0 } }
assert(not time(2), "active and not used yet: no cooldown")
cooldown = { ["Nature's Swiftness"] = { 5, 180, 1 }, Trinket = { 5, 120, 1 } }
assert(time(2) == 180, "the cooldown of the spell that the macro shows")
assert(not time(1), "another macro with the same name")
assert(time(3) == 120, "a macro that uses an item")
macros[2] = nil
assert(not time(2), "a deleted macro leaves no old cooldown")
''')
print("ok")
