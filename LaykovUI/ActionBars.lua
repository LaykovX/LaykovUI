local ADDON, ns = ...
local L = ns.L
local floor, ceil, max = math.floor, math.ceil, math.max

local AB = {}
ns.ActionBars = AB
ns:RegisterModule(AB)

local MEDIA = "Interface\\AddOns\\LaykovUI\\Media\\"
local FRAME_TEX, FILL_TEX = MEDIA .. "ButtonFrame", MEDIA .. "ButtonFill"

-- Every bar the skin touches: prefix, count, binding command prefix
AB.BARS = {
    { prefix = "ActionButton", n = 12, binding = "ACTIONBUTTON" },
    { prefix = "BonusActionButton", n = 12, binding = "ACTIONBUTTON" },   -- shown instead of the main bar in stealth / forms
    { prefix = "MultiBarBottomLeftButton", n = 12, binding = "MULTIACTIONBAR1BUTTON" },
    { prefix = "MultiBarBottomRightButton", n = 12, binding = "MULTIACTIONBAR2BUTTON" },
    { prefix = "MultiBarRightButton", n = 12, binding = "MULTIACTIONBAR3BUTTON" },
    { prefix = "MultiBarLeftButton", n = 12, binding = "MULTIACTIONBAR4BUTTON" },
    { prefix = "ShapeshiftButton", n = 10, binding = "SHAPESHIFTBUTTON" },
    { prefix = "PetActionButton", n = 10, binding = "BONUSACTIONBUTTON" },
    { prefix = "PossessButton", n = 2 },   -- the bar of Mind Control and the other possess effects
}

