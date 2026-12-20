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
    t:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    t:SetScript("OnClick", function(self, button)
        if not self.viewable then return end
        -- the guild leader edits the name and the icon: right-click, or a click on the tab that is already open
        if IsGuildLeader and IsGuildLeader() and (button == "RightButton" or self.tab == Tab()) then
            GB:OpenPopup(self.tab)
            return
        end
        GB:ShowLog(nil)
        GB:StopSort()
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
-- the log is a scrolling text that starts at the top (newest entries first)
local logScroll = CreateFrame("ScrollFrame", nil, logFrame)
logScroll:SetPoint("TOPLEFT", 8, -8)
logScroll:SetPoint("BOTTOMRIGHT", -8, 8)
local logContent = CreateFrame("Frame", nil, logScroll)
logContent:SetSize(100, 100)
logScroll:SetScrollChild(logContent)
local logFS = logContent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
logFS:SetPoint("TOPLEFT", 0, 0)
logFS:SetJustifyH("LEFT")
logFS:SetJustifyV("TOP")
logScroll:EnableMouseWheel(true)
logScroll:SetScript("OnMouseWheel", function(self, d)
    local max = math.max(0, logContent:GetHeight() - self:GetHeight())
    local v = self:GetVerticalScroll() - d * 36
    if v < 0 then v = 0 elseif v > max then v = max end
    self:SetVerticalScroll(v)
end)
local logText = { lines = {} }
function logText:Clear() for k in pairs(self.lines) do self.lines[k] = nil end end
function logText:AddMessage(s) self.lines[#self.lines + 1] = s end
function logText:ScrollToTop(newestFirst)
    local out, n = {}, #self.lines
    if newestFirst then for i = n, 1, -1 do out[#out + 1] = self.lines[i] end else out = self.lines end
    local w = math.max(50, frame:GetWidth() - 2 * PAD - 20)
    logContent:SetWidth(w)
    logFS:SetWidth(w)
    logFS:SetText(table.concat(out, "\n"))
    logContent:SetHeight(math.max(logFS:GetStringHeight() + 6, logScroll:GetHeight()))
    logScroll:SetVerticalScroll(0)
end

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
    logText:ScrollToTop(kind ~= "info")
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
-- tab name / icon editor (guild leader): right-click a tab, or click the tab that is already open
----------------------------------------------------------------------
local ICOLS, IROWS, ISIZE = 5, 5, 38
local popup = CreateFrame("Frame", "EMLGuildBankPopup", UIParent)
popup:SetSize(252, 330)
popup:SetFrameStrata("DIALOG")
popup:EnableMouse(true)
popup:EnableMouseWheel(true)
popup:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 2, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
popup:SetBackdropColor(0.05, 0.04, 0.032, 0.97)
popup:SetBackdropBorderColor(0.5, 0.42, 0.24, 1)
popup:Hide()
local pTitle = popup:CreateFontString(nil, "OVERLAY", "GameFontNormal")
pTitle:SetPoint("TOPLEFT", 16, -14)
pTitle:SetText(L["Enter Guild Bank Tab Name:"])
local pEdit = CreateFrame("EditBox", "EMLGuildBankPopupEdit", popup, "InputBoxTemplate")
pEdit:SetSize(200, 20)
pEdit:SetPoint("TOPLEFT", 22, -38)
pEdit:SetAutoFocus(false)
pEdit:SetMaxLetters(16)
pEdit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
local pLabel = popup:CreateFontString(nil, "OVERLAY", "GameFontNormal")
pLabel:SetPoint("TOPLEFT", 16, -70)
pLabel:SetText(L["Choose an Icon:"])
local pScroll = CreateFrame("ScrollFrame", "EMLGuildBankPopupScroll", popup, "FauxScrollFrameTemplate")
pScroll:SetPoint("TOPLEFT", 14, -92)
pScroll:SetSize(ICOLS * ISIZE, IROWS * ISIZE)
local pSel = 1
local pBtns = {}

local function NumIcons()
    if not GetNumMacroItemIcons and not GetNumMacroIcons then return #ns:MacroIconList() end   -- (Cataclysm)
    if GetNumMacroItemIcons then return GetNumMacroItemIcons() or 0 end
    if GetNumMacroIcons then return GetNumMacroIcons() or 0 end
    return 0
end
local function IconTex(i)
    local t
    if not GetMacroItemIconInfo and not GetMacroIconInfo then return ns:MacroIconTexture(i) end
    if GetMacroItemIconInfo then t = GetMacroItemIconInfo(i) end
    if (not t or t == "") and GetMacroIconInfo then t = GetMacroIconInfo(i) end
    if t and t ~= "" and not t:find("[/\\]") then t = "Interface\\Icons\\" .. t end
    return t
end

local function UpdateIcons()
    local n = NumIcons()
    FauxScrollFrame_Update(pScroll, math.ceil(n / ICOLS), IROWS, ISIZE)
    local off = FauxScrollFrame_GetOffset(pScroll)
    for r = 1, IROWS do
        for c = 1, ICOLS do
            local b = pBtns[(r - 1) * ICOLS + c]
            local idx = (off + r - 1) * ICOLS + c
            if idx <= n then
                b.index = idx
                b.icon:SetTexture(IconTex(idx))
                if idx == pSel then b:SetBackdropBorderColor(1, 0.82, 0, 1) else b:SetBackdropBorderColor(0.3, 0.3, 0.3, 1) end
                b:Show()
            else
                b:Hide()
            end
        end
    end
end
pScroll:SetScript("OnVerticalScroll", function(self, offset) FauxScrollFrame_OnVerticalScroll(self, offset, ISIZE, UpdateIcons) end)
popup:SetScript("OnMouseWheel", function(_, d)
    local sb = _G["EMLGuildBankPopupScrollScrollBar"]
    if sb then sb:SetValue(sb:GetValue() - d * ISIZE * 2) end
end)

for r = 1, IROWS do
    for c = 1, ICOLS do
        local b = CreateFrame("Button", nil, popup)
        b:SetSize(ISIZE - 2, ISIZE - 2)
        b:SetPoint("TOPLEFT", popup, "TOPLEFT", 16 + (c - 1) * ISIZE, -92 - (r - 1) * ISIZE)
        b:SetBackdrop(BACKDROP)
        b:SetBackdropColor(0.02, 0.02, 0.02, 0.9)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetPoint("TOPLEFT", 2, -2)
        b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
        b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
        b:SetScript("OnClick", function(self) pSel = self.index; UpdateIcons() end)
        pBtns[#pBtns + 1] = b
    end
end

local pOk = CreateFrame("Button", nil, popup, "UIPanelButtonTemplate")
pOk:SetSize(90, 22)
pOk:SetPoint("BOTTOMLEFT", 22, 14)
pOk:SetText(OKAY or "Okay")
pOk:SetScript("OnClick", function()
    local name = pEdit:GetText()
    if name and name ~= "" and popup.tab then SetGuildBankTabInfo(popup.tab, name, pSel) end
    popup:Hide()
end)
local pCancel = CreateFrame("Button", nil, popup, "UIPanelButtonTemplate")
pCancel:SetSize(90, 22)
pCancel:SetPoint("BOTTOMRIGHT", -22, 14)
pCancel:SetText(CANCEL or "Cancel")
pCancel:SetScript("OnClick", function() popup:Hide() end)

function GB:OpenPopup(tab)
    local name, icon = GetGuildBankTabInfo(tab)
    popup.tab = tab
    pEdit:SetText(name or "")
    NumIcons()
    pSel = 1
    local n = NumIcons()
    if icon then
        local want = icon:lower()
        for i = 1, n do
            local t = IconTex(i)
            if t and t:lower() == want then pSel = i break end
        end
    end
    popup:ClearAllPoints()
    popup:SetPoint("TOPLEFT", frame, "TOPRIGHT", 48, 0)
    popup:Show()
    local sb = _G["EMLGuildBankPopupScrollScrollBar"]
    if sb then sb:SetValue(math.max(0, math.floor((pSel - 1) / ICOLS) * ISIZE)) end
    UpdateIcons()
end

----------------------------------------------------------------------
-- Sort: stacks first, then type / quality / name. Items move through the cursor one slot at a time (the server answers each step)
----------------------------------------------------------------------
local sortFrame = CreateFrame("Frame")
sortFrame:Hide()
local S = {}

local function AnyLocked(tab)
    for i = 1, NSLOTS do
        local _, _, locked = GetGuildBankItemInfo(tab, i)
        if locked then return true end
    end
end

local function ReadItems(tab)
    local items, cur = {}, {}
    for i = 1, NSLOTS do
        local tex, count = GetGuildBankItemInfo(tab, i)
        if tex then
            local link = GetGuildBankItemLink(tab, i)
            local id = link and tonumber(link:match("item:(%d+)"))
            id = id or tex   -- no link yet: the icon still tells items apart
            local name, _, q, _, _, typ, _, stack = GetItemInfo(link)
            local it = { slot = i, id = id, count = count or 1, name = name or "", q = q or 0, type = typ or "", stack = stack or 1 }
            it.key = id .. ":" .. it.count
            items[#items + 1] = it
            cur[i] = it
        end
    end
    return items, cur
end

local function SortLess(a, b)
    if a.type ~= b.type then return a.type < b.type end
    if a.q ~= b.q then return a.q > b.q end
    if a.name ~= b.name then return a.name < b.name end
    if a.count ~= b.count then return a.count > b.count end
    return a.slot < b.slot
end

-- the next move: { src, dst }, "done", or nil (data not ready)
local function NextMove(tab)
    local items, cur = ReadItems(tab)
    if not items then return nil end
    local partial = {}
    for _, it in ipairs(items) do
        if it.count < it.stack then
            local first = partial[it.id]
            if first then return { src = it.slot, dst = first } end
            partial[it.id] = it.slot
        end
    end
    local sorted = {}
    for i, it in ipairs(items) do sorted[i] = it end
    table.sort(sorted, SortLess)
    local target = {}
    for i, it in ipairs(sorted) do target[i] = it.key end
    for i = 1, NSLOTS do
        local ck = cur[i] and cur[i].key
        local tk = target[i]
        if ck ~= tk then
            if not tk then return "done" end
            local pick
            for j = i + 1, NSLOTS do
                if cur[j] and cur[j].key == tk then
                    if cur[j].key ~= target[j] then pick = j break end
                    pick = pick or j
                end
            end
            if not pick then return "done" end
            return { src = pick, dst = i }
        end
    end
    return "done"
end

function GB:StopSort()
    if S.state then
        S.state = nil
        if CursorHasItem and CursorHasItem() then ClearCursor() end
    end
    sortFrame:Hide()
end

local function EndSort(msg)
    GB:StopSort()
    if msg then ns.Print(msg) end
    GB:Update()
end

sortFrame:SetScript("OnUpdate", function(_, el)
    S.acc = (S.acc or 0) + el
    if S.acc < 0.05 then return end
    S.acc = 0
    if not S.state then sortFrame:Hide() return end
    if not frame:IsShown() or Tab() ~= S.tab then EndSort("Sort stopped (tab/window changed).") return end
    S.age = (S.age or 0) + 1
    local st = S.state
    if st == "idle" then
        local cur = false
        if CursorHasItem() then ClearCursor() end   -- stray item on the cursor: put it back
        if AnyLocked(S.tab) or cur then
            if S.age % 40 == 0 then QueryGuildBankTab(S.tab) end   -- ask the server again, the lock may be stale
            if S.age > 240 then
                local ls = ""
                for i = 1, NSLOTS do
                    local _, _, lk = GetGuildBankItemInfo(S.tab, i)
                    if lk then ls = ls .. i .. " " end
                end
                EndSort("Sort stopped (locked slots: " .. ls .. "cursor: " .. tostring(cur and true or false) .. ").")
            end
            return
        end
        S.steps = S.steps + 1
        if S.steps > 400 then EndSort("Sort stopped (too many steps).") return end
        local op = NextMove(S.tab)
        if op == nil then
            S.nilTries = (S.nilTries or 0) + 1
            if S.nilTries > 40 then EndSort("Sort stopped (no item data).") end
            return
        end
        S.nilTries = 0
        if op == "done" then EndSort(L["Sorted."]) return end
        S.op = op
        -- like SushiSort / Genie: both pickups in the same call, the server swaps the two slots (nothing stays on the cursor)
        local t1, c1 = GetGuildBankItemInfo(S.tab, op.src)
        local t2, c2 = GetGuildBankItemInfo(S.tab, op.dst)
        S.b1, S.b2, S.b3, S.b4 = t1, c1, t2, c2
        PickupGuildBankItem(S.tab, op.src)
        PickupGuildBankItem(S.tab, op.dst)
        S.state, S.age = "settle", 0
    elseif st == "settle" then
        local t1, c1 = GetGuildBankItemInfo(S.tab, S.op.src)
        local t2, c2 = GetGuildBankItemInfo(S.tab, S.op.dst)
        local changed = t1 ~= S.b1 or c1 ~= S.b2 or t2 ~= S.b3 or c2 ~= S.b4   -- the server already answered
        if (changed or S.age >= 40) and not AnyLocked(S.tab) then
            if CursorHasItem() then ClearCursor() end
            S.state, S.age = "idle", 0
        elseif S.age % 40 == 0 then
            ClearCursor()
            QueryGuildBankTab(S.tab)
        end
        if S.state == "settle" and S.age > 300 then
            EndSort("Sort stopped (slots stay locked).")
        end
    end
end)
sortFrame:RegisterEvent("GUILDBANK_ITEM_LOCK_CHANGED")
sortFrame:SetScript("OnEvent", function() S.lockEvt = true end)

local bSort = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
bSort:SetSize(56, 22)
bSort:SetText(L["Sort"])
bSort:SetPoint("RIGHT", search, "LEFT", -6, 0)
bSort:SetScript("OnClick", function()
    if S.state then EndSort(L["Sort stopped."]) return end
    local tab = Tab()
    local _, _, viewable, canDeposit = GetGuildBankTabInfo(tab)
    if not (viewable and canDeposit) then ns.Print(L["You cannot move items in this tab."]) return end
    if CursorHasItem() then ClearCursor() end
    S.tab, S.state, S.age, S.steps, S.nilTries, S.acc = tab, "idle", 0, 0, 0, 0
    sortFrame:Show()
end)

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
    GB:StopSort()
    popup:Hide()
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
