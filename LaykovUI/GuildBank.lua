local ADDON, ns = ...
local L = ns.L

-- Guild bank in our bag style (option in Misc > Bags). Blizzard's guild bank frame stays "open" for the server but is made invisible
-- (alpha 0, tiny scale: never hidden, hiding it would close the bank); this window does the work with the same API calls.
local GB = {}
ns.GuildBank = GB
ns:RegisterModule(GB)

local WHITE = "Interface\\Buttons\\WHITE8X8"
local SLOT, GAP, PAD, HEAD, FOOT = 37, 4, 12, 62, 84
local NSLOTS, PER_COLUMN = 98, 14
local MAXTABS = MAX_GUILDBANK_TABS or 6
local BACKDROP = { bgFile = WHITE, edgeFile = WHITE, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } }

local frame = CreateFrame("Frame", "EMLGuildBankFrame", UIParent)
frame:SetSize(300, 300)
frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 120, -140)
frame:SetFrameStrata("HIGH")
frame:SetMovable(true)
frame:SetClampedToScreen(true)
frame:EnableMouse(true)
frame:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 2, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
frame:SetBackdropColor(0.05, 0.04, 0.032, 0.95)
frame:SetBackdropBorderColor(0.5, 0.42, 0.24, 1)
frame:Hide()
GB.frame = frame
tinsert(UISpecialFrames, "EMLGuildBankFrame")

local function Money(c)
    c = c or 0
    if GetCoinTextureString then return GetCoinTextureString(c) end
    return string.format("%dg %ds %dc", math.floor(c / 10000), math.floor(c % 10000 / 100), c % 100)
end

----------------------------------------------------------------------
-- header
----------------------------------------------------------------------
local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOPLEFT", 14, -12)

local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", 2, 2)

frame:RegisterForDrag("LeftButton")
frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    if ns.db then
        local l, t = self:GetLeft(), self:GetTop()
        ns.db.settings.guildBankPos = { l, t }
    end
end)

local search = CreateFrame("EditBox", "EMLGuildBankSearch", frame, "InputBoxTemplate")
search:SetSize(160, 20)
search:SetPoint("TOPRIGHT", -34, -34)
search:SetAutoFocus(false)
search:SetMaxLetters(40)
local searchHint = search:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
searchHint:SetPoint("LEFT", 6, 0)
searchHint:SetText(L["Search items..."])

