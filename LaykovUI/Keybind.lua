local ADDON, ns = ...
local L = ns.L

-- Quick Keybind Mode: hover an action button and press a key to bind it.
local KB = {}
ns.Keybind = KB
KB.active = false

local WHITE = "Interface\\Buttons\\WHITE8X8"
local MODIFIERS = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true }
local MOUSE = { MiddleButton = "BUTTON3", Button4 = "BUTTON4", Button5 = "BUTTON5" }

local overlays, hovered = {}, nil
local catcher, banner

local function CommandFor(btn)
    return btn.emlCommand
end

local function Keys(btn)
    local t = { GetBindingKey(CommandFor(btn)) }
    local out = {}
    for _, k in ipairs(t) do out[#out + 1] = GetBindingText(k, "KEY_") end
    return out
end

local function ActionName(btn)
    local ok, name = pcall(function()
        local action = btn.action or (ActionButton_GetPagedID and ActionButton_GetPagedID(btn))
        if not action then return nil end
        local kind, id = GetActionInfo(action)
        if kind == "spell" then return (GetSpellInfo(id)) end
        if kind == "item" then return (GetItemInfo(id)) end
        if kind == "macro" then return (GetMacroInfo(id)) end
        return GetActionText(action)
    end)
    return ok and name or nil
end

-- Box shown next to the hovered button with everything bound to it
local tip
local function ShowTip(o)
    if not tip then
        tip = CreateFrame("Frame", nil, UIParent)
        tip:SetFrameStrata("TOOLTIP")
        tip:SetFrameLevel(100)
        tip:SetClampedToScreen(true)   -- never leaves the screen
        tip:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } })
        tip:SetBackdropColor(0.05, 0.04, 0.032, 0.96)
        tip:SetBackdropBorderColor(0.5, 0.42, 0.24, 1)
        tip.body = tip:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        tip.body:SetPoint("TOPLEFT", 8, -7)
        tip.body:SetJustifyH("LEFT")
    end
    if not o then tip:Hide() return end
    local btn = o.btn
    local keys = Keys(btn)
    if #keys == 0 then
        tip.body:SetText("|cff999999" .. L["No keybind"] .. "|r")
    else
        tip.body:SetText(L["Keybinds"] .. ":  |cffffd100" .. table.concat(keys, "|r,  |cffffd100") .. "|r")
    end
    tip:SetSize(tip.body:GetStringWidth() + 16, tip.body:GetHeight() + 14)
    tip:ClearAllPoints()
    -- anchor by the side the button is on, so a button at the screen edge keeps the box inside
    local cx = (btn:GetCenter() or 0) * btn:GetEffectiveScale()
    local sw = UIParent:GetWidth() * UIParent:GetEffectiveScale()
    local top = (btn:GetTop() or 0) * btn:GetEffectiveScale()
    local sh = UIParent:GetHeight() * UIParent:GetEffectiveScale()
    local vert, rel = "BOTTOM", "TOP"
    if top > sh - 80 then vert, rel = "TOP", "BOTTOM" end
    if cx > sw * 0.7 then
        tip:SetPoint(vert .. "RIGHT", btn, rel .. "RIGHT", 0, vert == "BOTTOM" and 8 or -8)
    elseif cx < sw * 0.3 then
        tip:SetPoint(vert .. "LEFT", btn, rel .. "LEFT", 0, vert == "BOTTOM" and 8 or -8)
    else
        tip:SetPoint(vert, btn, rel, 0, vert == "BOTTOM" and 8 or -8)
    end
    tip:Show()
end

local function Refresh(o)
    if o == hovered then ShowTip(o) end
    -- no colored fill: only a thin neutral border, gold when hovered
    if o == hovered then
        o:SetBackdropColor(1, 0.82, 0, 0.22)
        o:SetBackdropBorderColor(1, 0.82, 0, 1)
    else
        o:SetBackdropColor(0, 0, 0, 0)
        o:SetBackdropBorderColor(0.85, 0.85, 0.85, 0.55)
    end
end

local function RefreshAll()
    for _, o in ipairs(overlays) do Refresh(o) end
end

