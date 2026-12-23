"""Simulated fights for the Swing Timer of LaykovUI/Chat.lua. Run from the repository: py tests/swing_timer.py (needs lupa)."""
from pathlib import Path

from lupa.lua51 import LuaRuntime

src = (Path(__file__).parent.parent / "LaykovUI" / "Chat.lua").read_text(encoding="utf-8")
module = src[src.index("-- ===== Swing timer"):src.index("-- ===== Chat tools: hide")]

STUBS = r'''
T, MAIN, OFF, frames = 0, 3.6, 3.7, {}
local mt = { __index = function(_, k) if type(k) == "string" and k:find("^[A-Z]") then return function() end end end }
function CreateFrame()
    local f = setmetatable({ shown = true, scripts = {} }, mt)
    f.Show = function(s) s.shown = true end
    f.Hide = function(s) s.shown = false end
    f.IsShown = function(s) return s.shown end
    f.SetScript = function(s, k, v) s.scripts[k] = v end
    f.CreateTexture = function() return setmetatable({}, mt) end
    f.CreateFontString = f.CreateTexture
    frames[#frames + 1] = f
    return f
end
function GetTime() return T end
function GetSpellInfo(id) return "s" .. id end
function UnitAttackSpeed() return MAIN, OFF end
function UnitRangedDamage() return 2 end
function UnitGUID() return "me" end
function UnitCastingInfo() return "s1464", "", "", "", 0, 0, false, 7 end
L = setmetatable({}, { __index = function(_, k) return k end })
ns = { entryByKey = {}, CastbarList = {}, RegisterModule = function() end }
'''

TESTS = r'''
local h, main, off = frames[1], frames[2], frames[3]
local function ev(...) h.scripts.OnEvent(h, ...) end
local function at(t) T = t; h.scripts.OnUpdate() end
local function hit(t) at(t); ev("COMBAT_LOG_EVENT_UNFILTERED", t, "SWING_DAMAGE", "me", "x", 0, "mob", "y", 0) end
-- both hands swing from t0 on, each hit up to 0.08 s late: the bar that starts over must be the one of the hand that hit
local function fight(t0, seconds, what)
    local q = {}
    for i = 0, seconds / MAIN do q[#q + 1] = { t0 + i * MAIN + math.random() * 0.08, main } end
    for i = 0, seconds / OFF do q[#q + 1] = { t0 + OFF / 2 + i * OFF + math.random() * 0.08, off } end
    table.sort(q, function(a, b) return a[1] < b[1] end)
    for i, x in ipairs(q) do hit(x[1]); assert(x[2].start == T, what .. ": wrong hand at hit " .. i) end
end

math.randomseed(7)
for _, p in ipairs({ { 3.6, 3.7 }, { 2.6, 1.5 }, { 2.6, 2.6 }, { 1.8, 1.4 } }) do
    MAIN, OFF = p[1], p[2]
    fight(T + 100, 30, "fight")
    fight(T + 5, 30, "after 5 s apart")
    fight(T + 20, 30, "after 20 s apart")
    -- the fight ends with the off hand bar running
    assert(off.shown)
    ev("PLAYER_REGEN_ENABLED")
    at(T + 0.1); at(T + 60)
    assert(not main.shown and not off.shown, "bars left after the fight")
end

-- Slam pressed again while it is cast: the end of the refused press (another cast id) does not end the pause
OFF = nil
hit(T + 1)
local t, stop = T, main.stop
T = t + 1; ev("UNIT_SPELLCAST_START", "player", "s1464", "", 7)
T = t + 1.3; ev("UNIT_SPELLCAST_STOP", "player", "s1464", "", 8)
T = t + 2.5; ev("UNIT_SPELLCAST_SUCCEEDED", "player", "s1464", "", 7); ev("UNIT_SPELLCAST_STOP", "player", "s1464", "", 7)
assert(math.abs(main.stop - stop - 1.5) < 1e-6, "Slam")
'''

lua = LuaRuntime()
lua.execute(STUBS)
lua.execute(module)
lua.execute(TESTS)
print("swing timer ok")
