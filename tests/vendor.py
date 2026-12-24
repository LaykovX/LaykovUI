"""Vendors, item level and out of range color (LaykovUI Vendor, ItemLevel, ActionBars). Run: py tests/vendor.py (needs lupa)."""
from pathlib import Path

from lupa.lua51 import LuaRuntime

ui = Path(__file__).parent.parent / "LaykovUI"
read = lambda name: (ui / name).read_text(encoding="utf-8")
lua = LuaRuntime()
lua.execute(r'''
frames, printed, timers, repairs, sold = {}, {}, {}, {}, {}
local M = {}
M.__index = function(_, k) return M[k] or (type(k) == "string" and k:find("^[A-Z]") and function() end) or nil end
function M:SetScript(e, f) self.scripts[e] = f end
function M:Show() self.shown = true end
function M:Hide() self.shown = false end
function M:IsShown() return self.shown end
function M:IsVisible() return true end
function M:SetText(t) self.text = t end
function M:SetVertexColor(r, g, b) self.color = r .. "," .. g .. "," .. b end
function M:CreateFontString() return CreateFrame() end
function M:GetID() return self.id end
function M:GetName() return self.name end
function CreateFrame() local f = setmetatable({ scripts = {}, shown = true }, M); frames[#frames + 1] = f; return f end
function hooksecurefunc(name, fn) local old = _G[name]; _G[name] = function(...) old(...); fn(...) end end
ns = { L = setmetatable({}, { __index = function(_, k) return k end }), db = { settings = { sellList = {} } },
    Touch = function() end, Print = function(t) printed[#printed + 1] = t end, After = function(_, _, fn) timers[#timers + 1] = fn end }
STANDARD_TEXT_FONT, BANK_CONTAINER = "f", -1
MerchantFrame = CreateFrame()
-- id = quality, level, equip slot, price
ITEMS = { [1] = { 0, 1, "", 5 }, [2] = { 4, 264, "INVTYPE_HEAD", 100 }, [3] = { 1, 1, "", 0 }, [4] = { 4, 200, "INVTYPE_CHEST", 50 }, [5] = { 1, 1, "INVTYPE_BAG", 10 } }
function GetItemInfo(x)
    local id = tonumber(x) or tonumber(tostring(x):match("item:(%d+)"))
    local i = ITEMS[id]
    if i then return "n" .. id, "|item:" .. id .. "|", i[1], i[2], 0, "", "", 1, i[3], "", i[4] end
end
function GetItemQualityColor() return 1, 1, 1 end
function GetContainerNumSlots(b) return b == 0 and 16 or 0 end
function GetContainerItemLink(b, s) return b == 0 and BAG[s] and "|item:" .. BAG[s] .. "|" or nil end
function GetContainerItemInfo() return "t", 2 end
function GetContainerItemPurchaseInfo(_, s) if BAG[s] == 4 then return 0, 0, 0, 1, 500 end end
function UseContainerItem(_, s) assert(MerchantFrame.shown and not closed, "used away from the vendor"); sold[#sold + 1] = BAG[s]; if not refuses then BAG[s] = nil; money = money + 100 end end
function CanMerchantRepair() return true end
function CanGuildBankRepair() return true end
function GetRepairAllCost() return cost, cost > 0 end
function RepairAllItems(guild) repairs[#repairs + 1] = guild and "guild" or "own"; if not guild or guildPays then cost = 0 end end
function GetMoney() return money end
function GetCoinTextureString(n) return tostring(n) end
function GetInventoryItemLink() end
for _, n in ipairs({ "PaperDollItemSlotButton_Update", "ContainerFrame_Update", "BankFrameItemButton_Update" }) do _G[n] = function() end end
function load(s) assert(loadstring(s))("LaykovUI", ns) end
''')
lua.globals().load(read("Vendor.lua"))
lua.execute(r'''
local seller, ev = frames[#frames - 1], frames[#frames]
local S = ns.db.settings
local function visit(bag, c, m)
    BAG, cost, money, closed = bag, c or 0, m or 0, false
    printed, timers, repairs, sold = {}, {}, {}, {}
    ev.scripts.OnEvent(ev, "MERCHANT_SHOW")
end
local function run() for _ = 1, 60 do if seller.shown then seller.scripts.OnUpdate(seller, 0.25) end end assert(not seller.shown, "it stops") end

visit({ 1, 2 }, 10, 50); assert(#repairs == 0 and not seller.shown, "all off: nothing happens")

S.autoSell = true
visit({ 1, 2, 1, 3, 1, 1, 1, 1, 1 }); run()
assert(#sold == 7 and BAG[2] == 2 and BAG[4] == 3, "only the gray ones")
assert(printed[1] == "Items sold: %d for %s" or printed[1] == "Items sold: 7 for 70", printed[1])

assert(ns.Vendor:Add("|item:2|") and ns.Vendor:Add("4") and S.sellList[2])
assert(not ns.Vendor:Add("|item:3|") and not ns.Vendor:Add("999") and not S.sellList[3], "worthless or unknown items are refused")
visit({ 2, 4 }); run(); assert(#sold == 1 and sold[1] == 2, "the list sells, a refundable item stays")
ns.Vendor:Remove(2); visit({ 2 }); run(); assert(#sold == 0)

refuses = true; visit({ 1 }); run(); assert(#sold == 1 and #printed == 0, "a refused item is tried once"); refuses = nil

visit({ 1, 1, 1, 1, 1, 1, 1 }); seller.scripts.OnUpdate(seller, 0.25)
closed = true; ev.scripts.OnEvent(ev, "MERCHANT_CLOSED"); run(); assert(#sold == 5, "closed in the middle: nothing else is used")

S.autoRepair = true
visit({}, 10, 50); assert(repairs[1] == "own"); run()
visit({ 1 }, 80, 0); assert(#repairs == 0); run(); assert(repairs[1] == "own", "repairs with the money of the sale")
S.autoSell = false
visit({}, 80, 0); assert(#repairs == 0 and printed[1] == "Not enough money to repair.")
S.repairGuild = true
guildPays = true; visit({}, 10, 50); timers[1](); assert(#repairs == 1 and repairs[1] == "guild")
guildPays = false; visit({}, 10, 50); timers[1](); assert(repairs[2] == "own", "the guild did not pay")
visit({}, 10, 50); ev.scripts.OnEvent(ev, "MERCHANT_CLOSED"); timers[1](); assert(#repairs == 1, "closed before the answer")
''')
lua.globals().load(read("ItemLevel.lua"))
lua.execute(r'''
local b = CreateFrame()
ns.ItemLevel:Set(b, "|item:2|"); assert(not b.emlIlvl, "off")
ns.db.settings.itemLevel = true
ns.ItemLevel:Set(b, "|item:2|"); assert(b.emlIlvl.text == 264 and b.emlIlvl.shown)
for _, l in ipairs({ "|item:1|", "|item:5|", false }) do ns.ItemLevel:Set(b, l or nil); assert(not b.emlIlvl.shown) end
''')
bars = read("ActionBars.lua")
start = bars.index("local function PaintRange")
lua.execute(r'''
AB, BTN, BTNIcon = {}, CreateFrame(), CreateFrame()
BTN.name, BTN.action = "BTN", 1
function AB:ForEachButton(fn) fn(BTN) end
function IsActionInRange() return range end
function ActionButton_UpdateUsable(b) BTNIcon:SetVertexColor(1, 1, 1) end
''')
lua.execute("local ADDON, ns = ...; ".replace("...", "'x', ns") + bars[start:bars.index("\nend\n", bars.index("CreateFrame(\"Frame\"):SetScript", start)) + 5])
lua.execute(r'''
local t = frames[#frames]
local function tick() t.scripts.OnUpdate(t, 0.3); return BTNIcon.color end
BTNIcon.color = "1,1,1"
range = 0; assert(tick() == "1,1,1", "off")
ns.db.settings.rangeColor = true; assert(tick() == "1,0.15,0.15")
ActionButton_UpdateUsable(BTN); assert(BTNIcon.color == "1,0.15,0.15", "stays red when the game repaints it")
range = 1; assert(tick() == "1,1,1")
range = 0; tick(); ns.db.settings.rangeColor = false; assert(tick() == "1,1,1", "switched off: the red goes away")
''')
print("ok")
