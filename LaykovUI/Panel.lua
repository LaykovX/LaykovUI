local ADDON, ns = ...
local L = ns.L
local floor = math.floor

local P = {}
ns.Panel = P

local WHITE = "Interface\\Buttons\\WHITE8X8"
local BACKDROP = { bgFile = WHITE, edgeFile = WHITE, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } }
local WINDOW = { bgFile = WHITE, edgeFile = WHITE, edgeSize = 2, insets = { left = 2, right = 2, top = 2, bottom = 2 } }
local EDGE = { edgeFile = WHITE, edgeSize = 1 }
local MAIN_H, LIST_H = 644, 282   -- taller panel: room for "Collapse options" above the Revert / Save row

--------------------------------------------------------------------------
-- Widget helpers
--------------------------------------------------------------------------
local wid = 0
local function N() wid = wid + 1; return "EMLW" .. wid end

local function Check(parent, text, onClick)
    local c = CreateFrame("CheckButton", N(), parent, "UICheckButtonTemplate")
    c:SetSize(24, 24)
    c.label = _G[c:GetName() .. "Text"]
    c.label:SetText(text)
    c.label:SetTextColor(1, 1, 1)   -- option text is white; section titles stay gold
    c:SetScript("OnClick", function(self)
        if self.handler then self.handler(self:GetChecked() and true or false, self) end
    end)
    c.handler = onClick
    return c
end

local function Slider(parent, text, minV, maxV, step, width, onChange, fmt)
    local s = CreateFrame("Slider", N(), parent, "OptionsSliderTemplate")
    s.noEvent = true
    s:SetWidth(width or 300)
    s:SetHeight(16)
    s:SetMinMaxValues(minV, maxV)
    s:SetValueStep(step)
    local nm = s:GetName()
    _G[nm .. "Low"]:SetText("")
    _G[nm .. "High"]:SetText("")
    s.text, s.baseText, s.fmt, s.step, s.handler = _G[nm .. "Text"], text, fmt or "%.2f", step, onChange
    s.text:SetTextColor(1, 1, 1)
    -- type an exact value (e.g. 751) next to the slider
    local eb = CreateFrame("EditBox", N(), s, "InputBoxTemplate")
    eb:SetSize(52, 18)
    eb:SetAutoFocus(false)
    eb:SetJustifyH("CENTER")
    eb:SetPoint("BOTTOMRIGHT", s, "TOPRIGHT", 2, 3)
    s.eb = eb
    eb:SetScript("OnEnterPressed", function(self)
        local v = tonumber(self:GetText())
        self:ClearFocus()
        if not v then s:Refresh(s:GetValue()) return end
        local lo, hi = s:GetMinMaxValues()
        v = math.max(lo, math.min(hi, v))
        if s.handler then s.handler(v, s) end
        s:Set(v)
    end)
    eb:SetScript("OnEscapePressed", function(self) self:ClearFocus(); s:Refresh(s:GetValue()) end)
    function s:Refresh(v)
        self.text:SetText(self.baseText .. ": " .. string.format(self.fmt, v))
        if not self.eb:HasFocus() then self.eb:SetText(string.format(self.fmt, v)) end
    end
    s:SetScript("OnValueChanged", function(self, v)
        v = tonumber(string.format("%.3f", floor(v / self.step + 0.5) * self.step))
        self:Refresh(v)
        if self.noEvent then return end
        if self.handler then self.handler(v, self) end
    end)
    function s:Set(v)
        self.noEvent = true
        self:SetValue(v)
        self:Refresh(v)
        self.noEvent = false
    end
    s.noEvent = true
    s:SetValue(minV)
    s.noEvent = false
    -- while a slider is held down, don't let Blizzard re-position hooks fight the live changes
    s:HookScript("OnMouseDown", function() ns.sliding = true end)
    s:HookScript("OnMouseUp", function() ns.sliding = false end)
    s:HookScript("OnHide", function() ns.sliding = false end)
    return s
end

-- long buttons use the flat dark style (like the profiles window); the short ones keep the stock red look
local FLATBTN = { bgFile = WHITE, edgeFile = WHITE, edgeSize = 1,
    insets = { left = 1, right = 1, top = 1, bottom = 1 } }
-- the text of a button never leaves it: a text longer than the button gets a smaller font (in Spanish they are longer)
function ns.FitText(fs, maxW)
    if not fs then return end
    if not fs.baseSize then
        local font, size, flags = fs:GetFont()
        fs.baseFont, fs.baseSize, fs.baseFlags = font, size, flags
    end
    local size = fs.baseSize
    if not size then return end
    fs:SetFont(fs.baseFont, size, fs.baseFlags)
    while size > 7 and fs:GetStringWidth() > maxW do
        size = size - 0.5
        fs:SetFont(fs.baseFont, size, fs.baseFlags)
    end
end

function ns.FlatButton(parent, text, w, h, onClick, name)
    local b = CreateFrame("Button", name, parent)
    b:SetSize(w, h)
    b:SetBackdrop(FLATBTN)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetPoint("CENTER")
    b.text:SetText(text or "")
    ns.FitText(b.text, w - 14)
    function b.Paint(self, hover)
        if self.active then
            self:SetBackdropColor(0.26, 0.2, 0.08, 1); self:SetBackdropBorderColor(1, 0.82, 0, 1)
            self.text:SetTextColor(1, 0.82, 0)
        elseif hover then
            self:SetBackdropColor(0.2, 0.17, 0.1, 1); self:SetBackdropBorderColor(0.8, 0.66, 0.2, 1)
            self.text:SetTextColor(1, 1, 1)
        else
            self:SetBackdropColor(0.12, 0.105, 0.085, 1); self:SetBackdropBorderColor(0.36, 0.31, 0.19, 1)
            self.text:SetTextColor(0.85, 0.85, 0.85)
        end
    end
    -- the same calls the stock buttons answer to
    function b.SetText(self, t) self.text:SetText(t or ""); ns.FitText(self.text, self:GetWidth() - 14) end
    function b.GetText(self) return self.text:GetText() end
    function b.LockHighlight(self) self.active = true; self:Paint(false) end
    function b.UnlockHighlight(self) self.active = nil; self:Paint(false) end
    b:SetScript("OnEnter", function(self) self:Paint(true) end)
    b:SetScript("OnLeave", function(self) self:Paint(false) end)
    if onClick then b:SetScript("OnClick", onClick) end
    b:Paint(false)
    return b
end

local function Button(parent, text, w, onClick)
    if w >= 150 then return ns.FlatButton(parent, text, w, 22, onClick, N()) end
    local b = CreateFrame("Button", N(), parent, "UIPanelButtonTemplate")
    b:SetSize(w, 22)
    local orig = b.SetText
    function b.SetText(self, t) orig(self, t); ns.FitText(self:GetFontString(), self:GetWidth() - 20) end
    b:SetText(text)
    b:SetScript("OnClick", onClick)
    return b
end

local function Label(parent, text, font)
    local f = parent:CreateFontString(nil, "OVERLAY", font or "GameFontNormal")
    f:SetText(text)
    return f
end

-- Retail-looking window: dark panel, gold double border, gold title
local function Window(name, w, h, title, closeFn)
    local f = CreateFrame("Frame", name, UIParent)
    f:SetSize(w, h)
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    f:SetBackdrop(WINDOW)
    f:SetBackdropColor(0.05, 0.04, 0.032, 0.97)
    f:SetBackdropBorderColor(0.5, 0.42, 0.24, 1)
    local inner = CreateFrame("Frame", nil, f)
    inner:SetPoint("TOPLEFT", 5, -5)
    inner:SetPoint("BOTTOMRIGHT", -5, 5)
    inner:SetBackdrop(EDGE)
    inner:SetBackdropBorderColor(0.22, 0.18, 0.1, 1)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self) self:StartMoving() end)
    f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    f.title = Label(f, title, "GameFontNormalLarge")
    f.title:SetPoint("TOP", 0, -12)
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 3, 3)
    close:SetScript("OnClick", function() if closeFn then closeFn(f) else f:Hide() end end)
    f.close, f.inner = close, inner
    f:Hide()
    return f
end

-- Custom dropdown / context menu (version independent)
local menu, catcher
local function EnsureMenu()
    if menu then return end
    catcher = CreateFrame("Frame", nil, UIParent)
    catcher:SetAllPoints(UIParent)
    catcher:SetFrameStrata("TOOLTIP")
    catcher:SetFrameLevel(1)
    catcher:EnableMouse(true)
    catcher:Hide()
    menu = CreateFrame("Frame", nil, UIParent)
    menu:SetFrameStrata("TOOLTIP")
    menu:SetFrameLevel(10)
    menu:SetBackdrop(BACKDROP)
    menu:SetBackdropColor(0.05, 0.04, 0.032, 0.98)
    menu:SetBackdropBorderColor(0.5, 0.42, 0.24, 1)
    menu:Hide()
    menu.buttons = {}
    catcher:SetScript("OnMouseDown", function() menu:Hide(); catcher:Hide() end)
end