----------------------------------------------------------------------
-- slots
----------------------------------------------------------------------
local buttons = {}
local pos = {}          -- slot -> { col, row } (the layout of Blizzard's own frame)
local nCols, nRows = PER_COLUMN, NSLOTS / PER_COLUMN
local posFromBlizzard

local function Tab() return GetCurrentGuildBankTab and GetCurrentGuildBankTab() or 1 end

local function SetSlot(b)
    local tab = Tab()
    local tex, count, locked = GetGuildBankItemInfo(tab, b.slot)
    local link = GetGuildBankItemLink(tab, b.slot)
    b.link = link
    if tex then
        b.icon:SetTexture(tex)
        b.icon:Show()
        b.count:SetText((count and count > 1) and count or "")
        b.icon:SetDesaturated(locked and true or false)
        local r, g, bl = 0.25, 0.25, 0.25
        if link then
            local _, _, q = GetItemInfo(link)
            if q and q > 1 and GetItemQualityColor then r, g, bl = GetItemQualityColor(q) end
        end
        b:SetBackdropBorderColor(r, g, bl, 1)
    else
        b.icon:Hide()
        b.count:SetText("")
        b:SetBackdropBorderColor(0.25, 0.25, 0.25, 1)
    end
    -- search: the items that do not match fade
    local q = search:GetText()
    if q and q ~= "" and tex then
        local name = link and GetItemInfo(link)
        if name and name:lower():find(q:lower(), 1, true) then b:SetAlpha(1) else b:SetAlpha(0.25) end
    else
        b:SetAlpha(1)
    end
end

local function MakeButton(i)
    local b = CreateFrame("Button", "EMLGuildBankSlot" .. i, frame)
    b:SetSize(SLOT, SLOT)
    b.slot = i
    b:SetBackdrop(BACKDROP)
    b:SetBackdropColor(0.02, 0.02, 0.02, 0.9)
    b:SetBackdropBorderColor(0.25, 0.25, 0.25, 1)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetPoint("TOPLEFT", 2, -2)
    b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b.count = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    b.count:SetPoint("BOTTOMRIGHT", -2, 2)
    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnClick", function(self, button)
        local tab = Tab()
        if IsModifiedClick("SPLITSTACK") and self.link then
            local _, count = GetGuildBankItemInfo(tab, self.slot)
            if not CursorHasItem() and count and count > 1 and OpenStackSplitFrame then
                self.SplitStack = function(btn, split) SplitGuildBankItem(tab, btn.slot, split) end
                OpenStackSplitFrame(count, self, "BOTTOMLEFT", "TOPLEFT")
            end
            return
        end
        if IsModifiedClick() and self.link then
            if HandleModifiedItemClick(self.link) then return end
        end
        if button == "RightButton" then
            AutoStoreGuildBankItem(tab, self.slot)
        else
            PickupGuildBankItem(tab, self.slot)
        end
    end)
    b:SetScript("OnDragStart", function(self) PickupGuildBankItem(Tab(), self.slot) end)
    b:SetScript("OnReceiveDrag", function(self) PickupGuildBankItem(Tab(), self.slot) end)
    b:SetScript("OnEnter", function(self)
        if not self.link then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetGuildBankItem(Tab(), self.slot)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end
for i = 1, NSLOTS do buttons[i] = MakeButton(i) end

-- the columns / rows of Blizzard's own buttons give the order of the slots (read while that frame is still at full size)
local function ReadBlizzardLayout()
    if posFromBlizzard then return end
    if not GuildBankFrame or GuildBankFrame:GetScale() < 0.5 then return end
    local lefts, tops, info = {}, {}, {}
    for i = 1, NSLOTS do
        local c = math.ceil(i / PER_COLUMN)
        local idx = i - (c - 1) * PER_COLUMN
        local bb = _G["GuildBankColumn" .. c .. "Button" .. idx]
        local l, t = bb and bb:GetLeft(), bb and bb:GetTop()
        if not (l and t) then return end
        l, t = math.floor(l + 0.5), math.floor(t + 0.5)
        info[i] = { l, t }
        lefts[l] = true; tops[t] = true
    end
    local ls, ts = {}, {}
    for l in pairs(lefts) do ls[#ls + 1] = l end
    for t in pairs(tops) do ts[#ts + 1] = t end
    table.sort(ls); table.sort(ts, function(a, b) return a > b end)
    if #ls < 2 or #ts < 2 then return end
    local ci, ri = {}, {}
    for k, l in ipairs(ls) do ci[l] = k end
    for k, t in ipairs(ts) do ri[t] = k end
    for i = 1, NSLOTS do pos[i] = { ci[info[i][1]], ri[info[i][2]] } end
    nCols, nRows = #ls, #ts
    posFromBlizzard = true
end

local function Layout()
    for i = 1, NSLOTS do
        local p = pos[i]
        local col, row
        if p then col, row = p[1] - 1, p[2] - 1
        else col, row = (i - 1) % PER_COLUMN, math.floor((i - 1) / PER_COLUMN) end
        buttons[i]:ClearAllPoints()
        buttons[i]:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD + col * (SLOT + GAP), -HEAD - row * (SLOT + GAP))
    end
    frame:SetSize(PAD * 2 + nCols * (SLOT + GAP) - GAP, HEAD + nRows * (SLOT + GAP) - GAP + FOOT)
end

----------------------------------------------------------------------
-- tabs (to the right of the window)
----------------------------------------------------------------------
local tabBtns = {}
local function MakeTab(i)
    local t = CreateFrame("Button", "EMLGuildBankTab" .. i, frame)
    t:SetSize(34, 34)
    t:SetBackdrop(BACKDROP)
    t:SetBackdropColor(0.05, 0.04, 0.032, 0.95)
    t:SetBackdropBorderColor(0.5, 0.42, 0.24, 1)
    t.icon = t:CreateTexture(nil, "ARTWORK")
    t.icon:SetPoint("TOPLEFT", 3, -3)
    t.icon:SetPoint("BOTTOMRIGHT", -3, 3)
    t.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    t:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    t.tab = i
    t:SetScript("OnClick", function(self)
        if not self.viewable then return end
        GB:ShowLog(nil)
        SetCurrentGuildBankTab(self.tab)
        QueryGuildBankTab(self.tab)
        GB:Update()
    end)
    t:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.tname or "", 1, 1, 1)
        if self.remaining then
            local r = self.remaining
            GameTooltip:AddLine(r < 0 and L["Unlimited withdrawals"] or string.format(L["Withdrawals left today: %d"], r), 0.7, 0.7, 0.7)
        end
        GameTooltip:Show()
    end)
    t:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return t
