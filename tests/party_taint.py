"""Hiding the stock party frames never touches their fields, events or methods (taint). Run: py tests/party_taint.py (needs lupa)."""
from pathlib import Path

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).parent.parent
rf = (ROOT / "LaykovUI" / "RaidFrames.lua").read_text(encoding="utf-8")
own = rf[rf.index("local hider = CreateFrame"):rf.index("-- copy every setting of the other kind of frames")]

lua = LuaRuntime()
lua.execute(r'''
local allowed = { SetParent = 1, GetParent = 1, GetFrameStrata = 1, GetFrameLevel = 1, SetFrameStrata = 1, SetFrameLevel = 1 }
local function frame(strict)
    local d = { parent = UIParent, strata = "LOW", level = 2 }
    local m = { SetAllPoints = function() end, Hide = function() end, RegisterEvent = function() end, SetScript = function() end,
        SetAlpha = function() end, GetParent = function() return d.parent end,
        SetParent = function(_, p) assert(not combat, "blocked"); d.parent, d.strata, d.level = p, "MEDIUM", 9 end,
        GetFrameStrata = function() return d.strata end, GetFrameLevel = function() return d.level end,
        SetFrameStrata = function(_, v) d.strata = v end, SetFrameLevel = function(_, v) d.level = v end }
    return setmetatable({}, { __index = function(_, k) assert(not strict or allowed[k], "touches " .. k); return m[k] end,
        __newindex = function(_, k) error("writes " .. k) end })
end
UIParent = frame()
function CreateFrame() return frame() end
PartyMemberBackground = frame()
for i = 1, 4 do _G["PartyMemberFrame" .. i] = frame(true) end
function InCombatLockdown() return combat end
function IsInGroup() return true end
function IsInRaid() return raid end
function IsActiveBattlefieldArena() end
function IsAddOnLoaded() return true end
compactParty = true
CUF_CVar = { GetCVarBool = function() return compactParty end }
function PartyMemberFrame_UpdateMember() error("Blizzard code run from the addon") end
PartyMemberFrame_OnLoad, UnitFrame_Initialize = PartyMemberFrame_UpdateMember, PartyMemberFrame_UpdateMember
cfg = {}
function Cfg() return cfg end
function Wanted(c) return c.enable end
MODE, RF = "party", {}
function shown() local f = PartyMemberFrame3; return f:GetParent() == UIParent and f:GetFrameStrata() == "LOW" and f:GetFrameLevel() == 2 end
''')
lua.execute((ROOT / "Laykov_Frames" / "Compat.lua").read_text(encoding="utf-8"))
lua.execute(own)
lua.execute(r'''
local compact = function(on) EML_CompactOff = not on; RaidOptionsFrame_UpdatePartyFrames() end
local ours = function(on) cfg.enable, cfg.hideBlizzard = on, true; RF:ApplyBlizzard() end
compact(true); assert(not shown(), "compact on")
compact(false); assert(shown(), "compact off: back as they were")
combat = true; compact(true); ours(true); assert(shown(), "nothing in combat"); combat = false
compactParty, raid = false, true; compact(true); assert(not shown(), "raid"); raid = false
RaidOptionsFrame_UpdatePartyFrames(); assert(shown(), "back to a party")
compactParty = true
ours(true); assert(not shown(), "ours on")
compact(true); ours(false); assert(not shown(), "ours give way to the compact ones")
compact(false); assert(shown(), "both off")
compact(true); compact(false); ours(true); assert(not shown()); ours(false); assert(shown(), "ours off")
''')

# class color on the stock health bars: only the color changes. One field written on the bar (lockColor) or one Blizzard update run
# from the addon was enough to get PartyMemberFrame1:Hide() blocked in an arena.
uf = (ROOT / "LaykovUI" / "UnitFrames.lua").read_text(encoding="utf-8")
lua.execute(r'''
barMap = {}
bar = setmetatable({}, { __index = function(_, k)
        if k == "SetStatusBarColor" then return function(_, r, g, b) color = r .. "," .. g .. "," .. b end end
    end, __newindex = function(_, k) error("writes " .. k) end })
function UnitExists() return true end
function UnitIsConnected() return online end
function UnitColor() return 0.4, 0.8, 0.9 end
function UnitHealth() return 1 end
UnitHealthMax = UnitHealth
function SetBarText() end
function UnitFrameHealthBar_Update() error("Blizzard code run from the addon") end
''')
lua.execute(uf[uf.index("local function UpdateUnit"):uf.index("function UF:UpdateEntry")] + r'''
local u = { unit = "party1", health = "bar", power = "none", name = "none" }
UpdateUnit(u, { cc = true }); assert(color == "0.4,0.8,0.9", "class color")
online = true; UpdateUnit(u, { cc = false }); assert(color == "0,1,0", "back to green")
UpdateUnit(u, { cc = true }); online = false; UpdateUnit(u, { cc = false }); assert(color == "0.5,0.5,0.5", "gray when offline")
''')
print("ok")