-- Extra bars the stock UI does not have (like Bartender / Dominos bars 2, 7, 8, 9, 10).
-- Every bar is 12 secure action buttons bound to fixed action slots.
AB.EXTRA = { { id = 2, slot = 13 }, { id = 7, slot = 73 }, { id = 8, slot = 85 }, { id = 9, slot = 97 }, { id = 10, slot = 109 } }
for idx, info in ipairs(AB.EXTRA) do
    local barName = "EMLActionBar" .. info.id
    local bar = CreateFrame("Frame", barName, UIParent)
    bar:SetSize(12 * 40, 36)
    bar:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 150 + (idx - 1) * 50)
    for i = 1, 12 do
        local name = barName .. "Button" .. i
        local ok, btn = pcall(CreateFrame, "CheckButton", name, bar, "ActionBarButtonTemplate")
        if not ok or not btn then btn = CreateFrame("CheckButton", name, bar, "ActionButtonTemplate") end
        btn:SetID(0)   -- id 0 so Blizzard's hotkey code falls back to our CLICK binding
        btn:SetAttribute("type", "action")
        btn:SetAttribute("action", info.slot + i - 1)
        btn:SetSize(36, 36)
        btn:SetPoint("TOPLEFT", bar, "TOPLEFT", (i - 1) * 40, 0)
        if ActionButton_ShowGrid then pcall(ActionButton_ShowGrid, btn) end   -- keep empty slots visible
        btn:SetAttribute("showgrid", 1)
        btn.emlAlways = true
    end
    AB.BARS[#AB.BARS + 1] = { prefix = barName .. "Button", n = 12 }
end


-- Special action bars (11, 12): they do NOT use the game's 120 action slots. Every button keeps what you drop on it
-- (spell, item or macro) in this addon's own per-character data and uses it through secure attributes.
-- Equipped items (a weapon or piece of armor on a button) get a clear green outline
local function EqOutline(btn)
    if not btn.emlEq then
        -- a green ring with the same cut corners as the slot frame (Media\ButtonEquipped.tga)
        local f = CreateFrame("Frame", nil, btn)
        f:SetAllPoints(btn)
        f:SetFrameLevel(btn:GetFrameLevel() + 3)
        -- the slot frame texture (already loaded, same cut corners) tinted green; two layers make it bright
        for _ = 1, 2 do
            local t = f:CreateTexture(nil, "OVERLAY")
            t:SetAllPoints(f)
            t:SetTexture(MEDIA .. "ButtonFrame")
            t:SetBlendMode("ADD")
            t:SetVertexColor(0.2, 1, 0.2, 1)
        end
        f:Hide()
        btn.emlEq = f
    end
    return btn.emlEq
end

-- Macros with /equip or /equipslot: outline when every item they equip is already worn
-- Returns usesEquip, allWorn, set of the icons of the listed items
local function ParseEquip(body)
    if not body or not body:lower():find("/equip", 1, true) then return false end
    local names, ids, slots = {}, {}, {}
    for slot = 1, 19 do
        local link = GetInventoryItemLink("player", slot)
        if link then
            local nm = GetItemInfo(link)
            local iid = tonumber(link:match("item:(%d+)"))
            if nm then names[nm:lower()] = true; slots[slot] = nm:lower() end
            if iid then ids[iid] = true end
        end
    end
    local found, all, icons = false, true, {}
    for line in body:gmatch("[^\r\n]+") do
        local cmd, rest = line:match("^%s*/(%a+)%s+(.+)$")
        cmd = cmd and cmd:lower()
        if cmd == "equip" or cmd == "equipslot" then
            local slot
            if cmd == "equipslot" then
                local n, r = rest:match("^%s*(%d+)%s+(.+)$")
                if n then slot, rest = tonumber(n), r end
            end
            rest = rest:gsub("^%s*%[[^%]]*%]%s*", "")
            rest = rest:gsub("^%s*(.-)%s*$", "%1")
            if rest ~= "" then
                found = true
                local ok
                local num = tonumber(rest) or tonumber(rest:match("item:(%d+)"))
                if num then
                    ok = ids[num]
                else
                    local key = rest:gsub("^%[(.*)%]$", "%1"):lower()
                    if slot then ok = (slots[slot] == key) else ok = names[key] end
                end
                if not ok then all = false end
                local tex = select(10, GetItemInfo(num or rest))
                if tex then icons[tex] = true end
            end
        end
    end
    return found, all, icons
end

AB.macroCache = {}
AB.bodyCache = {}   -- macros of the custom bars, by text
function AB:MacroEquips(action)
    local hit = self.macroCache[action]
    if hit ~= nil then return hit end
    local res = self:MacroEquipsRaw(action)
    self.macroCache[action] = res
    return res
end

function AB:MacroEquipsRaw(action)
    if not GetMacroInfo then return false end
    -- 1) the macro by its name (the action text is only set for macro slots)
    local mname = GetActionText and GetActionText(action)
    if mname and mname ~= "" and GetMacroIndexByName then
        local idx = GetMacroIndexByName(mname)
        if idx and idx > 0 then
            local _, _, body = GetMacroInfo(idx)
            local found, all = ParseEquip(body)
            return found and all or false
        end
    end
    -- 2) a macro without a name: it is the one whose icon the button shows
    -- (its own icon, or the icon of an item it equips when it uses #showtooltip)
    local shown = GetActionTexture and GetActionTexture(action)
    if not shown then return false end
    -- the macros are read once (an index of the icons of the macros that only equip things), not once per button: with
    -- the retail style on, every button of every bar went through all 54 macros each time the cache was cleared
    local idxSet = self.equipIndex
    if not idxSet then
        idxSet = {}
        for idx = 1, 54 do
            local _, tex, body = GetMacroInfo(idx)
            if body then
                local found, all, icons = ParseEquip(body)
                if found and all then
                    if tex then idxSet[tex] = true end
                    for ic in pairs(icons) do idxSet[ic] = true end
                end
            end
        end
        self.equipIndex = idxSet
    end
    return idxSet[shown] and true or false
end

function AB:UpdateEquipped(btn)
    if not btn or btn.barId then return end   -- the special bars do their own
    local nm = btn.GetName and btn:GetName()
    if nm and (nm:find("^PetActionButton") or nm:find("^ShapeshiftButton") or nm:find("^PossessButton")) then return end   -- not action slots
    local on = false
    if ns.db and ns:Layout().skin.bars and ActionButton_GetPagedID and IsEquippedAction then
        local action = ActionButton_GetPagedID(btn)
        if action and action > 0 then
            if IsEquippedAction(action) then
                on = true
            else
                on = AB:MacroEquips(action)
            end
        end
    end
    if on then EqOutline(btn):Show() elseif btn.emlEq then btn.emlEq:Hide() end
end

AB.CUSTOM = { { id = 11 }, { id = 12 }, { id = 13 } }
do
    local buttons = {}

    local function CharStore(bar, slot, value, write)
        if not ns.cdb then return end
        ns.cdb.custom = ns.cdb.custom or {}
        ns.cdb.custom[bar] = ns.cdb.custom[bar] or {}
        if write then ns.cdb.custom[bar][slot] = value end
        return ns.cdb.custom[bar][slot]
    end

    -- the place of a spell in the spellbook: that rank, or the highest one (the last of the list) without a rank
    local function SpellIndex(name, rank)
        local last
        for tab = 1, GetNumSpellTabs() do
            local _, _, offset, num = GetSpellTabInfo(tab)
            for i = offset + 1, offset + num do
                local n, r = GetSpellName(i, "spell")
                if n == name then
                    if r == rank then return i end
                    last = i
                end
            end
        end
        return last
    end

    -- what the game's functions take: "Name" is the highest rank, "Name(Rank 3)" that one
    local function SpellOf(c) return c.rank and (c.name .. "(" .. c.rank .. ")") or c.name end

    -- the macro of a button: by name and text, because several macros can have the same name
    function AB.MacroIndex(c)
        for i = 1, (MAX_ACCOUNT_MACROS or 36) + 18 do
            local name, _, body = GetMacroInfo(i)
            if name == c.name and (body == c.body or not c.body) then return i end
        end
    end

    -- puts a button's content on the mouse cursor
    local function PickCursor(c)
        if not c then return end
        if c.t == "spell" then
            local idx = SpellIndex(c.name, c.rank)
            if idx then PickupSpell(idx, "spell") end
        elseif c.t == "item" then
            PickupItem(c.id)
        elseif c.t == "macro" then
            local idx = AB.MacroIndex(c)
            if idx then PickupMacro(idx) end
        end
    end

    -- secure attributes (cannot change in combat)
    local function Attr(btn)
        if InCombatLockdown() then
            -- (the refreshes that run in combat re-apply the same content: only a real change has to wait for the end of the combat,
            -- otherwise the icons were dimmed as "changed" in every fight)
            local c = btn.content
            local ty, sp, it, mt
            if c then
                if c.t == "spell" then ty, sp = "spell", SpellOf(c)
                elseif c.t == "item" then ty, it = "item", "item:" .. c.id
                elseif c.t == "macro" then ty, mt = "macro", c.body or "" end
            end
            if btn:GetAttribute("type") == ty and btn:GetAttribute("spell") == sp and btn:GetAttribute("item") == it
                and btn:GetAttribute("macrotext") == mt then
                btn.pendingAttr = nil
            else
                btn.pendingAttr = true
            end
            return
        end
        btn.pendingAttr = nil
        local c = btn.content
        btn:SetAttribute("type", nil); btn:SetAttribute("spell", nil)
        btn:SetAttribute("item", nil); btn:SetAttribute("macrotext", nil)
        if not c then return end
        if c.t == "spell" then
            btn:SetAttribute("type", "spell"); btn:SetAttribute("spell", SpellOf(c))
        elseif c.t == "item" then
            btn:SetAttribute("type", "item"); btn:SetAttribute("item", "item:" .. c.id)
        elseif c.t == "macro" then
            btn:SetAttribute("type", "macro"); btn:SetAttribute("macrotext", c.body or "")
        end
    end

    local function Update(btn)
        local c = btn.content
        local icon, count = btn.emlIcon, btn.emlCount
        if not icon then
            local name = btn:GetName()
            icon, count = _G[name .. "Icon"], _G[name .. "Count"]
            btn.emlIcon, btn.emlCount = icon, count
        end
        -- "Always show action bar": an empty slot is drawn like Blizzard's (these buttons have no art of their own)
        local slot = btn.emlSlot
        if not slot then
            slot = btn:CreateTexture(nil, "BORDER")
            slot:SetTexture("Interface\\Buttons\\UI-Quickslot2")
            slot:SetPoint("CENTER", 0, -1)
            btn.emlSlot = slot
        end
        local sz = btn:GetWidth() * 66 / 36
        slot:SetSize(sz, sz)
        local grid = btn.emlAlways or AB.kbAll
        if not c and grid then slot:Show() else slot:Hide() end
        -- an empty slot of a bar that is not "always shown" disappears (it shows again while something is on the cursor)
        if not InCombatLockdown() and not btn.emlHidden then
            if c or grid or GetCursorInfo() then
                if not btn:IsShown() then btn:Show() end
            elseif btn:IsShown() then
                btn:Hide()
            end
        end
        if not c then
            icon:Hide(); count:SetText(""); btn.cd:Hide()
            if btn.emlEq then btn.emlEq:Hide() end
            return
        end
        local worn = false
        if c.t == "item" then
            worn = IsEquippedItem and IsEquippedItem(c.id) and true or false
        elseif c.t == "macro" then
            local hit = AB.bodyCache[c.body or ""]
            if hit == nil then
                local found, all = ParseEquip(c.body)
                hit = (found and all) and true or false
                AB.bodyCache[c.body or ""] = hit
            end
            worn = hit
        end
        if worn then EqOutline(btn):Show() elseif btn.emlEq then btn.emlEq:Hide() end
        local tex
        if c.t == "spell" then tex = GetSpellTexture(SpellOf(c))
        elseif c.t == "item" then tex = select(10, GetItemInfo(c.id))
        else tex = c.icon end
        icon:SetTexture(tex or "Interface\\Icons\\INV_Misc_QuestionMark")
        icon:SetAlpha(btn.pendingAttr and 0.45 or 1)   -- changed in combat: it works after the combat ends
        icon:Show()
        local start, dur, en
        if c.t == "spell" then
            start, dur, en = GetSpellCooldown(SpellOf(c))
        elseif c.t == "item" then
            start, dur, en = GetItemCooldown(c.id)
            -- the count of the game's own buttons: charges included (mana gems), and stackables show 0 / 1 too
            local n = GetItemCount(c.id, nil, true) or 0
            local stack = select(8, GetItemInfo(c.id)) or 1
            local plain = GetItemCount(c.id) or 0
            count:SetText((n > 1 or stack > 1 or n ~= plain) and n or "")
        else
            -- like the game's own buttons: the cooldown of the spell or item that the macro shows
            local idx = AB.MacroIndex(c)
            local spell = idx and GetMacroSpell(idx)
            local item = idx and not spell and GetMacroItem(idx)
            if spell then start, dur, en = GetSpellCooldown(spell)
            elseif item then start, dur, en = GetItemCooldown(item) end
        end
        if c.t ~= "item" then count:SetText("") end
        CooldownFrame_SetTimer(btn.cd, start or 0, dur or 0, en or 0)
        -- out of range / not usable
        local r, g, b = 1, 1, 1
        if c.t == "spell" then
            local usable, noMana = IsUsableSpell(SpellOf(c))
            if IsSpellInRange(SpellOf(c), "target") == 0 then r, g, b = 1, 0.15, 0.15
            elseif not usable then
                if noMana then r, g, b = 0.35, 0.35, 1 else r, g, b = 0.4, 0.4, 0.4 end
            end
        elseif c.t == "item" then
            if not IsUsableItem(c.id) then r, g, b = 0.4, 0.4, 0.4 end
            if (GetItemCount(c.id) or 0) == 0 then r, g, b = 0.4, 0.4, 0.4 end
        end
        icon:SetVertexColor(r, g, b)
    end

    local function Set(btn, c)
        btn.content = c
        CharStore(btn.barId, btn.slot, c, true)
        Attr(btn)
        Update(btn)
    end

    -- takes what is on the cursor; whatever the button had goes on the cursor (swap)
    local function Receive(btn)
        local t, a, b = GetCursorInfo()
        if not t then return false end
        local c
        if t == "spell" then
            local name, rank = GetSpellName(a, b or "spell")
            if name then
                c = { t = "spell", name = name }
                -- only a lower rank is kept: the highest one goes on following the new ranks that are learned
                local top = b ~= "pet" and SpellIndex(name)
                if top and top ~= a and rank and rank ~= "" then c.rank = rank end
            end
        elseif t == "item" then
            c = { t = "item", id = a }
        elseif t == "macro" then
            local name, icon, body = GetMacroInfo(a)
            if name then c = { t = "macro", name = name, icon = icon, body = body } end
        end
        if not c then ClearCursor() return true end
        local old = btn.content
        ClearCursor()
        Set(btn, c)
        if old then PickCursor(old) end
        -- in combat the secure attributes cannot change: the slot is updated when the combat ends
        if InCombatLockdown() then ns.Print(L["Slot changed: it works after the combat ends."]) end
        return true
    end

    function AB:CustomRefresh()
        for _, btn in ipairs(buttons) do
            btn.content = CharStore(btn.barId, btn.slot)
            Attr(btn)
            Update(btn)
        end
    end

    for idx, info in ipairs(AB.CUSTOM) do
        local barName = "EMLActionBar" .. info.id
        local bar = CreateFrame("Frame", barName, UIParent)
        bar:SetSize(12 * 40, 36)
        bar:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 150 + (5 + idx - 1) * 50)
        for i = 1, 12 do
            local name = barName .. "Button" .. i
            local btn = CreateFrame("CheckButton", name, bar, "SecureActionButtonTemplate")
            btn:SetSize(36, 36)
            btn:SetPoint("TOPLEFT", bar, "TOPLEFT", (i - 1) * 40, 0)
            btn:RegisterForClicks("AnyUp")
            btn:RegisterForDrag("LeftButton")
            btn.barId, btn.slot = info.id, i
            local icon = btn:CreateTexture(name .. "Icon", "BACKGROUND")
            icon:SetAllPoints()
            icon:Hide()
            btn.cd = CreateFrame("Cooldown", name .. "Cooldown", btn, "CooldownFrameTemplate")
            btn.cd:SetAllPoints()
            local count = btn:CreateFontString(name .. "Count", "OVERLAY", "NumberFontNormal")
            count:SetPoint("BOTTOMRIGHT", -2, 2)
            local hk = btn:CreateFontString(name .. "HotKey", "OVERLAY", "NumberFontNormalSmallGray")
            hk:SetPoint("TOPRIGHT", -2, -3)
            local nm = btn:CreateFontString(name .. "Name", "OVERLAY", "GameFontHighlightSmall")
            nm:SetPoint("BOTTOM", 0, 2)

            btn:SetScript("OnReceiveDrag", function(self) Receive(self) end)
            -- a click with something on the cursor places it instead of using the button
            btn:SetScript("PreClick", function(self)
                if GetCursorInfo() and not InCombatLockdown() then
                    self.emlHold = true
                    self:SetAttribute("type", nil)
                end
            end)
            btn:SetScript("PostClick", function(self)
                if self.emlHold then
                    self.emlHold = nil
                    Receive(self)
                    Attr(self)
                end
            end)
            btn:SetScript("OnDragStart", function(self)
                if not self.content then return end
                if LOCK_ACTIONBAR == "1" and not IsShiftKeyDown() then return end
                local c = self.content
                Set(self, nil)
                PickCursor(c)
            end)
            btn:SetScript("OnEnter", function(self)
                local c = self.content
                if not c then return end
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                if c.t == "spell" then
                    local link = GetSpellLink(SpellOf(c))
                    if link then GameTooltip:SetHyperlink(link) else GameTooltip:AddLine(c.name) end
                elseif c.t == "item" then
                    -- the real item (worn or in the bags) so the gems and the enchant show; the bare id only as a last resort
                    local done
                    if IsEquippedItem and IsEquippedItem(c.id) then
                        for slot = 1, 19 do
                            if GetInventoryItemID("player", slot) == c.id then GameTooltip:SetInventoryItem("player", slot) done = true break end
                        end
                    end
                    if not done then
                        for bag = 0, 4 do
                            for slot = 1, (GetContainerNumSlots(bag) or 0) do
                                if GetContainerItemID(bag, slot) == c.id then GameTooltip:SetBagItem(bag, slot) done = true break end
                            end
                            if done then break end
                        end
                    end
                    if not done then GameTooltip:SetHyperlink("item:" .. c.id) end
                else
                    GameTooltip:AddLine(c.name)
                end
                GameTooltip:Show()
            end)
            btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
            buttons[#buttons + 1] = btn
        end
        AB.BARS[#AB.BARS + 1] = { prefix = barName .. "Button", n = 12 }
    end

    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "SPELL_UPDATE_COOLDOWN", "BAG_UPDATE_COOLDOWN", "BAG_UPDATE", "SPELL_UPDATE_USABLE", "PLAYER_TARGET_CHANGED",
        "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "SPELLS_CHANGED", "UNIT_AURA", "CURSOR_UPDATE",
        "ACTIONBAR_SHOWGRID", "ACTIONBAR_HIDEGRID" }) do ev:RegisterEvent(e) end
    -- (UNIT_AURA arrives for every member of the group: only the player and the target matter here; the updates of a burst of
    -- events are done once, on the next frame)
    local dirty
    ev:SetScript("OnEvent", function(_, event, unit)
        if not ns.db then return end
        if event == "UNIT_AURA" and unit ~= "player" and unit ~= "target" then return end
        if event == "PLAYER_ENTERING_WORLD" or event == "SPELLS_CHANGED" then
            ns:After(1, function() AB:CustomRefresh() end)
        elseif event == "PLAYER_REGEN_ENABLED" then
            for _, btn in ipairs(buttons) do if btn.pendingAttr then Attr(btn) end end
        end
        dirty = true
    end)
    local acc = 0
    ev:SetScript("OnUpdate", function(_, el)
        acc = acc + el
        if not ns.db then return end
        if dirty then
            dirty = nil
            acc = 0
            for _, btn in ipairs(buttons) do Update(btn) end
            return
        end
        if acc < 0.25 then return end
        acc = 0
        for _, btn in ipairs(buttons) do if btn.content then Update(btn) end end
    end)