end
for i = 1, MAXTABS do
    tabBtns[i] = MakeTab(i)
    tabBtns[i]:SetPoint("TOPLEFT", frame, "TOPRIGHT", 4, -8 - (i - 1) * 38)
end

local buy = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
buy:SetSize(34, 22)
buy:SetText("+")
buy:SetScript("OnClick", function() if StaticPopup_Show then StaticPopup_Show("CONFIRM_BUY_GUILDBANK_TAB") end end)
buy:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(L["Buy a new tab"])
    if GetGuildBankTabCost then GameTooltip:AddLine(Money(GetGuildBankTabCost()), 1, 1, 1) end
    GameTooltip:Show()
end)
buy:SetScript("OnLeave", function() GameTooltip:Hide() end)

----------------------------------------------------------------------
-- footer: money, buttons, logs
----------------------------------------------------------------------
local moneyText = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
local limitText = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")

local function Button(text, w, fn)
    local b = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    b:SetSize(w, 22)
    b:SetText(text)
    b:SetScript("OnClick", fn)
    return b
end
local bDeposit = Button(L["Deposit"], 80, function() StaticPopup_Show("GUILDBANK_DEPOSIT") end)
local bWithdraw = Button(L["Withdraw"], 80, function() StaticPopup_Show("GUILDBANK_WITHDRAW") end)
local bLog = Button(L["Log"], 60, function() GB:ShowLog(GB.logKind == "items" and nil or "items") end)
local bMoney = Button(L["Money Log"], 80, function() GB:ShowLog(GB.logKind == "money" and nil or "money") end)
local bInfo = Button(L["Info"], 60, function() GB:ShowLog(GB.logKind == "info" and nil or "info") end)

local logFrame = CreateFrame("Frame", nil, frame)
logFrame:SetBackdrop(BACKDROP)
logFrame:SetBackdropColor(0.03, 0.03, 0.03, 0.98)
logFrame:SetBackdropBorderColor(0.3, 0.25, 0.15, 1)
logFrame:SetFrameLevel(frame:GetFrameLevel() + 20)
logFrame:EnableMouse(true)
logFrame:Hide()
local logText = CreateFrame("ScrollingMessageFrame", nil, logFrame)
logText:SetPoint("TOPLEFT", 8, -8)
logText:SetPoint("BOTTOMRIGHT", -8, 8)
logText:SetFontObject(GameFontHighlightSmall)
logText:SetJustifyH("LEFT")
logText:SetMaxLines(400)
logText:SetFading(false)
logText:EnableMouseWheel(true)
logText:SetScript("OnMouseWheel", function(self, d)
    if d > 0 then if IsShiftKeyDown() then self:ScrollToTop() else self:ScrollUp() end
    else if IsShiftKeyDown() then self:ScrollToBottom() else self:ScrollDown() end end
end)

local function When(y, m, d, h)
    if RecentTimeDate then return RecentTimeDate(y, m, d, h) end
    return ""
end

function GB:FillLog()
    local kind = self.logKind
    if not kind then return end
    logText:Clear()
    if kind == "items" then
        local tab = Tab()
        for i = 1, (GetNumGuildBankTransactions(tab) or 0) do
            local tp, name, link, count, t1, t2, y, m, d, h = GetGuildBankTransaction(tab, i)
            name = name or UNKNOWN
            link = link or "?"
            local n = (count and count > 1) and (" x" .. count) or ""
            local line
            if tp == "deposit" then line = string.format(L["%s deposited %s"], name, link .. n)
            elseif tp == "withdraw" then line = string.format(L["%s withdrew %s"], name, link .. n)
            else line = string.format(L["%s moved %s"], name, link .. n) end
            logText:AddMessage(line .. " |cff999999" .. When(y, m, d, h) .. "|r")
        end
    elseif kind == "money" then
        for i = 1, (GetNumGuildBankMoneyTransactions() or 0) do
            local tp, name, amount, y, m, d, h = GetGuildBankMoneyTransaction(i)
            name = name or UNKNOWN
            local what = tp == "deposit" and L["deposited"] or tp == "withdraw" and L["withdrew"]
                or tp == "repair" and L["spent on repairs"] or tp == "withdrawForTab" and L["withdrew for a tab"] or tp or ""
            logText:AddMessage(name .. " " .. what .. " " .. Money(amount) .. " |cff999999" .. When(y, m, d, h) .. "|r")
        end
    elseif kind == "info" then
        local txt = GetGuildBankText and GetGuildBankText(Tab())
        logText:AddMessage(txt and txt ~= "" and txt or L["There is no information for this tab."])
    end
    logText:ScrollToTop()
