"""Dragging and snapping in the edit mode (LaykovUI Edit). Run: py tests/edit_drag.py (needs lupa)."""
from pathlib import Path

from lupa.lua51 import LuaRuntime

edit = (Path(__file__).parent.parent / "LaykovUI" / "Edit.lua").read_text(encoding="utf-8")
code = edit[edit.index("-- Dragging with snap"):edit.index("-- Enter / exit")]

lua = LuaRuntime()
lua.execute(r'''
floor, abs = math.floor, math.abs
local mt = { __index = function(_, k) if type(k) == "string" and k:find("^[A-Z]") then return function() end end end }
function CreateFrame() local f = setmetatable({}, mt); f.SetScript = function(_, _, fn) update = fn end; return f end
UIParent = { GetWidth = function() return 1600 end, GetHeight = function() return 900 end, GetEffectiveScale = function() return 1 end }
function InCombatLockdown() return false end
function IsShiftKeyDown() return shift end
function GetCursorPosition() return mx, my end
function ShowGuides(x, y) guideX, guideY = x, y end
readout = setmetatable({}, mt)
function Place() end
L, overlays = {}, {}
ns = { db = { settings = { snap = true, snapDist = 10, gridSnap = false, gridSize = 30 } }, entries = {} }
function ns:IsLocked() end
function ns:IsAttached(e) return e.attachTo ~= nil end
function ns:Capture() end
function ns:Select() end
function ns:Touch() end
function ns:PlaceTopLeft(e, x, y) e.f.x, e.f.y = x, y; moves = (moves or 0) + 1 end
function add(key, l, t, w, h, attachTo)
    local f = { x = l, y = t }
    function f:GetLeft() return self.x end
    function f:GetTop() return self.y end
    function f:GetEffectiveScale() return 1 end
    local e = { key = key, f = f, attachTo = attachTo, Frame = function() return f end }
    ns.entries[#ns.entries + 1] = e
    overlays[key] = setmetatable({ IsShown = function() return true end, GetLeft = function() return f.x - 2 end, GetRight = function() return f.x + w + 2 end,
        GetTop = function() return f.y + 2 end, GetBottom = function() return f.y - h - 2 end }, mt)
    return e
end
''')
lua.execute(code)
lua.execute(r'''
local function near(a, b, what) assert(abs(a - b) < 0.01, what .. ": " .. tostring(a) .. " instead of " .. tostring(b)) end
-- drags e by dx, dy and returns where it ends
local function drag(e, dx, dy, frames)
    local x, y = e.f.x, e.f.y
    mx, my = 500, 500
    ns:StartDrag(e)
    mx, my = 500 + dx, 500 + dy
    for _ = 1, frames or 60 do update(nil, 1 / 60) end
    local rx, ry = e.f.x, e.f.y
    ns:StopDrag()
    local fx, fy = e.f.x, e.f.y
    e.f.x, e.f.y = x, y
    return fx, fy, rx, ry
end
local a = add("a", 200, 600, 100, 40)
local b = add("b", 320, 600, 100, 40)      -- 20 to the right of a
local c = add("c", 1000, 333, 90, 30)
local kid = add("kid", 1005, 290, 50, 20, "c")   -- follows c

-- equal spacing: c next to b with the same 20 between them, tops aligned
local x, y = drag(c, 440 + 6 - 1000, 600 - 1 - 333)
near(x, 440, "same spacing"); near(y, 600, "tops aligned")

-- shift: no snap at all
shift = true
x, y = drag(c, 446 - 1000, 596 - 333); near(x, 446, "shift x"); near(y, 596, "shift y")
shift = false

-- the pull is gradual, and letting go early still ends exactly on the line
local fx, _, rx = drag(c, 446 - 1000, 596 - 333, 1)
assert(rx < 446 and rx > 440, "one frame moves only part of the way: " .. rx)
near(fx, 440, "released early")

-- an element that follows the dragged one is not a target (it would hold it in place)
x, y = drag(c, 3, 3); near(x, 1003, "own child x"); near(y, 336, "own child y")

-- the group moves together and is not a target either
ns.multi = { [a] = true, [b] = true }
x = drag(a, 3, 100); near(x, 203, "group"); near(b.f.x, 323, "the group follows")
b.f.x, b.f.y, ns.multi = 320, 600, nil

-- grid: free between the lines, pulled only next to one (lines at 800 +- 30 * n)
ns.db.settings.snap, ns.db.settings.gridSnap = false, true
x = drag(c, 25, 0); near(x, 1025, "between two lines")
x = drag(c, 13, 0); near(x, 1010, "next to a line")
''')
# a locked box is under the frames, and comes up while Ctrl + Shift is held (the unlock click)
lua = LuaRuntime()
lua.execute(r'''
local mt = { __index = function(_, k) if k:find("^[A-Z]") then return function() end end end }
function CreateFrame() local f = setmetatable({}, mt); f.events = {}
    f.RegisterEvent = function(_, e) f.events[e] = true end; f.SetScript = function(_, _, fn) f.fn = fn end; frame = f; return f end
function IsControlKeyDown() return ctrl end
function IsShiftKeyDown() return shift end
function InCombatLockdown() end
L, overlays = setmetatable({}, { __index = function(_, k) return k end }), {}
ns = { editing = true, db = { settings = {} } }
function ns:IsLocked(e) return e.locked end
function ns:IsHidden() end
function box(locked)
    local o = setmetatable({ entry = { label = "x", locked = locked }, label = setmetatable({}, mt) }, mt)
    o.SetFrameStrata = function(_, s) o.strata = s end
    overlays[#overlays + 1] = o
    return o
end
''')
lua.execute(edit[edit.index("local function Style(o)"):edit.index("-- What each action bar represents")].replace("local ", "", 1))
lua.execute(edit[edit.index("-- keep overlays glued after"):edit.index("function ns:RestyleOverlays")])
lua.execute(r'''
local locked, free = box(true), box(false)
local function keys(c, s) ctrl, shift = c, s; assert(frame.events.MODIFIER_STATE_CHANGED); frame.fn(frame, "MODIFIER_STATE_CHANGED") end
keys(false, false); assert(locked.strata == "BACKGROUND" and free.strata == "DIALOG")
keys(false, true); assert(locked.strata == "BACKGROUND", "Shift alone")
keys(true, true); assert(locked.strata == "DIALOG" and free.strata == "DIALOG", "unlocking")
keys(true, false); assert(locked.strata == "BACKGROUND", "released")
''')
print("ok")
