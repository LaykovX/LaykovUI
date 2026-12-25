"""Pushback on the Quartz-style cast bars of LaykovUI/Chat.lua. Run from the repository: py tests/cast_bar.py (needs lupa)."""
from pathlib import Path

from lupa.lua51 import LuaRuntime

src = (Path(__file__).parent.parent / "LaykovUI" / "Chat.lua").read_text(encoding="utf-8")
module = src[src.index("-- ===== Cast bar"):src.index("-- ===== Swing timer")]
lua = LuaRuntime()
lua.execute(r'''
T = 100
local M = {}
M.__index = function(_, k) return M[k] or (type(k) == "string" and k:find("^[A-Z]") and function() end) or nil end
function M:Show() self.shown = true end
function M:Hide() self.shown = false end
function M:GetFrameLevel() return 1 end
function M:SetScript(e, f) self.scripts[e] = f end
function M:SetValue(v) self.value = v end
function M:SetText(t) self.text = t end
function M:CreateFontString() local f = CreateFrame(); self.fonts = self.fonts or {}; table.insert(self.fonts, f); return f end
function M:CreateTexture() return CreateFrame() end
function CreateFrame(_, name) local f = setmetatable({ scripts = {} }, M); if name then _G[name] = f end; return f end
function hooksecurefunc(name, fn) local old = _G[name]; _G[name] = function(...) old(...); fn(...) end end
function DoTradeSkill() end
function GetTime() return T end
function GetSpellInfo(id) return "s" .. id end
function UnitName() return "me" end
function UnitCastingInfo() if cast then return "Cyclone", "", "Cyclone", "", cast[1] * 1000, cast[2] * 1000, false, 7 end end
function UnitChannelInfo() if chan then return "s740", "", "s740", "", chan[1] * 1000, chan[2] * 1000 end end
FAILED, INTERRUPTED = "Failed", "Interrupted"
L = setmetatable({}, { __index = function(_, k) return k end })
ns = { RegisterModule = function() end }
''')
lua.execute("local ns, L = ns, L\n" + module)
lua.execute(r'''
for unit, name in pairs({ player = "EMLCastBar", target = "EMLTargetCastBar", focus = "EMLFocusCastBar" }) do
    local bar = _G[name]
    for _, cb in ipairs(ns.CastbarList) do cb.on = true end
    local function ev(e, ...) bar.scripts.OnEvent(bar, e, unit, ...) end
    local function shows(want, what)
        bar.scripts.OnUpdate(bar)
        local text = bar.fonts[1].text
        assert(text:find(want, 1, true), unit .. ", " .. what .. ": " .. text)
    end
    for _, moves in ipairs({ true, false }) do   -- the client moves the start with the end, or only the end
        T = 100; cast, chan = { 100, 101.5 }, nil
        ev("UNIT_SPELLCAST_START", "Cyclone", "", 7)
        shows("Cyclone   1.5 / 1.5", "no hit yet")
        T = 101; cast = { moves and 100.5 or 100, 102 }; ev("UNIT_SPELLCAST_DELAYED", "Cyclone", "", 7)
        shows("|cffff0000+0.5|r 1.0 / ", "first hit")
        T = 101.2; cast = { moves and 100.8 or 100, 102.3 }; ev("UNIT_SPELLCAST_DELAYED", "Cyclone", "", 7)
        shows("|cffff0000+0.8|r 1.1 / ", "second hit adds up")
    end
    cast, chan = nil, { 101.2, 109.2 }; ev("UNIT_SPELLCAST_CHANNEL_START", "s740", "")
    shows("s740   8.0 / 8.0", "a new cast starts without the old pushback")
    T = 103; chan = { 99.2, 107.2 }; ev("UNIT_SPELLCAST_CHANNEL_UPDATE", "s740", "")
    shows("|cffff0000-2.0|r 4.2 / ", "a channel loses time")
end

-- "Create All": a hit delays the whole run, it does not cut it to the item in progress
local bar = EMLCastBar
T = 200; DoTradeSkill(1, 5); cast, chan = { 200, 202 }, nil
bar.scripts.OnEvent(bar, "UNIT_SPELLCAST_START", "player", "Cyclone", "", 7)
T = 201; cast = { 200.5, 202.5 }; bar.scripts.OnEvent(bar, "UNIT_SPELLCAST_DELAYED", "player", "Cyclone", "", 7)
bar.scripts.OnUpdate(bar)
assert(bar.fonts[1].text:find("+0.5|r 9.5 / ", 1, true), bar.fonts[1].text)
''')
print("ok")
