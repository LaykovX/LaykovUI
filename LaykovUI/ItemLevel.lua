local ADDON, ns = ...

-- Item level on the equipment (Misc > Information): character window, bags and bank
local IL = {}
ns.ItemLevel = IL

local NO_LEVEL = { [""] = true, INVTYPE_BAG = true, INVTYPE_QUIVER = true, INVTYPE_AMMO = true, INVTYPE_BODY = true, INVTYPE_TABARD = true }
local SLOTS = { "Head", "Neck", "Shoulder", "Back", "Chest", "Wrist", "Hands", "Waist", "Legs", "Feet", "Finger0", "Finger1",
    "Trinket0", "Trinket1", "MainHand", "SecondaryHand", "Ranged" }

-- writes the level of `link` on an item button (nothing when it is off, empty or not equipment)
function IL:Set(btn, link)
    local fs = btn.emlIlvl
    if link and ns.db and ns.db.settings.itemLevel then
        local _, _, quality, level, _, _, _, _, equip = GetItemInfo(link)
        if level and not NO_LEVEL[equip or ""] then
            if not fs then
                fs = btn:CreateFontString(nil, "OVERLAY")
                fs:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
                fs:SetPoint("TOPLEFT", 2, -2)
                btn.emlIlvl = fs
            end
            fs:SetText(level)
            local r, g, b = GetItemQualityColor(quality or 1)   -- (it also returns a text code: not for SetTextColor)
            fs:SetTextColor(r, g, b)
            fs:Show()
            return
        end
    end
    if fs then fs:Hide() end
end

local function Slot(btn) IL:Set(btn, GetInventoryItemLink("player", btn:GetID())) end
local function Container(frame)
    for i = 1, frame.size or 0 do
        local b = _G[frame:GetName() .. "Item" .. i]
        if b then IL:Set(b, GetContainerItemLink(frame:GetID(), b:GetID())) end
    end
end
local function BankSlot(btn) if not btn.isBag then IL:Set(btn, GetContainerItemLink(BANK_CONTAINER, btn:GetID())) end end

hooksecurefunc("PaperDollItemSlotButton_Update", Slot)
hooksecurefunc("ContainerFrame_Update", Container)
hooksecurefunc("BankFrameItemButton_Update", BankSlot)

function IL:Refresh()
    for _, n in ipairs(SLOTS) do
        local b = _G["Character" .. n .. "Slot"]
        if b then Slot(b) end
    end
    for i = 1, NUM_CONTAINER_FRAMES do
        local f = _G["ContainerFrame" .. i]
        if f and f:IsShown() then Container(f) end
    end
    for i = 1, NUM_BANKGENERIC_SLOTS do
        local b = _G["BankFrameItem" .. i]
        if b then BankSlot(b) end
    end
    ns.Bags:Refresh()
    ns.Bank:Refresh()
end

function IL:SetEnabled(on)
    ns.db.settings.itemLevel = on and true or false
    ns:Touch()
    self:Refresh()
end