end

-- long names of mouse keys take several slots: "Mouse Wheel Down" -> "WD" (uses the client's own strings, any language)
local SHORT_KEYS = {
    { "KEY_MOUSEWHEELDOWN", "WD" }, { "KEY_MOUSEWHEELUP", "WU" },
    { "KEY_BUTTON3", "M3" }, { "KEY_BUTTON4", "M4" }, { "KEY_BUTTON5", "M5" },
    { "KEY_SPACE", "Sp" }, { "KEY_BACKSPACE", "Bs" }, { "KEY_INSERT", "Ins" }, { "KEY_DELETE", "Del" },
    { "KEY_PAGEUP", "PU" }, { "KEY_PAGEDOWN", "PD" }, { "KEY_HOME", "Hm" }, { "KEY_END", "End" },
}
-- the numeric keypad keys ("Num Pad 5") are too long for a button: "N5"
for i = 0, 9 do SHORT_KEYS[#SHORT_KEYS + 1] = { "KEY_NUMPAD" .. i, "N" .. i } end
for _, k in ipairs({ { "PLUS", "+" }, { "MINUS", "-" }, { "MULTIPLY", "*" }, { "DIVIDE", "/" }, { "DECIMAL", "." } }) do
    SHORT_KEYS[#SHORT_KEYS + 1] = { "KEY_NUMPAD" .. k[1], "N" .. k[2] }
end
SHORT_KEYS[#SHORT_KEYS + 1] = { "KEY_NUMLOCK", "NL" }
local function ShortKeyText(text)
    if not text or text == "" then return text end
    for _, k in ipairs(SHORT_KEYS) do
        local long = _G[k[1]]
        if long and long ~= "" then
            local a, b = text:find(long, 1, true)
            if a then text = text:sub(1, a - 1) .. k[2] .. text:sub(b + 1) end
        end
    end
    return text
end
AB.ShortKeyText = ShortKeyText

function AB:RefreshExtraHotkeys()
    local all = {}
    for _, info in ipairs(AB.EXTRA) do all[#all + 1] = info end
    for _, info in ipairs(AB.CUSTOM) do all[#all + 1] = info end
    for _, info in ipairs(all) do
        for i = 1, 12 do
            local name = "EMLActionBar" .. info.id .. "Button" .. i
            local hk = _G[name .. "HotKey"]
            if hk then
                local key = GetBindingKey("CLICK " .. name .. ":LeftButton")
                hk:SetText(key and ShortKeyText(GetBindingText(key, "KEY_", 1)) or "")
            end
        end
    end
end
local hkf = CreateFrame("Frame")
hkf:RegisterEvent("UPDATE_BINDINGS")
hkf:RegisterEvent("PLAYER_ENTERING_WORLD")
hkf:SetScript("OnEvent", function() ns:After(0.2, function() AB:RefreshExtraHotkeys() end) end)

local function Skin() return ns:Layout().skin end

-- dark mode (the global switch of the Unit Frames page): dark slot borders and dark bar art
local function DarkOn()
    local l = ns.db and ns:Layout()
    return l and l.qol and l.qol.darkMode and true or false
end

local function Kill(obj)
    if obj then obj:Hide() end
end

local function StyleTexts(btn)
    local name, s = btn:GetName(), Skin()
    local hk = _G[name .. "HotKey"]
    if hk then
        local pos = s.hotkeyPos or "TOPRIGHT"
        local right = pos:find("RIGHT") and true or false
        hk:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
        hk:ClearAllPoints()
        hk:SetPoint(pos, btn, pos, right and -2 or 2, pos:find("TOP") and -3 or 3)
        hk:SetJustifyH(right and "RIGHT" or "LEFT")
        hk:SetAlpha(s.hideHotkey and 0 or 1)
    end
    local nm = _G[name .. "Name"]
    if nm then
        nm:SetFont(STANDARD_TEXT_FONT, 9, "OUTLINE")
        nm:SetAlpha(s.hideMacro and 0 or 1)
    end
    local ct = _G[name .. "Count"]
    if ct then
        ct:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
        ct:ClearAllPoints()
        ct:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -2, 3)
    end
end

local function SkinButton(btn)
    if not btn then return end
    local name = btn:GetName()
    if not btn.emlSkinned then
        btn.emlSkinned = true
        -- The icon lives on the BACKGROUND layer of the button, so the dark slot background has to
        -- be a lower-level child frame or it would be drawn on top of the icon and dim it.
        local bgf = CreateFrame("Frame", nil, btn)
        bgf:SetAllPoints(btn)
        bgf:SetFrameLevel(math.max(0, btn:GetFrameLevel() - 1))
        local bg = bgf:CreateTexture(nil, "BACKGROUND")
        bg:SetTexture(FILL_TEX)
        bg:SetVertexColor(0.11, 0.08, 0.06, 0.92)
        bg:SetAllPoints(bgf)
        btn.emlBg = bgf
        btn.emlBgTex = bg
        local fr = btn:CreateTexture(nil, "ARTWORK")
        fr:SetTexture(FRAME_TEX)
        fr:SetAllPoints(btn)
        btn.emlFrame = fr
        pcall(function()
            btn:SetHighlightTexture(FILL_TEX)
            local hl = btn:GetHighlightTexture()
            hl:SetBlendMode("ADD"); hl:SetVertexColor(1, 1, 1, 0.22); hl:SetAllPoints(btn)
            btn:SetPushedTexture(FILL_TEX)
            local pt = btn:GetPushedTexture()
            pt:SetBlendMode("ADD"); pt:SetVertexColor(1, 1, 1, 0.18); pt:SetAllPoints(btn)
            if btn.SetCheckedTexture then
                -- active / toggled state: a thin gold outline (Blizzard's own), not a flat gold fill
                btn:SetCheckedTexture("Interface\\Buttons\\CheckButtonHilight")
                local ct = btn:GetCheckedTexture()
                if ct then ct:SetBlendMode("ADD"); ct:SetVertexColor(1, 0.85, 0.3, 0.85); ct:SetAllPoints(btn) end
            end
        end)
        local cd = _G[name .. "Cooldown"]
        if cd then
            cd:ClearAllPoints()
            -- same area as the icon, so OmniCC (which sizes its text from the cooldown frame) matches the icon
            cd:SetPoint("TOPLEFT", btn, "TOPLEFT", 1.5, -1.5)
            cd:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1.5, 1.5)
        end
        local fl = _G[name .. "FloatingBG"]
        if fl then fl:SetAlpha(0) end
    end
    btn.emlBg:Show(); btn.emlFrame:Show()
    -- only the slot background is translucent (50% by default); icon and border stay solid
    if DarkOn() then
        btn.emlBgTex:SetVertexColor(0.02, 0.02, 0.02, math.max(Skin().bgAlpha or 0.5, 0.7))
        btn.emlFrame:SetVertexColor(0.25, 0.25, 0.25)
    else
        btn.emlBgTex:SetVertexColor(0.11, 0.08, 0.06, Skin().bgAlpha or 0.5)
        btn.emlFrame:SetVertexColor(1, 1, 1)
    end
    local size = Skin().buttonSize or 38
    if name:find("^ShapeshiftButton") or name:find("^PetActionButton") or name:find("^PossessButton") then size = math.floor(size * 0.75 + 0.5) end
    if not InCombatLockdown() and (btn:GetWidth() ~= size or btn:GetHeight() ~= size) then
        btn:SetSize(size, size)
    end
    local icon = _G[name .. "Icon"]
    if icon then
        icon:SetTexCoord(0.05, 0.95, 0.05, 0.95)
        icon:ClearAllPoints()
        -- icon fills the whole square; the frame texture clips its corners like retail
        icon:SetPoint("TOPLEFT", btn, "TOPLEFT", 1.5, -1.5)
        icon:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1.5, 1.5)
    end
    local nt = btn:GetNormalTexture()
    if nt then nt:SetAlpha(0) end
    StyleTexts(btn)
end

-- the size a button has (or is about to get) with the retail style: the bar frames are sized from it
local function SkinSize(name, current)
    if not Skin().bars then return current end
    local size = Skin().buttonSize or 38
    if name and (name:find("^ShapeshiftButton") or name:find("^PetActionButton") or name:find("^PossessButton")) then size = math.floor(size * 0.75 + 0.5) end
    return size
end

local function UnskinButton(btn)
    if not btn or not btn.emlSkinned then return end
    btn.emlBg:Hide(); btn.emlFrame:Hide()
    local nt = btn:GetNormalTexture()
    if nt then nt:SetAlpha(1) end
    local icon = _G[btn:GetName() .. "Icon"]
    if icon then icon:SetTexCoord(0, 1, 0, 1); icon:ClearAllPoints(); icon:SetAllPoints(btn) end
end

function AB:ForEachButton(fn)
    for _, bar in ipairs(self.BARS) do
        for i = 1, bar.n do
            local b = _G[bar.prefix .. i]
            if b then fn(b, bar, i) end
        end
    end
end

-- the possess bar (Mind Control) brings its own background art: always removed (it is redone whenever the bar shows / updates)
function AB:HidePossessArt()
    local pf = PossessBarFrame
    if not pf then return end
    local function Strip(t)
        if t and t.GetObjectType and t:GetObjectType() == "Texture" then t:SetAlpha(0); t:Hide() end
    end
    Strip(PossessBackground1); Strip(PossessBackground2)
    for _, r in ipairs({ pf:GetRegions() }) do Strip(r) end
    for _, c in ipairs({ pf:GetChildren() }) do
        local n = c.GetName and c:GetName()
        if not (n and n:find("^PossessButton")) then
            for _, r in ipairs({ c:GetRegions() }) do Strip(r) end
        end
    end
    if not pf.emlArtHooked then
        pf.emlArtHooked = true
        pf:HookScript("OnShow", function() AB:HidePossessArt() end)
        if PossessBar_Update then hooksecurefunc("PossessBar_Update", function() AB:HidePossessArt() end) end
    end
end

-- while a possess effect (Mind Control) is on, the stock pet bar would show an extra icon of the controlled unit: it is kept away
function AB:PossessPetBar()
    local pb = PetActionBarFrame
    if not pb then return end
    local on = IsPossessBarVisible and IsPossessBarVisible()
    if on and not pb.emlPossHidden then
        pb.emlPossHidden = true
        pb.emlPossAlpha = pb:GetAlpha()
        pb:SetAlpha(0)
    elseif not on and pb.emlPossHidden then
        pb.emlPossHidden = nil
        pb:SetAlpha(pb.emlPossAlpha or 1)
        pb.emlPossAlpha = nil
    elseif on then
        pb:SetAlpha(0)
    end
end
if PetActionBar_Update then hooksecurefunc("PetActionBar_Update", function() AB:PossessPetBar() end) end
if PossessBar_Update then hooksecurefunc("PossessBar_Update", function() AB:PossessPetBar() end) end

-- the stealth / form bar brings its own background art: removed whatever the bar style is, so that a form / stealth /
-- shadow dance change behaves the same with the retail style off (the main bar stays as it is)
local function HideBonusArt()
    Kill(BonusActionBarTexture0); Kill(BonusActionBarTexture1)
    if BonusActionBarFrame then
        for _, r in ipairs({ BonusActionBarFrame:GetRegions() }) do
            if r.GetObjectType and r:GetObjectType() == "Texture" then r:SetAlpha(0) end
        end
    end
end
AB.HideBonusArt = HideBonusArt

local function HideArt()
    for i = 0, 3 do Kill(_G["MainMenuBarTexture" .. i]) end
    Kill(MainMenuBarLeftEndCap); Kill(MainMenuBarRightEndCap)
    Kill(ShapeshiftBarLeft); Kill(ShapeshiftBarMiddle); Kill(ShapeshiftBarRight)
    Kill(SlidingActionBarTexture0); Kill(SlidingActionBarTexture1)
    AB:HidePossessArt()
    HideBonusArt()
end

-- the stock art around the main bar (background, end caps, experience / reputation bars)
local DARK_ART = { "MainMenuBarTexture0", "MainMenuBarTexture1", "MainMenuBarTexture2", "MainMenuBarTexture3",
    "MainMenuBarLeftEndCap", "MainMenuBarRightEndCap", "MainMenuBarMaxLevelBar0", "MainMenuBarMaxLevelBar1",
    "MainMenuBarMaxLevelBar2", "MainMenuBarMaxLevelBar3", "MainMenuXPBarTexture0", "MainMenuXPBarTexture1",
    "MainMenuXPBarTexture2", "MainMenuXPBarTexture3", "MainMenuXPBarTextureLeftCap", "MainMenuXPBarTextureRightCap",
    "MainMenuXPBarTextureMid", "ReputationWatchBarTexture0", "ReputationWatchBarTexture1", "ReputationWatchBarTexture2",
    "ReputationWatchBarTexture3", "ReputationXPBarTexture0", "ReputationXPBarTexture1", "ReputationXPBarTexture2",
    "ReputationXPBarTexture3", "ShapeshiftBarLeft", "ShapeshiftBarRight", "ShapeshiftBarMiddle",
    "PetActionBarFrame", "BonusActionBarTexture0", "BonusActionBarTexture1" }
function AB:ApplyDarkArt()
    local on = DarkOn()
    for _, n in ipairs(DARK_ART) do
        local t = _G[n]
        if t and t.SetVertexColor and t.GetObjectType and t:GetObjectType() == "Texture" and (t.emlDark or false) ~= on then
            t.emlDark = on or nil
            if on then t:SetVertexColor(0.25, 0.25, 0.25) else t:SetVertexColor(1, 1, 1) end
        end
    end
end

function AB:RefreshSkin()
    self:ApplyDarkArt()
    if Skin().bars then
        HideArt()
        self:ForEachButton(SkinButton)
    else
        self:ForEachButton(UnskinButton)
    end
end

-- Single button re-skin hooks (Blizzard resets textures often)
local function HookedUpdate(btn)
    if btn and btn.emlSkinned then AB:UpdateEquipped(btn) end
    -- buttons beyond the "buttons shown" count stay hidden even when Blizzard refreshes them
    if btn and btn.emlHidden then
        if not InCombatLockdown() then btn:Hide() end
        return
    end
    if btn and btn.emlAlways and not InCombatLockdown() and not btn:IsShown() then btn:Show() end
    if btn and btn.emlSkinned and Skin().bars then
        local nt = btn:GetNormalTexture()
        if nt then nt:SetAlpha(0) end
        local icon = _G[btn:GetName() .. "Icon"]
        if icon then icon:SetTexCoord(0.05, 0.95, 0.05, 0.95) end
    end
end
if ActionButton_Update then hooksecurefunc("ActionButton_Update", HookedUpdate) end

-- Misc > "Red action buttons when out of range": the game only colors the key text. (The special bars always do it themselves.)
local function PaintRange(btn)
    if not btn.action then return end
    if ns.db and ns.db.settings.rangeColor and IsActionInRange(btn.action) == 0 then
        btn.emlFar = true
        _G[btn:GetName() .. "Icon"]:SetVertexColor(1, 0.15, 0.15)
    elseif btn.emlFar then
        btn.emlFar = nil
        ActionButton_UpdateUsable(btn)   -- back to the game's color (white, no mana, not usable)
    end
end
hooksecurefunc("ActionButton_UpdateUsable", PaintRange)
do
    local acc, wasOn = 0, false
    CreateFrame("Frame"):SetScript("OnUpdate", function(_, el)
        acc = acc + el
        if acc < 0.2 then return end
        acc = 0
        local on = ns.db and ns.db.settings.rangeColor or false
        if not on and not wasOn then return end   -- (one last pass after it is switched off clears the red)
        wasOn = on
        AB:ForEachButton(function(btn) if btn.action and (btn:IsVisible() or btn.emlFar) then PaintRange(btn) end end)
    end)
end

-- Picking up / dropping a spell makes Blizzard show and then hide every bar grid (it decrements its own counter
-- even for bars that were never "shown"), which hid the empty slots we keep visible. After any of those calls
-- we put the "always show" buttons back.
function AB:EnforceAlways()
    if InCombatLockdown() then return end
    self:ForEachButton(function(b)
        if b.emlAlways and not b.emlHidden then
            if not b:IsShown() then b:Show() end
        end
    end)
end
for _, fn in ipairs({ "ActionButton_HideGrid", "MultiActionBar_HideAllGrids", "MultiActionBar_UpdateGridVisibility",
    "MultiActionBar_UpdateGrid" }) do
    if _G[fn] then hooksecurefunc(fn, function() AB:EnforceAlways() end) end
end
local gridEvents = CreateFrame("Frame")
gridEvents:RegisterEvent("ACTIONBAR_HIDEGRID")
gridEvents:RegisterEvent("ACTIONBAR_SHOWGRID")
gridEvents:SetScript("OnEvent", function() AB:EnforceAlways() end)
-- These Blizzard functions only touch their own buttons (they also run on every target change): only those are re-skinned,
-- not every button of every bar
local function RehookPrefix(prefix, n)
    if not ns.db or not Skin().bars then return end
    for i = 1, n do
        local b = _G[prefix .. i]
        if b and b.emlSkinned then HookedUpdate(b) end
    end
end
if PetActionBar_Update then hooksecurefunc("PetActionBar_Update", function() RehookPrefix("PetActionButton", 10) end) end
if ShapeshiftBar_Update then hooksecurefunc("ShapeshiftBar_Update", function() RehookPrefix("ShapeshiftButton", 10) end) end
if ShapeshiftBar_UpdateState then hooksecurefunc("ShapeshiftBar_UpdateState", function() RehookPrefix("ShapeshiftButton", 10) end) end
if ActionButton_UpdateHotkeys then
    hooksecurefunc("ActionButton_UpdateHotkeys", function(btn)
        if btn and btn.emlSkinned and Skin().bars then
            local hk = _G[btn:GetName() .. "HotKey"]
            if hk then hk:SetAlpha(Skin().hideHotkey and 0 or 1) end
        end
        -- shorter text for the mouse keys (every bar, skinned or not)
        local hk2 = btn and btn.GetName and _G[btn:GetName() .. "HotKey"]
        if hk2 then
            local t = hk2:GetText()
            local short = ShortKeyText(t)
            if short ~= t then hk2:SetText(short) end
        end
    end)
end

--------------------------------------------------------------------------
-- Grid layout (orientation / rows / padding) for the multi bars
--------------------------------------------------------------------------
-- "Always show action bar": empty slots stay visible. Blizzard's own grid counter AND the "showgrid"
-- attribute are set (versions differ), the button is shown and refreshed.
local function SetAlways(b, on)
    b.emlAlways = on or nil
    if b.barId then
        if on and not InCombatLockdown() then b:Show() end
        -- (the special bars draw their own empty slot: refresh it now)
        if AB.CustomRefresh then AB:CustomRefresh() end
        return
    end
    pcall(function() b:SetAttribute("showgrid", on and 1 or 0) end)
    if on then
        if ActionButton_ShowGrid then pcall(ActionButton_ShowGrid, b) end
        if not InCombatLockdown() then b:Show() end
    else
        if ActionButton_HideGrid then pcall(ActionButton_HideGrid, b) end
    end
end

-- The buttons of our extra bars run Blizzard's button code, which shows / hides them on a form or slot change: blocked in combat,
-- because the frames are ours. With these two attributes that code leaves their visibility alone until the fight ends.
do
    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_REGEN_DISABLED")
    f:RegisterEvent("PLAYER_REGEN_ENABLED")
    f:SetScript("OnEvent", function(_, event)
        local fight = event == "PLAYER_REGEN_DISABLED"
        for _, info in ipairs(AB.EXTRA) do
            for i = 1, 12 do
                local b = _G["EMLActionBar" .. info.id .. "Button" .. i]
                if b then
                    b:SetAttribute("statehidden", fight or b.emlHidden or false)
                    b:SetAttribute("showgrid", (fight or b.emlAlways) and 1 or 0)
                    if not fight then ActionButton_Update(b) end
                end
            end
        end
    end)
end

-- The pet bar frame is protected and Blizzard moves it (mounting, entering combat) at moments when an addon cannot put it back.
-- Its buttons are therefore anchored to a frame of ours that always sits where the user placed the bar: whatever Blizzard does to
-- the bar frame, the buttons stay in place (they are only moved out of combat, like the rest of the layout).
local petAnchor
function AB:PetAnchor(entry)
    if entry.key ~= "petbar" or not ns.db or entry.corner == "TOPRIGHT" then return nil end
    local d = ns:FD("petbar")
    if not (d and d.x) then return nil end
    if not petAnchor then
        petAnchor = CreateFrame("Frame", "EMLPetAnchor", UIParent)
        petAnchor:SetSize(1, 1)
    end
    if not InCombatLockdown() then
        petAnchor:ClearAllPoints()
        petAnchor:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", d.x, d.y)
    end
    return petAnchor
end

-- the stance bar only has buttons for the forms the character has: after the layout (which shows buttons again) the extra
-- ones are hidden again, unless "always show" keeps the empty slots
local function SyncStance(g, always)
    if always or g.prefix ~= "ShapeshiftButton" or InCombatLockdown() then return end
    for i = GetNumShapeshiftForms() + 1, g.n do _G[g.prefix .. i]:Hide() end
end

function AB:LayoutGrid(entry)
    local g = entry.grid
    if not g then return end
    local bar = entry:Frame()
    local first = _G[g.prefix .. "1"]
    if not bar or not first then return end
    if InCombatLockdown() then ns.pending = true return end
    local anchor = self:PetAnchor(entry) or bar
    if not g.default then
        g.default = {}
        for i = 1, g.n do
            local b = _G[g.prefix .. i]
            local pts = {}
            for p = 1, b:GetNumPoints() do pts[p] = { b:GetPoint(p) } end
            g.default[i] = pts
        end
        g.defW, g.defH = bar:GetWidth(), bar:GetHeight()
    end
    -- Retail spacing is applied whenever the retail style is on, even without custom options
    if not ns:HasOpts(entry) and not Skin().bars then
        for i = 1, g.n do
            local b = _G[g.prefix .. i]
            if b.emlHidden then b.emlHidden = nil; b:SetAttribute("statehidden", false); b:Show() end
            b:ClearAllPoints()
            for _, p in ipairs(g.default[i]) do b:SetPoint(p[1], (p[2] == bar) and anchor or p[2], p[3], p[4], p[5]) end
        end
        if not g.chain then bar:SetSize(g.defW, g.defH) end
        SyncStance(g, ns:GetOpt(entry, "alwaysShow") or AB.kbAll)
        return
    end
    local orient = ns:GetOpt(entry, "orient") or "H"
    local rows = ns:GetOpt(entry, "rows") or 1
    local invert = ns:GetOpt(entry, "invert")
    local pad = ns:GetOpt(entry, "padding")   -- (6 with Blizzard's own art unless a spacing was chosen)
    local count = math.max(1, math.min(g.n, ns:GetOpt(entry, "count") or g.n))
    -- how many buttons are shown: the rest are hidden (and kept hidden by HookedUpdate)
    for i = 1, g.n do
        local b = _G[g.prefix .. i]
        if i > count then
            b.emlHidden = true
            b:SetAttribute("statehidden", true)
            b:Hide()
        elseif b.emlHidden then
            b.emlHidden = nil
            b:SetAttribute("statehidden", false)
            b:Show()
        end
    end
    -- "Always show action bar": keep empty slots visible (Blizzard's grid counter, one step per button)
    local always = ns:GetOpt(entry, "alwaysShow") or AB.kbAll
    -- an optional Blizzard bar that is switched off in Interface > Action Bars is never shown at all:
    -- "always show" has to switch it on first
    if always and entry.blizzToggle and ns.barsKnown and not ns:GetBlizzBar(entry.blizzToggle) then
        ns:SetBlizzBar(entry.blizzToggle, true)
        if not AB.kbAll then ns.Print(string.format(L["%s enabled in Interface > Action Bars."], entry.label)) end
    end
    for i = 1, count do
        local b = _G[g.prefix .. i]
        if b then
            if always and not b.emlAlways then
                SetAlways(b, true)
            elseif not always and b.emlAlways then
                SetAlways(b, false)
            end
        end
    end
    SyncStance(g, always)
    if g.chain then
        -- first button keeps Blizzard's anchor, the rest follow it with the chosen padding
        local prefixes = { g.prefix }
        if g.prefix == "ActionButton" then prefixes[2] = "BonusActionButton" end
        for _, pf in ipairs(prefixes) do
            for i = 2, count do
                local b, prev = _G[pf .. i], _G[pf .. (i - 1)]
                if b and prev then
                    b:ClearAllPoints()
                    b:SetPoint("LEFT", prev, "RIGHT", pad, 0)
                end
            end
        end
        return
    end
    -- the real size of the buttons (the pet / stance buttons are smaller than the action buttons)
    local w = SkinSize(first:GetName(), first:GetWidth())   -- (the buttons may not have been resized yet: the bar must not come out smaller)
    local h = w
    local n = count
    local lines = max(1, rows)
    local per = ceil(n / lines)
    local cols, rws
    if orient == "H" then cols, rws = per, lines else cols, rws = lines, per end
    for i = 1, n do
        local b = _G[g.prefix .. i]
        local col, row
        if orient == "H" then
            col, row = (i - 1) % per, floor((i - 1) / per)
            if invert then row = lines - 1 - row end   -- fill from the bottom row up
        else
            col, row = floor((i - 1) / per), (i - 1) % per
            if invert then col = lines - 1 - col end   -- fill from the right column to the left
        end
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", anchor, "TOPLEFT", col * (w + pad), -row * (h + pad))
    end
    bar:SetSize(cols * w + (cols - 1) * pad, rws * h + (rws - 1) * pad)
end

-- Retail style paging: the page number with the two arrows over / under it, at the left of the main bar.
-- (The buttons and the number are not protected frames: they can be moved in combat too)
local pageOrig
function AB:PagingStyle(on)
    local up, down, num = ActionBarUpButton, ActionBarDownButton, MainMenuBarPageNumber
    local first = ActionButton1
    if not (up and down and num and first) then return end
    if not pageOrig then
        local function Pts(o)
            local t = {}
            for i = 1, o:GetNumPoints() do t[i] = { o:GetPoint(i) } end
            return t
        end
        local font, size, flags = num:GetFont()
        local function Tex(btn)
            local function T(g) local t = g and btn[g](btn); return t and t:GetTexture() end
            return { n = T("GetNormalTexture"), p = T("GetPushedTexture"), h = T("GetHighlightTexture"), d = T("GetDisabledTexture") }
        end
        pageOrig = { up = Pts(up), down = Pts(down), num = Pts(num), font = { font, size, flags },
            tup = Tex(up), tdown = Tex(down),
            ws = { up:GetWidth(), up:GetHeight() }, wd = { down:GetWidth(), down:GetHeight() } }
    end
    local function Restore(o, pts)
        o:ClearAllPoints()
        for _, p in ipairs(pts) do o:SetPoint(p[1], p[2], p[3], p[4], p[5]) end
    end
    -- retail art: the gold arrows alone (no round button behind)
    local function Skin(btn, name, o)
        if on then
            btn:SetNormalTexture(MEDIA .. "Page" .. name)
            btn:SetPushedTexture(MEDIA .. "Page" .. name .. "Pushed")
            btn:SetDisabledTexture(MEDIA .. "Page" .. name .. "Off")
            btn:SetHighlightTexture(MEDIA .. "Page" .. name .. "Hi", "ADD")
        else
            if o.n then btn:SetNormalTexture(o.n) end
            if o.p then btn:SetPushedTexture(o.p) end
            if o.d then btn:SetDisabledTexture(o.d) end
            if o.h then btn:SetHighlightTexture(o.h, "ADD") end
        end
    end
    if on then
        Skin(up, "Up", pageOrig.tup); Skin(down, "Down", pageOrig.tdown)
        num:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
        num:ClearAllPoints(); num:SetPoint("CENTER", first, "LEFT", -13, 0)
        up:SetSize(14, 14); down:SetSize(14, 14)
        up:ClearAllPoints(); up:SetPoint("BOTTOM", num, "TOP", 0, -1)
        down:ClearAllPoints(); down:SetPoint("TOP", num, "BOTTOM", 0, 1)
        pageOrig.on = true
    elseif pageOrig.on then
        pageOrig.on = nil
        Skin(up, "Up", pageOrig.tup); Skin(down, "Down", pageOrig.tdown)
        num:SetFont(unpack(pageOrig.font))
        up:SetSize(unpack(pageOrig.ws)); down:SetSize(unpack(pageOrig.wd))
        Restore(num, pageOrig.num); Restore(up, pageOrig.up); Restore(down, pageOrig.down)
    end
end

-- Main bar extras: page up/down buttons + page number, and the bar art / thin line
function AB:Extras()
    local e = ns.entryByKey.mainbar
    if not e or not ns.db then return end
    local hidePaging = not ns:GetOpt(e, "paging")   -- off: the next / previous page arrows and the page number are removed
    local hideArt = ns:GetOpt(e, "hideArt")
    local a = hidePaging and 0 or 1
    for _, name in ipairs({ "ActionBarUpButton", "ActionBarDownButton", "MainMenuBarPageNumber" }) do
        local o = _G[name]
        if o then
            o:SetAlpha(a)
            if o.EnableMouse and not InCombatLockdown() then o:EnableMouse(not hidePaging) end
        end
    end
    self:PagingStyle(not hidePaging and ns:GetOpt(e, "pagingRetail"))
    self:ArtAlpha()
end

-- the bar art options (line, background, gryphons): only SetAlpha, so it can run any time, also in combat. Blizzard puts the art
-- back on every form / stealth change and after a /reload in a form, and this has to run then whatever the skin is.
function AB:ArtAlpha()
    local e = ns.entryByKey.mainbar
    if not e or not ns.db then return end
    local hideArt = ns:GetOpt(e, "hideArt")
    local aa = hideArt and 0 or 1
    if MainMenuBarMaxLevelBar then MainMenuBarMaxLevelBar:SetAlpha(aa) end
    for i = 0, 3 do
        local t = _G["MainMenuMaxLevelBar" .. i]
        if t then t:SetAlpha(aa) end
        t = _G["MainMenuXPBarTexture" .. i]
        if t then t:SetAlpha(aa) end
    end
    if MainMenuBarTextureExtender then MainMenuBarTextureExtender:SetAlpha(aa) end
    -- Blizzard's bar background: the dark panel behind the buttons and the empty panel and slots after the last one
    local ra = ns:GetOpt(e, "hideRightArt") and 0 or 1
    for i = 0, 3 do
        local t = _G["MainMenuBarTexture" .. i]
        if t then t:SetAlpha(ra) end
    end
    -- the gryphons at both ends of the bar (with the retail style they are hidden anyway)
    local ga = ns:GetOpt(e, "hideGryphons") and 0 or 1
    for _, name in ipairs({ "MainMenuBarLeftEndCap", "MainMenuBarRightEndCap" }) do
        local o = _G[name]
        if o then o:SetAlpha(ga) end
    end
end

-- Bags: hide the backpack + bag slots and/or the keyring
function AB:BagExtras()
    local e = ns.entryByKey.bags
    if not e or not ns.db then return end
    local function set(obj, hide)
        if not obj then return end
        obj:SetAlpha(hide and 0 or (e.cur or 1))
        if obj.EnableMouse then obj:EnableMouse(not hide) end
    end
    local hideBags, hideKey = ns:GetOpt(e, "hideBags"), ns:GetOpt(e, "hideKey")
    -- the backpack is the element's own frame: keep its opacity/fade value unless hidden
    if MainMenuBarBackpackButton then
        MainMenuBarBackpackButton:SetAlpha(hideBags and 0 or (e.cur or 1))
        MainMenuBarBackpackButton:EnableMouse(not hideBags)
    end
    for i = 0, 3 do set(_G["CharacterBag" .. i .. "Slot"], hideBags) end
    set(KeyRingButton, hideKey)
end

function AB:Apply()
    if not ns.db then return end
    if self.CustomRefresh then self:CustomRefresh() end
    if ns.entryByKey.totem then ns:ApplyEntry(ns.entryByKey.totem) end
    self:BagExtras()
    self:SyncBonus()
    self:RefreshExtraHotkeys()
    self:Extras()
    self:RefreshSkin()
    pcall(HideBonusArt)
    self:HidePossessArt()
    self:PossessPetBar()
    for _, e in ipairs(ns.entries) do
        if e.grid then self:LayoutGrid(e) end
    end
end

-- In a form with its own page (cat, bear, moonkin, stealth...) Blizzard shows the bonus bar OVER the main bar and the
-- main buttons keep drawing page 1 underneath. Without the stock art the empty bonus slots let them show through, so the
-- main bar looked duplicated: hide the main buttons while the bonus bar is up.
function AB:SyncBonus()
    local swapped = BonusActionBarFrame and BonusActionBarFrame:IsShown() and (GetBonusBarOffset() or 0) > 0
    for i = 1, 12 do
        local b = _G["ActionButton" .. i]
        if b then
            if swapped then
                b:SetAlpha(0); b.emlSwapped = true
            elseif b.emlSwapped then
                b:SetAlpha(1); b.emlSwapped = nil
            end
        end
    end
end
for _, fn in ipairs({ "ShowBonusActionBar", "HideBonusActionBar", "MainMenuBar_UpdateArt" }) do
    if _G[fn] then hooksecurefunc(fn, function() AB:SyncBonus() end) end
end
do
    local bf = CreateFrame("Frame")
    for _, ev in ipairs({ "UPDATE_BONUS_ACTIONBAR", "PLAYER_ENTERING_WORLD", "UNIT_ENTERED_VEHICLE", "UNIT_EXITED_VEHICLE" }) do
        bf:RegisterEvent(ev)
    end
    bf:SetScript("OnEvent", function()
        -- after a /reload or a zone change in stealth Blizzard puts the art back some moments later: hide it a few times
        for _, t in ipairs({ 0.1, 1, 3 }) do
            ns:After(t, function()
                AB:SyncBonus()
                if ns.db and ns:Layout().skin.bars then pcall(HideArt) end
                pcall(HideBonusArt)
                pcall(AB.ArtAlpha, AB)
            end)
        end
    end)
    if BonusActionBarFrame and BonusActionBarFrame.HookScript then
        BonusActionBarFrame:HookScript("OnShow", function()
            if ns.db and ns:Layout().skin.bars then pcall(HideArt) end
            pcall(HideBonusArt)
            pcall(AB.ArtAlpha, AB)
        end)
    end
end

-- Blizzard shows / hides the stealth and form bar (and its art) with these: skin it again each time
for _, fn in ipairs({ "ShowBonusActionBar", "HideBonusActionBar", "MainMenuBar_UpdateArt" }) do
    if _G[fn] then
        hooksecurefunc(fn, function()
            -- the stock art only needs Hide / SetAlpha, which are allowed in combat (stealth / shadow dance bring it back)
            if ns.db and ns:Layout().skin.bars then pcall(HideArt) end
            pcall(HideBonusArt)
            pcall(AB.ArtAlpha, AB)
            if InCombatLockdown() then ns.pending = true return end   -- vehicle / form changes in combat: do it afterwards
            if ns.db and ns:Layout().skin.bars then pcall(function() AB:RefreshSkin(); AB:Apply() end) end
        end)
    end
end

-- equipment changes: refresh every outline
function AB:RefreshEquipped()
    self:ForEachButton(function(b) AB:UpdateEquipped(b) end)
    if self.CustomRefresh then self:CustomRefresh() end
end
local eqf = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_EQUIPMENT_CHANGED", "UNIT_INVENTORY_CHANGED", "ACTIONBAR_SLOT_CHANGED", "PLAYER_ENTERING_WORLD", "UPDATE_MACROS" }) do
    eqf:RegisterEvent(e)
end
local eqPending
eqf:SetScript("OnEvent", function(_, event, unit)
    if event == "UNIT_INVENTORY_CHANGED" and unit ~= "player" then return end
    for k in pairs(AB.bodyCache) do AB.bodyCache[k] = nil end
    for k in pairs(AB.macroCache) do AB.macroCache[k] = nil end   -- something changed: work the macros out again
    AB.equipIndex = nil
    -- one refresh for a whole burst of events (a shapeshift fires one per slot)
    if ns.db and not eqPending then
        eqPending = true
        ns:After(0.2, function() eqPending = nil; AB:RefreshEquipped() end)
    end
end)

-- Keep the page arrows / page number hidden: Blizzard re-shows or re-fades them (vehicle, stealth/form changes, login...)
do
    local busy
    local function Guard(o)
        if busy or not ns.db then return end
        local e = ns.entryByKey and ns.entryByKey.mainbar
        if e and not ns:GetOpt(e, "paging") and o:GetAlpha() > 0 then
            busy = true; o:SetAlpha(0); busy = nil
        end
    end
    local function HookAll()
        for _, name in ipairs({ "ActionBarUpButton", "ActionBarDownButton", "MainMenuBarPageNumber" }) do
            local o = _G[name]
            if o and not o.emlPageHook then
                o.emlPageHook = true
                hooksecurefunc(o, "SetAlpha", Guard)
                hooksecurefunc(o, "Show", Guard)
                if o.HookScript then o:HookScript("OnShow", Guard) end
            end
        end
    end
    HookAll()
    local pf = CreateFrame("Frame")
    for _, ev in ipairs({ "PLAYER_ENTERING_WORLD", "UPDATE_BONUS_ACTIONBAR", "UNIT_ENTERED_VEHICLE", "UNIT_EXITED_VEHICLE", "PLAYER_REGEN_ENABLED" }) do pf:RegisterEvent(ev) end
    pf:SetScript("OnEvent", function()
        if ns.db then ns:After(0.2, function() HookAll(); AB:Extras() end) end
    end)
end

-- the pet buttons follow the saved position every time the bar is placed (drag, reset, profile change, Blizzard moved it)
for _, fn in ipairs({ "ApplyEntry", "PlaceTopLeft" }) do   -- (PlaceTopLeft: every step of a drag in the edit mode)
    hooksecurefunc(ns, fn, function(_, e)
        if e and e.key == "petbar" and not InCombatLockdown() then AB:LayoutGrid(e) end
    end)
end

-- Vehicle abilities (Abomination, Mimiron...): the stock vehicle buttons sit in a frame anchored to the vehicle art, which is
-- centred on the screen and ignores where the main bar is. Put that frame on the first main bar button, at the main bar's
-- button size. In combat the frame cannot be moved (it holds protected buttons): it is done when the combat ends.
do
    local pending
    local function VehicleButtons()
        local f, a = VehicleMenuBarActionButtonFrame, ActionButton1
        if not (f and a and a:GetLeft() and ns.db) then return end
        if InCombatLockdown() and f:IsProtected() then pending = true return end
        pending = nil
        local pe, ve = a:GetEffectiveScale(), (VehicleMenuBar and VehicleMenuBar:GetEffectiveScale()) or 1
        local btn = VehicleMenuBarActionButton1
        local w = (btn and btn:GetWidth() or 60)
        if w <= 0 then w = 60 end
        pcall(function()
            f:SetScale(math.max(0.2, (a:GetWidth() * pe) / (w * ve)))
            f:ClearAllPoints()
            -- (the scale of the frame changes the unit of the anchor: positioned after it, the offset is 0)
            f:SetPoint("BOTTOMLEFT", a, "BOTTOMLEFT", 0, 0)
        end)
    end
    AB.VehicleButtons = VehicleButtons
    if VehicleMenuBar_SetSkin then hooksecurefunc("VehicleMenuBar_SetSkin", VehicleButtons) end
    local vf = CreateFrame("Frame")
    for _, ev in ipairs({ "UNIT_ENTERED_VEHICLE", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD" }) do vf:RegisterEvent(ev) end
    vf:SetScript("OnEvent", function(_, event, unit)
        if event == "UNIT_ENTERED_VEHICLE" and unit ~= "player" then return end
        if event == "PLAYER_REGEN_ENABLED" and not pending then return end
        VehicleButtons()
        if event == "UNIT_ENTERED_VEHICLE" then ns:After(0.3, VehicleButtons); ns:After(1.5, VehicleButtons) end
    end)
end

-- The totem bar: Blizzard slides it with SetPoint("BOTTOMLEFT", <its parent>, "TOPLEFT", ...) on every show / hide, and the parent is
-- the main bar. In combat (totems called, bars shown or hidden) that moves it and our position cannot be restored (protected).
-- So after it has a saved position it hangs from its own unprotected frame: whatever Blizzard anchors, it anchors to that frame,
-- which is put (out of combat) where the saved position needs it. It also no longer disappears with the main bar.
do
    local anchor
    function AB:TotemPlace()
        local e = ns.entryByKey and ns.entryByKey.totem
        local f = e and e:Frame()
        if not (f and ns.db) or InCombatLockdown() then return end
        local d = ns:FD("totem")
        if not (d and d.x) then
            if anchor and f:GetParent() == anchor and MainMenuBar then f:SetParent(MainMenuBar) end
            if f.emlUP then f.emlUP = nil; f:SetUserPlaced(false) end
            return
        end
        -- Blizzard's secure frame manager (pet bar shown / hidden, bars toggled...) re-anchors the totem bar to the main bar, in
        -- combat too, but it skips frames that are "user placed"
        if not f:IsUserPlaced() then
            f:SetMovable(true)
            f:SetUserPlaced(true)
            f.emlUP = true
        end
        if not anchor then
            anchor = CreateFrame("Frame", "EMLTotemAnchor", UIParent)
            anchor:SetSize(1, 1)
        end
        local ue = UIParent:GetEffectiveScale()
        -- the bar used to inherit the scale of the main bar: keep it
        anchor:SetScale(math.max(0.1, (MainMenuBar and MainMenuBar:GetEffectiveScale() or ue) / ue))
        if f:GetParent() ~= anchor then f:SetParent(anchor) end
        local aEff = anchor:GetEffectiveScale()
        local fEff = aEff * f:GetScale()
        local xp, yp = MULTICASTACTIONBAR_XPOS or 30, MULTICASTACTIONBAR_YPOS or 0
        local left = d.x * ue - xp * fEff
        local top = d.y * ue - (f:GetHeight() or 38) * fEff - yp * fEff
        anchor:ClearAllPoints()
        anchor:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left / aEff, top / aEff)
        f:ClearAllPoints()
        f:SetPoint("BOTTOMLEFT", anchor, "TOPLEFT", xp, yp)
    end
    for _, fn in ipairs({ "ApplyEntry", "PlaceTopLeft" }) do
        hooksecurefunc(ns, fn, function(_, e)
            if e and (e.key == "totem" or e.key == "mainbar") then AB:TotemPlace() end
        end)
    end
    local tf = CreateFrame("Frame")
    for _, ev in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "UPDATE_MULTI_CAST_ACTIONBAR" }) do tf:RegisterEvent(ev) end
    tf:SetScript("OnEvent", function()
        if ns.db then ns:After(0.2, function() AB:TotemPlace() end) end
    end)
end
