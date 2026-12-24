"""Layout import / export, the active layout and "Discard" (LaykovUI Core, Serialize, Init, Edit). Run: py tests/layouts.py (needs lupa)."""
from pathlib import Path

from lupa.lua51 import LuaRuntime

ui = Path(__file__).parent.parent / "LaykovUI"
read = lambda name: (ui / name).read_text(encoding="utf-8")
init, edit = read("Init.lua"), read("Edit.lua")
HEAD = "local ADDON, ns = ...\nlocal L = ns.L\n"
chunks = [read("Core.lua"), read("Serialize.lua"),
    HEAD + init[init.index("function ns:SaveCompact()"):init.index("-- called by the Compact part")],
    HEAD + edit[edit.index("-- what \"Discard\" goes back to"):edit.index("function ns:EnterEdit()")]
         + edit[edit.index("function ns:Revert()"):edit.index('StaticPopupDialogs["EML_UNSAVED"]')]]

lua = LuaRuntime()
lua.execute(r'''
local mt = { __index = function(_, k) if type(k) == "string" and k:find("^[A-Z]") then return function() end end end }
function CreateFrame() return setmetatable({}, mt) end
UIParent = { GetWidth = function() return 1750 end, GetHeight = function() return 985 end, GetEffectiveScale = function() return 1 end }
DEFAULT_CHAT_FRAME = setmetatable({}, mt)
function GetTime() return 0 end
function InCombatLockdown() return false end
function SetCVar() end
ns = { L = setmetatable({}, { __index = function(_, k) return k end }) }
function load(s) assert(loadstring(s))("LaykovUI", ns) end
''')
for c in chunks:
    lua.globals().load(c)
lua.execute(r'''
function ns:RefreshPvpSwitches() end
ns:Register({ key = "xpbar", frameName = "x", options = { { key = "width", default = 520 } } })
CompactRaidFrameDB = { { name = "Mine" } }
ns:InitDB()
local db = ns.db
local function compact(name) local c = db.layouts[name].compactProfile return c and c[1].name end
local function eq(a, b, what) assert(a == b, what .. ": " .. tostring(a) .. " instead of " .. tostring(b)) end

-- an import brings its own Compact settings; the ones of the layout that is left are kept
assert(ns:NewLayout("A"))
eq(CompactRaidFrameDB[1].name, "Mine", "a new layout keeps the current Compact settings")
db.layouts.Src = ns.deepcopy(db.layouts.A)
db.layouts.Src.compactProfile = { { name = "Theirs" } }
local text = ns:ExportLayout("Src")
assert(ns:ImportLayout(text, "B"))
eq(CompactRaidFrameDB[1].name, "Theirs", "import loads the Compact settings")
eq(compact("A"), "Mine", "the old layout keeps its own")
assert(ns:DeleteLayout("B"))
ns:SwitchLayout("A")
eq(CompactRaidFrameDB[1].name, "Mine", "back to A")
ns:SaveCompact()
db.default = "Src"
ns:SetFollowDefault(true)
eq(CompactRaidFrameDB[1].name, "Theirs", "following the default loads its settings")
ns:SaveCompact()
eq(compact("Src"), "Theirs", "logout does not overwrite the default with another layout's settings")
eq(compact("A"), "Mine", "A untouched")

-- a duplicate goes on with what is set right now, not with what was saved last
CompactRaidFrameDB[1].name = "Edited"
assert(ns:NewLayout("Dup", ns:Layout()))
eq(CompactRaidFrameDB[1].name, "Edited", "duplicate")
eq(compact("Src"), "Edited", "the source is saved before it is left")

-- Discard: layouts, active layout and account settings
ns:SwitchLayout("A")
db.settings.guildBank, db.settings.gridSize = false, 30
ns:TakeSnapshot()
CompactRaidFrameDB[1].name = "Later"
db.settings.guildBank, db.settings.gridSize = true, 50
assert(ns:ImportLayout(text, "C"))
db.layouts.A.raid.width = 123
db.presetLayouts = { C = true }
ns:Revert()
eq(db.presetLayouts.C, nil, "the name of a preset that is gone is free")
eq(ns:ActiveName(), "A", "discard goes back to the layout")
eq(db.layouts.C, nil, "the imported layout is gone")
assert(db.layouts.A.raid.width ~= 123, "layout edits discarded")
eq(db.settings.guildBank, false, "account setting discarded")
eq(db.settings.gridSize, 50, "editor preferences stay")
eq(CompactRaidFrameDB[1].name, "Later", "Compact settings changed meanwhile stay")
eq(ns.dirty, false, "nothing left to save")

-- round trip and wrong types
local s = ns.deepcopy(db.layouts.A)
s.frames = { ok = { x = 10, y = 20.5, scale = 1.2 }, bad = 5, half = { x = "1", y = 2, ax = "z" } }
s.opts = { xpbar = { width = 300 } }
local function export() db.layouts.Src = s; local t = ns:ExportLayout("Src"); db.layouts.Src = nil return t end
assert(ns:ImportLayout(export(), "Good"))
local g = db.layouts.Good
eq(g.frames.ok.x, 10, "x"); eq(g.frames.ok.y, 20.5, "y"); eq(g.frames.ok.scale, 1.2, "scale"); eq(g.opts.xpbar.width, 300, "option")
eq(g.frames.bad, nil, "bad frame"); eq(g.frames.half.x, nil, "x of a wrong type"); eq(g.frames.half.ax, nil, "ax of a wrong type")
s.raid.width, s.refW, s.party, s.opts.xpbar.width = "abc", "x", 3, "wide"
assert(ns:ImportLayout(export(), "Bad"))
local b = db.layouts.Bad
eq(b.raid.width, 80, "width"); eq(type(b.refW), "number", "refW"); eq(b.party.width, 100, "party"); eq(b.opts.xpbar.width, nil, "option type")

-- names
assert(ns:ImportLayout(text, "   ")); eq(ns:ActiveName(), "Src", "blank name: the one of the text")
assert(ns:ImportLayout(text, "Good ")); eq(ns:ActiveName(), "Good 2", "a name that is taken once trimmed")
db.settings.bulkBuy = false
for _, junk in ipairs({ "", "EML1:", "EML1:!!!!", text:sub(1, 200), "EMP1:abcd" }) do
    assert(not ns:ImportLayout(junk, "J"), "junk accepted"); eq(db.layouts.J, nil, "junk layout")
end
''')
print("ok: layouts")
