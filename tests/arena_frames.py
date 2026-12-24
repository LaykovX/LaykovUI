"""DR icons, interrupts and profile import of Laykov_Sarena. Run: py tests/arena_frames.py (needs lupa)."""
import re
from pathlib import Path

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).parent.parent / "Laykov_Sarena"


def read(name):
    return (ROOT / name).read_text(encoding="utf-8")


# frames behave like the client: OnHide runs only when a visible frame stops being visible
STUBS = r'''
now, timers = 100, {}
function GetTime() return now end
C_Timer = { After = function(t, f) timers[#timers + 1] = { now + t, f } end }
function wait(dt)
    local stop = now + dt
    while true do
        local n
        for i, t in ipairs(timers) do if t[1] <= stop and (not n or t[1] < timers[n][1]) then n = i end end
        if not n then break end
        local t = table.remove(timers, n)
        now = t[1]
        t[2]()
    end
    now = stop
end
local M = {}
M.__index = function(_, k)
    if M[k] then return M[k] end
    if type(k) == "string" and k:find("^[SGCUR]") and k ~= "Cooldown" then return function() end end
end
function M:IsShown() return self.shown end
function M:IsVisible() return self.shown and (not self.up or self.up:IsVisible()) end
function M:GetParent() return self.up end
function M:Show() self.shown = true end
function M:Hide()
    local v, kid = self:IsVisible(), self.kid and self.kid:IsVisible()
    self.shown = false
    if v and self.onhide then self.onhide(self) end
    if kid and self.kid.onhide then self.kid.onhide(self.kid) end
end
M.Clear = M.Hide   -- ClassicAPI: Cooldown.Clear = Cooldown.Hide
function M:SetCooldown() self.shown = true end
function M:SetText(t) self.text = t end
function M:GetCountdownFontString() return New() end
function New(up) return setmetatable({ shown = true, up = up }, M) end
function GetSpellInfo(id) return "spell" .. id end
C_Spell = { GetSpellTexture = function() return "icon" end }
sArenaFrameMixin = {}
sArenaMixin = { is335 = true, drCategories = { "Stun" }, drList = { [1] = "Stun" }, L = setmetatable({}, { __index = function(_, k) return k end }) }
'''


def runtime(code):
    lua = LuaRuntime()
    lua.execute(STUBS)
    lua.execute(code)
    return lua


# --- DR ---
on_hide = re.search(r'cd:SetScript\("OnHide", (function\(self\)\n.*?DRSeverity = 0.*?\n    end)\)', read("Frames335.lua"), re.S).group(1)
lua = runtime(read("Modules/DiminishingReturns.lua"))
lua.execute("onhide = " + on_hide)
lua.execute(r'''
arena = setmetatable({ unit = "arena1", shown = true, IsVisible = function() return true end }, { __index = sArenaFrameMixin })
arena.parent = { layoutdb = { dr = { spacing = 1, growthDirection = 4, posX = 0, posY = 0 } }, db = { profile = {
    drCategories = { Stun = true }, drIcons = {}, currentLayout = "a", layoutSettings = { a = { dr = {} } } } } }
f = New(arena); f.shown = false
f.Border, f.Icon, f.DRTextFrame, f.DRSeverity = New(), New(), { DRText = New() }, 0
f.Cooldown = New(f); f.kid = f.Cooldown; f.Cooldown.parent = f; f.Cooldown.onhide = onhide
arena.Stun = f
arena:ResetDR()
local function expect(shown, text, what)
    assert(f:IsShown() == shown and (not shown or f.DRTextFrame.DRText.text == text),
        what .. ": shown=" .. tostring(f:IsShown()) .. " text=" .. tostring(f.DRTextFrame.DRText.text))
end
for i, text in ipairs({ "½", "¼", "%" }) do
    arena:FindDR("SPELL_AURA_APPLIED", 1); expect(true, text, "stun " .. i)
    wait(3)
    arena:FindDR("SPELL_AURA_REMOVED", 1); expect(true, text, "end of stun " .. i)
    assert(f.Cooldown:IsShown(), "the reset runs after the stun")
    wait(3)
end
f.Cooldown:Hide()   -- the client hides it when the 18 s are over
expect(false, nil, "after the reset")
arena:FindDR("SPELL_AURA_APPLIED", 1); expect(true, "½", "stun after the reset")
wait(13)
assert(not f.ccActive and f.Cooldown:IsShown(), "the reset starts even if the removed event is lost")
arena:ResetDR(); expect(false, nil, "ResetDR")
''')

# --- interrupts ---
src = read("Modules/Auras.lua")
lua = runtime(src[src.index("function sArenaFrameMixin:FindInterrupt"):src.index("local tooltipScanner")]
              .replace("function sArenaFrameMixin", "interruptList, spellLockReducer, GetSpellTexture = { [1] = 5, [2] = 8 }, {}, C_Spell.GetSpellTexture\nfunction sArenaFrameMixin", 1))
