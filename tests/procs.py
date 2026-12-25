"""Buttons that light up on procs (LaykovUI Procs). Run: py tests/procs.py (needs lupa)."""
from pathlib import Path

from lupa.lua51 import LuaRuntime

code = (Path(__file__).parent.parent / "LaykovUI" / "Procs.lua").read_text(encoding="utf-8")


def client(class_):
    lua = LuaRuntime()
    lua.execute(r'''
buffs, usable, cooldown, actions, macros, buttons = {}, {}, {}, {}, {}, {}
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
function GetSpellInfo(id) return "s" .. id end
function UnitBuff(_, i) local b = buffs[i]; if b then return "b", "", "", b[2] or 0, nil, 0, 0, nil, nil, nil, b[1] end end
function IsUsableSpell(n) return usable[n] end
function GetSpellCooldown(n) return cooldown[n] and 1 or 0, cooldown[n] or 0, 1 end
function GetActionInfo(slot) local a = actions[slot]; if a then return a[1], a[2], a[1], a[3] end end
function GetMacroSpell(i) return macros[i] end
floor = math.floor
function CreateFrame(_, _, btn)
    if not btn then return { SetScript = function(_, _, f) update = f end } end
    local f = { SetPoint = function() end, SetScript = function(self, _, fn) self.step = fn end }   -- a glow
    function f:Hide() btn.glow = false end
    function f:Show() btn.glow = true; btn.shows = (btn.shows or 0) + 1 end
    function f:IsShown() return btn.glow end
    function f:SetSize(w) self.size = w end
    function f:CreateTexture() return { SetAllPoints = function() end, SetTexture = function(t, p) t.file = p:match("%w+$") end,
        SetTexCoord = function(t, ...) t.coord = { ... } end } end
    btn.frame = f
    return f
end
ns = { db = { settings = { procGlow = true } }, ActionBars = { MacroIndex = function(c) return c.name == "m" and 7 or nil end } }
function ns.ActionBars:ForEachButton(fn) passes = (passes or 0) + 1; for _, b in ipairs(buttons) do fn(b) end end
function button(action, content)
    local b = { action = action, content = content, visible = true }
    function b:IsVisible() return self.visible end
    function b:GetWidth() return 40 end
    b.GetHeight = b.GetWidth
    buttons[#buttons + 1] = b
    return b
end
function tick() update(nil, 0.2) end
''')
    lua.execute("function UnitClass() return 'x', '%s' end" % class_)
    lua.eval("function(src) return assert(loadstring(src, 'Procs')) end")(code)("LaykovUI", lua.globals().ns)
    return lua


MAGE = r'''
actions = { { "spell", 1, 30455 }, { "spell", 2, 116 }, { "macro", 3 }, { "item", 30455 } }
macros = { [3] = "s44572", [7] = "s30455" }
local lance, bolt, macro, item = button(1), button(2), button(3), button(4)
local special, specialMacro, pet = button(nil, { t = "spell", name = "s30455" }), button(nil, { t = "macro", name = "m" }), button()
tick(); assert(not passes, "nothing to light up: the buttons are not even looked at")
buffs = { { 1 }, { 44544 } }
tick(); assert(lance.glow and macro.glow and special.glow and specialMacro.glow, "Fingers of Frost")
assert(not bolt.glow and not item.glow and not pet.glow)
tick(); assert(lance.shows == 1, "not started again on every pass")
cooldown.s44572 = 30; tick(); assert(not macro.glow and lance.glow, "Deep Freeze on cooldown"); cooldown.s44572 = 1.5
tick(); assert(macro.glow, "the global cooldown does not count")
actions[1] = { "spell", 1, 116 }; tick(); assert(not lance.glow, "another spell on the button"); actions[1] = { "spell", 1, 30455 }
lance.visible = false; tick(); assert(not lance.glow); lance.visible = true
ns.db.settings.procGlow = false; tick(); assert(not macro.glow and not special.glow, "switched off")
ns.db.settings.procGlow = true; tick(); assert(lance.glow)
buffs = {}; tick(); assert(not lance.glow, "the proc ends")
'''
client("MAGE").execute(MAGE)

client("MAGE").execute(r'''
actions = { { "spell", 1, 30455 } }
local b = button(1)
buffs = { { 44544 } }; tick()
local f = b.frame
local function at(file, i)   -- the frame of the sheet on screen
    local w = file == "ProcStart" and 842 / 5 / 1024 or 333 / 5 / 512
    local h = file == "ProcStart" and 1010 / 6 / 1024 or 400 / 6 / 512
    local c = f.tex.coord
    assert(f.tex.file == file, f.tex.file)
    assert(math.abs(c[1] - i % 5 * w) < 1e-6 and math.abs(c[2] - c[1] - w) < 1e-6, "column of " .. i)
    assert(math.abs(c[3] - math.floor(i / 5) * h) < 1e-6 and math.abs(c[4] - c[3] - h) < 1e-6, "row of " .. i)
    assert(c[2] <= 1 and c[4] <= 1)
end
at("ProcStart", 0); assert(math.abs(f.size - 141.6) < 0.01)
f.step(f, 0.35); at("ProcStart", 15)
f.step(f, 0.349); at("ProcStart", 29)
f.step(f, 0.011); at("ProcLoop", 0); assert(math.abs(f.size - 56) < 0.01)
f.step(f, 0.5); at("ProcLoop", 15)
f.step(f, 0.48); at("ProcLoop", 29)
f.step(f, 0.02); at("ProcLoop", 0)
buffs = {}; tick(); assert(not b.glow)
buffs = { { 44544 } }; tick(); assert(b.glow and b.frame == f, "the same frame again"); at("ProcStart", 0)
''')
client("SHAMAN").execute(r'''
actions = { { "spell", 1, 403 } }
local b = button(1)
buffs = { { 53817, 4 } }; tick(); assert(not b.glow, "4 stacks")
buffs = { { 53817, 5 } }; tick(); assert(b.glow, "5 stacks")
''')
client("WARRIOR").execute(r'''
actions = { { "spell", 1, 7384 }, { "spell", 2, 1464 } }
local over, slam = button(1), button(2)
usable.s7384 = 1; tick(); assert(over.glow and not slam.glow, "a dodge")
usable = {}; buffs = { { 46916 } }; tick(); assert(slam.glow and not over.glow, "Slam!")
''')
print("ok")
