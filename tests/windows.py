"""Movable game windows (LaykovUI Windows). Run: py tests/windows.py (needs lupa)."""
from pathlib import Path

from lupa.lua51 import LuaRuntime

code = (Path(__file__).parent.parent / "LaykovUI" / "Windows.lua").read_text(encoding="utf-8")
lua = LuaRuntime()
lua.execute(r'''
local M = {}
M.__index = function(_, k) return M[k] or (type(k) == "string" and k:find("^[A-Z]") and function() end) or nil end
function M:SetScript(e, f) self.scripts[e] = f end
function M:GetName() return self.name end
function M:IsProtected() return self.protected end
function M:GetFrameLevel() return 1 end
function M:GetLeft() return self.x end
function M:GetTop() return self.y end
function M:Hide() if self.scripts.OnHide then self.scripts.OnHide(self) end end
function M:SetPoint(_, _, _, x, y)
    if type(x) ~= "number" then return end
    if self.protected and combat and not secure then error("blocked") end
    self.x, self.y = x, y
end
function CreateFrame() last = setmetatable({ scripts = {} }, M); all = all or {}; all[#all + 1] = last; return last end
function window(name, protected) local f = CreateFrame(); f.name, f.protected = name, protected; _G[name] = f; return f end
function hooksecurefunc(t, k, fn) local old = t[k]; t[k] = function(...) old(...); local s = secure; secure = false; fn(...); secure = s end end
function InCombatLockdown() return combat end
UIParent = {}
function game(f) secure = true; f:SetPoint("TOPLEFT", nil, nil, 16, 700); secure = false end   -- the game opens the window
function UpdateUIPanelPositions() game(SpellBookFrame); game(CharacterFrame) end
ns = { db = { settings = {} }, RegisterModule = function() end, Touch = function() end, ready = true }
window("SpellBookFrame", true); window("CharacterFrame")
''')
lua.eval("function(s) assert(loadstring(s))('LaykovUI', ns) end")(code)
lua.execute(r'''
local W, ev = ns.Windows, last
local function at(f, x, y, what) assert(f.x == x and f.y == y, what .. ": " .. tostring(f.x) .. ", " .. tostring(f.y)) end
local n = #all
W:Apply(); assert(#all == n, "off: the windows are not touched")
W:SetEnabled(true)
local book, char = all[n + 1], all[n + 2]
game(SpellBookFrame); at(SpellBookFrame, 16, 700, "no saved position: the game's place")

local function drag(h, f, x, y) h.scripts.OnDragStart(h); f.x, f.y = x, y; h.scripts.OnDragStop(h) end
drag(book, SpellBookFrame, 500, 600)
game(SpellBookFrame); at(SpellBookFrame, 500, 600, "opened again")
game(CharacterFrame); at(CharacterFrame, 16, 700, "the other window is not affected")

combat = true
game(SpellBookFrame); at(SpellBookFrame, 16, 700, "in combat the protected window stays where the game puts it")
drag(char, CharacterFrame, 300, 400); game(CharacterFrame); at(CharacterFrame, 300, 400, "not protected: moves in combat")
combat = false
ev.scripts.OnEvent(ev, "PLAYER_REGEN_ENABLED"); at(SpellBookFrame, 500, 600, "after the combat")

window("PlayerTalentFrame"); ns.db.settings.windowPos.PlayerTalentFrame = { 900, 650 }
ev.scripts.OnEvent(ev, "ADDON_LOADED", "Blizzard_TalentUI")
game(PlayerTalentFrame); at(PlayerTalentFrame, 900, 650, "talents, loaded later")

W:SetEnabled(false); at(SpellBookFrame, 16, 700, "off: back to the game's place")
W:SetEnabled(true); at(SpellBookFrame, 500, 600, "on again: the position was kept")
''')
print("ok")
