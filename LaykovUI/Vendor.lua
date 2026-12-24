local ADDON, ns = ...
local L = ns.L

-- Vendors (Misc > Mail and vendors): repairs everything and sells the gray items and the ones of the list when a vendor opens
local V = {}
ns.Vendor = V

local open, visit = false, 0
local noMoney

local function Id(link) return link and tonumber(link:match("item:(%d+)")) end

--------------------------------------------------------------------------
-- The list: [item id] = link
--------------------------------------------------------------------------
-- text: a link, an id or the name of an item the game already knows. Returns the link, or nil and why not
function V:Add(text)
    text = (text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if text == "" then return end
    local _, link, _, _, _, _, _, _, _, _, price = GetItemInfo(Id(text) or tonumber(text) or text)
    if not link then return nil, L["Item not found: link it from your bags."] end
    if (price or 0) == 0 then return nil, string.format(L["Vendors do not buy %s."], link) end
    ns.db.settings.sellList[Id(link)] = link
    ns:Touch()
    return link
end

function V:Remove(id)
    ns.db.settings.sellList[id] = nil
    ns:Touch()
end

--------------------------------------------------------------------------
-- Repair
--------------------------------------------------------------------------
local function Repair(own)
    if not CanMerchantRepair() then return end
    local cost, can = GetRepairAllCost()
    if not can or cost == 0 then return end
    if ns.db.settings.repairGuild and not own and CanGuildBankRepair() then
        RepairAllItems(1)
        -- the guild bank may not pay (daily limit, not enough gold): what is left is paid with your own money
        local v = visit
        ns:After(1, function()
            if not open or visit ~= v then return end
            if (GetRepairAllCost()) > 0 then Repair(true)
            else ns.Print(string.format(L["Repaired with guild money: %s"], GetCoinTextureString(cost))) end
        end)
    elseif GetMoney() >= cost then
        noMoney = nil
        RepairAllItems()
        ns.Print(string.format(L["Repaired: %s"], GetCoinTextureString(cost)))
    else
        noMoney = true   -- tried again once the items are sold
    end
end

--------------------------------------------------------------------------
-- Sell: a few items at a time, each slot only once
--------------------------------------------------------------------------
local seller = CreateFrame("Frame")
seller:Hide()
local tried, wait, idle

-- bought with honor, arena points or tokens and still refundable: selling it would lose the refund
local function Refundable(bag, slot)
    local money, honor, arena, items, sec = GetContainerItemPurchaseInfo(bag, slot)
    return sec and ((money or 0) > 0 or (honor or 0) > 0 or (arena or 0) > 0 or (items or 0) > 0)
end

local function SellSome()
    local list, n = ns.db.settings.sellList, 0
    for bag = 0, 4 do
        for slot = 1, GetContainerNumSlots(bag) or 0 do
            local key = bag * 100 + slot
            local link = not tried[key] and GetContainerItemLink(bag, slot)
            if link then
                local _, _, quality, _, _, _, _, _, _, _, price = GetItemInfo(link)
                local _, count, locked = GetContainerItemInfo(bag, slot)
                if (quality == 0 or list[Id(link)]) and (price or 0) > 0 and not locked and not Refundable(bag, slot) then
                    tried[key] = { bag = bag, slot = slot, link = link, money = price * (count or 1) }
                    UseContainerItem(bag, slot)
                    n = n + 1
                    if n == 5 then return n end
                end
            end
        end
    end
    return n
end

local function Finish()
    seller:Hide()
    local n, money = 0, 0
    for _, t in pairs(tried) do
        if GetContainerItemLink(t.bag, t.slot) ~= t.link then n, money = n + 1, money + t.money end
    end
    if n > 0 then ns.Print(string.format(L["Items sold: %d for %s"], n, GetCoinTextureString(money))) end
    if noMoney and open then Repair(true) end
    if noMoney then ns.Print(L["Not enough money to repair."]); noMoney = nil end
end

seller:SetScript("OnUpdate", function(_, el)
    wait = wait + el
    if wait < 0.2 then return end
    wait = 0
    -- UseContainerItem sells only while the vendor is open: anywhere else it would use or equip the item
    if not open or not MerchantFrame:IsShown() then Finish() return end
    if SellSome() > 0 then idle = 0 return end
    idle = idle + 1
    local left
    for _, t in pairs(tried) do if GetContainerItemLink(t.bag, t.slot) == t.link then left = true end end
    if not left or idle > 10 then Finish() end   -- (a vendor that refuses an item: two seconds and done)
end)

local ev = CreateFrame("Frame")
ev:RegisterEvent("MERCHANT_SHOW")
ev:RegisterEvent("MERCHANT_CLOSED")
ev:SetScript("OnEvent", function(_, event)
    if event == "MERCHANT_CLOSED" then open = false return end
    if not ns.db then return end
    open, visit, noMoney = true, visit + 1, nil
    if ns.db.settings.autoRepair then Repair() end
    if ns.db.settings.autoSell or noMoney then
        tried, wait, idle = {}, 0, 0
        if ns.db.settings.autoSell then seller:Show() else Finish() end
    end
end)