local function Build()
    if catcher then return end
    catcher = CreateFrame("Frame", "EMLKeybindCatcher", UIParent)
    catcher:SetAllPoints(UIParent)
    catcher:SetFrameStrata("TOOLTIP")
    catcher:SetFrameLevel(1)
    catcher:EnableKeyboard(true)
    catcher:Hide()

    banner = CreateFrame("Frame", nil, catcher)
    banner:SetSize(520, 64)
    banner:SetPoint("TOP", UIParent, "TOP", 0, -120)
    banner:SetFrameLevel(50)
    banner:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } })
    banner:SetBackdropColor(0.05, 0.05, 0.07, 0.92)
    banner:SetBackdropBorderColor(1, 0.82, 0, 1)
    banner.title = banner:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    banner.title:SetPoint("TOP", 0, -8)
    banner.title:SetText(L["Quick Keybind Mode"])
    banner.help = banner:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    banner.help:SetPoint("TOP", banner.title, "BOTTOM", 0, -4)
    banner.help:SetText(L["Hover a button and press a key. ESC clears the hovered button, or exits."])
    local done = CreateFrame("Button", nil, banner, "UIPanelButtonTemplate")
    done:SetSize(70, 20)
    done:SetPoint("TOPRIGHT", -6, -6)
    done:SetText(L["Done"])
    done:SetScript("OnClick", function() KB:Stop() end)

    local function Bind(key)
        if not hovered then return end
        if InCombatLockdown() then ns.Print(L["Cannot change keybinds in combat."]) return end
        local cmd = CommandFor(hovered.btn)
        if key == "ESCAPE" then
            local a, b = GetBindingKey(cmd)
            if a then SetBinding(a) end
            if b then SetBinding(b) end
        else
            SetBinding(key)          -- free the key from whatever it had
            SetBinding(key, cmd)
        end
        SaveBindings(GetCurrentBindingSet())
        RefreshAll()
    end

    catcher:SetScript("OnKeyDown", function(self, key)
        if MODIFIERS[key] then return end
        if key == "ESCAPE" then
            if hovered then Bind("ESCAPE") else KB:Stop() end
            return
        end
        local prefix = ""
        if IsAltKeyDown() then prefix = prefix .. "ALT-" end
        if IsControlKeyDown() then prefix = prefix .. "CTRL-" end
        if IsShiftKeyDown() then prefix = prefix .. "SHIFT-" end
        Bind(prefix .. key)
    end)
    -- the mouse wheel can be bound too (wheel up / down, with modifiers)
    catcher:EnableMouseWheel(true)
    catcher:SetScript("OnMouseWheel", function(self, delta)
        local prefix = ""
        if IsAltKeyDown() then prefix = prefix .. "ALT-" end
        if IsControlKeyDown() then prefix = prefix .. "CTRL-" end
        if IsShiftKeyDown() then prefix = prefix .. "SHIFT-" end
        Bind(prefix .. (delta > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN"))
    end)
    catcher.Bind = Bind
end

-- micro menu buttons -> the binding that toggles their window (a CLICK binding when the client has no such command)
local MICRO = {
    CharacterMicroButton = "TOGGLECHARACTER0", SpellbookMicroButton = "TOGGLESPELLBOOK",
    TalentMicroButton = "TOGGLETALENTS", AchievementMicroButton = "TOGGLEACHIEVEMENT",
    QuestLogMicroButton = "TOGGLEQUESTLOG", SocialsMicroButton = "TOGGLESOCIAL",
    PVPMicroButton = "TOGGLECHARACTER4", LFDMicroButton = "TOGGLELFGPARENT",
    MainMenuMicroButton = "TOGGLEGAMEMENU", HelpMicroButton = "TOGGLEHELP",
}
local MICRO_ORDER = { "CharacterMicroButton", "SpellbookMicroButton", "TalentMicroButton", "AchievementMicroButton",
    "QuestLogMicroButton", "SocialsMicroButton", "PVPMicroButton", "LFDMicroButton", "MainMenuMicroButton", "HelpMicroButton" }

local function MakeOverlay(btn)
    local o = CreateFrame("Button", nil, UIParent)
    o.btn = btn
    o:SetFrameStrata("TOOLTIP")
    o:SetFrameLevel(20)
    o:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } })
    o:SetBackdropBorderColor(0.85, 0.85, 0.85, 0.55)
    o:RegisterForClicks("AnyUp")
    o:SetScript("OnEnter", function(self)
        if not self.btn:IsVisible() then return end
        hovered = self; Refresh(self)
    end)
    o:SetScript("OnLeave", function(self)
        if hovered == self then hovered = nil; ShowTip(nil) end
        Refresh(self)
    end)
    o:SetScript("OnClick", function(self, button)
        local m = MOUSE[button]
        if m then
            hovered = self
            catcher.Bind((IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "") ..
                (IsShiftKeyDown() and "SHIFT-" or "") .. m)
        end
    end)
    o:Hide()
    overlays[#overlays + 1] = o
    return o
end

local function BuildOverlays()
    if #overlays > 0 then return end
    ns.ActionBars:ForEachButton(function(btn, bar, i)
        btn.emlCommand = bar.binding and (bar.binding .. i) or ("CLICK " .. btn:GetName() .. ":LeftButton")
        MakeOverlay(btn)
    end)
    for _, name in ipairs(MICRO_ORDER) do
        local btn = _G[name]
        if btn then
            local cmd = MICRO[name]
            if not (cmd and _G["BINDING_NAME_" .. cmd]) then cmd = "CLICK " .. name .. ":LeftButton" end
            btn.emlCommand = cmd
            MakeOverlay(btn).micro = true
        end
    end
end

function KB:Start()
    if self.active then return end
    Build()
    BuildOverlays()
    self.active = true
    self.wasEditing = ns.editing
    -- every slot of every bar is shown while binding: empty slots, hidden bars, faded bars
    -- (the bars that are off in Interface > Action Bars are switched on for it: they are switched off again at the end)
    self.wasOff = self.wasOff or {}
    for _, e in ipairs(ns.entries) do
        if e.blizzToggle and not ns:GetBlizzBar(e.blizzToggle) then self.wasOff[e.blizzToggle] = true end
    end
    ns.kbAll, ns.ActionBars.kbAll = true, true
    ns.ActionBars:Apply()
    for _, e in ipairs(ns.entries) do if e.grid or e.key == "micro" then ns:ApplyAlpha(e) end end
    if ns.editing and ns.SetEditVisible then ns:SetEditVisible(false) end
    for _, o in ipairs(overlays) do
        local b = o.btn
        o:ClearAllPoints()
        if o.micro then
            -- a micro button is much taller than its icon: the box only covers the icon (the lower part)
            local w = b:GetWidth()
            o:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 2)
            o:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", 0, 2 + w * 1.2)
        else
            o:SetAllPoints(b)
        end
        -- only buttons that are really on screen (a hidden pet/stance button must not steal the hover)
        if b:IsVisible() and b:GetAlpha() > 0 then o:Show() else o:Hide() end
        Refresh(o)
    end
    catcher:Show()
    ns.Print(L["Quick Keybind Mode enabled."])
end

-- the switches cannot change in combat: then it is done when the fight ends
local function RestoreBars()
    if not KB.wasOff or KB.active or InCombatLockdown() then return end
    for idx in pairs(KB.wasOff) do ns:SetBlizzBar(idx, false) end
    KB.wasOff = nil
end
local regen = CreateFrame("Frame")
regen:RegisterEvent("PLAYER_REGEN_ENABLED")
regen:SetScript("OnEvent", RestoreBars)

function KB:Stop()
    if not self.active then return end
    self.active, hovered = false, nil
    ShowTip(nil)
    catcher:Hide()
    for _, o in ipairs(overlays) do o:Hide() end
    ns.kbAll, ns.ActionBars.kbAll = false, false
    RestoreBars()
    ns.ActionBars:Apply()
    for _, e in ipairs(ns.entries) do if e.grid or e.key == "micro" then ns:ApplyAlpha(e) end end
    if self.wasEditing and ns.editing and ns.SetEditVisible then ns:SetEditVisible(true) end
end

function KB:Toggle()
    if self.active then self:Stop() else self:Start() end
end