end

function GB:ShowLog(kind)
    self.logKind = kind
    if not kind then logFrame:Hide() return end
    logFrame:ClearAllPoints()
    logFrame:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -HEAD)
    logFrame:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -PAD, FOOT)
    logFrame:Show()
    if kind == "items" then QueryGuildBankLog(Tab())
    elseif kind == "money" then QueryGuildBankLog(MAXTABS + 1)
    else QueryGuildBankText(Tab()) end
    self:FillLog()
end

search:SetScript("OnTextChanged", function(self)
    if self:GetText() == "" then searchHint:Show() else searchHint:Hide() end
    if frame:IsShown() then GB:Update() end
end)
search:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)

----------------------------------------------------------------------
-- refresh
----------------------------------------------------------------------
function GB:Update()
    if not frame:IsShown() then return end
    local n = GetNumGuildBankTabs() or 0
    local cur = Tab()
    local canBuy = n < MAXTABS and IsGuildLeader and IsGuildLeader()
    for i = 1, MAXTABS do
        local t = tabBtns[i]
        if i <= n then
            local name, icon, viewable, canDeposit, _, remaining = GetGuildBankTabInfo(i)
            t.tname, t.viewable, t.remaining = name, viewable, remaining
            t.icon:SetTexture(icon)
            t.icon:SetDesaturated(not viewable)
            t:SetBackdropBorderColor(i == cur and 1 or 0.5, i == cur and 0.82 or 0.42, i == cur and 0 or 0.24, 1)
            t:Show()
        else
            t:Hide()
        end
    end
    if canBuy then
        buy:ClearAllPoints()
        buy:SetPoint("TOPLEFT", frame, "TOPRIGHT", 4, -8 - n * 38)
        buy:Show()
    else
        buy:Hide()
    end
    local guild = GetGuildInfo("player") or ""
    local tname = n > 0 and select(1, GetGuildBankTabInfo(cur)) or ""
    title:SetText(string.format(L["%s's Guild Bank"], guild) .. (tname and tname ~= "" and ("  |cffffffff" .. tname .. "|r") or ""))
    local _, _, viewable = GetGuildBankTabInfo(cur)
    for i = 1, NSLOTS do
        if viewable then SetSlot(buttons[i]); buttons[i]:Show() else buttons[i]:Hide() end
    end
    moneyText:SetText(L["Guild funds"] .. ": " .. Money(GetGuildBankMoney()))
    local w = GetGuildBankWithdrawMoney and GetGuildBankWithdrawMoney()
    if w then
        limitText:SetText(L["Remaining withdrawals today"] .. ": " .. (w < 0 and L["Unlimited"] or Money(w)))
    else
        limitText:SetText("")
    end
    if self.logKind then self:FillLog() end
end

local function Place()
    moneyText:ClearAllPoints(); moneyText:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", PAD, 50)
    limitText:ClearAllPoints(); limitText:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", PAD, 34)
    bWithdraw:ClearAllPoints(); bWithdraw:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -PAD, 44)
    bDeposit:ClearAllPoints(); bDeposit:SetPoint("RIGHT", bWithdraw, "LEFT", -4, 0)
    bLog:ClearAllPoints(); bLog:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", PAD, 8)
    bMoney:ClearAllPoints(); bMoney:SetPoint("LEFT", bLog, "RIGHT", 4, 0)
    bInfo:ClearAllPoints(); bInfo:SetPoint("LEFT", bMoney, "RIGHT", 4, 0)
end
Place()

----------------------------------------------------------------------
-- Blizzard's frame: kept open but out of sight
----------------------------------------------------------------------
local function Ours() return GB.on and ns.db and ns.db.settings.guildBank end