lua.execute(r'''
C_UnitAuras = { GetAuraDataByIndex = function() end }
channel = nil
function UnitChannelInfo() if channel then return "Drain", "", "Drain", "icon", 0, 1, nil, channel.locked end end
u = setmetatable({ unit = "arena1", FindAura = function() end }, { __index = sArenaFrameMixin })
u:FindInterrupt("SPELL_INTERRUPT", 1); wait(4)
u:FindInterrupt("SPELL_INTERRUPT", 2); wait(2)
assert(u.currentInterruptSpellID == 2, "the first interrupt cleared the second one")
wait(6.5); assert(u.currentInterruptSpellID == nil, "the second interrupt ends")
u:FindInterrupt("SPELL_CAST_SUCCESS", 1); assert(not u.currentInterruptSpellID, "nothing to interrupt")
channel = { locked = 1 }; u:FindInterrupt("SPELL_CAST_SUCCESS", 1); assert(not u.currentInterruptSpellID, "protected channel")
channel = {}; u:FindInterrupt("SPELL_CAST_SUCCESS", 1); assert(u.currentInterruptSpellID == 1, "channel interrupted")
''')

# --- import ---
lua = runtime(r'''
local libs = {}
LibStub = setmetatable({ GetLibrary = function(_, n) return libs[n] end, NewLibrary = function(_, n) libs[n] = {} return libs[n] end },
    { __call = function(_, n) return libs[n] or { Deserialize = function() return true, { dataType = "sArenaProfile", profileName = "New", data = {} } end } end })
function UnitName() return "Me" end
function GetRealmName() return "Realm" end
function ReloadUI() end
sArena_ReloadedDB = { profiles = {}, profileKeys = { ["Me - Realm"] = "Old", ["Alt - Realm"] = "Old" } }
''')
lua.execute(next(ROOT.rglob("LibDeflate.lua")).read_text(encoding="utf-8"))
lua.execute(read("Modules/ImportExport.lua"))
lua.execute(r'''
local D = LibStub("LibDeflate")
local ok, res, err = pcall(sArenaMixin.ImportProfile, sArenaMixin, "!sArena:ab$%cd:sArena!")
assert(ok and not res and err, "a damaged text gives a message, not a Lua error")
assert(sArenaMixin:ImportProfile("!sArena:" .. D:EncodeForPrint(D:CompressDeflate("x")) .. ":sArena!"))
local k = sArena_ReloadedDB.profileKeys
assert(k["Me - Realm"] == "New" and k["Alt - Realm"] == "Old", "only this character changes profile")
''')
# --- class icons: the big icon is the class, the small one is the spec once it is seen ---
def func(name, file):
    return re.search(r"function sArenaFrameMixin:" + name + r"\(.*?\n(?:.*?\n)*?end\n", read(file)).group(0)


lua = runtime("db = { profile = { currentLayout = 'a', layoutSettings = { a = { cropIcons = true } } } }\n"
              "CLASS_ICON_TCOORDS = { WARLOCK = { 0.75, 1, 0.25, 0.5 } }\nisMidnight = false\n"
              + func("SetTextureCrop", "Modules/Functions.lua") + func("SetClassTexture", "Modules/Functions.lua")
              + func("UpdateClassIcon", "sArena.lua") + func("UpdateSpecIcon", "sArena.lua") + read("Modules/SpecFinder.lua"))
lua.execute(r'''
local function Tex()
    return { SetTexture = function(s, t) s.file = t end, SetTexCoord = function(s, l) s.left = l end }
end
local f = setmetatable({ class = "WARLOCK", ClassIcon = New(), SpecIcon = New(), SpecNameText = New() }, { __index = function(_, k)
    return sArenaFrameMixin[k] or (k:find("^[USR]%l+%u") and function() end) or nil end })
f.ClassIcon.Texture, f.SpecIcon.Texture, f.ClassIcon.Cooldown = Tex(), Tex(), New()
f.ClassIconMsq, f.SpecIconMsq = New(), New()
f.parent = { db = db, layouts = {}, classIcons = { WARLOCK = "x" }, healerSpecNames = {}, UpdateTextures = function() end,
    specIconTextures = { WARLOCK = { Affliction = 136145 } }, GetSpecNameFromSpell = function() return "Affliction" end }
local function check(what)
    local t = f.ClassIcon.Texture
    assert(t.file:find("UI%-CharacterCreate%-Classes") and t.left == 0.77, what)
end
f:UpdateClassIcon(true); check("class known")
f:CheckForSpecSpell(1); check("spec spell seen")
assert(f.SpecIcon.Texture.file == 136145, "the small icon is the spec")
f.currentAuraSpellID, f.currentAuraTexture, f.currentAuraDuration = 1, "aura", 0
f:UpdateClassIcon(); assert(f.ClassIcon.Texture.file == "aura" and f.ClassIcon.Texture.left == 0.08, "aura")
f.currentAuraSpellID = nil
f:UpdateClassIcon(); check("aura gone")
db.profile.layoutSettings.a.replaceClassIcon = true
f:UpdateClassIcon(true); assert(f.ClassIcon.Texture.file == 136145 and f.ClassIcon.Texture.left == 0.08, "option: spec in the big icon")
''')

print("ok")