-- items: { value=, text=, func= (optional), sep= (draw a gold text, no click) }
local function OpenMenu(anchor, items, current, onPick, minW)
    EnsureMenu()
    local w = math.max(anchor:GetWidth(), minW or 0)
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
    for i, it in ipairs(items) do
        local b = menu.buttons[i]
        if not b then
            b = CreateFrame("Button", nil, menu)
            b:SetHeight(20)
            b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            b.text:SetPoint("LEFT", 6, 0)
            b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
            menu.buttons[i] = b
        end
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", menu, "TOPLEFT", 4, -4 - (i - 1) * 20)
        b:SetWidth(w - 8)
        b.text:SetText(it.text)
        if it.value ~= nil and it.value == current then b.text:SetTextColor(1, 0.82, 0)
        elseif it.func then b.text:SetTextColor(0.6, 0.85, 1)
        else b.text:SetTextColor(1, 1, 1) end
        b:SetScript("OnClick", function() menu:Hide(); catcher:Hide(); onPick(it) end)
        -- rows that can be deleted (the layouts) get a small x at the right
        if it.onDelete then
            if not b.x then
                b.x = CreateFrame("Button", nil, b)
                b.x:SetSize(18, 18)
                b.x:SetPoint("RIGHT", -4, 0)
                b.x.t = b.x:CreateFontString(nil, "OVERLAY", "GameFontNormal")
                b.x.t:SetPoint("CENTER")
                b.x.t:SetText("x")
                b.x:SetScript("OnEnter", function(self) self.t:SetTextColor(1, 0.25, 0.25) end)
                b.x:SetScript("OnLeave", function(self) self.t:SetTextColor(0.75, 0.75, 0.75) end)
            end
            b.x.t:SetTextColor(0.75, 0.75, 0.75)
            b.x:SetScript("OnClick", function() menu:Hide(); catcher:Hide(); it.onDelete() end)
            b.x:Show()
        elseif b.x then
            b.x:Hide()
        end
        if it.onRename then
            if not b.g then
                b.g = CreateFrame("Button", nil, b)
                b.g:SetSize(16, 16)
                b.g:SetPoint("RIGHT", -28, 0)
                b.g.tex = b.g:CreateTexture(nil, "ARTWORK")
                b.g.tex:SetAllPoints()
                b.g.tex:SetTexture("Interface\\Icons\\INV_Misc_Gear_01")
                b.g.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                b.g:SetAlpha(0.6)
                b.g:SetScript("OnEnter", function(self)
                    self:SetAlpha(1)
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    GameTooltip:AddLine(L["Layout settings"], 1, 1, 1)
                    GameTooltip:Show()
                end)
                b.g:SetScript("OnLeave", function(self) self:SetAlpha(0.6); GameTooltip:Hide() end)
            end
            b.g:SetScript("OnClick", function() menu:Hide(); catcher:Hide(); GameTooltip:Hide(); it.onRename() end)
            b.g:Show()
        elseif b.g then
            b.g:Hide()
        end
        b:Show()
    end
    for i = #items + 1, #menu.buttons do menu.buttons[i]:Hide() end
    menu:SetSize(w, #items * 20 + 8)
    menu:Show()
    catcher:Show()
end

local function Dropdown(parent, width)
    local b = CreateFrame("Button", N(), parent)
    b:SetSize(width, 24)
    b:SetBackdrop(BACKDROP)
    b:SetBackdropColor(0.08, 0.07, 0.06, 0.95)
    b:SetBackdropBorderColor(0.45, 0.38, 0.22, 1)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetPoint("LEFT", 8, 0)
    b.text:SetPoint("RIGHT", -20, 0)
    b.text:SetJustifyH("LEFT")
    local arrow = b:CreateTexture(nil, "OVERLAY")
    arrow:SetTexture("Interface\\Buttons\\Arrow-Down-Up")
    arrow:SetSize(16, 16)
    arrow:SetPoint("RIGHT", -2, 0)
    b:SetScript("OnEnter", function(self) self:SetBackdropBorderColor(1, 0.82, 0, 1) end)
    b:SetScript("OnLeave", function(self) self:SetBackdropBorderColor(0.45, 0.38, 0.22, 1) end)
    b:SetScript("OnClick", function(self)
        OpenMenu(self, self.items or {}, self.value, function(it)
            if it.func then it.func() return end
            self:SetValue(it.value)
            if self.handler then self.handler(it.value, it) end
        end)
    end)
    function b:SetItems(items) self.items = items end
    function b:SetValue(v)
        self.value = v
        local t = (self.items and self.items[1] and self.items[1].text) or tostring(v)   -- unknown (old) value: first entry
        for _, it in ipairs(self.items or {}) do if it.value == v then t = it.text end end
        self.text:SetText(t)
    end
    return b
end

--------------------------------------------------------------------------
-- Dynamic option widgets (per-element options)
--------------------------------------------------------------------------
-- a gold title with a thin line under it: separates the groups of options
local function Header(parent, text)
    local h = CreateFrame("Frame", nil, parent)
    h:SetSize(334, 18)
    h.text = h:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    h.text:SetPoint("TOPLEFT", 4, 0)
    h.text:SetText(text or "")
    h.line = h:CreateTexture(nil, "ARTWORK")
    h.line:SetTexture(WHITE)
    h.line:SetVertexColor(0.5, 0.42, 0.24, 0.8)
    h.line:SetHeight(1)
    h.line:SetPoint("BOTTOMLEFT", 4, 0)
    h.line:SetPoint("BOTTOMRIGHT", -4, 0)
    return h
end

local function FillOptions(container, entry, y)
    container.pool = container.pool or { check = {}, slider = {}, dropdown = {}, button = {}, header = {} }
    container.pool.button = container.pool.button or {}
    container.pool.header = container.pool.header or {}
    for _, list in pairs(container.pool) do for _, w in ipairs(list) do w:Hide(); if w.cap then w.cap:Hide() end end end
    local used = { check = 0, slider = 0, dropdown = 0, button = 0, header = 0 }
    if not entry or not entry.options or #entry.options == 0 then return y end
    -- the options of the element get a title of their own unless the list starts with one
    local list0 = {}
    if entry.options[1].type ~= "header" then list0[1] = { type = "header", label = L["Element options"] } end
    for _, d in ipairs(entry.options) do list0[#list0 + 1] = d end
    for _, def in ipairs(list0) do
        local t = def.type
        used[t] = used[t] + 1
        local list = container.pool[t]
        local w = list[used[t]]
        -- an option may bring its own getter / setter (values that live outside the element's options, like the raid frames size)
        local val
        if def.get then val = def.get() elseif def.key then val = ns:GetOpt(entry, def.key) end
        local function Set(v) if def.set then def.set(v) else ns:SetOpt(entry, def.key, v) end end
        if t == "header" then
            if not w then w = Header(container, ""); list[used[t]] = w end
            w.text:SetText(def.label)
            w:ClearAllPoints()
            w:SetPoint("TOPLEFT", container, "TOPLEFT", 6, y - (used[t] > 1 and 8 or 0))
            w:Show()
            y = y - 26 - (used[t] > 1 and 8 or 0)
        elseif t == "button" then
            if not w then w = Button(container, "", 220, nil); list[used[t]] = w end
            w:SetText(def.label)
            w:SetScript("OnClick", function() if def.func then def.func() end end)
            w:ClearAllPoints()
            w:SetPoint("TOPLEFT", container, "TOPLEFT", 10, y)
            y = y - 30
        elseif t == "check" then
            if not w then w = Check(container, ""); list[used[t]] = w end
            w:ClearAllPoints()
            w:SetPoint("TOPLEFT", container, "TOPLEFT", 6, y)
            w.label:SetText(def.label)
            w:SetChecked(val and true or false)
            w.handler = Set
            y = y - 26
        elseif t == "slider" then
            if not w then w = Slider(container, "", def.min, def.max, def.step, 320, nil, def.fmt); list[used[t]] = w end
            w.noEvent = true
            w:SetMinMaxValues(def.min, def.max)
            w:SetValueStep(def.step)
            w.noEvent = false
            w.step, w.baseText, w.fmt = def.step, def.label, def.fmt or "%.2f"
            w:ClearAllPoints()
            w:SetPoint("TOPLEFT", container, "TOPLEFT", 14, y - 16)
            w:Set(val)
            w.handler = Set
            y = y - 38
        elseif t == "dropdown" then
            if not w then
                w = Dropdown(container, 280)
                w.cap = Label(container, "", "GameFontHighlightSmall")
                list[used[t]] = w
            end
            w.cap:ClearAllPoints()
            w.cap:SetPoint("TOPLEFT", container, "TOPLEFT", 10, y)
            w.cap:SetText(def.label)
            w.cap:Show()
            w:ClearAllPoints()
            w:SetPoint("TOPLEFT", container, "TOPLEFT", 10, y - 14)
            w:SetItems(def.values)
            w:SetValue(val)
            w.handler = Set
            y = y - 46
        end
        w:Show()
    end
    return y
end

--------------------------------------------------------------------------
-- Layout menu actions
--------------------------------------------------------------------------
local function DefineDialogs()
    local function try(ok, err) if not ok and err then ns.Print(err) end end
    StaticPopupDialogs["EML_NEWLAYOUT"] = {
        text = L["Name of the new layout:"], button1 = ACCEPT, button2 = CANCEL,
        hasEditBox = 1, maxLetters = 24, timeout = 0, whileDead = 1, hideOnEscape = 1,
        OnShow = function(self) self.editBox:SetText(""); self.editBox:SetFocus() end,
        OnAccept = function(self) try(ns:NewLayout(self.editBox:GetText(), P.dupSource and ns:Layout() or nil)) end,
        EditBoxOnEnterPressed = function(self)
            local parent = self:GetParent()
            try(ns:NewLayout(self:GetText(), P.dupSource and ns:Layout() or nil))
            parent:Hide()
        end,
        EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
    }
    StaticPopupDialogs["EML_RENAMELAYOUT"] = {
        text = L["New name for the layout:"], button1 = ACCEPT, button2 = CANCEL,
        hasEditBox = 1, maxLetters = 24, timeout = 0, whileDead = 1, hideOnEscape = 1,
        OnShow = function(self) self.editBox:SetText(P.layoutToRename or ns:ActiveName()); self.editBox:HighlightText(); self.editBox:SetFocus() end,
        OnAccept = function(self)
            local old = P.layoutToRename or ns:ActiveName()
            P.layoutToRename = nil
            try(ns:RenameLayout(old, self.editBox:GetText()))
        end,
        OnCancel = function() P.layoutToRename = nil end,
        EditBoxOnEnterPressed = function(self)
            local parent = self:GetParent()
            local old = P.layoutToRename or ns:ActiveName()
            P.layoutToRename = nil
            try(ns:RenameLayout(old, self:GetText()))
            parent:Hide()
        end,
        EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
    }
    StaticPopupDialogs["EML_DELETELAYOUT"] = {
        text = L["Delete layout \"%s\"?"], button1 = YES, button2 = NO,
        timeout = 0, whileDead = 1, hideOnEscape = 1,
        OnAccept = function()
            local name = P.layoutToDelete or ns:ActiveName()
            P.layoutToDelete = nil
            try(ns:DeleteLayout(name))
        end,
        OnCancel = function() P.layoutToDelete = nil end,
    }
    StaticPopupDialogs["EML_RESETALL"] = {
        text = L["Reset every element of this layout to the default positions?"], button1 = YES, button2 = NO,
        timeout = 0, whileDead = 1, hideOnEscape = 1,
        OnAccept = function() ns:ResetAll() end,
    }
end

local function NewLayout(dup) P.dupSource = dup; StaticPopup_Show("EML_NEWLAYOUT") end

-- The settings window of a layout (the gear next to its name): the name and "use this profile as default"
function P:ShowLayoutConfig(name)
    if not name or not ns.db.layouts[name] then return end
    local f = P.cfgFrame
    if not f then
        f = CreateFrame("Frame", "EMLLayoutConfig", UIParent)
        f:SetSize(320, 176)
        f:SetPoint("CENTER")
        f:SetFrameStrata("FULLSCREEN_DIALOG")
        f:SetFrameLevel(70)   -- above the edit mode panel (20) and its option windows (40); levels much above 100 hide the child frames
        f:SetBackdrop(WINDOW)
        f:SetBackdropColor(0.05, 0.04, 0.032, 0.97)
        f:SetBackdropBorderColor(0.5, 0.42, 0.24, 1)
        f:EnableMouse(true)
        f:Hide()
        tinsert(UISpecialFrames, "EMLLayoutConfig")
        f.title = Label(f, L["Layout settings"], "GameFontNormalLarge")
        f.title:SetPoint("TOP", 0, -14)
        local lbl = Label(f, L["Layout name:"], "GameFontHighlightSmall")
        lbl:SetPoint("TOPLEFT", 24, -46)
        f.eb = CreateFrame("EditBox", "EMLLayoutConfigName", f, "InputBoxTemplate")
        f.eb:SetSize(262, 22)
        f.eb:SetPoint("TOPLEFT", 30, -62)
        f.eb:SetAutoFocus(false)
        f.eb:SetMaxLetters(24)
        f.chk = Check(f, L["Use this profile as default"], nil)
        f.chk:SetPoint("TOPLEFT", 22, -96)
        local function Accept()
            local old = f.layout
            local new = (f.eb:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
            local cur = old
            if not ns:IsProtected(old) and new ~= old then
                local ok, err = ns:RenameLayout(old, new)
                if not ok then ns.Print(err or L["Invalid name."]) return end
                cur = new
            end
            if f.chk:GetChecked() then
                if ns.db.default ~= cur then
                    ns:SetDefaultLayout(cur)
                    ns.Print(string.format(L["\"%s\" is now the default layout for the whole account."], cur))
                end
            elseif ns.db.default == cur and cur ~= "Default" and ns.db.layouts.Default then
                ns:SetDefaultLayout("Default")   -- a default is always needed: back to the blank one
            end
            f:Hide()
            P:Refresh()
        end
        f.eb:SetScript("OnEnterPressed", Accept)
        f.eb:SetScript("OnEscapePressed", function() f:Hide() end)
        f.ok = Button(f, ACCEPT, 100, Accept)
        f.ok:SetPoint("BOTTOMRIGHT", -112, 14)
        f.cancel = Button(f, CANCEL, 90, function() f:Hide() end)
        f.cancel:SetPoint("BOTTOMRIGHT", -16, 14)
        P.cfgFrame = f
    end
    f.layout = name
    f.eb:SetText(name)
    -- the layouts that come with the addon keep their name
    if ns:IsProtected(name) then
        f.eb:Disable(); f.eb:SetTextColor(0.5, 0.5, 0.5)
    else
        f.eb:Enable(); f.eb:SetTextColor(1, 1, 1)
    end
    f.chk:SetChecked(ns.db.default == name)
    f:Show()
    f:Raise()
end

local function MenuItems()
    return {
        { text = L["New Layout"], func = function() NewLayout(false) end },
        { text = L["Duplicate Layout"], func = function() NewLayout(true) end },
        { text = L["Rename Layout"], func = function() P:ShowLayoutConfig(ns:ActiveName()) end },
        { text = L["Delete Layout"], func = function() StaticPopup_Show("EML_DELETELAYOUT", ns:ActiveName()) end },
        { text = L["Import"], func = function() ns:ShowShare("import") end },
        { text = L["Export"], func = function() ns:ShowShare("export") end },
        { text = L["Set current layout as ACCOUNT default"], func = function()
            ns:SetAccountDefault(ns:ActiveName())
            ns.Print(string.format(L["\"%s\" is now the default layout for the whole account."], ns:ActiveName()))
        end },
        { text = (ns.cdb.layout == nil and "[x] " or "[  ] ") .. L["This character uses the account default layout"],
          func = function() ns:SetFollowDefault(ns.cdb.layout ~= nil) end },
        { text = L["Quick Keybind Mode"], func = function() ns.Keybind:Start() end },
        { text = L["Skin & Chat"], func = function() P:ToggleSkin() end },
        { text = L["Reset all elements"], func = function() StaticPopup_Show("EML_RESETALL") end },
    }
end

--------------------------------------------------------------------------
-- Build
--------------------------------------------------------------------------
-- Collapsible sections: a clickable title plus its widgets. sections = { {key, title, header (FontString),
-- items = { {w = widget, x, dy (offset below the title)} or {w, follow = true} }, h (expanded height)} }.
-- Collapsed state is saved (account wide) in `store`.
local function MakeSections(parent, store, sections, startY, collapsedH)
    collapsedH = collapsedH or 30
    local function Relayout()
        local y = startY
        local only = parent.only   -- set by the side bar: just these sections are shown (and never folded)
        for _, sec in ipairs(sections) do
            if only and not only[sec.key] then
                sec.header:Hide()
                if sec.hit then sec.hit:Hide() end
                for _, it in ipairs(sec.items) do it.w:Hide() end
            else
                local col = (not only) and store[sec.key] and true or false
                sec.header:Show()
                if sec.hit then sec.hit:Show() end
                sec.header:ClearAllPoints()
                sec.header:SetPoint("TOPLEFT", parent, "TOPLEFT", sec.hx or 14, -y)
                if only then sec.header:SetText(sec.title) else sec.header:SetText((col and "[+] " or "[-] ") .. sec.title) end
                for _, it in ipairs(sec.items) do
                    if col then
                        it.w:Hide()
                    else
                        if not it.follow then
                            it.w:ClearAllPoints()
                            it.w:SetPoint("TOPLEFT", parent, "TOPLEFT", it.x, -(y + it.dy))
                        end
                        it.w:Show()
                    end
                end
                y = y + (col and collapsedH or sec.h)
            end
        end
        parent:SetHeight(y + 24)
    end
    for _, sec in ipairs(sections) do
        local hb = CreateFrame("Button", nil, parent)
        hb:SetPoint("TOPLEFT", sec.header, "TOPLEFT", -2, 2)
        hb:SetSize(sec.hw or 220, 24)
        hb:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
        hb:SetScript("OnClick", function()
            if parent.only then return end
            store[sec.key] = (not store[sec.key]) or nil
            Relayout()
        end)
        sec.hit = hb
    end
    Relayout()
    return Relayout
end

local function BuildMain()
    local f = Window("EMLPanel", 560, MAIN_H, L["HUD Edit Mode"], function() ns:RequestClose() end)
    P.frame = f
    -- Esc closes the panel (asking about unsaved changes first): an invisible special frame stands in for it,
    -- because the game would simply Hide() the panel and leave the edit mode running
    local esc = CreateFrame("Frame", "EMLEscProxy", UIParent)
    esc:Hide()
    tinsert(UISpecialFrames, "EMLEscProxy")
    esc:SetScript("OnHide", function()
        if f:IsShown() then
            ns:RequestClose()
            if f:IsShown() then esc:Show() end   -- still open (unsaved changes question): Esc works again afterwards
        end
    end)
    f:HookScript("OnShow", function() esc:Show() end)
    f:HookScript("OnHide", function() esc:Hide() end)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    f:SetFrameLevel(20)

    -- two tabs: Layout & Elements / QoL
    local pg1 = CreateFrame("Frame", nil, f)
    pg1:SetPoint("TOPLEFT", f, "TOPLEFT", 140, -26)
    pg1:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
    local pg2 = CreateFrame("Frame", nil, f)
    pg2:SetPoint("TOPLEFT", f, "TOPLEFT", 140, -36)
    pg2:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
    pg2:Hide()
    local pg3 = CreateFrame("Frame", nil, f)
    pg3:SetPoint("TOPLEFT", f, "TOPLEFT", 140, -36)
    pg3:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
    pg3:Hide()
    local pg4 = CreateFrame("Frame", nil, f)
    pg4:SetPoint("TOPLEFT", f, "TOPLEFT", 140, -36)
    pg4:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
    pg4:Hide()
    local pg5 = CreateFrame("Frame", nil, f)
    pg5:SetPoint("TOPLEFT", f, "TOPLEFT", 140, -36)
    pg5:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
    pg5:Hide()
    P.pg1, P.pg2, P.pg3, P.pg4, P.pg5 = pg1, pg2, pg3, pg4, pg5
    -- (the side bar that picks what the pages show is built at the end of this function)

    local lbl = Label(pg1, L["Layout:"], "GameFontNormalSmall")
    lbl:SetPoint("TOPLEFT", 18, -40)
    local ddLayout = Dropdown(pg1, 384)
    ddLayout:SetPoint("TOPLEFT", 18, -56)
    ddLayout.handler = function(v) ns:SwitchLayout(v) end
    P.ddLayout = ddLayout

    -- 0% to 100%
    local slOv = Slider(pg1, L["Edit Mode Transparency"], 0, 100, 1, 380, function(v)
        ns.db.settings.overlayAlpha = v / 100
        ns:RestyleOverlays()
    end, "%d%%")
    slOv:SetPoint("TOPLEFT", 22, -104)

    local slGrid = Slider(pg1, L["Grid size"], 10, 100, 5, 380, function(v)
        ns.db.settings.gridSize = v; ns:UpdateGrid()
    end, "%d")
    slGrid:SetPoint("TOPLEFT", 22, -148)

    local chkGrid = Check(pg1, L["Show Grid"], function(v) ns.db.settings.grid = v; ns:UpdateGrid() end)
    chkGrid:SetPoint("TOPLEFT", 14, -170)
    local chkSnap = Check(pg1, L["Snap to Elements"], function(v) ns.db.settings.snap = v end)
    chkSnap:SetPoint("TOPLEFT", 128, -170)
    local chkGridSnap = Check(pg1, L["Snap to grid"], function(v) ns.db.settings.gridSnap = v end)
    chkGridSnap:SetPoint("TOPLEFT", 288, -170)
    P.top = { slOv = slOv, chkGrid = chkGrid, slGrid = slGrid, chkSnap = chkSnap, chkGridSnap = chkGridSnap }

    -- filter: type part of a name to find an element fast ("main" -> Main Action Bar)
    local search = CreateFrame("EditBox", "EMLElementSearch", pg1, "InputBoxTemplate")
    search:SetSize(380, 20)
    search:SetPoint("TOPLEFT", 22, -208)
    search:SetAutoFocus(false)
    search:SetMaxLetters(40)
    local shint = search:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    shint:SetPoint("LEFT", 2, 0)
    shint:SetText(L["Search element..."])
    local function Hint() if search:GetText() == "" and not search:HasFocus() then shint:Show() else shint:Hide() end end
    search:SetScript("OnEditFocusGained", Hint)
    search:SetScript("OnEditFocusLost", Hint)
    search:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
    search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)   -- Enter leaves the box: no more typing
    search:SetScript("OnTextChanged", function(self)
        P.filter = self:GetText() or ""
        Hint()
        if P.elLayout then P.elLayout() end
    end)


    -- Elements box (Frames / Action Bars / Misc), two columns like retail
    local box = CreateFrame("Frame", nil, pg1)
    box:SetPoint("TOPLEFT", 14, -238)
    box:SetSize(392, LIST_H)
    box:SetBackdrop(EDGE)
    box:SetBackdropBorderColor(0.4, 0.33, 0.2, 1)
    P.box = box
    local scroll = CreateFrame("ScrollFrame", "EMLElementsScroll", box, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 4, -6)
    scroll:SetPoint("BOTTOMRIGHT", -26, 6)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(360, 10)
    scroll:SetScrollChild(child)
    P.rows = {}
    ns.db.settings.collapsed = ns.db.settings.collapsed or {}
    local sections = {}
    for _, group in ipairs(ns.groupOrder) do
        local gl = Label(child, group, "GameFontNormalLarge")
        local sec = { key = "el_" .. group, title = group, header = gl, hx = 4, hw = 200, items = {} }
        sections[#sections + 1] = sec
        local col, rowOff = 0, 24
        for _, e in ipairs(ns.entries) do
            if e.group == group and not e.noList then
                local x = col == 0 and 4 or 184
                local chk = Check(child, "", function(v)
                    local d = ns:FD(e.key, true)
                    d.hidden = not v
                    if e.blizzToggle then ns:SetBlizzBar(e.blizzToggle, v) end
                    ns:Touch()
                    ns:ApplyAlpha(e)
                    ns:RestyleOverlays()
                end)
                local b = CreateFrame("Button", nil, child)
                b:SetSize(140, 20)
                b:SetPoint("LEFT", chk, "RIGHT", 2, 0)
                b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
                b.text:SetPoint("LEFT")
                b.text:SetText(e.label)
                b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
                b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
                b:SetScript("OnClick", function(_, btn)
                    ns:Select(e)
                    if btn == "RightButton" then P:OpenSelection(e) end
                end)
                sec.entries = sec.entries or {}
                sec.entries[#sec.entries + 1] = { chk = chk, btn = b, e = e }
                P.rows[e.key] = chk
                if col == 0 then col = 1 else col = 0; rowOff = rowOff + 24 end
            end
        end
        if col == 1 then rowOff = rowOff + 24 end
        sec.h = rowOff + 8
    end
    -- layout of the list: sections can be folded; with a filter only the matching elements are shown
    local store = ns.db.settings.collapsed
    function P.elLayout()
        local f = (P.filter or ""):lower()
        local y = 2
        for _, sec in ipairs(sections) do
            local shown = {}
            for _, it in ipairs(sec.entries or {}) do
                if f == "" or it.e.label:lower():find(f, 1, true) then shown[#shown + 1] = it end
            end
            local keep = {}
            for _, it in ipairs(shown) do keep[it] = true end
            for _, it in ipairs(sec.entries or {}) do
                if not keep[it] then it.chk:Hide(); it.btn:Hide() end
            end
            if #shown == 0 then
                sec.header:Hide(); sec.hit:Hide()
            else
                local folded = f == "" and store[sec.key]
                sec.header:Show(); sec.hit:Show()
                sec.header:ClearAllPoints()
                sec.header:SetPoint("TOPLEFT", child, "TOPLEFT", 4, -y)
                sec.header:SetText((folded and "[+] " or "[-] ") .. sec.title)
                y = y + 26
                if folded then
                    for _, it in ipairs(shown) do it.chk:Hide(); it.btn:Hide() end
                else
                    for i, it in ipairs(shown) do
                        local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
                        it.chk:ClearAllPoints()
                        it.chk:SetPoint("TOPLEFT", child, "TOPLEFT", col == 0 and 4 or 184, -(y + row * 24) + 2)
                        it.chk:Show(); it.btn:Show()
                    end
                    y = y + math.ceil(#shown / 2) * 24
                end
                y = y + 8
            end
        end
        child:SetHeight(y + 6)
    end
    for _, sec in ipairs(sections) do
        local hb = CreateFrame("Button", nil, child)
        hb:SetSize(200, 24)
        hb:SetPoint("TOPLEFT", sec.header, "TOPLEFT", -2, 2)
        hb:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
        hb:SetScript("OnClick", function()
            if (P.filter or "") ~= "" then return end
            store[sec.key] = (not store[sec.key]) or nil
            P.elLayout()
        end)
        sec.hit = hb
    end
    P.elRelayout = P.elLayout
    P.elLayout()

    local collapse = CreateFrame("Button", nil, pg1)
    collapse:SetSize(200, 18)
    collapse.text = collapse:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    collapse.text:SetPoint("CENTER")
    collapse:SetPoint("TOP", box, "BOTTOM", 0, -6)
    P.collapseBtn = collapse
    local function SetCollapsed(c)
        P.collapsed = c
        if c then
            box:Hide()
            collapse:ClearAllPoints()
            collapse:SetPoint("TOP", pg1, "TOP", 0, -238)
            f:SetHeight(MAIN_H - LIST_H)
            collapse.text:SetText(L["Expand options"] .. " v")
        else
            box:Show()
            collapse:ClearAllPoints()
            collapse:SetPoint("TOP", box, "BOTTOM", 0, -6)
            f:SetHeight(MAIN_H)
            collapse.text:SetText(L["Collapse options"] .. " ^")
        end
    end
    collapse:SetScript("OnClick", function() SetCollapsed(not P.collapsed) end)
    SetCollapsed(false)

    ----------------------------------------------------------------------
    -- QoL tab
    ----------------------------------------------------------------------
    -- the QoL page is longer than the panel: scrollable
    local qScroll = CreateFrame("ScrollFrame", "EMLQoLScroll", pg2, "UIPanelScrollFrameTemplate")
    qScroll:SetPoint("TOPLEFT", 0, 0)
    qScroll:SetPoint("BOTTOMRIGHT", -26, 46)
    local q = CreateFrame("Frame", nil, qScroll)
    q:SetSize(370, 540)
    qScroll:SetScrollChild(q)
    local function Q() return ns:Layout().qol end
    local function uf() ns:Touch(); ns.UnitFrames:Apply() end
    local function ab() ns:Touch(); ns.ActionBars:Apply() end
    local h1 = Label(q, L["Unit Frames"], "GameFontNormalLarge")
    h1:SetPoint("TOPLEFT", 14, -10)
    local chkCC = Check(q, L["Class color health bars (all unit frames)"], function(v) ns:SetQol("classColor", v); uf() end)
    chkCC:SetPoint("TOPLEFT", 10, -36)
    local chkNC = Check(q, L["Class color names (all unit frames)"], function(v) ns:SetQol("nameColor", v); uf() end)
    chkNC:SetPoint("TOPLEFT", 10, -62)
    local chkNB = Check(q, L["Hide name background (all unit frames)"], function(v) ns:SetQol("nameBgHidden", v); uf() end)
    chkNB:SetPoint("TOPLEFT", 10, -88)
    local chkCP = Check(q, L["Class icon on portrait"], function(v) ns:SetQol("classPortrait", v); uf() end)
    chkCP:SetPoint("TOPLEFT", 10, -114)
    local capE = Label(q, L["Elite player frame (silver/gold dragon chain)"], "GameFontHighlightSmall")
    capE:SetPoint("TOPLEFT", 16, -148)
    local ddE = Dropdown(q, 300)
    ddE:SetPoint("TOPLEFT", 16, -162)
    ddE:SetItems({ { value = 1, text = L["Off"] }, { value = 2, text = L["Gold dragon (elite)"] },
        { value = 3, text = L["Silver dragon (rare elite)"] } })
    ddE.handler = function(v) ns:SetQol("eliteFrame", v); uf() end
    local capH = Label(q, L["Health Text Format"], "GameFontHighlightSmall")
    capH:SetPoint("TOPLEFT", 16, -122)
    local ddH = Dropdown(q, 300)
    ddH:SetPoint("TOPLEFT", 16, -136)
    ddH:SetItems(ns.TextFormats)
    ddH.handler = function(v) ns:SetQol("healthFmt", v); uf() end
    local capP = Label(q, L["Power Text Format"], "GameFontHighlightSmall")
    capP:SetPoint("TOPLEFT", 16, -172)
    local ddP = Dropdown(q, 300)
    ddP:SetPoint("TOPLEFT", 16, -186)
    ddP:SetItems(ns.TextFormats)
    ddP.handler = function(v) ns:SetQol("powerFmt", v); uf() end
    local chkShort = Check(q, L["Abbreviate numbers (24K)"], function(v) ns:SetQol("shortNum", v); uf() end)
    chkShort:SetPoint("TOPLEFT", 10, -220)
    local slTxt = Slider(q, L["Text size"], 8, 20, 1, 330, function(v) ns:SetQol("textSize", v); uf() end, "%d")
    slTxt:SetPoint("TOPLEFT", 16, -264)
    local h2 = Label(q, L["Action Bars"], "GameFontNormalLarge")
    h2:SetPoint("TOPLEFT", 14, -296)
    local chkHK = Check(q, L["Hide keybind text"], function(v) ns:Layout().skin.hideHotkey = v; ab() end)
    chkHK:SetPoint("TOPLEFT", 10, -322)
    local chkMacro = Check(q, L["Hide macro names"], function(v) ns:Layout().skin.hideMacro = v; ab() end)
    chkMacro:SetPoint("TOPLEFT", 190, -298)
    local chkKP = Check(q, L["Cast on key press"], function(v) ns.KeyPress:SetCast(v) end)
    chkKP:SetPoint("TOPLEFT", 10, -322)
    local chkFlash = Check(q, L["Button flash on key press"], function(v) ns.KeyPress:SetFlash(v) end)
    chkFlash:SetPoint("TOPLEFT", 10, -346)
    local chkRetail = Check(q, L["Retail action bar style"], function(v)
        ns:Layout().skin.bars = v; ns:Touch(); ns.ActionBars:Apply()
    end)
    chkRetail:SetPoint("TOPLEFT", 10, -370)
    local h3 = Label(q, L["Camera"], "GameFontNormalLarge")
    h3:SetPoint("TOPLEFT", 14, -376)
    local slCam = Slider(q, L["CameraDistanceMaxFactor"], 1, 5, 0.1, 330, function(v)
        ns.db.settings.cameraFactor = v
        ns:ApplyCamera()
    end, "%.1f")
    slCam:SetPoint("TOPLEFT", 16, -416)
    local h4 = Label(q, L["Performance"], "GameFontNormalLarge")
    h4:Hide()   -- (its two options moved to Misc)
    h4:SetPoint("TOPLEFT", 14, -448)
    local chkCL = Check(q, L["Clear combat log every frame (fewer FPS drops)"], function(v) ns:SetClearCombatLog(v) end)
    chkCL:SetPoint("TOPLEFT", 10, -472)
    local chkMail = Check(q, L["Mailbox: Open All button"], function(v) ns.Mail:SetEnabled(v) end)
    chkMail:SetPoint("TOPLEFT", 10, -496)
    local h5 = Label(q, L["Bags"], "GameFontNormalLarge")
    local chkUnify = Check(q, L["Unify bags (single window)"], function(v) ns.Bags:SetUnify(v) end)
    local chkSort = Check(q, L["Sort button (automatic order)"], function(v) ns.Bags:SetSortButton(v) end)
    local chkGuild = Check(q, L["Guild bank in the bag window style"], function(v) ns.db.settings.guildBank = v and true or false; ns:Touch(); if ns.GuildBank then ns.GuildBank:SetEnabled(v) end end)
    local h7 = Label(q, L["Misc"], "GameFontNormalLarge")
    local chkMBF = Check(q, L["Minimap buttons in one frame (right-click the minimap)"], function(v) ns.MinimapButtons:SetEnabled(v) end)
    local chkID = Check(q, L["Spell IDs in tooltips"], function(v) ns.IDTip:SetEnabled(v) end)
    local chkDTB = Check(q, L["Show removable magic buffs on enemies (shaman / priest / warrior)"], function(v) ns.DispelBuff:SetEnabled(v) end)
    local chkBulk = Check(q, L["Shift+click on a vendor item: allow buying more than one stack"], function(v) ns.db.settings.bulkBuy = v and true or false; ns:Touch() end)
    local slBulk = Slider(q, L["Quantity to buy"], 20, 1000, 5, 330, function(v) ns.db.settings.bulkBuyQty = v; ns:Touch() end, "%d")
    local h6 = Label(q, L["Chat"], "GameFontNormalLarge")
    local chkHideBtn = Check(q, L["Hide chat buttons"], function(v) ns.ChatTools:Set("chatHideButtons", v) end)
    local chkCopy = Check(q, L["Copy text from chat"], function(v) ns.ChatTools:Set("chatCopy", v) end)
    local chkLinks = Check(q, L["Copyable links"], function(v) ns.ChatTools:Set("chatLinks", v) end)
    local chkScroll = Check(q, L["Scroll up / down buttons inside the chat"], function(v) ns.ChatTools:Set("chatScrollButtons", v) end)
    local chkCCol = Check(q, L["Class colors on the names of chat"], function(v) ns.ChatTools:Set("chatClassColor", v) end)
    local chkCIco = Check(q, L["Class icon next to the names of chat"], function(v) ns.ChatTools:Set("chatClassIcon", v) end)
    ns.db.settings.collapsed = ns.db.settings.collapsed or {}
    P.qolRelayout = MakeSections(q, ns.db.settings.collapsed, {
        { key = "qol_unit", title = L["Unit Frames"], header = h1, h = 362, items = {
            { w = chkCC, x = 10, dy = 26 }, { w = chkNC, x = 10, dy = 52 }, { w = chkNB, x = 10, dy = 78 }, { w = chkCP, x = 10, dy = 104 },
            { w = capE, x = 16, dy = 138 }, { w = ddE, x = 16, dy = 152 }, { w = capH, x = 16, dy = 188 },
            { w = ddH, x = 16, dy = 202 }, { w = capP, x = 16, dy = 238 }, { w = ddP, x = 16, dy = 252 },
            { w = chkShort, x = 10, dy = 286 }, { w = slTxt, x = 16, dy = 330 } } },
        { key = "qol_bars", title = L["Action Bars"], header = h2, h = 128, items = {
            { w = chkHK, x = 10, dy = 26 }, { w = chkMacro, x = 190, dy = 26 },
            { w = chkKP, x = 10, dy = 50 }, { w = chkFlash, x = 10, dy = 74 }, { w = chkRetail, x = 10, dy = 98 } } },
        { key = "qol_cam", title = L["Camera"], header = h3, h = 72, items = {
            { w = slCam, x = 16, dy = 40 } } },
        { key = "qol_bags", title = L["Bags"], header = h5, h = 104, items = {
            { w = chkUnify, x = 10, dy = 24 }, { w = chkSort, x = 10, dy = 48 }, { w = chkGuild, x = 10, dy = 72 } } },
        { key = "qol_misc", title = L["Misc"], header = h7, h = 244, items = {
            { w = chkCL, x = 10, dy = 24 }, { w = chkMail, x = 10, dy = 48 },
            { w = chkMBF, x = 10, dy = 72 }, { w = chkID, x = 10, dy = 96 }, { w = chkDTB, x = 10, dy = 120 },
            { w = chkBulk, x = 10, dy = 144 }, { w = slBulk, x = 16, dy = 188 } } },
        { key = "qol_chat", title = L["Chat"], header = h6, h = 176, items = {
            { w = chkHideBtn, x = 10, dy = 24 }, { w = chkCopy, x = 10, dy = 48 }, { w = chkLinks, x = 10, dy = 72 },
            { w = chkScroll, x = 10, dy = 96 }, { w = chkCCol, x = 10, dy = 120 }, { w = chkCIco, x = 10, dy = 144 } } },
    }, 10)
    P.qol = { chkCC = chkCC, chkNC = chkNC, chkNB = chkNB, chkCP = chkCP, ddE = ddE, ddH = ddH, ddP = ddP, chkShort = chkShort, slTxt = slTxt,
        chkHK = chkHK, chkMacro = chkMacro, slCam = slCam, chkCL = chkCL, chkKP = chkKP, chkFlash = chkFlash, chkRetail = chkRetail, chkMail = chkMail, chkUnify = chkUnify, chkSort = chkSort, chkGuild = chkGuild,
        chkHideBtn = chkHideBtn, chkCopy = chkCopy, chkLinks = chkLinks,
        chkScroll = chkScroll, chkMBF = chkMBF, chkID = chkID, chkDTB = chkDTB, chkBulk = chkBulk, slBulk = slBulk, chkCCol = chkCCol, chkCIco = chkCIco }

    ----------------------------------------------------------------------
    -- Raid Frames tab (ElvUI / Grid2 style raid frames: see RaidFrames.lua)
    ----------------------------------------------------------------------
    local rScroll = CreateFrame("ScrollFrame", "EMLRaidScroll", pg3, "UIPanelScrollFrameTemplate")
    rScroll:SetPoint("TOPLEFT", 0, 0)
    rScroll:SetPoint("BOTTOMRIGHT", -26, 46)
    local rq = CreateFrame("Frame", nil, rScroll)
    rq:SetSize(370, 1200)
    rScroll:SetScrollChild(rq)
    local RF = ns.RaidFrames
    local rctl = {}
    local ry = -10
    local function RHead(text)
        local h = Label(rq, text, "GameFontNormalLarge")
        h:SetPoint("TOPLEFT", 14, ry)
        ry = ry - 28
        return h
    end
    local function RChk(text, key)
        local c = Check(rq, text, function(v) if RF then RF:Set(key, v) end if key == "filter" then P:RefreshRaid() end end)
        c:SetPoint("TOPLEFT", 10, ry)
        ry = ry - 24
        rctl[#rctl + 1] = { key = key, w = c, kind = "check" }
    end
    local function RSld(text, key, lo, hi, step, fmt)
        local s = Slider(rq, text, lo, hi, step, 330, function(v) if RF then RF:Set(key, v) end end, fmt or "%d")
        s:SetPoint("TOPLEFT", 16, ry - 14)
        ry = ry - 46
        rctl[#rctl + 1] = { key = key, w = s, kind = "slider" }
    end
    local function RDrop(text, key, items)
        local cap = Label(rq, text, "GameFontHighlightSmall")
        cap:SetPoint("TOPLEFT", 16, ry)
        local dd = Dropdown(rq, 300)
        dd:SetPoint("TOPLEFT", 16, ry - 14)
        dd:SetItems(items)
        dd.handler = function(v) if RF then RF:Set(key, v) end end
        ry = ry - 50
        rctl[#rctl + 1] = { key = key, w = dd, kind = "drop" }
    end
    -- a color swatch: click it to pick the color (stored as {r, g, b})
    local function RColor(text, key)
        local b = CreateFrame("Button", nil, rq)
        b:SetSize(22, 22)
        b:SetPoint("TOPLEFT", 12, ry)
        b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1,
            insets = { left = 1, right = 1, top = 1, bottom = 1 } })
        b:SetBackdropBorderColor(0.8, 0.7, 0.3, 1)
        local lbl = Label(rq, text, "GameFontHighlight")
        lbl:SetPoint("LEFT", b, "RIGHT", 8, 0)
        b:SetScript("OnClick", function(self)
            local cur = RF and RF:Get(key) or { r = 1, g = 1, b = 1 }
            local prev = { r = cur.r, g = cur.g, b = cur.b }
            ColorPickerFrame:SetFrameStrata("FULLSCREEN_DIALOG")
            ColorPickerFrame:SetFrameLevel(110)
            ColorPickerFrame.hasOpacity = false
            ColorPickerFrame.previousValues = { prev.r, prev.g, prev.b }
            ColorPickerFrame.func = function()
                local r, g, bl = ColorPickerFrame:GetColorRGB()
                if RF then RF:Set(key, { r = r, g = g, b = bl }) end
                self:SetBackdropColor(r, g, bl, 1)
            end
            ColorPickerFrame.cancelFunc = function(p)
                if RF then RF:Set(key, { r = prev.r, g = prev.g, b = prev.b }) end
                self:SetBackdropColor(prev.r, prev.g, prev.b, 1)
            end
            ColorPickerFrame:SetColorRGB(prev.r, prev.g, prev.b)
            ColorPickerFrame:Hide()
            ColorPickerFrame:Show()
        end)
        ry = ry - 28
        rctl[#rctl + 1] = { key = key, w = b, kind = "color" }
    end
    -- a text box with a list of spells (see RF.Parse for the format)
    local function REdit(text, slot, width)
        local cap = Label(rq, text, "GameFontHighlightSmall")
        cap:SetPoint("TOPLEFT", 16, ry)
        local eb = CreateFrame("EditBox", nil, rq, "InputBoxTemplate")
        eb:SetSize(width or 326, 20)
        eb:SetPoint("TOPLEFT", 20, ry - 14)
        eb:SetAutoFocus(false)
        eb:SetMaxLetters(300)
        local function Commit(self)
            if RF and self.dirty then
                self.dirty = nil
                if slot == "bossCustom" then RF:Set("bossCustom", self:GetText()) else RF:SetSlot(slot, self:GetText()) end
            end
            self:ClearFocus()
        end
        eb:SetScript("OnTextChanged", function(self, user) if user then self.dirty = true end end)
        eb:SetScript("OnEnterPressed", Commit)
        eb:SetScript("OnEditFocusLost", function(self)
            if RF and self.dirty then
                self.dirty = nil
                if slot == "bossCustom" then RF:Set("bossCustom", self:GetText()) else RF:SetSlot(slot, self:GetText()) end
            end
        end)
        eb:SetScript("OnEscapePressed", function(self) self.dirty = nil; self:ClearFocus(); if P.RefreshRaid then P:RefreshRaid() end end)
        ry = ry - 46
        rctl[#rctl + 1] = { key = slot, w = eb, kind = "edit" }
    end

    local selCap = Label(rq, L["Configure"], "GameFontHighlightSmall")
    selCap:SetPoint("TOPLEFT", 16, ry)
    local selDD = Dropdown(rq, 300)
    selDD:SetPoint("TOPLEFT", 16, ry - 14)
    selDD:SetItems({ { value = "raid", text = L["Raid frames"] }, { value = "party", text = L["Party frames"] } })
    selDD:SetValue("raid")
    selDD.handler = function(v)
        RF = (v == "party") and ns.PartyFrames or ns.RaidFrames
        P:RefreshRaid()
    end
    ry = ry - 52
    local bCopy = Button(rq, "", 300, function()
        local from = (RF.mode == "party") and ns.RaidFrames or ns.PartyFrames
        RF:CopyFrom(from)
        P:RefreshRaid()
    end)
    bCopy:SetPoint("TOPLEFT", 16, ry)
    ry = ry - 32
    local hMain = RHead(L["Raid / Party frames"])
    RChk(L["Enable these frames"], "enable")
    RChk(L["Hide the default party frames (party only)"], "hideBlizzard")
    -- where they show: everywhere, or only in the kinds of instance ticked below
    RChk(L["Instance Size Type"], "filter")
    for _, p in ipairs({ { "arena", L["Arena"] }, { "battleground", L["Battleground"] }, { "none", L["No Instance"] },
        { "party", L["5 Man Dungeon"] }, { "raid10", L["10 Man Raid"] }, { "raid20", L["20 Man Raid"] },
        { "raid25", L["25 Man Raid"] }, { "raid40", L["40 Man Raid"] } }) do
        local key = p[1]
        local w = Check(rq, p[2], function(v)
            if not RF or not ns.db then return end
            local t = ns:Layout()[RF.mode].where
            if type(t) ~= "table" then t = {}; ns:Layout()[RF.mode].where = t end
            t[key] = v and true or false
            ns:Touch()
            RF:Apply()
        end)
        w:SetPoint("TOPLEFT", 28, ry)
        ry = ry - 24
        rctl[#rctl + 1] = { key = key, w = w, kind = "where" }
    end
    local chkTest = Check(rq, L["Test mode: show 25 players"], function(v) if RF then RF:SetTest(v) end end)
    chkTest:SetPoint("TOPLEFT", 10, ry)
    ry = ry - 24

    RHead(L["Layout"])
    RDrop(L["Frame strata"], "strata", { { value = "BACKGROUND", text = "BACKGROUND" }, { value = "LOW", text = "LOW" },
        { value = "MEDIUM", text = "MEDIUM" }, { value = "HIGH", text = "HIGH" }, { value = "DIALOG", text = "DIALOG" },
        { value = "FULLSCREEN", text = "FULLSCREEN" }, { value = "FULLSCREEN_DIALOG", text = "FULLSCREEN_DIALOG" } })
    RDrop(L["Growth"], "growth", { { value = "DOWN", text = L["Groups side by side, members downwards"] },
        { value = "RIGHT", text = L["Groups one under another, members to the right"] } })
    RSld(L["Width"], "width", 40, 200, 1)
    RSld(L["Height"], "height", 20, 100, 1)
    RSld(L["Spacing"], "spacing", 0, 20, 1)
    RSld(L["Group spacing"], "groupSpacing", 0, 40, 1)
    RSld(L["Groups shown"], "maxGroups", 1, 8, 1)

    RHead(L["Health"])
    RDrop(L["Health bar color"], "healthColorMode", { { value = "CLASS", text = L["Class color"] },
        { value = "SINGLE", text = L["One single color for everybody"] }, { value = "GRADIENT", text = L["Green to red by health"] } })
    RColor(L["Single color"], "singleColor")
    RChk(L["Class colored background"], "bgClassColor")
    RChk(L["Flat bar texture"], "flat")
    RSld(L["Background opacity"], "bgAlpha", 0, 1, 0.05, "%.2f")
    RDrop(L["Health text"], "healthText", { { value = "NONE", text = L["Hidden"] }, { value = "PERCENT", text = L["Percentage"] },
        { value = "DEFICIT", text = L["Missing health"] }, { value = "CURRENT", text = L["Current health"] } })
    RSld(L["Health text size"], "healthTextSize", 6, 20, 1)
    RChk(L["Color the bar by the dispellable debuff type"], "debuffColorBar")
    -- the auras that change the color of the bar (a shield, a heal over time...): their own window
    local bAuras = Button(rq, L["Aura colors..."], 220, function() if RF then RF:OpenAuraColors() end end)
    bAuras:SetPoint("TOPLEFT", 16, ry - 2)
    ry = ry - 30
    RChk(L["Show the dispel type above the name"], "showDispelText")

    RHead(L["Power"])
    RChk(L["Show power bar"], "showPower")
    RSld(L["Power bar height"], "powerHeight", 1, 12, 1)

    RHead(L["Name"])
    RChk(L["Class colored names"], "nameClassColor")
    RSld(L["Name size"], "nameSize", 6, 20, 1)
    RSld(L["Name length (0 = whole name)"], "nameLength", 0, 20, 1)

    RHead(L["Icons"])
    RChk(L["Role icon"], "showRole")
    RChk(L["Leader / assistant icon"], "showLeader")
    RChk(L["Raid target icon"], "showRaidIcon")
    RChk(L["Ready check icon"], "showReady")
    RSld(L["Icon size"], "iconSize", 6, 30, 1)

    RHead(L["Debuffs"])
    RChk(L["Show debuffs"], "showDebuffs")
    RChk(L["Only debuffs I can dispel"], "onlyDispellable")
    RSld(L["Debuff icons"], "maxDebuffs", 1, 6, 1)
    RSld(L["Debuff size"], "debuffSize", 8, 40, 1)
    RDrop(L["Debuff position"], "debuffPos", { { value = "CENTER", text = L["Center"] }, { value = "BOTTOMLEFT", text = L["Bottom left"] },
        { value = "BOTTOMRIGHT", text = L["Bottom right"] }, { value = "TOPLEFT", text = L["Top left"] }, { value = "TOPRIGHT", text = L["Top right"] } })

    RHead(L["Slots"])
    local snote = Label(rq, L["Press the button (or right-click the raid frames in test mode) to switch the places on and choose the spells of each one."], "GameFontDisableSmall")
    snote:SetPoint("TOPLEFT", 16, ry)
    snote:SetWidth(330)
    snote:SetJustifyH("LEFT")
    ry = ry - 40
    local bSlots = Button(rq, L["Edit slots..."], 220, function() if RF then RF:OpenSlotEditor() end end)
    bSlots:SetPoint("TOPLEFT", 16, ry)
    ry = ry - 36

    RHead(L["Incoming heals"])
    local hcNote = Label(rq, L["LibHealComm-4.0 was not found: turn that addon on to see incoming heals."], "GameFontDisableSmall")
    hcNote:SetPoint("TOPLEFT", 16, ry)
    hcNote:SetWidth(330)
    hcNote:SetJustifyH("LEFT")
    ry = ry - 30
    RChk(L["Show incoming heals"], "healPrediction")
    RChk(L["Include heals over time"], "healHots")
    RChk(L["Show the heals of other players"], "healOthers")
    RSld(L["Prediction window (seconds)"], "healWindow", 1, 10, 1)
    RColor(L["My heals color"], "healMineColor")
    RColor(L["Other players' heals color"], "healOtherColor")
    RSld(L["Incoming heals opacity"], "healAlpha", 0.1, 1, 0.05, "%.2f")

    RHead(L["Highlights and range"])
    RChk(L["Highlight the target"], "targetHighlight")
    RChk(L["Aggro highlight"], "aggro")
    RDrop(L["Aggro highlight style"], "aggroStyle", { { value = "BORDER", text = L["Colored border"] }, { value = "TINT", text = L["Tint over the health bar"] },
        { value = "BAR", text = L["Bar on the left side"] } })
    RColor(L["Aggro color"], "aggroColor")
    RChk(L["Border color of dispellable debuffs"], "dispelHighlight")
    RChk(L["Fade out of range members"], "rangeFade")
    RSld(L["Out of range opacity"], "outOfRangeAlpha", 0.1, 1, 0.05, "%.2f")
    rq:SetHeight(-ry + 20)

    function P:RefreshRaid()
        if not RF or not ns.db then return end
        local c = ns:Layout()[RF.mode]
        selDD:SetValue(RF.mode)
        if RF:HasHealComm() then hcNote:Hide() else hcNote:Show() end
        bCopy:SetText(RF.mode == "party" and L["Copy the settings of the raid frames here"] or L["Copy the settings of the party frames here"])
        chkTest:SetChecked(RF.test and true or false)
        for _, r in ipairs(rctl) do
            if r.kind == "check" then r.w:SetChecked(c[r.key] and true or false)
            elseif r.kind == "where" then
                r.w:SetChecked(c.where and c.where[r.key] and true or false)
                if c.filter then r.w:Enable() else r.w:Disable() end
            elseif r.kind == "slider" then r.w:Set(c[r.key])
            elseif r.kind == "drop" then r.w:SetValue(c[r.key])
            elseif r.kind == "area" then
                local ar = RF:Areas()[r.key]
                r.w:SetChecked(ar and ar.on and true or false)
            elseif r.kind == "color" then
                local v = c[r.key] or { r = 1, g = 1, b = 1 }
                r.w:SetBackdropColor(v.r, v.g, v.b, 1)
            elseif r.kind == "edit" then
                local txt
                if r.key == "dyn" or r.key == "bossCustom" then txt = c[r.key] else txt = c.slots and c.slots[r.key] end
                if not r.w:HasFocus() then r.w:SetText(txt or "") end
            end
        end
    end

    ----------------------------------------------------------------------
    -- PvP tab: the Compact Raid Frames addon (copied whole into the Compact folder of LaykovUI) is switched on here; its options are in its
    -- own panel, as in the original addon
    ----------------------------------------------------------------------
    local chkCompact = Check(pg4, L["Enable Compact Raid Frames"], function(v)
        ns.db.settings.compactFrames = v and true or false
        ns:Touch()
        ns:ApplyCompact(true)
    end)
    local hC = Label(pg4, L["Compact Raid Frames"], "GameFontNormalLarge")
    local hD = Label(pg4, L["DR Tracker"], "GameFontNormalLarge")
    local cnote = Label(pg4, L["The Compact Raid Frames addon (Laykov_Frames). Its options are in its own panel (the tab at the left of the screen) and in Interface > Raid Profiles. Turn the original CompactRaidFrame addon off in the addon list: this one replaces it."], "GameFontDisableSmall")
    cnote:SetWidth(360)
    cnote:SetJustifyH("LEFT")
    local cwarn = Label(pg4, "", "GameFontNormalSmall")
    cwarn:SetWidth(360)
    cwarn:SetJustifyH("LEFT")

    -- where they show: all the places, or only the kinds of instance ticked in the list
    local chkFilter = Check(pg4, L["Instance Size Type"], function(v)
        ns.db.settings.compactFilter = v and true or false
        ns:Touch()
        ns:ApplyCompact(true)
        ns.DRTracker:Apply()
        P:RefreshPvp()
    end)
    local box = CreateFrame("Frame", nil, pg4)
    box:SetSize(350, 214)
    box:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } })
    box:SetBackdropColor(0.03, 0.03, 0.03, 0.9)
    box:SetBackdropBorderColor(0.4, 0.34, 0.2, 1)
    local bt = Label(box, L["Instance Size Type"], "GameFontNormal")
    bt:SetPoint("TOPLEFT", 8, 18)
    local placeChecks = {}
    local PLACES = { { "arena", L["Arena"] }, { "battleground", L["Battleground"] }, { "none", L["No Instance"] },
        { "party", L["5 Man Dungeon"] }, { "raid10", L["10 Man Raid"] }, { "raid20", L["20 Man Raid"] },
        { "raid25", L["25 Man Raid"] }, { "raid40", L["40 Man Raid"] } }
    for i, p in ipairs(PLACES) do
        local key = p[1]
        local c = Check(box, p[2], function(v)
            ns.db.settings.compactWhere = ns.db.settings.compactWhere or {}
            ns.db.settings.compactWhere[key] = v and true or false
            ns:Touch()
            ns:ApplyCompact(true)
            ns.DRTracker:Apply()
        end)
        c:SetPoint("TOPLEFT", 6, -6 - (i - 1) * 26)
        placeChecks[key] = c
    end


    -- DR Tracker: diminishing returns of the controls on target / focus / you
    local chkDR = Check(pg4, L["Enable DR Tracker"], function(v)
        ns.db.settings.drtEnable = v and true or false
        ns:Touch()
        ns.DRTracker:Apply()
    end)
    local drChecks = {}
    local function DRCheck(text, key, x)
        local c = Check(pg4, text, function(v)
            ns.db.settings[key] = v and true or false
            ns:Touch()
            ns.DRTracker:Apply()
        end)
        c.x = x
        drChecks[key] = c
    end
    DRCheck(L["Target"], "drtTarget", 14)
    DRCheck(L["Focus"], "drtFocus", 94)
    DRCheck(L["Player"], "drtPlayer", 174)
    DRCheck(L["Party"], "drtParty", 264)
    local chkDRText = Check(pg4, L["Show text"], function(v)
        ns.db.settings.drtText = v and true or false
        ns:Touch()
        ns.DRTracker:Apply()
    end)
    local slDR = Slider(pg4, L["Icon size"], 16, 48, 1, 330, function(v)
        ns.db.settings.drtSize = v
        ns:Touch()
        ns.DRTracker:Apply()
    end, "%d")

    -- Arena Frames: the sArena_Reloaded addon stays enabled in the addon list; its frames are switched on here (no reload)
    local hA = Label(pg4, L["Arena Frames"], "GameFontNormalLarge")
    local chkArena = Check(pg4, L["Use sArena_Reloaded"], function(v)
        ns.db.settings.sArenaFrames = v and true or false
        ns:Touch()
        ns:ApplySArena()
        P:RefreshPvp()
    end)
    local aNote = Label(pg4, L["The arena enemy frames of the sArena_Reloaded addon (trinket, DR, cast bars, ...). Its options are in its own panel. Turn the original sArena addon off in the addon list: this one replaces it."], "GameFontDisableSmall")
    aNote:SetWidth(360)
    aNote:SetJustifyH("LEFT")
    local aWarn = Label(pg4, "", "GameFontNormalSmall")
    aWarn:SetWidth(360)
    aWarn:SetJustifyH("LEFT")

    -- three collapsible sections (the state is saved with the other ones)
    ns.db.settings.collapsed = ns.db.settings.collapsed or {}
    P.pvpRelayout = MakeSections(pg4, ns.db.settings.collapsed, {
        { key = "pvp_compact", title = L["Compact Raid Frames"], header = hC, h = 400, items = {
            { w = chkCompact, x = 14, dy = 26 }, { w = cnote, x = 18, dy = 54 }, { w = cwarn, x = 18, dy = 96 },
            { w = chkFilter, x = 14, dy = 130 }, { w = box, x = 14, dy = 182 } } },
        { key = "pvp_dr", title = L["DR Tracker"], header = hD, h = 130, items = {
            { w = chkDR, x = 14, dy = 26 }, { w = drChecks.drtTarget, x = 14, dy = 52 }, { w = drChecks.drtFocus, x = 94, dy = 52 },
            { w = drChecks.drtPlayer, x = 174, dy = 52 }, { w = drChecks.drtParty, x = 264, dy = 52 }, { w = chkDRText, x = 250, dy = 26 }, { w = slDR, x = 20, dy = 100 } } },
        { key = "pvp_arena", title = L["Arena Frames"], header = hA, h = 130, items = {
            { w = chkArena, x = 14, dy = 26 }, { w = aNote, x = 18, dy = 54 }, { w = aWarn, x = 18, dy = 100 } } },
    }, 6)

    function P:RefreshPvp()
        if not ns.db then return end
        local s = ns.db.settings
        chkDR:SetChecked(s.drtEnable and true or false)
        chkDRText:SetChecked(s.drtText ~= false)
        for key, c in pairs(drChecks) do c:SetChecked(s[key] and true or false) end
        slDR:Set(s.drtSize or 28)
        chkCompact:SetChecked(s.compactFrames and true or false)
        chkFilter:SetChecked(s.compactFilter and true or false)
        for key, c in pairs(placeChecks) do
            c:SetChecked(s.compactWhere and s.compactWhere[key] and true or false)
            if s.compactFilter then c:Enable() else c:Disable() end
        end
        if s.compactFilter then box:SetAlpha(1) else box:SetAlpha(0.5) end
        local text = ""
        -- (IsAddOnLoaded("CompactRaidFrame") is answered true by Laykov_Frames itself: ask the addon list instead)
        local _, _, _, origOn = GetAddOnInfo("CompactRaidFrame")
        if origOn then
            text = L["The original CompactRaidFrame addon is on: it is the one running. Turn it off and reload to use the built-in one."]
        elseif not CompactRaidFrameManager then
            text = L["Compact Raid Frames did not load: check that the Laykov_Frames addon and !!!ClassicAPI are installed and enabled."]
        end
        cwarn:SetText(text)
        chkArena:SetChecked(s.sArenaFrames and true or false)
        local _, _, _, origSArena = GetAddOnInfo("sArena")
        if origSArena then
            aWarn:SetText(L["The original sArena addon is on: turn it off and reload to use sArena_Reloaded."])
        elseif not _G.sArena then
            aWarn:SetText(L["Laykov_Sarena did not load: check that the Laykov_Sarena addon and !!!ClassicAPI are installed and enabled."])
        else
            aWarn:SetText("")
        end
    end

    local bRevert = Button(f, L["Revert All Changes"], 190, function()
        ns:Revert()
        ns.Print(L["Changes reverted."])
    end)
    bRevert:SetPoint("BOTTOMLEFT", 156, 16)
    local bSave = Button(f, L["Save"], 190, function() ns:SaveAndClose() end)
    bSave:SetPoint("BOTTOMRIGHT", -16, 16)

    -- collapse button (top left): hides the whole panel except its title bar, to see the game while editing
    local tg = CreateFrame("Button", nil, f)
    tg:SetSize(22, 22)
    tg:SetPoint("TOPLEFT", 10, -9)
    -- folded: the title (centered, a little higher) and the two buttons together above it; open: everything where it was
    local LIFT = 120   -- the folded bar also moves up this much (and comes back when it opens)
    local function Lift(dy)
        local pt, rel, rp, x, y = f:GetPoint()
        if not pt then return end
        f:ClearAllPoints()
        f:SetPoint(pt, rel, rp, x, y + dy)
    end
    local function Place(folded)
        tg:ClearAllPoints(); f.close:ClearAllPoints(); f.title:ClearAllPoints()
        if folded then
            tg:SetPoint("BOTTOM", f, "TOP", -15, 3)
            f.close:SetSize(26, 26)
            f.close:SetPoint("BOTTOM", f, "TOP", 15, 1)
            f.title:SetPoint("TOP", f, "TOP", 0, -9)
        else
            tg:SetPoint("TOPLEFT", 10, -9)
            f.close:SetSize(32, 32)
            f.close:SetPoint("TOPRIGHT", 3, 3)
            f.title:SetPoint("TOP", 0, -12)
        end
    end
    tg:SetNormalTexture("Interface\\Buttons\\UI-MinusButton-Up")
    tg:SetPushedTexture("Interface\\Buttons\\UI-MinusButton-Down")
    tg:SetHighlightTexture("Interface\\Buttons\\UI-PlusButton-Hilight", "ADD")
    local hidden, fullH = nil, nil
    local function SetCollapsed(on)
        if on == (hidden ~= nil) then return end
        if on then
            fullH = f:GetHeight()
            hidden = {}
            P:HidePopups()
            for _, c in ipairs({ f:GetChildren() }) do
                if c ~= tg and c ~= f.close and c ~= f.inner and c:IsShown() then hidden[#hidden + 1] = c; c:Hide() end
            end
            for _, r in ipairs({ f:GetRegions() }) do
                if r ~= f.title and r:IsShown() then hidden[#hidden + 1] = r; r:Hide() end
            end
            f.inner:Hide()
            f:SetHeight(38)
            Place(true)
            Lift(LIFT)
            tg:SetNormalTexture("Interface\\Buttons\\UI-PlusButton-Up")
            tg:SetPushedTexture("Interface\\Buttons\\UI-PlusButton-Down")
        else
            f:SetHeight(fullH or MAIN_H)
            for _, o in ipairs(hidden) do o:Show() end
            hidden = nil
            f.inner:Show()
            Place(false)
            Lift(-LIFT)
            tg:SetNormalTexture("Interface\\Buttons\\UI-MinusButton-Up")
            tg:SetPushedTexture("Interface\\Buttons\\UI-MinusButton-Down")
        end
    end
    tg:SetScript("OnClick", function() SetCollapsed(hidden == nil) end)
    tg:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(hidden and L["Show the panel"] or L["Hide the panel (to see the game while editing)"])
        GameTooltip:Show()
    end)
    tg:SetScript("OnLeave", function() GameTooltip:Hide() end)
    f:HookScript("OnHide", function() if hidden then SetCollapsed(false) end end)

    ----------------------------------------------------------------------
    -- Side bar: every entry shows one part of the pages above
    ----------------------------------------------------------------------
    -- Presets page: the layouts that come with the addon (other players' setups); "Load" installs a copy as a new layout
    local hP = Label(pg5, L["Presets"], "GameFontNormalLarge")
    hP:SetPoint("TOPLEFT", 14, -10)
    local pNote = Label(pg5, L["Ready-made layouts from other players. Loading one creates a new layout with its name: yours are never changed."], "GameFontDisableSmall")
    pNote:SetPoint("TOPLEFT", 14, -36)
    pNote:SetWidth(380)
    pNote:SetJustifyH("LEFT")
    local pEmpty = Label(pg5, L["There are no presets yet."], "GameFontDisable")
    pEmpty:SetPoint("TOPLEFT", 14, -90)
    local n = 0
    for _, s in ipairs((ns.shipped and ns.shipped.layouts) or {}) do
        if s.name and s.layout then
            local nm = s.name
            local row = CreateFrame("Frame", nil, pg5)
            row:SetSize(390, 34)
            row:SetPoint("TOPLEFT", 14, -80 - n * 40)
            row:SetBackdrop(BACKDROP)
            row:SetBackdropColor(0.03, 0.03, 0.03, 0.9)
            row:SetBackdropBorderColor(0.4, 0.34, 0.2, 1)
            local cls = s.class or ({ ["Laykov Profile"] = "PRIEST" })[nm]
            local t = Label(row, nm, "GameFontNormal")
            local tc = cls and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[cls]
            if tc then
                local ico = row:CreateTexture(nil, "ARTWORK")
                ico:SetSize(24, 24)
                ico:SetPoint("LEFT", 8, 0)
                ico:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
                ico:SetTexCoord(tc[1], tc[2], tc[3], tc[4])
                t:SetPoint("LEFT", ico, "RIGHT", 8, 0)
            else
                t:SetPoint("LEFT", 10, 0)
            end
            local b = Button(row, L["Load"], 90, function()
                local made = ns:InstallPreset(nm)
                if made then
                    ns.Print(string.format(L["Preset loaded as the layout \"%s\"."], made))
                    P:Refresh()
                end
            end)
            b:SetPoint("RIGHT", -6, 0)
            n = n + 1
        end
    end
    if n > 0 then pEmpty:Hide() end

    local VIEWS = {
        { text = L["Layouts"], page = 1 },
        { text = L["Unit Frames"], page = 2, keys = { "qol_unit" } },
        { text = L["Action Bars"], page = 2, keys = { "qol_bars" } },
        { text = L["Camera"], page = 2, keys = { "qol_cam" } },
        { text = L["Bags"], page = 2, keys = { "qol_bags" } },
        { text = L["Chat"], page = 2, keys = { "qol_chat" } },
        { text = L["Raid Frames"], page = 3, mode = "raid" },
        { text = L["Party Frames"], page = 3, mode = "party" },
        { text = L["PvP Raid Frames"], page = 4, keys = { "pvp_compact" } },
        { text = L["DR Tracker"], page = 4, keys = { "pvp_dr" } },
        { text = L["Arena Frames"], page = 4, keys = { "pvp_arena" } },
        { text = L["Misc"], page = 2, keys = { "qol_misc" } },
        -- these two sit at the bottom of the side bar
        { text = L["Presets"], page = 5, bottom = 1 },
        { text = L["Profiles"], page = 0, bottom = 0 },
    }
    local side = CreateFrame("Frame", nil, f)
    side:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -38)
    side:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 10, 16)
    side:SetWidth(122)
    local sep = f:CreateTexture(nil, "ARTWORK")
    sep:SetTexture(0.3, 0.25, 0.14, 1)
    sep:SetPoint("TOPLEFT", f, "TOPLEFT", 136, -38)
    sep:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 136, 16)
    sep:SetWidth(1)
    local sbtn = {}
    local top, profIdx = 0, nil
    for i, v in ipairs(VIEWS) do
        local b = Button(side, v.text, 122, function() P:ShowView(i) end)
        b:SetHeight(26)
        if v.bottom then
            b:SetPoint("BOTTOMLEFT", 0, v.bottom * 30)
        else
            b:SetPoint("TOPLEFT", 0, -top * 30)
            top = top + 1
        end
        if v.page == 0 then profIdx = i end
        sbtn[i] = b
    end
    -- the Profiles entry opens its own window (macros, keybinds and bar layouts) beside the panel
    sbtn[profIdx]:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(L["Profiles"], 1, 1, 1)
        GameTooltip:AddLine(L["Save and load macros, keybinds and bar layouts"], 0.6, 0.85, 1)
        GameTooltip:Show()
    end)
    sbtn[profIdx]:HookScript("OnLeave", function() GameTooltip:Hide() end)

    function P:ShowView(i)
        local v = VIEWS[i]
        if not v then return end
        local prof = _G.EMLProfiles
        if v.page == 0 then
            -- Profiles: the window opens beside the panel, the page that was showing stays
            if ns.Profiles and not (prof and prof:IsShown()) then ns.Profiles:Toggle() end
            self.view = i
            for k, b in ipairs(sbtn) do if k == i then b:LockHighlight() else b:UnlockHighlight() end end
            return
        end
        if prof and prof:IsShown() then prof:Hide() end
        self.view, self.tab = i, v.page
        local pages = { pg1, pg2, pg3, pg4, pg5 }
        for k, pg in ipairs(pages) do if k == v.page then pg:Show() else pg:Hide() end end
        local set
        if v.keys then set = {}; for _, k in ipairs(v.keys) do set[k] = true end end
        if v.page == 2 then
            q.only = set; P.qolRelayout(); qScroll:SetVerticalScroll(0)
        elseif v.page == 4 then
            pg4.only = set; P.pvpRelayout()
        elseif v.page == 3 then
            selCap:Hide(); selDD:Hide()
            selDD.handler(v.mode)
            hMain:SetText(v.mode == "party" and L["Party Frames"] or L["Raid Frames"])
            rScroll:SetVerticalScroll(0)
        end
        f:SetHeight((v.page == 1 and self.collapsed) and (MAIN_H - LIST_H) or MAIN_H)
        for k, b in ipairs(sbtn) do if k == i then b:LockHighlight() else b:UnlockHighlight() end end
    end
    P:ShowView(1)
end

-- Right-click window with every option of the selected element
local function BuildSelection()
    local pop = Window("EMLSelPanel", 380, 540, "", function(w) w:Hide() end)   -- (the window itself is passed in: "pop" does not exist yet here)
    P.pop = pop
    pop:SetFrameLevel(40)
    -- the options can be many: the content scrolls, the lock / reset / done row stays at the bottom
    local sf = CreateFrame("ScrollFrame", "EMLSelScroll", pop, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 10, -40)
    sf:SetPoint("BOTTOMRIGHT", -30, 74)
    local box = CreateFrame("Frame", nil, sf)
    box:SetSize(350, 520)
    sf:SetScrollChild(box)
    P.selBox = sf
    P.selContent = box

    local function EB(parent, w)
        local e = CreateFrame("EditBox", N(), parent, "InputBoxTemplate")
        e:SetSize(w, 20)
        e:SetAutoFocus(false)
        return e
    end
    local hPos = Header(box, L["Position"]); hPos:SetPoint("TOPLEFT", 6, -4)
    local hSize = Header(box, L["Size and opacity"]); hSize:SetPoint("TOPLEFT", 6, -56)
    local hFade = Header(box, L["Fade"]); hFade:SetPoint("TOPLEFT", 6, -162)
    local hEdit = Header(box, L["Edit mode"]); hEdit:SetPoint("TOPLEFT", 6, -314)
    local lx = Label(box, "X", "GameFontHighlightSmall"); lx:SetPoint("TOPLEFT", 6, -30)
    local ebX = EB(box, 56); ebX:SetPoint("LEFT", lx, "RIGHT", 8, 0)
    local ly = Label(box, "Y", "GameFontHighlightSmall"); ly:SetPoint("LEFT", ebX, "RIGHT", 10, 0)
    local ebY = EB(box, 56); ebY:SetPoint("LEFT", ly, "RIGHT", 8, 0)
    local function ApplyXY()
        local e = ns.selected
        if not e or ns:IsLocked(e) then return end
        local x, yy = tonumber(ebX:GetText()), tonumber(ebY:GetText())
        if x and yy and not (e.secure and InCombatLockdown()) then
            ns:Capture(e); ns:Unmanage(e)
            ns:PlaceTopLeft(e, x, yy)
            ns:Touch()
        end
        ebX:ClearFocus(); ebY:ClearFocus()
        P:RefreshSelection()
    end
    ebX:SetScript("OnEnterPressed", ApplyXY)
    ebY:SetScript("OnEnterPressed", ApplyXY)
    ebX:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
    ebY:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
    P.ebX, P.ebY = ebX, ebY

    local prev
    for i, n in ipairs({ { "<", -1, 0 }, { ">", 1, 0 }, { "^", 0, 1 }, { "v", 0, -1 } }) do
        local b = Button(box, n[1], 26, function()
            if ns.selected then
                local k = IsShiftKeyDown() and 10 or 1
                ns:Nudge(ns.selected, n[2] * k, n[3] * k)
                P:RefreshSelection()
            end
        end)
        if i == 1 then b:SetPoint("LEFT", ebY, "RIGHT", 12, 0) else b:SetPoint("LEFT", prev, "RIGHT", 2, 0) end
        prev = b
    end

    local slScale = Slider(box, L["Scale"], 0.5, 2, 0.05, 330, function(v)
        if ns.selected then ns:SetScale(ns.selected, v) end
    end, "%.2f")
    slScale:SetPoint("TOPLEFT", 10, -100)
    local slAlpha = Slider(box, L["Opacity"], 0.1, 1, 0.05, 330, function(v)
        local e = ns.selected
        if e then ns:FD(e.key, true).alpha = v; ns:Touch(); ns:ApplyAlpha(e) end
    end, "%.2f")
    slAlpha:SetPoint("TOPLEFT", 10, -140)
    local chkFade = Check(box, L["Fade out when idle"], function(v)
        local e = ns.selected
        if e then ns:FD(e.key, true).fade = v or nil; e.lastShow = GetTime(); ns:Touch(); if not v then ns:ApplyAlpha(e) end end
    end)
    chkFade:SetPoint("TOPLEFT", 2, -180)
    local slFade = Slider(box, L["Faded opacity"], 0, 1, 0.05, 330, function(v)
        local e = ns.selected
        if e then ns:FD(e.key, true).fadeAlpha = v; ns:Touch() end
    end, "%.2f")
    slFade:SetPoint("TOPLEFT", 10, -224)
    local chkCombat = Check(box, L["Stay visible in combat"], function(v)
        local e = ns.selected
        if e then ns:FD(e.key, true).fadeCombat = v; ns:Touch() end
    end)
    chkCombat:SetPoint("TOPLEFT", 2, -290)
    local slDelay = Slider(box, L["Hide after (seconds)"], 0, 30, 1, 330, function(v)
        local e = ns.selected
        if e then ns:FD(e.key, true).fadeDelay = (v > 0) and v or nil; ns:Touch(); e.lastShow = GetTime() end   -- the wait starts now
    end, "%d")
    slDelay:SetPoint("TOPLEFT", 10, -268)
    local chkMouse = Check(box, L["Show on mouseover"], function(v)
        local e = ns.selected
        if e then ns:FD(e.key, true).fadeMouse = v; ns:Touch() end
    end)
    chkMouse:SetPoint("TOPLEFT", 190, -290)

    -- 0% to 100%; untouched it stays at 100% (the look the layout always had)
    local slOv = Slider(box, L["Layout opacity"], 0, 100, 1, 330, function(v)
        local e = ns.selected
        if e then ns:FD(e.key, true).ovAlpha = v / 100; ns:Touch(); ns:RestyleOverlays() end
    end, "%d%%")
    slOv:SetPoint("TOPLEFT", 10, -352)

    local optBox = CreateFrame("Frame", nil, box)
    optBox:SetPoint("TOPLEFT", 0, -386)
    optBox:SetSize(350, 250)
    P.optBox = optBox

    local bResetSel = Button(pop, L["Reset this element"], 160, function()
        if ns.selected then ns:ResetEntry(ns.selected); P:RefreshSelection() end
    end)
    bResetSel:SetPoint("BOTTOMLEFT", 14, 12)
    local bDone = Button(pop, L["Done"], 100, function() pop:Hide() end)
    bDone:SetPoint("BOTTOMRIGHT", -14, 12)
    local chkLock = Check(pop, L["Lock frame"], function(v)
        if ns.selected then ns:SetLocked(ns.selected, v) end
    end)
    chkLock:SetPoint("BOTTOMLEFT", 10, 40)
    P.sel = { slDelay = slDelay, slOv = slOv, slScale = slScale, slAlpha = slAlpha, chkFade = chkFade, slFade = slFade,
        chkCombat = chkCombat, chkMouse = chkMouse, chkLock = chkLock }
end

-- Skin & chat window (opened from the Menu button)
local function BuildSkin()
    local sp = Window("EMLSkinPanel", 380, 565, L["Skin & Chat"], function(w) w:Hide() end)
    P.skin = sp
    sp:SetPoint("CENTER", UIParent, "CENTER", 260, 0)
    sp:SetFrameLevel(40)
    local box = CreateFrame("Frame", nil, sp)
    box:SetPoint("TOPLEFT", 10, -40)
    box:SetPoint("BOTTOMRIGHT", -10, 10)

    local chkSkin = Check(box, L["Retail action bar style"], function(v)
        ns:Layout().skin.bars = v; ns:Touch(); ns.ActionBars:Apply()
    end)
    chkSkin:SetPoint("TOPLEFT", 0, -2)
    local capHK = Label(box, L["Keybind text position"], "GameFontHighlightSmall")
    capHK:SetPoint("TOPLEFT", 8, -32)
    local ddHK = Dropdown(box, 200)
    ddHK:SetPoint("TOPLEFT", 8, -46)
    ddHK:SetItems({ { value = "TOPRIGHT", text = L["Top right"] }, { value = "TOPLEFT", text = L["Top left"] },
        { value = "BOTTOMRIGHT", text = L["Bottom right"] }, { value = "BOTTOMLEFT", text = L["Bottom left"] } })
    ddHK.handler = function(v) ns:Layout().skin.hotkeyPos = v; ns:Touch(); ns.ActionBars:Apply() end
    local note = Label(box, L["Turning the style off fully needs /reload."], "GameFontDisableSmall")
    note:SetPoint("TOPLEFT", 8, -78)
    local bKey = Button(box, L["Quick Keybind Mode"], 200, function() ns.Keybind:Start() end)
    bKey:SetPoint("TOPLEFT", 8, -96)

    local slSize = Slider(box, L["Button size"], 28, 72, 1, 330, function(v)
        ns:Layout().skin.buttonSize = v; ns:Touch(); ns.ActionBars:Apply()
    end, "%d")
    slSize:SetPoint("TOPLEFT", 10, -142)
    local slBg = Slider(box, L["Slot background opacity"], 0, 1, 0.05, 330, function(v)
        ns:Layout().skin.bgAlpha = v; ns:Touch(); ns.ActionBars:Apply()
    end, "%.2f")
    slBg:SetPoint("TOPLEFT", 10, -186)
    local secChat = Label(box, L["Chat Edit Box"])
    secChat:SetPoint("TOPLEFT", 4, -226)
    local chatBox = CreateFrame("Frame", nil, box)
    chatBox:SetPoint("TOPLEFT", 0, -244)
    chatBox:SetSize(350, 250)
    P.chatBox = chatBox
    P.p4 = { slSize = slSize, slBg = slBg, chkSkin = chkSkin, ddHK = ddHK }
end

function P:ToggleSkin()
    if self.skin:IsShown() then self.skin:Hide() else self:Refresh(); self.skin:Show() end
end

function P:HidePopups()
    if self.pop then self.pop:Hide() end
    if self.skin then self.skin:Hide() end
    -- an open dropdown list (layouts...) must not stay on the screen when the edit mode closes
    if menu then menu:Hide() end
    if catcher then catcher:Hide() end
end

function P:OpenSelection(entry)
    if not self.pop then return end
    ns.selected = entry
    self:RefreshSelection()
    local o = ns.overlays[entry.key]
    local pop = self.pop
    local W, H = UIParent:GetWidth(), UIParent:GetHeight()
    local pw, ph = pop:GetWidth(), pop:GetHeight()
    local x, y = (W - pw) / 2, (H + ph) / 2
    if o and o:GetRight() then
        -- Fixed screen position: anchoring to the overlay would make the window follow it
        -- when the scale changes, moving the slider away from under the mouse.
        x = o:GetRight() + 10
        if x + pw > W then x = o:GetLeft() - 10 - pw end
        y = o:GetTop()
    end
    x = math.max(0, math.min(x, W - pw))
    y = math.max(ph, math.min(y, H))
    pop:ClearAllPoints()
    pop:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
    pop:Show()
end

--------------------------------------------------------------------------
-- Refresh
--------------------------------------------------------------------------
function P:RefreshSelection()
    local e = ns.selected
    if not self.pop then return end
    local s = self.sel
    if not e then
        self.selBox:Hide()
        self.pop.title:SetText(L["Nothing selected"])
        return
    end
    self.selBox:Show()
    self.pop.title:SetText(e.label)
    local d = ns:FD(e.key) or {}
    local f = e:Frame()
    local x, y = d.x, d.y
    if f and f:GetLeft() then
        local k = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
        x, y = (e.corner == "TOPRIGHT" and f:GetRight() or f:GetLeft()) * k, f:GetTop() * k
        if e.ovPrefixes and ns.EntryBox then
            local L2, R2, T2 = ns.EntryBox(e)
            if L2 then x, y = R2, T2 end
        end
    end
    self.ebX:SetText(x and floor(x + 0.5) or "")
    self.ebY:SetText(y and floor(y + 0.5) or "")
    s.slScale:Set(d.scale or (f and f:GetScale()) or 1)
    s.slAlpha:Set(d.alpha or 1)
    s.slOv:Set((d.ovAlpha or 1) * 100)
    s.chkFade:SetChecked(d.fade and true or false)
    s.slFade:Set(d.fadeAlpha or 0.25)
    s.slDelay:Set(d.fadeDelay or 0)
    s.chkCombat:SetChecked(d.fadeCombat ~= false)
    s.chkMouse:SetChecked(d.fadeMouse and true or false)
    s.chkLock:SetChecked(d.locked and true or false)
    local oy = FillOptions(self.optBox, e, 0)
    self.selContent:SetHeight(386 + (-(oy or 0)) + 24)   -- grows with the number of options: scrolls when taller than the window
end

function P:Refresh()
    if not self.frame then return end
    if self.RefreshRaid then self:RefreshRaid() end
    if self.RefreshPvp then self:RefreshPvp() end
    local db = ns.db
    local items = {}
    for _, name in ipairs(ns:LayoutNames()) do
        items[#items + 1] = { value = name, onRename = function() P:ShowLayoutConfig(name) end, onDelete = not ns.PROTECTED[name] and function() P.layoutToDelete = name; StaticPopup_Show("EML_DELETELAYOUT", name) end or nil,
            text = name .. (name == db.default and "  [" .. L["account default"] .. "]" or "") }
    end
    items[#items + 1] = { text = "+ " .. L["New Layout"], func = function() NewLayout(false) end }
    items[#items + 1] = { text = L["Import"], func = function() ns:ShowShare("import") end }
    items[#items + 1] = { text = L["Share"], func = function() ns:ShowShare("export") end }
    self.ddLayout:SetItems(items)
    self.ddLayout:SetValue(ns:ActiveName())
    local s, t = db.settings, self.top
    t.chkSnap:SetChecked(s.snap); t.chkGrid:SetChecked(s.grid); t.chkGridSnap:SetChecked(s.gridSnap)
    t.slGrid:Set(s.gridSize); t.slOv:Set(s.overlayAlpha * 100)
    local skin = ns:Layout().skin
    self.p4.slBg:Set(skin.bgAlpha or 0.5); self.p4.slSize:Set(skin.buttonSize or 38); self.p4.chkSkin:SetChecked(skin.bars)
    self.p4.ddHK:SetValue(skin.hotkeyPos)
    local qo, w = ns:Layout().qol, self.qol
    w.chkCC:SetChecked(qo.classColor); w.chkNC:SetChecked(qo.nameColor); w.chkNB:SetChecked(qo.nameBgHidden); w.chkCP:SetChecked(qo.classPortrait); w.ddE:SetValue(qo.eliteFrame or 1)
    w.ddH:SetValue(qo.healthFmt); w.ddP:SetValue(qo.powerFmt)
    w.chkShort:SetChecked(qo.shortNum); w.slTxt:Set(qo.textSize)
    w.chkHK:SetChecked(skin.hideHotkey); w.chkMacro:SetChecked(skin.hideMacro); w.chkRetail:SetChecked(skin.bars)
    w.chkCL:SetChecked(db.settings.clearCombatLog)
    w.chkMail:SetChecked(db.settings.mailOpenAll); w.chkMBF:SetChecked(db.settings.mbfEnabled); w.chkID:SetChecked(db.settings.idTip); w.chkDTB:SetChecked(db.settings.dispelBuff); w.chkScroll:SetChecked(db.settings.chatScrollButtons); w.chkHideBtn:SetChecked(db.settings.chatHideButtons); w.chkCopy:SetChecked(db.settings.chatCopy); w.chkLinks:SetChecked(db.settings.chatLinks); w.chkUnify:SetChecked(db.settings.unifyBags); w.chkSort:SetChecked(db.settings.sortButton); w.chkGuild:SetChecked(db.settings.guildBank); w.chkKP:SetChecked(db.settings.castOnPress); w.chkFlash:SetChecked(db.settings.buttonFlash)
    w.chkCCol:SetChecked(db.settings.chatClassColor); w.chkCIco:SetChecked(db.settings.chatClassIcon)
    w.chkBulk:SetChecked(db.settings.bulkBuy); w.slBulk:Set(db.settings.bulkBuyQty or 255)
    w.slCam:Set(db.settings.cameraFactor or tonumber(GetCVar("cameraDistanceMaxFactor")) or 1)
    for key, chk in pairs(self.rows) do
        local e = ns.entryByKey[key]
        chk:SetChecked(not ns:IsHidden(e) and (not e.blizzToggle or ns:GetBlizzBar(e.blizzToggle)))
    end
    FillOptions(self.chatBox, ns.entryByKey.chatedit, 0)
    self:RefreshSelection()
end

function P:Init()
    DefineDialogs()
    BuildMain()
    BuildSelection()
    BuildSkin()
end

-- ===== Import / Export window (merged from Share.lua) =====
do
local WHITE = "Interface\\Buttons\\WHITE8X8"
local BACKDROP = { bgFile = WHITE, edgeFile = WHITE, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } }
local function Label(parent, text, font)
    local f = parent:CreateFontString(nil, "OVERLAY", font or "GameFontNormal")
    f:SetText(text)
    return f
end
local wid = 0
local function N() wid = wid + 1; return "EMLSH" .. wid end
local function Button(parent, text, w, onClick)
    if w >= 150 then return ns.FlatButton(parent, text, w, 22, onClick, N()) end
    local b = CreateFrame("Button", N(), parent, "UIPanelButtonTemplate")
    b:SetSize(w, 22)
    local orig = b.SetText
    function b.SetText(self, t) orig(self, t); ns.FitText(self:GetFontString(), self:GetWidth() - 20) end
    b:SetText(text)
    b:SetScript("OnClick", onClick)
    return b
end

--------------------------------------------------------------------------
-- Import / Export window
--------------------------------------------------------------------------
local share
function ns:ShowShare(mode)
    if not share then
        share = CreateFrame("Frame", "EMLShare", UIParent)
        share:SetSize(520, 340)
        share:SetPoint("CENTER")
        share:SetFrameStrata("FULLSCREEN_DIALOG")
        share:SetFrameLevel(100)
        share:SetBackdrop(BACKDROP)
        share:SetBackdropColor(0.06, 0.055, 0.05, 0.98)
        share:SetBackdropBorderColor(0.55, 0.45, 0.2, 1)
        share:EnableMouse(true)
        share.title = Label(share, "", "GameFontNormalLarge")
        share.title:SetPoint("TOP", 0, -12)
        local close = CreateFrame("Button", nil, share, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", 2, 2)
        local sf = CreateFrame("ScrollFrame", "EMLShareScroll", share, "UIPanelScrollFrameTemplate")
        sf:SetPoint("TOPLEFT", 16, -40)
        sf:SetPoint("BOTTOMRIGHT", -36, 80)
        local eb = CreateFrame("EditBox", nil, sf)
        eb:SetMultiLine(true)
        eb:SetFontObject(ChatFontNormal)
        eb:SetWidth(460)
        eb:SetAutoFocus(false)
        eb:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
        sf:SetScrollChild(eb)
        share.eb = eb
        share.nameLbl = Label(share, L["New layout name (optional):"], "GameFontHighlightSmall")
        share.nameLbl:SetPoint("BOTTOMLEFT", 18, 54)
        share.name = CreateFrame("EditBox", N(), share, "InputBoxTemplate")
        share.name:SetSize(200, 20)
        share.name:SetAutoFocus(false)
        share.name:SetPoint("LEFT", share.nameLbl, "RIGHT", 10, 0)
        share.name:SetMaxLetters(24)
        share.go = Button(share, L["Import"], 140, function()
            if share.mode == "pimport" then
                local ok, err = ns:ImportProfiles(share.eb:GetText())
                if ok then
                    ns.Print(string.format(L["Profiles imported: %d."], ns.importedProfiles or 0))
                    share:Hide()
                else
                    ns.Print(err or L["Invalid import string."])
                end
                return
            end
            local ok, err = ns:ImportLayout(share.eb:GetText(), share.name:GetText())
            if ok then
                ns.Print(L["Layout imported."])
                share:Hide()
            else
                ns.Print(err or L["Invalid import string."])
            end
        end)
        share.go:SetPoint("BOTTOMLEFT", 16, 16)
        local c = Button(share, L["Close"], 140, function() share:Hide() end)
        c:SetPoint("BOTTOMRIGHT", -16, 16)
        eb:SetScript("OnTextChanged", function(self, user)
            if (share.mode == "export" or share.mode == "pexport") and user then
                self:SetText(share.text or "")
                self:HighlightText()
            end
        end)
    end
    share.mode = mode
    if mode == "export" or mode == "pexport" then
        if mode == "pexport" then
            share.title:SetText(L["Export profiles"])
            share.text = ns:ExportProfiles() or ""
        else
            share.title:SetText(L["Export layout"] .. ": " .. ns:ActiveName())
            share.text = ns:ExportLayout(ns:ActiveName()) or ""
        end
        share.eb:SetText(share.text)
        share.nameLbl:Hide(); share.name:Hide(); share.go:Hide()
        share:Show()
        share.eb:SetFocus()
        share.eb:HighlightText()
    else
        share.title:SetText(mode == "pimport" and L["Import profiles"] or L["Import layout"])
        share.text = ""
        share.eb:SetText("")
        if mode == "pimport" then share.nameLbl:Hide(); share.name:Hide() else share.nameLbl:Show(); share.name:Show() end
        share.go:Show()
        share.name:SetText("")
        share:Show()
        share.eb:SetFocus()
    end
end
end
