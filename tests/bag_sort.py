"""Random bags for the sorter of LaykovUI/Chat.lua, with a server that answers late. Run: py tests/bag_sort.py (needs lupa)."""
import random
from pathlib import Path

from lupa.lua51 import LuaRuntime

src = (Path(__file__).parent.parent / "LaykovUI" / "Chat.lua").read_text(encoding="utf-8")
module = src[src.index('    local sorter = CreateFrame("Frame")'):src.index("    -- sort button on Blizzard's backpack")]

# bag 0 is a normal bag, bag 1 a herb bag. Items 101+ are weapons, 201+ herbs; every item stacks up to 5
STUBS = r'''
bit = { band = function(a, b) return (a == 32 and b == 32) and 32 or 0 end }
ns = { Print = function() end }
L = setmetatable({}, { __index = function(_, k) return k end })
BAGS, UB, N, FAM = { 0, 1 }, {}, { [0] = 12, [1] = 4 }, { [0] = 0, [1] = 32 }
bags, locked, cursor, pend, T = { [0] = {}, [1] = {} }, {}, nil, {}, 0
local function key(b, s) return b .. "/" .. s end
local function id(l) return tonumber(l:match("%d+")) end
function GetAuctionItemClasses() return "Weapon", "Herb" end
function GetContainerNumSlots(b) return N[b] end
function GetContainerNumFreeSlots(b) return 0, FAM[b] end
function GetContainerItemLink(b, s) local i = bags[b][s] return i and "item:" .. i.id end
function GetContainerItemInfo(b, s) local i = bags[b][s] return i and "t", i and i.n, locked[key(b, s)] end
function GetItemFamily(l) return id(l) > 200 and 32 or 0 end
function GetItemInfo(l) return "n" .. id(l), l, 1, 1, 1, id(l) > 200 and "Herb" or "Weapon", "", 5 end
function CursorHasItem() return cursor ~= nil end
function InCombatLockdown() return false end
function PickupContainerItem(b, s)
    if locked[key(b, s)] then return end
    if not cursor then
        if bags[b][s] then cursor = { b, s }; locked[key(b, s)] = true end
        return
    end
    pend[#pend + 1] = { T + 0.1, cursor, { b, s } }
    cursor, locked[key(b, s)] = nil, true
end
local function answer(f, t)
    local a, b = bags[f[1]][f[2]], bags[t[1]][t[2]]
    if b and a.id == b.id and a.n < 5 and b.n < 5 then
        local m = math.min(a.n, 5 - b.n)
        a.n, b.n = a.n - m, b.n + m
        if a.n == 0 then bags[f[1]][f[2]] = nil end
    else
        bags[f[1]][f[2]], bags[t[1]][t[2]] = b, a
    end
    locked[key(f[1], f[2])], locked[key(t[1], t[2])] = nil, nil
end
function CreateFrame()
    SORTER = { shown = false, SetScript = function(f, _, fn) f.fn = fn end, Show = function(f) f.shown = true end,
        Hide = function(f) f.shown = false end, IsShown = function(f) return f.shown end }
    return SORTER
end
function run()
    UB:Sort()
    for _ = 1, 1500 do
        T = T + 0.02
        for k = #pend, 1, -1 do
            if pend[k][1] <= T then answer(pend[k][2], pend[k][3]); table.remove(pend, k) end
        end
        if SORTER.shown then SORTER.fn(SORTER, 0.02) end
    end
end
'''

random.seed(1)
for case in range(300):
    lua = LuaRuntime()
    lua.execute(STUBS + module)
    g = lua.globals()
    before = {}
    for slot in random.sample(range(1, 13), random.randint(2, 12)):
        item, n = random.choice((101, 102, 103, 201, 202)), random.randint(1, 5)
        g.bags[0][slot] = lua.table(id=item, n=n)
        before[item] = before.get(item, 0) + n
    g.run()
    after, rows = {}, []
    for bag, size in ((0, 12), (1, 4)):
        slots = [g.bags[bag][s] for s in range(1, size + 1)]
        rows.append([(i.id, -i.n) if i else (999, 0) for i in slots])
        for i in filter(None, slots):
            after[i.id] = after.get(i.id, 0) + i.n
    assert not g.SORTER.shown and g.cursor is None, f"case {case}: the sort did not end"
    assert after == before, f"case {case}: items lost {before} {after}"
    assert rows[0] == sorted(rows[0]), f"case {case}: not in order {rows[0]}"
print("ok: 300 random bags")

# the gold of the bag window has no text (no coins) while the window is closed
lua = LuaRuntime()
lua.execute(r'''
text, hooks = "", {}
frame = { HookScript = function(_, e, fn) hooks[e] = fn end }
function frame:CreateFontString() return { SetPoint = function() end, SetText = function(_, t) text = t end } end
function ViewData() return saved end
function Money(c) return c .. " coins" end
function GetMoney() return 7 end
''')
lua.execute(src[src.index("    local otherMoney = frame"):src.index("    local moneyHit = ")])
lua.execute(r'''
hooks.OnShow(); assert(text == "7 coins")
hooks.OnHide(); assert(text == "", "closed")
saved = { money = 9 }; hooks.OnShow(); assert(text == "9 coins", "another character")
''')