local function ApplyBlizzard()
    local g = GuildBankFrame
    if not g then return end
    if Ours() then
        ReadBlizzardLayout()
        g:SetAlpha(0); g:SetScale(0.001)
    else
        g:SetAlpha(1); g:SetScale(1)
    end
end

local hooked
local function HookBlizzard()
    if hooked or not GuildBankFrame then return end
    hooked = true
    GuildBankFrame:HookScript("OnShow", function()
        if Ours() and GuildBankFrame:GetScale() > 0.5 then ReadBlizzardLayout() end
        ApplyBlizzard()
        if GB.atBank and Ours() then GB:Open() end
    end)
end

-- errors of this window are shown in the chat (once per kind) instead of failing silently
local shownErr = {}
local function Safe(label, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok and not shownErr[label] then
        shownErr[label] = true
        ns.Print("GuildBank (" .. label .. "): " .. tostring(err))
    end
end

function GB:OpenNow()
    if not Ours() then return end
    HookBlizzard()
    ApplyBlizzard()
    if not frame:IsShown() then
        if ns.db.settings.guildBankPos then
            local p = ns.db.settings.guildBankPos
            frame:ClearAllPoints()
            frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", p[1], p[2])
        end
        Layout()
        frame:Show()
        if ns.Bags then ns.Bags:Open() end
    else
        Layout()
    end
    local cur = Tab()
    QueryGuildBankTab(cur)
    self:Update()
end

function GB:Open() Safe("open", function() GB:OpenNow() end) end

frame:SetScript("OnHide", function()
    GB:ShowLog(nil)
    if StaticPopup_Hide then
        StaticPopup_Hide("GUILDBANK_DEPOSIT"); StaticPopup_Hide("GUILDBANK_WITHDRAW")
    end
    if GB.atBank and Ours() then CloseGuildBankFrame() end
end)

function GB:Apply()
    if not ns.db then return end
    self.on = ns.db.settings.guildBank and true or false
    HookBlizzard()
    ApplyBlizzard()
    if not self.on and frame:IsShown() then self.atBank = false; frame:Hide() end
end

function GB:SetEnabled(on)
    ns.db.settings.guildBank = on and true or false
    ns:Touch()
    self:Apply()
    if self.on and self.atBank then self:Open() end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("GUILDBANKFRAME_OPENED")
ev:RegisterEvent("GUILDBANKFRAME_CLOSED")
ev:RegisterEvent("GUILDBANKBAGSLOTS_CHANGED")
ev:RegisterEvent("GUILDBANK_ITEM_LOCK_CHANGED")
ev:RegisterEvent("GUILDBANK_UPDATE_TABS")
ev:RegisterEvent("GUILDBANK_UPDATE_MONEY")
ev:RegisterEvent("GUILDBANK_UPDATE_WITHDRAWMONEY")
ev:RegisterEvent("GUILDBANK_UPDATE_TEXT")
ev:RegisterEvent("GUILDBANK_TEXT_CHANGED")
ev:RegisterEvent("GUILDBANKLOG_UPDATE")
ev:SetScript("OnEvent", function(_, event)
    if not ns.db then return end
    if event == "GUILDBANKFRAME_OPENED" then
        GB.atBank = true
        GB.on = ns.db.settings.guildBank and true or false
        -- Blizzard's frame is created / shown by its own handler first: a moment later its layout can be read
        if GB.on then ns:After(0.2, function() if GB.atBank then GB:Open() end end) end
        return
    elseif event == "GUILDBANKFRAME_CLOSED" then
        GB.atBank = false
        if frame:IsShown() then frame:Hide() end
        return
    end
    if not GB.atBank or not frame:IsShown() then return end
    if event == "GUILDBANKLOG_UPDATE" or event == "GUILDBANK_UPDATE_TEXT" or event == "GUILDBANK_TEXT_CHANGED" then
        if GB.logKind then GB:FillLog() end
        return
    end
    Safe("update", function() GB:Update() end)
end)

-- Blizzard's guild bank is not even loaded while this window is on (Bagnon does the same): its loader does nothing then.
-- (If it was loaded before the option was switched on, its frame is made invisible instead.)
if GuildBankFrame_LoadUI then
    local origLoad = GuildBankFrame_LoadUI
    GuildBankFrame_LoadUI = function(...)
        if ns.db and ns.db.settings.guildBank and not GuildBankFrame then return end
        return origLoad(...)
    end
end
