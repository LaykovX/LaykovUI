"""Profiles, raid order and stock party frames of Laykov_Frames. Run: py tests/compact_frames.py (needs lupa)."""
from pathlib import Path

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).parent.parent / "Laykov_Frames"


def read(name):
    return (ROOT / name).read_text(encoding="utf-8")


# --- cancel restores the profile that is being edited ---
lua = LuaRuntime()
lua.execute(r'''
DEFAULT_CUF_PROFILE_NAME = "Primary"
function CreateFrame() return { SetScript = function(_, _, f) load = f or load end, RegisterEvent = function() end, UnregisterEvent = function() end } end
function CopyTable(t) local r = {} for k, v in pairs(t) do r[k] = v end return r end
function CompactUnitFrameProfiles_OnEvent() end
''')
lua.execute(read("CUFProfiles/CUFProfilesAPI.lua"))
lua.execute(r'''
load({ UnregisterEvent = function() end, SetScript = function() end }, "ADDON_LOADED", "Laykov_Frames")
CreateNewRaidProfile("A"); CreateNewRaidProfile("B")
SaveRaidProfileCopy("A"); SaveRaidProfileCopy("B")
SetRaidProfileOption("B", "frameWidth", 100)
assert(RaidProfileHasUnsavedChanges(), "the change in B is seen")
RestoreRaidProfileFromCopy()
assert(GetRaidProfileOption("B", "frameWidth") == 170, "cancel restores B")
''')

# --- sort by role: UnitInRaid counts from 0, GetRaidRosterInfo from 1 ---
src = read("CompactRaidFrames/CompactRaidFrameManager.lua")
lua = LuaRuntime()
lua.execute(r'''
function UnitInRaid(u) return tonumber(u:match("%d+")) - 1 end
function GetRaidRosterInfo(i) return "n" .. i, 0, 1, 80, "", "", "", 1, nil, i == 2 and "MAINTANK" or nil end
function UnitGroupRolesAssigned() return "NONE" end
function UnitName(u) return u end
function UnitIsUnit() return false end
''')
lua.execute(src[src.index("local function PlayerFirstCompare"):src.index("--Functions used for filtering")])
assert lua.eval('CRFSort_Role("raid2", "raid1")') is True, "the main tank (raid2) goes first"
assert lua.eval('CRFSort_Role("raid3", "raid2")') is False

# --- the stock party frames stay while LaykovUI has the compact frames off ---
lua = LuaRuntime()
lua.execute(r'''
hidden = 0
local mt = { __index = function(_, k) return function() if k == "Hide" then hidden = hidden + 1 end end end }
local function obj() return setmetatable({ healthbar = setmetatable({}, mt), manabar = setmetatable({}, mt) }, mt) end
for i = 1, 4 do _G["PartyMemberFrame" .. i] = obj(); _G["PartyMemberFrame" .. i .. "PetFrame"] = obj() end
PartyMemberBackground = obj()
function CreateFrame() return obj() end
function IsAddOnLoaded() end
function InCombatLockdown() return false end
function IsInRaid() return false end
function IsInGroup() return true end
function IsActiveBattlefieldArena() return false end
function UnitFrame_Initialize() end
function SecureUnitButton_OnLoad() end
function PartyMemberFrame_OnLoad() end
CUF_CVar = { GetCVarBool = function() return true end }
''')
lua.execute(read("Compat.lua"))
lua.execute(r'''
EML_CompactOff = true
RaidOptionsFrame_UpdatePartyFrames(); assert(hidden == 0, "compact frames off: the stock ones stay")
EML_CompactOff = false
RaidOptionsFrame_UpdatePartyFrames(); assert(hidden == 4, "compact frames on: the stock ones are hidden")
''')
print("ok")
