local ADDON, ns = ...
local L = ns.L

-- Raid frames in the style of ElvUI / Grid2: flat health bars (class colored or one single color), name + status texts,
-- role / leader / raid target icons, debuff icons, boss debuffs from the WotLK raids, icon slots in the corners for the
-- buffs you choose, a row of defensive cooldown icons, highlights, a color flash on the member you are casting on,
-- and range fade. They use the fixed units raid1 .. raid40 (secure unit buttons + unit watch): they work in combat.
-- OmniCD (party cooldown tracker) only knows the unit frames of a list of addons: ours are added to that list, and it is
-- told to look again when the frames are laid out
local function RegisterOmniCD()
    local NS = _G.OmniCD
    local E = NS and NS[1]
    if not (E and E.unitFrameData) or E.emlRegistered then return end
    E.emlRegistered = true
    for _, d in ipairs({ { "LaykovUI", "EMLPartyUnit", "unit", 1, 5 }, { "LaykovUI-Raid", "EMLRaidUnit", "unit", 1, 40 } }) do
        table.insert(E.unitFrameData, d)
    end
    if E.isEnabled and E.UnitFrames then pcall(E.UnitFrames, E) end   -- it had already read its list
end
RegisterOmniCD()

local omniPending
local function NotifyOmniCD()
    RegisterOmniCD()
    local NS = _G.OmniCD
    local P = NS and NS[1] and NS[1].Party
    if not P or not P.UpdatePosition or omniPending then return end
    omniPending = true
    ns:After(0.5, function()
        omniPending = nil
        if not P.disabled then pcall(P.UpdatePosition, P) end
    end)
end

-- "Set Focus" is protected: run by a menu that an addon opened it only blocks the addon. An invisible secure button lies over
-- that row of our menus and does it instead. It cannot be placed over the menu in combat, so it goes the other way round: the
-- unit button's secure snippet places the holder (the size of the menu, with the button at the row) and the menu goes there.
local focusHolder, focusRow
local function FocusHolder()
    if focusHolder then return focusHolder end
    local h = CreateFrame("Frame", "EMLSetFocusHolder", UIParent, "SecureFrameTemplate")
    h:SetSize(170, 270)   -- (a usual menu; every menu opened out of combat sets the real size)
    h:SetFrameStrata("TOOLTIP")
    h:SetClampedToScreen(true)
    h:Hide()
    local f = CreateFrame("Button", nil, h, "SecureActionButtonTemplate")
    f:SetSize(145, UIDROPDOWNMENU_BUTTON_HEIGHT)
    f:SetPoint("TOPLEFT", 15, -UIDROPDOWNMENU_BORDER_HEIGHT - UIDROPDOWNMENU_BUTTON_HEIGHT)   -- the row under the name
    f:SetAttribute("type", "focus")
    f:RegisterForClicks("AnyUp")
    f:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    f:SetScript("OnEnter", function() CloseDropDownMenus(2); UIDropDownMenu_StopCounting(DropDownList1) end)
    f:SetScript("OnLeave", function() UIDropDownMenu_StartCounting(DropDownList1) end)
    f:HookScript("OnClick", function() CloseDropDownMenus() end)
    SecureHandlerSetFrameRef(f, "holder", h)
    SecureHandlerWrapScript(f, "OnClick", h, [[ self:GetFrameRef("holder"):Hide() ]])
    SecureHandlerSetFrameRef(h, "row", f)
    -- in combat only the snippets can hide it
    DropDownList1:HookScript("OnHide", function() if not InCombatLockdown() then h:Hide() end end)
    -- a menu that was open when the combat starts: closed while the button can still be hidden with it
    h:RegisterEvent("PLAYER_REGEN_DISABLED")
    h:SetScript("OnEvent", function(self) if self:IsShown() then CloseDropDownMenus(); self:Hide() end end)
    focusHolder, focusRow = h, f
    return h
end

local FOCUS_CLICK = [[
    if button ~= "RightButton" or IsModifierKeyDown() or self:GetAttribute("type2") then return end   -- (click casting)
    local h, unit = self:GetFrameRef("focus"), self:GetAttribute("unit")
    if not unit or not UnitExists(unit) then return end
    h:GetFrameRef("row"):SetAttribute("unit", unit)
    h:ClearAllPoints()
    h:SetPoint("TOPLEFT", self, "BOTTOMLEFT", 0, 0)
    h:Show()
    if PlayerInCombat() then   -- (out of combat it hides with the menu)
        h:RegisterAutoHide(2)
        h:AddToAutoHide(self)
    end
]]
-- the mouse reached another member: the menu is closed or left behind, the invisible button must not take the clicks
local FOCUS_ENTER = [[
    local h = self:GetFrameRef("focus")
    if PlayerInCombat() and h:IsShown() and h:GetFrameRef("row"):GetAttribute("unit") ~= self:GetAttribute("unit") then h:Hide() end
]]

-- opens the menu of a unit button, under the secure row when its snippet placed it
local hasRow, noFocus
local function OpenUnitMenu(b, dd)
    hasRow = focusHolder:IsShown()
    ToggleDropDownMenu(1, nil, dd, b:GetName(), 0, 0)
    local list, row = DropDownList1, DropDownList1Button2
    if not hasRow or not list:IsShown() then return end
    if not InCombatLockdown() then
        focusHolder:SetScale(list:GetEffectiveScale() / UIParent:GetEffectiveScale())
        focusHolder:SetSize(list:GetWidth(), list:GetHeight())
        focusRow:SetWidth(list:GetWidth() - 25)
        focusHolder:Show()   -- (another menu that was open hid it while closing)
    end
    list:ClearAllPoints()
    list:SetPoint("TOPLEFT", focusHolder, "TOPLEFT", 0, 0)
    if row.value == "SET_FOCUS" then row.func = nil end   -- never the blocked one
end

-- without the secure row (click casting addons) the menu goes without Set Focus
hooksecurefunc("UnitPopup_HideButtons", function()
    if not noFocus then return end
    for i, value in ipairs(UnitPopupMenus[UIDROPDOWNMENU_INIT_MENU.which]) do
        if value == "SET_FOCUS" then UnitPopupShown[1][i] = 0 end
    end
end)

local function Create(MODE)
local RF = {}
RF.mode = MODE
ns:RegisterModule(RF)
local CAP = (MODE == "raid") and "Raid" or "Party"

local MAX = (MODE == "raid") and 40 or 5
local WHITE = "Interface\\Buttons\\WHITE8X8"
local STATUSBAR = "Interface\\TargetingFrame\\UI-StatusBar"
local ROLE_TEX = "Interface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES"
local ROLE_COORDS = {
    TANK = { 0, 19 / 64, 22 / 64, 41 / 64 },
    HEALER = { 20 / 64, 39 / 64, 1 / 64, 20 / 64 },
    DAMAGER = { 20 / 64, 39 / 64, 22 / 64, 41 / 64 },
}
local floor, max, min = math.floor, math.max, math.min

-- The icon areas on a raid frame: nine places (3 x 3) where the buffs / debuffs you choose are shown as icons.
local AREA_KEYS = { "TL", "TC", "TR", "CL", "C", "CR", "BL", "BC", "BR" }
RF.AREA_KEYS = AREA_KEYS
local AREA_GEOM = {
    TL = { v = "T", h = "L" }, TC = { v = "T", h = "C" }, TR = { v = "T", h = "R" },
    CL = { v = "C", h = "L" }, C = { v = "C", h = "C" }, CR = { v = "C", h = "R" },
    BL = { v = "B", h = "L" }, BC = { v = "B", h = "C" }, BR = { v = "B", h = "R" },
}
RF.AREA_LABEL = {
    TL = L["Top left"], TC = L["Top center"], TR = L["Top right"],
    CL = L["Center left"], C = L["Center"], CR = L["Center right"],
    BL = L["Bottom left"], BC = L["Bottom center"], BR = L["Bottom right"],
}
-- own = only the ones you cast, all = the ones of every player (an entry with neither is switched off)
local DEFAULT_AREAS = {
    TL = { grow = "RIGHT", on = false, size = 14, max = 4, spells = {} },
    TC = { grow = "CENTER", on = true, size = 14, max = 3, spells = { { id = 6788, all = true } } },
    TR = { grow = "LEFT", on = true, size = 14, max = 6, spells = { { id = 48066, own = true }, { id = 49284, all = true }, { id = 48111, own = true },
        { id = 53251, own = true }, { id = 53563, own = true }, { id = 48451, own = true } } },
    CL = { grow = "RIGHT", on = true, size = 14, max = 6, spells = { { id = 26470, own = true }, { id = 75494, own = true }, { id = 47883, own = true },
        { id = 1044, own = true }, { id = 1038, own = true }, { id = 20236, own = true }, { id = 70940, own = true },
        { id = 10278, own = true }, { id = 6940, own = true }, { id = 29166, own = true }, { id = 47788, own = true },
        { id = 10060, own = true }, { id = 33206, own = true }, { id = 49016, own = true }, { id = 50720, own = true },
        { id = 57933, own = true } } },
    C = { grow = "CENTER", on = false, size = 14, max = 4, spells = {} },
    CR = { grow = "LEFT", on = false, size = 14, max = 4, spells = {} },
    BL = { grow = "RIGHT", on = true, size = 14, max = 3, spells = { { id = 16237, own = true }, { id = 15359, all = true } } },
    BC = { grow = "CENTER", on = false, size = 14, max = 4, spells = {} },
    BR = { grow = "LEFT", on = true, size = 14, max = 6, spells = { { id = 48068, own = true }, { id = 61301, own = true }, { id = 48441, own = true },
        { id = 53601, all = true }, { id = 66922, own = true }, { id = 56161, own = true }, { id = 48443, own = true } } },
}
RF.DEFAULT_AREAS = DEFAULT_AREAS

local function Cfg()
    if not ns.db then return ns.layoutDefaults[MODE] end
    local r = ns:Layout()[MODE]
    if type(r.areas) ~= "table" then r.areas = ns.deepcopy(DEFAULT_AREAS) end
    if type(r.where) ~= "table" then
        r.where = { arena = true, battleground = true, none = true, party = true, raid10 = true, raid20 = true, raid25 = true, raid40 = true }
    end
    if not r.bossOff then r.bossOff = true; r.bossDebuffs = false end   -- the boss debuffs live in the slots now
    -- the shield color became a list of auras that color the bar (the shield stays as the first one when it was on)
    if type(r.auraColors) ~= "table" then
        r.auraColors = {}
        if r.shieldColorBar and type(r.shieldColor) == "table" then
            r.auraColors[1] = { id = 48066, own = true, all = false, r = r.shieldColor.r or 0.1, g = r.shieldColor.g or 0.8, b = r.shieldColor.b or 0.56 }
        end
    end
    for _, k in ipairs(AREA_KEYS) do
        if type(r.areas[k]) ~= "table" then r.areas[k] = ns.deepcopy(DEFAULT_AREAS[k]) end
        if type(r.areas[k].spells) ~= "table" then r.areas[k].spells = {} end
        if not r.areas[k].grow then r.areas[k].grow = DEFAULT_AREAS[k].grow end
    end
    return r
end

-- are these frames wanted here: switched on, and the kind of instance allowed by the list
local function Wanted(c)
    if not c.enable then return false end
    if not c.filter then return true end
    return (c.where and c.where[ns:CompactPlace()]) and true or false
end

-- the name of a spell entry ({ id = number } or { name = "text" }); matched against aura names (any rank)
local nameCache = setmetatable({}, { __mode = "k" })
local function SpellName(e)
    local n = nameCache[e]
    if n then return n end
    n = (e.id and GetSpellInfo(e.id)) or e.name
    if n then nameCache[e] = n end
    return n
end
RF.SpellName = SpellName

-- right-click on a raid frame while the test mode is on opens the slot editor
local function RightClick(_, btn)
    if btn == "RightButton" and RF.test then RF:OpenSlotEditor() end
end

--------------------------------------------------------------------------
-- helpers
--------------------------------------------------------------------------
local function Short(n)
    if n >= 1000000 then return (string.format("%.1fM", n / 1000000):gsub("%.0M", "M")) end
    if n >= 1000 then return (string.format("%.1fK", n / 1000):gsub("%.0K", "K")) end
    return tostring(floor(n))
end

-- cut a name to a number of characters without breaking a multi-byte letter
local function Clip(s, n)
    if not s or n <= 0 then return s end
    local count, i, len = 0, 1, #s
    while i <= len do
        local c = s:byte(i)
        local step = (c >= 240 and 4) or (c >= 224 and 3) or (c >= 192 and 2) or 1
        count = count + 1
        if count > n then return s:sub(1, i - 1) end
        i = i + step
    end
    return s
end

local function ClassColor(class)
    local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if c then return c.r, c.g, c.b end
    return 0.6, 0.6, 0.6
end

-- debuff types the player can remove: worked out from the spells the character really knows (WotLK: a druid has no
-- Magic removal, a paladin gets Magic only with the Sacred Cleansing talent, a shaman gets Curse with Cleanse Spirit...)
local DISPEL_SPELLS = {
    PRIEST = { { 527, "Magic" }, { 528, "Disease" }, { 552, "Disease" } },
    PALADIN = { { 4987, "Poison" }, { 4987, "Disease" }, { 1152, "Poison" }, { 1152, "Disease" } },
    SHAMAN = { { 526, "Poison" }, { 526, "Disease" }, { 2870, "Disease" }, { 51886, "Curse" }, { 51886, "Poison" }, { 51886, "Disease" } },
    DRUID = { { 2782, "Curse" }, { 8946, "Poison" }, { 2893, "Poison" } },
    MAGE = { { 475, "Curse" } },
    WARLOCK = {},
}
-- the old fixed list, used only if the game gives no way to know the spells
local DISPEL_FALLBACK = {
    PRIEST = { Magic = true, Disease = true }, PALADIN = { Poison = true, Disease = true },
    SHAMAN = { Poison = true, Disease = true }, DRUID = { Curse = true, Poison = true }, MAGE = { Curse = true },
}
local function KnowsSpell(id)
    if IsSpellKnown and IsSpellKnown(id) then return true end
    local name = GetSpellInfo(id)
    return name and GetSpellTexture(name) ~= nil
end
local myDispel = {}
local function RefreshDispel()
    local _, class = UnitClass("player")
    local t = {}
    local list = DISPEL_SPELLS[class]
    if list and (IsSpellKnown or GetSpellTexture) then
        for _, e in ipairs(list) do
            if KnowsSpell(e[1]) then t[e[2]] = true end
        end
        -- Sacred Cleansing (holy paladin talent): Cleanse also removes Magic
        if class == "PALADIN" then
            local tal = GetSpellInfo(53551)
            if tal and GetNumTalentTabs then
                for tab = 1, GetNumTalentTabs() do
                    for i = 1, GetNumTalents(tab) do
                        local n, _, _, _, rank = GetTalentInfo(tab, i)
                        if n == tal and (rank or 0) > 0 then t.Magic = true end
                    end
                end
            end
        end
        myDispel = t
    else
        myDispel = DISPEL_FALLBACK[class] or {}
    end
end

local customBoss, customBossStr = {}, nil
local function BossCustom()
    local s = Cfg().bossCustom or ""
    if s ~= customBossStr then
        customBossStr = s
        customBoss = {}
        for n in s:gmatch("%d+") do customBoss[tonumber(n)] = true end
    end
    return customBoss
end

--------------------------------------------------------------------------
-- container + buttons
--------------------------------------------------------------------------
local container = CreateFrame("Frame", "EML" .. CAP .. "Frames", UIParent)
container:SetSize(10, 10)
container:SetFrameStrata("HIGH")   -- above the bars and the other addons
container:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 20, (MODE == "raid") and -300 or -140)
RF.container = container

local buttons, previews = {}, {}
local pendingDirty = false   -- some button must be redrawn on the next tick
RF.buttons = buttons

local function Font(fs, size, outline)
    fs:SetFont(STANDARD_TEXT_FONT, size, outline and "OUTLINE" or nil)
end

-- a small aura icon (icon + border color + stacks + cooldown)
local function MakeIcon(parent, level)
    local d = CreateFrame("Frame", nil, parent)
    d:SetFrameLevel(level)
    d:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } })
    d:SetBackdropColor(0, 0, 0, 1)
    d:SetBackdropBorderColor(0, 0, 0, 1)
    d.icon = d:CreateTexture(nil, "ARTWORK")
    d.icon:SetPoint("TOPLEFT", 1, -1)
    d.icon:SetPoint("BOTTOMRIGHT", -1, 1)
    d.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    d.cd = CreateFrame("Cooldown", nil, d)
    d.cd:SetReverse(true)   -- the spiral runs the other way: it fills as the aura runs out
    d.cd:SetAllPoints(d.icon)
    d.textFrame = CreateFrame("Frame", nil, d)
    d.textFrame:SetAllPoints()
    d.textFrame:SetFrameLevel(level + 2)
    d.count = d.textFrame:CreateFontString(nil, "OVERLAY")
    d.count:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")   -- a text needs a font before it can be set
    d.count:SetPoint("BOTTOMRIGHT", 1, 0)
    d:Hide()
    return d
end

local function ShowIcon(d, icon, count, duration, expires, border, cooldown)
    d.icon:SetTexture(icon)
    local n = (count and count > 1) and count or 0
    if d.lastCount ~= n then d.lastCount = n; d.count:SetText(n > 0 and n or "") end
    if border then d:SetBackdropBorderColor(border.r, border.g, border.b, 1) else d:SetBackdropBorderColor(0, 0, 0, 1) end
    local start, dur = 0, 0
    if cooldown and duration and duration > 0 and expires then start, dur = expires - duration, duration end
    if d.lastStart ~= start or d.lastDur ~= dur then
        d.lastStart, d.lastDur = start, dur
        CooldownFrame_SetTimer(d.cd, start, dur, dur > 0 and 1 or 0)
    end
    d:Show()
end

-- everything drawn on a frame (shared by the real buttons and the edit mode previews)
local function BuildVisuals(f)
    f.bg = f:CreateTexture(nil, "BACKGROUND")
    f.bg:SetAllPoints()
    f.bg:SetTexture(0, 0, 0, 0.85)

    f.hp = CreateFrame("StatusBar", nil, f)
    f.hp:SetMinMaxValues(0, 1)
    f.hpbg = f.hp:CreateTexture(nil, "BACKGROUND")
    f.hpbg:SetAllPoints()
    f.healMine = f.hp:CreateTexture(nil, "OVERLAY")    -- incoming heals (mine, then the others')
    f.healMine:SetTexture(WHITE)
    f.healMine:Hide()
    f.healOther = f.hp:CreateTexture(nil, "OVERLAY")
    f.healOther:SetTexture(WHITE)
    f.healOther:Hide()

    f.power = CreateFrame("StatusBar", nil, f)
    f.power:SetMinMaxValues(0, 1)
    f.powerbg = f.power:CreateTexture(nil, "BACKGROUND")
    f.powerbg:SetAllPoints()
    f.powerbg:SetTexture(0, 0, 0, 0.6)

    f.text = CreateFrame("Frame", nil, f)       -- texts and icons above the bars
    f.text:SetAllPoints()
    f.text:SetFrameLevel(f:GetFrameLevel() + 6)
    f.name = f.text:CreateFontString(nil, "OVERLAY")
    f.hptext = f.text:CreateFontString(nil, "OVERLAY")
    f.status = f.text:CreateFontString(nil, "OVERLAY")
    f.textup = f.text:CreateFontString(nil, "OVERLAY")
    -- a font from the start: the real size comes with the styling, which waits when the button is made in combat
    for _, fs in ipairs({ f.name, f.hptext, f.status, f.textup }) do fs:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE") end

    f.role = f.text:CreateTexture(nil, "OVERLAY")
    f.role:SetTexture(ROLE_TEX)
    f.leader = f.text:CreateTexture(nil, "OVERLAY")
    f.raidIcon = f.text:CreateTexture(nil, "OVERLAY")
    f.raidIcon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
    f.ready = f.text:CreateTexture(nil, "OVERLAY")

    f.aggroTint = f.hp:CreateTexture(nil, "OVERLAY")
    f.aggroTint:SetAllPoints()
    f.aggroTint:SetTexture(WHITE)
    f.aggroTint:Hide()
    f.aggroBorder = CreateFrame("Frame", nil, f)
    f.aggroBorder:SetAllPoints()
    f.aggroBorder:SetFrameLevel(f:GetFrameLevel() + 9)
    f.aggroBorder:SetBackdrop({ edgeFile = WHITE, edgeSize = 2 })
    f.aggroBorder:Hide()
    f.threatBar = f.text:CreateTexture(nil, "OVERLAY")
    f.threatBar:SetTexture(WHITE)
    f.threatBar:Hide()

    f.border = CreateFrame("Frame", nil, f)
    f.border:SetAllPoints()
    f.border:SetFrameLevel(f:GetFrameLevel() + 8)
    f.border:SetBackdrop({ edgeFile = WHITE, edgeSize = 1 })
    f.border:SetBackdropBorderColor(0, 0, 0, 1)

    f.debuffs = {}
    for i = 1, 6 do f.debuffs[i] = MakeIcon(f, f:GetFrameLevel() + 9) end
    f.areaIcons, f.areaFound = {}, {}
    for _, k in ipairs(AREA_KEYS) do f.areaIcons[k] = {}; f.areaFound[k] = {} end
    f.boss = MakeIcon(f, f:GetFrameLevel() + 12)
    f.bigs = {}   -- BigDebuffs icons (made when needed)
end

-- sizes, positions and fonts follow the options
local function Style(f)
    local c = Cfg()
    local w, h = c.width, c.height
    f:SetSize(w, h)
    local tex = c.flat and WHITE or STATUSBAR
    local pw = (c.showPower and c.powerHeight or 0)
    f.hp:ClearAllPoints()
    f.hp:SetPoint("TOPLEFT", 1, -1)
    f.hp:SetPoint("BOTTOMRIGHT", -1, 1 + (pw > 0 and (pw + 1) or 0))
    f.hp:SetStatusBarTexture(tex)
    f.hpbg:SetTexture(tex)
    f.power:ClearAllPoints()
    f.power:SetPoint("BOTTOMLEFT", 1, 1)
    f.power:SetPoint("BOTTOMRIGHT", -1, 1)
    f.power:SetHeight(max(1, pw))
    f.power:SetStatusBarTexture(tex)
    if pw > 0 then f.power:Show() else f.power:Hide() end

    Font(f.name, c.nameSize, true)
    f.name:ClearAllPoints()
    f.name:SetPoint("CENTER", f.hp, "CENTER", 0, c.healthText ~= "NONE" and 6 or 0)
    Font(f.hptext, c.healthTextSize, true)
    f.hptext:ClearAllPoints()
    f.hptext:SetPoint("CENTER", f.hp, "CENTER", 0, -6)
    Font(f.status, c.nameSize, true)
    f.status:ClearAllPoints()
    f.status:SetPoint("CENTER", f.hp, "CENTER", 0, -6)
    Font(f.textup, max(7, c.nameSize - 2), true)
    f.textup:ClearAllPoints()
    f.textup:SetPoint("CENTER", f.hp, "CENTER", 0, 16)

    local isz = c.iconSize
    f.role:SetSize(isz, isz)
    f.role:ClearAllPoints()
    f.role:SetPoint("TOPLEFT", f.hp, "TOPLEFT", 1, -1)
    f.leader:SetSize(isz, isz)
    f.leader:ClearAllPoints()
    f.leader:SetPoint("TOPLEFT", f.hp, "TOPLEFT", 1 + isz, -1)
    f.raidIcon:SetSize(isz, isz)
    f.raidIcon:ClearAllPoints()
    f.raidIcon:SetPoint("TOPRIGHT", f.hp, "TOPRIGHT", -1, -1)
    f.ready:SetSize(isz + 4, isz + 4)
    f.ready:ClearAllPoints()
    f.ready:SetPoint("CENTER", f.hp, "CENTER", 0, 0)
    f.threatBar:ClearAllPoints()
    f.threatBar:SetPoint("TOPLEFT", f.hp, "TOPLEFT", 0, 0)
    f.threatBar:SetPoint("BOTTOMLEFT", f.hp, "BOTTOMLEFT", 0, 0)
    f.threatBar:SetWidth(4)

    -- debuff icons
    local ds = c.debuffSize
    for i, d in ipairs(f.debuffs) do
        d:SetSize(ds, ds)
        Font(d.count, max(8, floor(ds * 0.55)), true)
        d:ClearAllPoints()
        local pos, gap = c.debuffPos, 1
        if pos == "CENTER" then
            d:SetPoint("CENTER", f.hp, "CENTER", (i - 1 - (min(c.maxDebuffs, 6) - 1) / 2) * (ds + gap), 0)
        elseif pos == "BOTTOMLEFT" then
            d:SetPoint("BOTTOMLEFT", f.hp, "BOTTOMLEFT", 1 + (i - 1) * (ds + gap), 1)
        elseif pos == "TOPLEFT" then
            d:SetPoint("TOPLEFT", f.hp, "TOPLEFT", 1 + (i - 1) * (ds + gap), -1)
        elseif pos == "TOPRIGHT" then
            d:SetPoint("TOPRIGHT", f.hp, "TOPRIGHT", -1 - (i - 1) * (ds + gap), -1)
        else
            d:SetPoint("BOTTOMRIGHT", f.hp, "BOTTOMRIGHT", -1 - (i - 1) * (ds + gap), 1)
        end
    end

    -- boss debuff (a bigger icon)
    local bs = c.bossSize
    f.boss:SetSize(bs, bs)
    Font(f.boss.count, max(8, floor(bs * 0.5)), true)
    f.boss:ClearAllPoints()
    f.boss:SetPoint("CENTER", f.hp, "CENTER", 0, 0)


end

-- the right-click menu of a player (whisper, inspect, invite / remove, raid target icon...): the same one as the stock frames
local function UnitMenuInit(self)
    local unit = self:GetParent().unit
    if not unit or not UnitExists(unit) then return end
    local menu, name, id
    if UnitIsUnit(unit, "player") then menu = "SELF"
    elseif UnitIsUnit(unit, "vehicle") then menu = "VEHICLE"
    elseif UnitIsUnit(unit, "pet") then menu = "PET"
    elseif UnitIsPlayer(unit) then
        id = UnitInRaid(unit)
        if id then menu = "RAID_PLAYER" elseif UnitInParty(unit) then menu = "PARTY" else menu = "PLAYER" end
    else
        menu = "TARGET"; name = RAID_TARGET_ICON
    end
    if menu and UnitPopup_ShowMenu then
        noFocus = not hasRow
        UnitPopup_ShowMenu(self, menu, unit, name, id)
        noFocus = nil
    end
end

local VehicleOf   -- (defined below)
local function Button(i)
    local b = buttons[i]
    if b then return b end
    local unit = (MODE == "raid") and ("raid" .. i) or ((i == 1) and "player" or ("party" .. (i - 1)))
    b = CreateFrame("Button", "EML" .. CAP .. "Unit" .. i, container, "SecureUnitButtonTemplate")
    b:SetFrameStrata("HIGH")
    b.unit = unit
    b.index = i
    b:SetAttribute("unit", unit)
    -- the member drives a vehicle: clicks and heals go to the vehicle (the same two attributes Grid2 sets on its frames)
    b:SetAttribute("toggleForVehicle", true)
    b:SetAttribute("allowVehicleTarget", true)
    b:SetAttribute("*type1", "target")
    b:SetAttribute("*type2", "menu")   -- right-click: the player menu (b.menu below)
    b:RegisterForClicks("AnyUp")
    local dd = CreateFrame("Frame", b:GetName() .. "DropDown", b, "UIDropDownMenuTemplate")
    UIDropDownMenu_Initialize(dd, UnitMenuInit, "MENU")
    b.dropDown = dd
    b.menu = function(self)
        if RF.test or not UnitExists(self.unit) then return end   -- (the test mode right-click opens the slot editor)
        OpenUnitMenu(self, dd)
    end
    SecureHandlerSetFrameRef(b, "focus", FocusHolder())
    SecureHandlerWrapScript(b, "OnClick", b, FOCUS_CLICK)
    BuildVisuals(b)
    b:SetScript("OnEnter", function(self)
        if not UnitExists(self.unit) then return end
        GameTooltip_SetDefaultAnchor(GameTooltip, self)
        -- the unit under the mouse (what [@mouseover] macros use) is the vehicle while the member drives one
        local tu = (SecureButton_GetModifiedUnit and SecureButton_GetModifiedUnit(self)) or self.unit
        if not UnitExists(tu) then tu = self.unit end
        GameTooltip:SetUnit(tu)
        GameTooltip:Show()
    end)
    SecureHandlerWrapScript(b, "OnEnter", b, FOCUS_ENTER)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:HookScript("OnMouseUp", RightClick)
    -- click casting addons (Clique ...) look here
    ClickCastFrames = ClickCastFrames or {}
    ClickCastFrames[b] = true
    RegisterUnitWatch(b)
    b.watching = true
    b:Hide()
    buttons[i] = b
    return b
end

--------------------------------------------------------------------------
-- updating one frame
--------------------------------------------------------------------------
local function SetBorder(f, r, g, bl)
    f.border:SetBackdropBorderColor(r, g, bl, 1)
end

-- one pass over the auras of a unit. The tables of each frame are reused (a new batch of tables on every aura event of 25
-- members is what fills the memory with garbage): the entries live in a pool, the lists are only emptied
local function Entry(pool, n)
    local e = pool[n]
    if not e then e = {}; pool[n] = e end
    return e
end
local function Scan(f, unit)
    local buffs, debuffs, list = f.scBuffs, f.scDebuffs, f.scList
    if not buffs then
        buffs, debuffs, list = {}, {}, {}
        f.scBuffs, f.scDebuffs, f.scList, f.scPoolB, f.scPoolD = buffs, debuffs, list, {}, {}
    end
    wipe(buffs); wipe(debuffs); wipe(list)
    local poolB, poolD, nb = f.scPoolB, f.scPoolD, 0
    for i = 1, 40 do
        local name, _, icon, count, _, duration, expires, caster = UnitBuff(unit, i)
        if not name then break end
        local mine = caster == "player"
        local cur = buffs[name]
        if not cur or (mine and not cur.mine) then
            if not cur then nb = nb + 1; cur = Entry(poolB, nb); buffs[name] = cur end
            cur.icon, cur.count, cur.duration, cur.expires, cur.mine = icon, count, duration, expires, mine
        end
    end
    for i = 1, 40 do
        local name, _, icon, count, dtype, duration, expires, caster, _, _, id = UnitDebuff(unit, i)
        if not name then break end
        local mine = caster == "player"
        local a = Entry(poolD, i)
        a.name, a.icon, a.count, a.dtype, a.duration, a.expires, a.mine, a.id, a.big = name, icon, count, dtype, duration, expires, mine, id, nil
        list[#list + 1] = a
        local cur = debuffs[name]
        if not cur or (mine and not cur.mine) then debuffs[name] = a end
    end
    return buffs, debuffs, list
end

local function FindAura(entry, buffs, debuffs)
    local a = (entry.debuff and debuffs or buffs)[entry.name]
    if a and (entry.any or a.mine) then return a end
end

local function HealthColor(c, cur, mx, class)
    local m = c.healthColorMode
    if m == "SINGLE" then
        local s = c.singleColor
        return s.r, s.g, s.b
    elseif m == "GRADIENT" and mx > 0 then
        local p = cur / mx
        return 1 - p * 0.6, 0.2 + p * 0.6, 0.2
    end
    return ClassColor(class)
end

-- the auras that color the health bar: { id or name, own = only mine, r, g, b }, the first one the unit has wins
local ruleName = setmetatable({}, { __mode = "k" })
local function RuleName(rule)
    local n = ruleName[rule]
    if n == nil then
        n = (rule.id and GetSpellInfo(rule.id)) or rule.name or false
        ruleName[rule] = n
    end
    return n or nil
end
RF.RuleName = RuleName

local function AuraColor(c, buffs)
    local list = c.auraColors
    if not list then return end
    for i = 1, #list do
        local rule = list[i]
        if rule.all == nil then rule.all = (rule.own == false); rule.own = (rule.own ~= false) end   -- (older entries)
        local n = RuleName(rule)
        local a = n and buffs[n]
        -- "Mine": only when I cast it; "All": whoever cast it (neither ticked = the entry is off)
        if a and ((rule.own and a.mine) or rule.all) then return rule.r or 1, rule.g or 1, rule.b or 1 end
    end
end

local PlaceIconIn
-- area icons are made the first time they are needed (a raid has 40 frames with up to 8 icons in each of the 9 areas)
local function AreaIcon(f, key, i)
    local d = MakeIcon(f, f:GetFrameLevel() + 10)
    f.areaIcons[key][i] = d
    return d
end

-- place icon i of n of an area inside a frame of a given width. The area decides where it starts (top / center / bottom,
-- left / center / right), the growth where the next icons go. The rows wrap when they are wider than the frame.
PlaceIconIn = function(d, ref, width, key, i, n, size, grow)
    local g = AREA_GEOM[key]
    grow = grow or "RIGHT"
    local step = size + 1
    local perRow = max(1, floor((width - 1) / step))
    local row, col = floor((i - 1) / perRow), (i - 1) % perRow
    local rows = floor((n - 1) / perRow) + 1
    local inRow = (row == rows - 1) and (n - row * perRow) or perRow
    local vpart = (g.v == "T" and "TOP") or (g.v == "B" and "BOTTOM") or ""
    local fh = (g.h == "L" and "LEFT") or (g.h == "R" and "RIGHT") or ""
    local ih = (grow == "RIGHT" and "LEFT") or (grow == "LEFT" and "RIGHT") or ""
    local fpoint, ipoint = vpart .. fh, vpart .. ih
    if fpoint == "" then fpoint = "CENTER" end
    if ipoint == "" then ipoint = "CENTER" end
    local base = (g.h == "L" and 1) or (g.h == "R" and -1) or 0
    local x, y
    if grow == "RIGHT" then x = base + col * step
    elseif grow == "LEFT" then x = base - col * step
    else x = base + (col - (inRow - 1) / 2) * step end
    if g.v == "T" then y = -(1 + row * step) elseif g.v == "B" then y = 1 + row * step else y = ((rows - 1) / 2 - row) * step end
    d:ClearAllPoints()
    d:SetPoint(ipoint, ref, fpoint, x, y)
end

local function PlaceIcon(d, f, key, i, n, size, grow)
    PlaceIconIn(d, f.hp, f:GetWidth(), key, i, n, size, grow)
end

local AGGRO_ORANGE = { r = 1, g = 0.6, b = 0.1 }
local function ShowAggro(f, c, threat)
    local on = c.aggro and threat >= 2
    local col = on and ((threat >= 3) and c.aggroColor or AGGRO_ORANGE)
    local style = c.aggroStyle
    if on and style == "BORDER" then
        f.aggroBorder:SetBackdropBorderColor(col.r, col.g, col.b, 1); f.aggroBorder:Show()
    else
        f.aggroBorder:Hide()
    end
    if on and style == "TINT" then
        f.aggroTint:SetVertexColor(col.r, col.g, col.b, 0.4); f.aggroTint:Show()
    else
        f.aggroTint:Hide()
    end
    if on and style == "BAR" then
        f.threatBar:SetVertexColor(col.r, col.g, col.b, 1); f.threatBar:Show()
    else
        f.threatBar:Hide()
    end
end

-- Incoming heals (LibHealComm-4.0): a bar after the health that shows what is about to land
local HC
local function GetHC()
    if HC then return HC end
    if LibStub then HC = LibStub("LibHealComm-4.0", true) end
    return HC
end
function RF:HasHealComm() return GetHC() and true or false end

-- the bars start where the health ends; mine first, then the ones of the others
local function DrawHeal(f, cur, mx, mine, others)
    local c = Cfg()
    if mx <= 0 or (mine <= 0 and others <= 0) then
        f.healMine:Hide(); f.healOther:Hide()
        return
    end
    local barW = f.hp:GetWidth()
    if not barW or barW <= 1 then barW = c.width - 2 end
    local missing = max(0, mx - cur)
    local room = missing   -- never past the end of the bar
    mine = min(mine, room)
    others = min(others, room - mine)
    local x = cur / mx * barW
    local alpha = c.healAlpha
    local wm = min(mine / mx * barW, barW - x)
    if mine > 0 and wm >= 1 then
        local w = wm
        local col = c.healMineColor
        f.healMine:ClearAllPoints()
        f.healMine:SetPoint("TOPLEFT", f.hp, "TOPLEFT", x, 0)
        f.healMine:SetPoint("BOTTOMLEFT", f.hp, "BOTTOMLEFT", x, 0)
        f.healMine:SetWidth(w)
        f.healMine:SetVertexColor(col.r, col.g, col.b, alpha)
        f.healMine:Show()
        x = x + w
    else
        f.healMine:Hide()
    end
    local wo = min(others / mx * barW, barW - x)
    if others > 0 and wo >= 1 then
        local w = wo
        local col = c.healOtherColor
        f.healOther:ClearAllPoints()
        f.healOther:SetPoint("TOPLEFT", f.hp, "TOPLEFT", x, 0)
        f.healOther:SetPoint("BOTTOMLEFT", f.hp, "BOTTOMLEFT", x, 0)
        f.healOther:SetWidth(w)
        f.healOther:SetVertexColor(col.r, col.g, col.b, alpha)
        f.healOther:Show()
    else
        f.healOther:Hide()
    end
end

local function UpdateHeal(f)
    local c = Cfg()
    local hc = c.healPrediction and GetHC()
    local unit = f.unit
    if not hc or not UnitExists(unit) or UnitIsDeadOrGhost(unit) then
        f.healMine:Hide(); f.healOther:Hide()
        return
    end
    local guid = UnitGUID(unit)
    if not guid then f.healMine:Hide(); f.healOther:Hide() return end
    local flag = c.healHots and hc.ALL_HEALS or hc.CASTED_HEALS
    local t = GetTime() + c.healWindow
    local mod = hc:GetHealModifier(guid) or 1
    local mine = (hc:GetHealAmount(guid, flag, t, UnitGUID("player")) or 0) * mod
    local others = c.healOthers and ((hc:GetOthersHealAmount(guid, flag, t) or 0) * mod) or 0
    DrawHeal(f, UnitHealth(unit), UnitHealthMax(unit), mine, others)
end

local function UpdateHealGUID(guid)
    if not guid then return end
    for i = 1, MAX do
        local b = buttons[i]
        if b and b:IsShown() and UnitGUID(b.unit) == guid then UpdateHeal(b) end
    end
end

function RF:HC_Event(event, casterGUID, spellID, bitType, x, ...)
    if not ns.db or not Cfg().healPrediction then return end
    if event == "HealComm_ModifierChanged" or event == "HealComm_GUIDDisappeared" then
        UpdateHealGUID(casterGUID)
        return
    end
    for i = 1, select("#", ...) do UpdateHealGUID((select(i, ...))) end
end

function RF:RegisterHC()
    if self.hcRegistered then return end
    local hc = GetHC()
    if not hc then return end
    self.hcRegistered = true
    for _, e in ipairs({ "HealComm_HealStarted", "HealComm_HealUpdated", "HealComm_HealStopped", "HealComm_HealDelayed",
        "HealComm_ModifierChanged", "HealComm_GUIDDisappeared" }) do
        hc.RegisterCallback(self, e, "HC_Event")
    end
end

-- BigDebuffs: crowd control and the other debuffs it makes big; its own settings (categories, sizes, how many) decide
local function GetBD()
    local bd = _G.BigDebuffs
    local p = bd and bd.db and bd.db.profile
    if p and p.raidFrames and p.raidFrames.enabled and bd.GetDebuffSize and bd.GetDebuffPriority then return bd end
end

local function BigIcon(f, i)
    local d = f.bigs[i]
    if not d then
        d = MakeIcon(f, f:GetFrameLevel() + 14)
        f.bigs[i] = d
    end
    return d
end

-- the big icons of a member (candidates already sorted); returns how many are shown
local function ShowBigDebuffs(f, c, unit, dlist, bd)
    local shown = 0
    if bd and UnitIsPlayer(unit) and (not bd.ShowInRaids or bd:ShowInRaids()) then
        local cand = f.bigCand
        if not cand then cand = {}; f.bigCand = cand end
        for k in pairs(cand) do cand[k] = nil end
        for _, a in ipairs(dlist) do
            if a.id then
                local disp = bd.IsDispellable and bd:IsDispellable(unit, a.dtype) and true or false
                local size = bd:GetDebuffSize(a.id, disp)
                if size and size > 0 then cand[#cand + 1] = { a = a, size = size, pri = bd:GetDebuffPriority(a.id) or 0 } end
            end
        end
        -- a recent interrupt (the lockout) that BigDebuffs keeps track of
        local guid = UnitGUID(unit)
        local iu = guid and bd.units and bd.units[guid]
        if iu and iu.expires and iu.expires > GetTime() and iu.spellId then
            local size = bd:GetDebuffSize(iu.spellId, false)
            if size and size > 0 then
                cand[#cand + 1] = { fake = { icon = select(3, GetSpellInfo(iu.spellId)), count = 1, duration = iu.duration, expires = iu.expires },
                    size = size, pri = bd:GetDebuffPriority(iu.spellId) or 0 }
            end
        end
        table.sort(cand, function(x, y)
            if x.pri ~= y.pri then return x.pri > y.pri end
            return x.size > y.size
        end)
        local maxn = min(bd.db.profile.raidFrames.maxDebuffs or 1, 3)
        local n = min(#cand, maxn)
        for i = 1, n do
            local e = cand[i]
            local a = e.a or e.fake
            local d = BigIcon(f, i)
            local px = min(c.height, floor(c.height * e.size * 0.01 + 0.5))
            d:SetSize(px, px)
            Font(d.count, max(8, floor(px * 0.4)), true)
            d:ClearAllPoints()
            d:SetPoint("CENTER", f.hp, "CENTER", (i - 1 - (n - 1) / 2) * (px + 1), 0)
            local col = e.a and DebuffTypeColor and DebuffTypeColor[e.a.dtype or "none"] or nil
            ShowIcon(d, a.icon, a.count, a.duration, a.expires, col, true)
            if e.a then e.a.big = true end
            shown = i
        end
    end
    for i = shown + 1, #f.bigs do f.bigs[i]:Hide() end
    return shown
end

-- the unit token of the vehicle a member drives (a pet-like unit of its owner)
VehicleOf = function(unit)
    if unit == "player" then return "pet" end
    local n = unit:match("^raid(%d+)$")
    if n then return "raidpet" .. n end
    n = unit:match("^party(%d)$")
    return n and ("partypet" .. n)
end

local function Update(f)
    local unit = f.unit
    if not UnitExists(unit) then return end
    local c = Cfg()
    local _, class = UnitClass(unit)
    local connected = UnitIsConnected(unit)
    local dead = UnitIsDeadOrGhost(unit)
    -- the unit the secure code resolves for clicks (the vehicle while the member drives one), like Grid2's frame.unit
    local hu = (SecureButton_GetModifiedUnit and SecureButton_GetModifiedUnit(f)) or unit
    if not UnitExists(hu) or (UnitHealthMax(hu) or 0) <= 0 then hu = unit end
    local cur, mx = UnitHealth(hu), UnitHealthMax(hu)
    if mx <= 0 then mx = 1 end

    local buffs, debuffs, dlist = Scan(f, unit)
    local dispelType
    for _, a in ipairs(dlist) do
        if a.dtype and myDispel[a.dtype] then dispelType = a.dtype break end
    end

    -- health bar and its color
    f.hp:SetMinMaxValues(0, mx)
    f.hp:SetValue(cur)
    local r, g, b = HealthColor(c, cur, mx, class)
    if not connected then r, g, b = 0.4, 0.4, 0.4
    elseif dead then r, g, b = 0.35, 0.35, 0.35
    else
        local ar, ag, ab = AuraColor(c, buffs)
        if ar then
            r, g, b = ar, ag, ab
        elseif c.debuffColorBar and dispelType and DebuffTypeColor and DebuffTypeColor[dispelType] then
            local col = DebuffTypeColor[dispelType]
            r, g, b = col.r, col.g, col.b
        end
    end
    f.hp:SetStatusBarColor(r, g, b)
    if c.bgClassColor then
        local cr, cg, cb = ClassColor(class)
        f.hpbg:SetVertexColor(cr * 0.5, cg * 0.5, cb * 0.5)
    else
        f.hpbg:SetVertexColor(r * 0.25, g * 0.25, b * 0.25)
    end
    f.bg:SetTexture(0, 0, 0, c.bgAlpha)

    -- texts
    local nm = Clip(UnitName(unit) or "", c.nameLength)
    f.name:SetText(nm)
    if c.nameClassColor then f.name:SetTextColor(ClassColor(class)) else f.name:SetTextColor(1, 1, 1) end
    f.status:SetText("")
    f.hptext:SetText("")
    f.textup:SetText("")
    if not connected then
        f.status:SetText(L["Offline"]); f.status:SetTextColor(0.7, 0.7, 0.7)
    elseif UnitIsGhost(unit) then
        f.status:SetText(L["Ghost"]); f.status:SetTextColor(0.7, 0.7, 0.7)
    elseif dead then
        f.status:SetText(L["Dead"]); f.status:SetTextColor(1, 0.3, 0.3)
    else
        local t = c.healthText
        if f.hpKey ~= t or f.hpCur ~= cur or f.hpMax ~= mx then
            f.hpKey, f.hpCur, f.hpMax = t, cur, mx
            local txt = ""
            if t == "PERCENT" then txt = floor(cur / mx * 100 + 0.5) .. "%"
            elseif t == "CURRENT" then txt = Short(cur)
            elseif t == "DEFICIT" then
                local def = mx - cur
                if def > 0 then txt = "-" .. Short(def) end
            end
            f.hpTxt = txt
        end
        f.hptext:SetText(f.hpTxt or "")
        f.hptext:SetTextColor(1, 1, 1)
        -- the small text on top: the type of debuff you can dispel, or what the member is doing
        if c.showDispelText and dispelType then
            f.textup:SetText(dispelType)
            local col = DebuffTypeColor and DebuffTypeColor[dispelType]
            if col then f.textup:SetTextColor(col.r, col.g, col.b) else f.textup:SetTextColor(1, 1, 1) end
        elseif UnitHasVehicleUI and UnitHasVehicleUI(unit) then
            f.textup:SetText(L["Vehicle"]); f.textup:SetTextColor(0.8, 0.8, 1)
        elseif UnitIsCharmed and UnitIsCharmed(unit) then
            f.textup:SetText(L["Charmed"]); f.textup:SetTextColor(1, 0.5, 0.5)
        end
    end

    -- power bar
    if c.showPower and c.powerHeight > 0 then
        local pt = UnitPowerType(unit)
        local pmx = UnitPowerMax(unit)
        if pmx <= 0 then pmx = 1 end
        f.power:SetMinMaxValues(0, pmx)
        f.power:SetValue(UnitPower(unit))
        local col = PowerBarColor and PowerBarColor[pt]
        if col then f.power:SetStatusBarColor(col.r, col.g, col.b) else f.power:SetStatusBarColor(0.3, 0.3, 1) end
    end

    -- role / leader / raid target / ready check
    f.role:Hide(); f.leader:Hide(); f.raidIcon:Hide(); f.ready:Hide()
    local rank, role
    local idx = f.index
    if idx and MODE == "raid" then
        local _, rk, _, _, _, _, _, _, _, rl = GetRaidRosterInfo(idx)
        rank, role = rk, rl
    elseif UnitIsPartyLeader and UnitIsPartyLeader(unit) then
        rank = 2
    end
    if c.showRole then
        local r2 = UnitGroupRolesAssigned and UnitGroupRolesAssigned(unit)
        if role == "MAINTANK" then r2 = "TANK" end
        local co = r2 and ROLE_COORDS[r2]
        if co then f.role:SetTexCoord(co[1], co[2], co[3], co[4]); f.role:Show() end
    end
    if c.showLeader and rank then
        if rank == 2 then f.leader:SetTexture("Interface\\GroupFrame\\UI-Group-LeaderIcon"); f.leader:Show()
        elseif rank == 1 then f.leader:SetTexture("Interface\\GroupFrame\\UI-Group-AssistantIcon"); f.leader:Show() end
    end
    if c.showRaidIcon then
        local ri = GetRaidTargetIndex(unit)
        if ri then SetRaidTargetIconTexture(f.raidIcon, ri); f.raidIcon:Show() end
    end
    if c.showReady and GetReadyCheckStatus then
        local rc = GetReadyCheckStatus(unit)
        if rc == "ready" then f.ready:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready"); f.ready:Show()
        elseif rc == "notready" then f.ready:SetTexture("Interface\\RaidFrame\\ReadyCheck-NotReady"); f.ready:Show()
        elseif rc == "waiting" then f.ready:SetTexture("Interface\\RaidFrame\\ReadyCheck-Waiting"); f.ready:Show() end
    end

    -- the debuffs BigDebuffs wants big come first
    ShowBigDebuffs(f, c, unit, dlist, GetBD())

    -- boss debuff: the first one found of the WotLK list (or of your own list of ids)
    local bossShown
    f.boss:Hide()
    if c.bossDebuffs then
        local custom = BossCustom()
        for _, a in ipairs(dlist) do
            if a.id and not a.big and (ns.RaidDebuffSet[a.id] or custom[a.id]) then
                local col = DebuffTypeColor and DebuffTypeColor[a.dtype or "none"] or { r = 1, g = 0, b = 0 }
                ShowIcon(f.boss, a.icon, a.count, a.duration, a.expires, col, true)
                bossShown = a
                break
            end
        end
    end

    -- normal debuffs
    local shown = 0
    local limit = min(c.maxDebuffs, 6)
    if c.showDebuffs then
        for _, a in ipairs(dlist) do
            if shown >= limit then break end
            local canDispel = a.dtype and myDispel[a.dtype]
            if a ~= bossShown and not a.big and (not c.onlyDispellable or canDispel) then
                shown = shown + 1
                local col = DebuffTypeColor and DebuffTypeColor[a.dtype or "none"] or { r = 0.8, g = 0, b = 0 }
                ShowIcon(f.debuffs[shown], a.icon, a.count, a.duration, a.expires, col, true)
            end
        end
    end
    for i = shown + 1, 6 do f.debuffs[i]:Hide() end

    -- the icon areas: every spell of the list that is present (own = yours only, all = anybody's)
    for _, key in ipairs(AREA_KEYS) do
        local a = c.areas[key]
        local icons = f.areaIcons[key]
        local found = f.areaFound[key]
        local n = 0
        if a.on then
            local maxn = min(a.max or 4, 8)
            for _, sp in ipairs(a.spells) do
                if n >= maxn then break end
                local name = SpellName(sp)
                if name then
                    local au = buffs[name] or debuffs[name]
                    if au and (sp.all or (sp.own and au.mine)) then
                        n = n + 1
                        found[n] = au
                    end
                end
            end
        end
        for i = 1, n do
            local d = icons[i] or AreaIcon(f, key, i)
            d:SetSize(a.size, a.size)
            Font(d.count, max(7, floor(a.size * 0.6)), true)
            PlaceIcon(d, f, key, i, n, a.size, a.grow)
            local au = found[i]
            ShowIcon(d, au.icon, au.count, au.duration, au.expires, nil, true)
        end
        for i = n + 1, #icons do icons[i]:Hide() end
    end

    -- border: dispellable debuff > target
    if c.dispelHighlight and dispelType then
        local col = DebuffTypeColor and DebuffTypeColor[dispelType]
        if col then SetBorder(f, col.r, col.g, col.b) else SetBorder(f, 0.2, 0.6, 1) end
    elseif c.targetHighlight and UnitIsUnit(unit, "target") then
        SetBorder(f, 1, 1, 1)
    else
        SetBorder(f, 0, 0, 0)
    end

    -- aggro: 3 = it is attacking this member, 2 = this member is about to pull it
    local threat = UnitThreatSituation(unit) or 0
    ShowAggro(f, c, threat)
    UpdateHeal(f)
end

-- range: 3.3.5 has no UnitInRange, so use a friendly spell of the class (40 yards) or the 28 yard interact distance
local RANGE_SPELL = { PRIEST = 48071, DRUID = 48378, PALADIN = 48785, SHAMAN = 49273 }
local rangeSpell
local function RefreshRangeSpell()
    local _, class = UnitClass("player")
    rangeSpell = RANGE_SPELL[class] and GetSpellInfo(RANGE_SPELL[class]) or nil
end
local function InRange(unit)
    if UnitIsUnit(unit, "player") then return true end
    if UnitInRange then
        local r = UnitInRange(unit)
        if r ~= nil then return r and true or false end
    end
    if not UnitIsVisible(unit) then return false end
    if rangeSpell then
        local r = IsSpellInRange(rangeSpell, unit)
        if r == 1 then return true elseif r == 0 then return false end
    end
    return CheckInteractDistance(unit, 4) and true or false
end

-- raid members whose group is beyond the chosen number of groups: their frames stay out of sight (alpha 0 works in combat too;
-- the real hiding is done by the layout when the combat ends)
local hiddenIdx = {}
local function RecalcHidden()
    for k in pairs(hiddenIdx) do hiddenIdx[k] = nil end
    if MODE ~= "raid" or not ns.db then return end
    local c = Cfg()
    local n = GetNumRaidMembers()
    if n <= 0 then return end
    local subOf, count = {}, {}
    for i = 1, n do
        local _, _, sub = GetRaidRosterInfo(i)
        sub = sub or 1
        subOf[i] = sub
        count[sub] = (count[sub] or 0) + 1
    end
    local shown, k = {}, 0
    for g = 1, 8 do
        if count[g] and k < c.maxGroups then k = k + 1; shown[g] = true end
    end
    for i = 1, n do
        if not shown[subOf[i]] then hiddenIdx[i] = true end
    end
end

local function UpdateRange(f)
    local c = Cfg()
    if RF.previewing or RF.test then f:SetAlpha(0) return end   -- the sample is on show instead
    if hiddenIdx[f.index] then f:SetAlpha(0) return end
    if not c.rangeFade then f:SetAlpha(1) return end
    if not UnitIsConnected(f.unit) or not InRange(f.unit) then f:SetAlpha(c.outOfRangeAlpha) else f:SetAlpha(1) end
end

--------------------------------------------------------------------------
-- layout
--------------------------------------------------------------------------
local function Slot(c, groupPos, member)
    local w, h, sp, gsp = c.width, c.height, c.spacing, c.groupSpacing
    if c.growth == "RIGHT" then
        return (member - 1) * (w + sp), -((groupPos - 1) * (h + gsp))
    end
    return (groupPos - 1) * (w + gsp), -((member - 1) * (h + sp))
end

local function Bounds(c, groups, perGroup)
    local w, h, sp, gsp = c.width, c.height, c.spacing, c.groupSpacing
    if c.growth == "RIGHT" then
        return perGroup * w + (perGroup - 1) * sp, groups * h + (groups - 1) * gsp
    end
    return groups * w + (groups - 1) * gsp, perGroup * h + (perGroup - 1) * sp
end

function RF:Layout()
    local c = Cfg()
    RecalcHidden()
    if InCombatLockdown() then
        -- the frames cannot be moved now (it is done when the combat ends), but who each one shows follows the roster
        self.needLayout = true
        for i = 1, MAX do
            local b = buttons[i]
            if b then b.dirty = true end
        end
        pendingDirty = true
        return
    end
    self.needLayout = nil
    self:RegisterHC()
    -- every button is created now, out of combat (secure frames cannot be made or changed in combat)
    if not self.created then
        for i = 1, MAX do Button(i) end
        self.created = true
    end
    local enabled = Wanted(c)
    local groups = {}
    if enabled and not self.test then
        if MODE == "raid" then
            for i = 1, GetNumRaidMembers() do
                local _, _, sub = GetRaidRosterInfo(i)
                sub = sub or 1
                groups[sub] = groups[sub] or {}
                table.insert(groups[sub], i)
            end
        elseif GetNumRaidMembers() == 0 and GetNumPartyMembers() > 0 then
            -- party: you and the others in one group
            groups[1] = {}
            for i = 1, GetNumPartyMembers() + 1 do table.insert(groups[1], i) end
        end
    end
    -- the groups that exist, in order, up to the chosen maximum
    local order = {}
    for g = 1, 8 do
        if groups[g] and #groups[g] > 0 and #order < c.maxGroups then order[#order + 1] = g end
    end
    local placed = {}
    local maxPer = 1
    for pos, g in ipairs(order) do
        local list = groups[g]
        maxPer = max(maxPer, #list)
        for k, idx in ipairs(list) do
            local b = Button(idx)
            Style(b)
            b:ClearAllPoints()
            local x, y = Slot(c, pos, k)
            b:SetPoint("TOPLEFT", container, "TOPLEFT", x, y)
            if not b.watching then RegisterUnitWatch(b); b.watching = true end
            placed[b] = true
        end
    end
    -- every other button: while the frames are on, it waits after the last group (the game shows it by itself if somebody
    -- joins in the middle of a fight, when nothing can be moved); with the frames off, it stays out of sight
    local spare = 0
    for i = 1, MAX do
        local b = buttons[i]
        if b and not placed[b] then
            if enabled and not self.test and not hiddenIdx[i] then
                spare = spare + 1
                b:ClearAllPoints()
                local x, y = Slot(c, #order + 1 + floor((spare - 1) / 5), ((spare - 1) % 5) + 1)
                b:SetPoint("TOPLEFT", container, "TOPLEFT", x, y)
                if not b.watching then RegisterUnitWatch(b); b.watching = true end
            else
                if b.watching then UnregisterUnitWatch(b); b.watching = false end
                b:Hide()
            end
        end
    end
    local w, h = 10, 10
    if #order > 0 then w, h = Bounds(c, #order, maxPer) end
    self.liveW, self.liveH = w, h
    self:ApplyBlizzard()
    self:SizeContainer()
    self:RefreshPreview()
    self:UpdateAll()
    NotifyOmniCD()
end

function RF:PreviewCount()
    return (MODE == "raid") and 25 or 5   -- the edit mode sample: 5 groups of 5
end

function RF:SizeContainer()
    if InCombatLockdown() then self.sizePending = true return end   -- the container holds secure buttons: no resizing in combat
    self.sizePending = nil
    local c = Cfg()
    if self.previewing or self.test then
        local g, per = min(c.maxGroups, floor((self:PreviewCount() - 1) / 5) + 1), 5
        local w, h = Bounds(c, g, per)
        container:SetSize(max(10, w), max(10, h))
    else
        container:SetSize(max(10, self.liveW or 10), max(10, self.liveH or 10))
    end
end

function RF:UpdateAll()
    if not ns.db then return end
    for i = 1, MAX do
        local b = buttons[i]
        if b and b:IsShown() then Update(b) end
    end
end

--------------------------------------------------------------------------
-- edit mode / test preview (fake members)
--------------------------------------------------------------------------
local CLASSES = { "WARRIOR", "PRIEST", "MAGE", "DRUID", "HUNTER", "PALADIN", "SHAMAN", "ROGUE", "WARLOCK", "DEATHKNIGHT" }
local FAKE_ICONS = { "Interface\\Icons\\Spell_Holy_Renew", "Interface\\Icons\\Spell_Nature_Rejuvenation",
    "Interface\\Icons\\Spell_Holy_PowerWordShield", "Interface\\Icons\\Spell_Holy_PrayerOfMendingtga",
    "Interface\\Icons\\Spell_Nature_HealingTouch", "Interface\\Icons\\Spell_Holy_SealOfSalvation" }

function RF:RefreshPreview()
    local c = Cfg()
    local live
    if MODE == "raid" then live = Wanted(c) and not self.test and (GetNumRaidMembers() or 0) > 0
    else live = Wanted(c) and not self.test and (GetNumRaidMembers() or 0) == 0 and (GetNumPartyMembers() or 0) > 0 end
    -- the sample is also shown while you are in a real group: the live frames are made invisible meanwhile
    local show = (self.previewing or self.test) and true or false
    local count = self:PreviewCount()
    if show then
        for i = 1, MAX do
            local b = buttons[i]
            if b then b:SetAlpha(0) end
        end
    else
        for i = 1, MAX do
            local b = buttons[i]
            if b then b:SetAlpha(1) end   -- (the range check dims the ones that are out of range again)
        end
    end
    for i = 1, 25 do
        local p = previews[i]
        if show and i <= count and floor((i - 1) / 5) + 1 <= c.maxGroups then
            if not p then
                p = CreateFrame("Frame", nil, container)
                p:SetFrameStrata("HIGH")
                BuildVisuals(p)
                p:EnableMouse(true)
                p:SetScript("OnMouseUp", RightClick)
                previews[i] = p
            end
            Style(p)
            p:ClearAllPoints()
            local g, k = floor((i - 1) / 5) + 1, (i - 1) % 5 + 1
            local x, y = Slot(c, g, k)
            p:SetPoint("TOPLEFT", container, "TOPLEFT", x, y)
            local class = CLASSES[(i - 1) % #CLASSES + 1]
            local pct = 0.35 + ((i * 37) % 65) / 100
            p.hp:SetMinMaxValues(0, 100)
            p.hp:SetValue(pct * 100)
            DrawHeal(p, pct * 100, 100, (c.healPrediction and i % 3 == 0) and 14 or 0, (c.healPrediction and c.healOthers and i % 4 == 1) and 10 or 0)
            local r, gg, b = HealthColor(c, pct * 100, 100, class)
            if i % 7 == 3 and c.debuffColorBar then local col = DebuffTypeColor and DebuffTypeColor.Magic; if col then r, gg, b = col.r, col.g, col.b end end
            local first = i % 7 == 5 and c.auraColors and c.auraColors[1]
            if first then r, gg, b = first.r or 1, first.g or 1, first.b or 1 end
            p.hp:SetStatusBarColor(r, gg, b)
            if c.bgClassColor then
                local cr, cg, cb = ClassColor(class)
                p.hpbg:SetVertexColor(cr * 0.5, cg * 0.5, cb * 0.5)
            else
                p.hpbg:SetVertexColor(r * 0.25, gg * 0.25, b * 0.25)
            end
            p.bg:SetTexture(0, 0, 0, c.bgAlpha)
            p.name:SetText(Clip(L["Raid"] .. " " .. i, c.nameLength))
            if c.nameClassColor then p.name:SetTextColor(ClassColor(class)) else p.name:SetTextColor(1, 1, 1) end
            p.status:SetText("")
            p.textup:SetText("")
            if c.showDispelText and i % 7 == 3 then p.textup:SetText("Magic"); p.textup:SetTextColor(0.2, 0.6, 1) end
            local t = c.healthText
            if t == "PERCENT" then p.hptext:SetText(floor(pct * 100) .. "%")
            elseif t == "CURRENT" then p.hptext:SetText(Short(pct * 24000))
            elseif t == "DEFICIT" and pct < 1 then p.hptext:SetText("-" .. Short((1 - pct) * 24000))
            else p.hptext:SetText("") end
            p.hptext:SetTextColor(1, 1, 1)
            p.power:SetMinMaxValues(0, 100); p.power:SetValue(70); p.power:SetStatusBarColor(0.3, 0.4, 1)
            p.role:Hide(); p.leader:Hide(); p.raidIcon:Hide(); p.ready:Hide()
            if c.showRole and (i == 1 or i == 6) then p.role:SetTexCoord(unpack(ROLE_COORDS.TANK)); p.role:Show()
            elseif c.showRole and (i == 2 or i == 7) then p.role:SetTexCoord(unpack(ROLE_COORDS.HEALER)); p.role:Show() end
            if c.showLeader and i == 1 then p.leader:SetTexture("Interface\\GroupFrame\\UI-Group-LeaderIcon"); p.leader:Show() end
            if c.showRaidIcon and i == 3 then SetRaidTargetIconTexture(p.raidIcon, 8); p.raidIcon:Show() end
            for _, d in ipairs(p.debuffs) do d:Hide() end
            if c.showDebuffs and i % 4 == 2 then
                local col = DebuffTypeColor and DebuffTypeColor.Magic or { r = 0.2, g = 0.6, b = 1 }
                ShowIcon(p.debuffs[1], "Interface\\Icons\\Spell_Shadow_ShadowWordPain", 1, 0, 0, col, false)
            end
            -- boss debuff, buff slots, cooldown row
            p.boss:Hide()
            if c.bossDebuffs and i % 9 == 4 then
                ShowIcon(p.boss, "Interface\\Icons\\Spell_Shadow_UnholyFrenzy", 2, 0, 0, { r = 1, g = 0, b = 0 }, false)
            end
            -- a big crowd control icon, when BigDebuffs is on
            for _, d in ipairs(p.bigs) do d:Hide() end
            if GetBD() and i % 7 == 2 then
                local d = BigIcon(p, 1)
                local px = floor(c.height * 0.5)
                d:SetSize(px, px)
                d:ClearAllPoints()
                d:SetPoint("CENTER", p.hp, "CENTER", 0, 0)
                ShowIcon(d, "Interface\\Icons\\Spell_Nature_Polymorph", 1, 0, 0, { r = 0.8, g = 0.2, b = 0.2 }, false)
            end
            for ai, key in ipairs(AREA_KEYS) do
                local a = c.areas[key]
                local icons = p.areaIcons[key]
                local n = 0
                if a.on then
                    -- the preview shows one icon per area (the first spell you chose, or a sample icon)
                    n = 1
                    for k = 1, n do
                        local d = icons[k] or AreaIcon(p, key, k)
                        d:SetSize(a.size, a.size)
                        PlaceIcon(d, p, key, k, n, a.size, a.grow)
                        local sp = #a.spells > 0 and a.spells[(k - 1) % #a.spells + 1]
                        ShowIcon(d, sp and RF.IconOf(sp) or FAKE_ICONS[(k - 1) % #FAKE_ICONS + 1], 1, 0, 0, nil, false)
                    end
                end
                for k = n + 1, #icons do icons[k]:Hide() end
            end
            SetBorder(p, 0, 0, 0)
            ShowAggro(p, c, (c.aggro and i % 6 == 0) and 3 or ((c.aggro and i % 11 == 0) and 2 or 0))
            p:SetAlpha((c.rangeFade and i % 8 == 0) and c.outOfRangeAlpha or 1)
            p:Show()
        elseif p then
            p:Hide()
        end
    end
end

-- test mode: 25 fake players, whatever the group you are in (not saved, it ends with the edit mode)
function RF:SetTest(on)
    self.test = on and true or false
    if not InCombatLockdown() then self:Layout() else self:SizeContainer(); self:RefreshPreview() end
end

function RF:SetPreview(on)
    self.previewing = on and true or false
    if not on and self.test then
        self.test = false
        if ns.Panel and ns.Panel.RefreshRaid then ns.Panel:RefreshRaid() end
        if not InCombatLockdown() then self:Layout() end
    end
    self:SizeContainer()
    self:RefreshPreview()
end

--------------------------------------------------------------------------
-- options
--------------------------------------------------------------------------
function RF:Get(key)
    local v = Cfg()[key]
    if v == nil and key == "strata" then return "HIGH" end
    return v
end
function RF:Areas() return Cfg().areas end

function RF:Set(key, value)
    if not ns.db then return end
    ns:Layout()[MODE][key] = value
    ns:Touch()
    self:Apply()
end

-- the frame strata of the frames (settable: above or below the other addons / windows)
local STRATAS = { BACKGROUND = true, LOW = true, MEDIUM = true, HIGH = true, DIALOG = true, FULLSCREEN = true, FULLSCREEN_DIALOG = true }
function RF:ApplyStrata()
    if InCombatLockdown() then self.needLayout = true return end
    local st = Cfg().strata
    if not STRATAS[st] then st = "HIGH" end
    container:SetFrameStrata(st)
    for _, b in pairs(buttons) do b:SetFrameStrata(st) end
    for _, p in pairs(previews) do p:SetFrameStrata(st) end
end

-- the stock party frames are hidden while ours are on (a replacement for Show keeps them away; it is undone when they are off)
function RF:ApplyBlizzard()
    if MODE ~= "party" or InCombatLockdown() then return end
    local c = Cfg()
    local hide = Wanted(c) and c.hideBlizzard
    for i = 1, 4 do
        local f = _G["PartyMemberFrame" .. i]
        if f then
            -- never replace f.Show: that taints Blizzard's own code, which then gets its pet frame calls blocked in combat.
            -- An OnShow script hook (no change to the frame's own methods, which would taint) keeps the frame away instead (alpha 0 always, Hide when out of combat)
            if hide then
                if not f.emlShowHook then
                    f.emlShowHook = true
                    f:HookScript("OnShow", function(self)
                        if self.emlHidden then
                            self:SetAlpha(0)
                            if not InCombatLockdown() then self:Hide() end
                        end
                    end)
                end
                f.emlHidden = true
                f:SetAlpha(0)
                f:Hide()
            elseif f.emlHidden then
                f.emlHidden = nil
                f:SetAlpha(1)
                if PartyMemberFrame_UpdateMember then PartyMemberFrame_UpdateMember(f) end
            end
        end
    end
end

-- copy every setting of the other kind of frames (raid <-> party) here; the number of groups and the stock party frames option stay
function RF:CopyFrom(other)
    if not ns.db or not other or other == self then return end
    local lay = ns:Layout()
    local src, dst = lay[other.mode], lay[MODE]
    local keepGroups, keepHide = dst.maxGroups, dst.hideBlizzard
    local copy = ns.deepcopy(src)
    for k in pairs(dst) do dst[k] = nil end
    for k, v in pairs(copy) do dst[k] = v end
    dst.maxGroups, dst.hideBlizzard = keepGroups, keepHide
    ns:Touch()
    self:Apply()
    ns.Print(string.format(L["Settings copied from the %s frames."], other.mode == "raid" and L["raid"] or L["party"]))
end

function RF:Apply()
    if not ns.db then return end
    RefreshDispel()
    RefreshRangeSpell()
    if InCombatLockdown() then
        self.needLayout = true
        self:RefreshPreview()
        return
    end
    for _, b in pairs(buttons) do Style(b) end
    self:Layout()
    self:ApplyStrata()
    self:ApplyBlizzard()
end

--------------------------------------------------------------------------
-- slot editor: the nine areas of the frame and the spell list of the chosen one
--------------------------------------------------------------------------
local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"

local function IconOf(e)
    local n = SpellName(e)
    local icon = n and select(3, GetSpellInfo(n))
    if not icon and e.id then icon = select(3, GetSpellInfo(e.id)) end
    return icon or QUESTION
end
RF.IconOf = IconOf

local function Changed()
    ns:Touch()
    RF:Apply()
    RF:RefreshSlotWin()
end

function RF:SetAreaOn(key, on)
    if not ns.db then return end
    Cfg().areas[key].on = on and true or false
    ns:Touch()
    self:Apply()
    self:RefreshSlotWin()
end

local FLAT = { bgFile = WHITE, edgeFile = WHITE, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } }

--------------------------------------------------------------------------
-- spell index for the autocomplete: every spell name of the client, built a few thousand ids per frame
--------------------------------------------------------------------------
local Index = { lname = {}, name = {}, id = {}, rank = {}, n = 0, done = false, building = false }

function ns.SpellIndexInfo() return Index.n, Index.done end

local function BuildIndex()
    if Index.done or Index.building then return end
    Index.building = true
    local seen, cur = {}, 0
    local f = CreateFrame("Frame")
    f:SetScript("OnUpdate", ns.GC("RaidFrames:1262 OnUpdate", function(self)
        local last = min(cur + 5000, 80000)
        for id = cur + 1, last do
            local name, rank = GetSpellInfo(id)
            if name then
                -- one entry per rank ("Rejuvenation" Rank 1, Rank 2...); spells without a rank are listed once
                local key = name .. "\1" .. (rank or "")
                if not seen[key] then
                    seen[key] = true
                    local k = Index.n + 1
                    Index.n = k
                    Index.lname[k], Index.name[k], Index.id[k] = name:lower(), name, id
                    Index.rank[k] = (rank and rank ~= "") and rank or nil
                end
            end
        end
        cur = last
        if cur >= 80000 then
            self:SetScript("OnUpdate", nil)
            Index.done, Index.building = true, false
            if RF.slotWin and RF.slotWin.add and RF.slotWin.add:HasFocus() then RF:Suggest() end
        end
    end))
end

local function RankNumber(r) return r and tonumber(r:match("(%d+)")) or 0 end

local function Search(text, limit)
    local res = {}
    text = (text or ""):gsub("^%s+", ""):gsub("%s+$", ""):lower()
    if #text < 2 then
        local id = tonumber(text)
        if id then
            local nm, rk = GetSpellInfo(id)
            if nm then res[1] = { id = id, name = nm, rank = (rk and rk ~= "") and rk or nil } end
        end
        return res
    end
    local id = tonumber(text)
    if id then
        local nm, rk = GetSpellInfo(id)
        if nm then res[1] = { id = id, name = nm, rank = (rk and rk ~= "") and rk or nil } end
        return res
    end
    local lname = Index.lname
    local pool = max(limit, 300)
    for i = 1, Index.n do   -- names that begin with the text first
        if lname[i]:sub(1, #text) == text then
            res[#res + 1] = { id = Index.id[i], name = Index.name[i], rank = Index.rank[i], cls = 1, ln = lname[i] }
            if #res >= pool then break end
        end
    end
    if #res < pool then
        for i = 1, Index.n do   -- then the ones that only contain it
            local ln = lname[i]
            if ln:find(text, 1, true) and ln:sub(1, #text) ~= text then
                res[#res + 1] = { id = Index.id[i], name = Index.name[i], rank = Index.rank[i], cls = 2, ln = ln }
                if #res >= pool then break end
            end
        end
    end
    -- names that begin with the text, then by name, and the newest rank of each spell first
    table.sort(res, function(a, b)
        if a.cls ~= b.cls then return a.cls < b.cls end
        if a.ln ~= b.ln then return a.ln < b.ln end
        local ra, rb = RankNumber(a.rank), RankNumber(b.rank)
        if ra ~= rb then return ra > rb end
        return a.id > b.id
    end)
    for i = #res, limit + 1, -1 do res[i] = nil end
    return res
end

--------------------------------------------------------------------------
-- widgets
--------------------------------------------------------------------------
-- a flat text box (the stock template gets cut at the sides in a small window)
local function FlatEdit(parent, w, h)
    local eb = CreateFrame("EditBox", nil, parent)
    eb:SetSize(w, h)
    eb:SetBackdrop(FLAT)
    eb:SetBackdropColor(0.03, 0.03, 0.03, 1)
    eb:SetBackdropBorderColor(0.4, 0.34, 0.2, 1)
    eb:SetFontObject(ChatFontNormal)
    eb:SetTextInsets(6, 6, 0, 0)
    eb:SetAutoFocus(false)
    eb:SetScript("OnEditFocusGained", function(self) self:SetBackdropBorderColor(1, 0.82, 0, 1) end)
    eb:SetScript("OnEditFocusLost", function(self) self:SetBackdropBorderColor(0.4, 0.34, 0.2, 1) end)
    return eb
end

local function NumBox(parent, x, y, onCommit)
    local eb = FlatEdit(parent, 38, 22)
    eb:SetPoint("TOPLEFT", x, y)
    eb:SetMaxLetters(2)
    eb:SetNumeric(true)
    eb:SetJustifyH("CENTER")
    local function Commit(self)
        local v = tonumber(self:GetText())
        if v then onCommit(v) end
    end
    eb:SetScript("OnEnterPressed", function(self) Commit(self); self:ClearFocus() end)
    eb:HookScript("OnEditFocusLost", Commit)
    eb:SetScript("OnEscapePressed", function(self) self:ClearFocus(); RF:RefreshSlotWin() end)
    return eb
end

local function MakeRow(w, i)
    local row = CreateFrame("Frame", nil, w.child)
    row:SetSize(290, 24)
    row:SetPoint("TOPLEFT", w.child, "TOPLEFT", 0, -(i - 1) * 24)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(18, 18)
    row.icon:SetPoint("LEFT", 2, 0)
    row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.name:SetPoint("LEFT", 24, 0)
    row.name:SetWidth(108)
    row.name:SetJustifyH("LEFT")
    local function Check(x)
        local c = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
        c:SetSize(22, 22)
        c:SetPoint("LEFT", x, 0)
        return c
    end
    row.own = Check(136)
    row.all = Check(168)
    local function Small(text, x, fn)
        local b = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
        b:SetSize(22, 20)
        b:SetPoint("LEFT", x, 0)
        b:SetText(text)
        b:SetScript("OnClick", fn)
        return b
    end
    -- "Mine" and "All" exclude each other; with neither on the spell is switched off
    row.own:SetScript("OnClick", function(self)
        local sp = row.sp
        if not sp then return end
        sp.own = self:GetChecked() and true or nil
        if sp.own then sp.all = nil end
        Changed()
    end)
    row.all:SetScript("OnClick", function(self)
        local sp = row.sp
        if not sp then return end
        sp.all = self:GetChecked() and true or nil
        if sp.all then sp.own = nil end
        Changed()
    end)
    row.up = Small("^", 200, function()
        local list = Cfg().areas[w.sel].spells
        local k = row.index
        if k and k > 1 then list[k], list[k - 1] = list[k - 1], list[k]; Changed() end
    end)
    row.down = Small("v", 223, function()
        local list = Cfg().areas[w.sel].spells
        local k = row.index
        if k and k < #list then list[k], list[k + 1] = list[k + 1], list[k]; Changed() end
    end)
    row.del = Small("x", 250, function()
        local list = Cfg().areas[w.sel].spells
        if row.index then table.remove(list, row.index); Changed() end
    end)
    row:EnableMouse(true)
    row:SetScript("OnEnter", function(self)
        local sp = self.sp
        if not sp then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(SpellName(sp) or "?", 1, 1, 1)
        if sp.id then GameTooltip:AddLine("ID " .. sp.id, 0.7, 0.7, 0.7) end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return row
end

local GROW = { { "LEFT", L["Grow left"] }, { "CENTER", L["Grow center"] }, { "RIGHT", L["Grow right"] } }

local function BuildSlotWin()
    local w = CreateFrame("Frame", "EML" .. CAP .. "Slots", UIParent)
    w:SetSize(350, 628)
    w:SetPoint("CENTER", UIParent, "CENTER", 220, 0)
    w:SetFrameStrata("FULLSCREEN_DIALOG")
    w:SetFrameLevel(100)   -- (levels much above 100 hide the child frames in this client)
    w:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 2, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    w:SetBackdropColor(0.05, 0.04, 0.032, 0.98)
    w:SetBackdropBorderColor(0.5, 0.42, 0.24, 1)
    w:EnableMouse(true)
    w:SetMovable(true)
    w:RegisterForDrag("LeftButton")
    w:SetScript("OnDragStart", function(self) self:StartMoving() end)
    w:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    tinsert(UISpecialFrames, "EML" .. CAP .. "Slots")
    w.sel = "TR"

    local title = w:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOP", 0, -12)
    title:SetText(L["Raid frame slots"])
    local close = CreateFrame("Button", nil, w, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 2, 2)
    local hint = w:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("TOPLEFT", 14, -38)
    hint:SetWidth(320)
    hint:SetJustifyH("LEFT")
    hint:SetText(L["Choose an area, switch it on and add the spells you want to see there."])

    -- the nine areas as a 3 x 3 grid (the icons are drawn where they will be on the frame)
    w.cells = {}
    for idx, key in ipairs(AREA_KEYS) do
        local col, row = (idx - 1) % 3, floor((idx - 1) / 3)
        local b = CreateFrame("Button", nil, w)
        b:SetSize(104, 50)
        b:SetPoint("TOPLEFT", 14 + col * 108, -64 - row * 54)
        b:SetBackdrop(FLAT)
        b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.label:SetPoint("CENTER", 0, 0)
        b.label:SetFont(STANDARD_TEXT_FONT, 9)
        b.inner = CreateFrame("Frame", nil, b)
        b.inner:SetPoint("TOPLEFT", 2, -2)
        b.inner:SetPoint("BOTTOMRIGHT", -2, 2)
        b.inner:SetFrameLevel(b:GetFrameLevel() + 2)
        b.icons = {}
        for i = 1, 6 do
            local t = b.inner:CreateTexture(nil, "ARTWORK")
            t:SetSize(14, 14)
            t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            t:Hide()
            b.icons[i] = t
        end
        b:SetScript("OnClick", function() w.sel = key; RF:RefreshSlotWin() end)
        w.cells[key] = b
    end

    -- the chosen area
    w.head = w:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    w.head:SetPoint("TOPLEFT", 16, -232)
    w.enable = CreateFrame("CheckButton", nil, w, "UICheckButtonTemplate")
    w.enable:SetSize(24, 24)
    w.enable:SetPoint("TOPLEFT", 12, -250)
    local et = w:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    et:SetPoint("LEFT", w.enable, "RIGHT", 2, 0)
    et:SetText(L["Enabled"])
    w.enable:SetScript("OnClick", function(self)
        Cfg().areas[w.sel].on = self:GetChecked() and true or false
        Changed()
    end)
    local sl = w:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    sl:SetPoint("TOPLEFT", 122, -256)
    sl:SetText(L["Icon size"])
    w.sizeBox = NumBox(w, 184, -252, function(v)
        Cfg().areas[w.sel].size = max(8, min(40, v)); Changed()
    end)
    local ml = w:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    ml:SetPoint("TOPLEFT", 234, -256)
    ml:SetText(L["Max icons"])
    w.maxBox = NumBox(w, 296, -252, function(v)
        Cfg().areas[w.sel].max = max(1, min(8, v)); Changed()
    end)

    -- the direction in which several icons grow
    local gl = w:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    gl:SetPoint("TOPLEFT", 16, -284)
    gl:SetText(L["Growth"])
    w.grow = {}
    for i, g in ipairs(GROW) do
        local b = CreateFrame("Button", nil, w)
        b:SetSize(78, 20)
        b:SetPoint("TOPLEFT", 82 + (i - 1) * 82, -279)
        b:SetBackdrop(FLAT)
        b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.text:SetPoint("CENTER")
        b.text:SetText(g[2])
        b.value = g[1]
        b:SetScript("OnClick", function(self)
            Cfg().areas[w.sel].grow = self.value
            Changed()
        end)
        w.grow[i] = b
    end

    -- headers of the two columns
    local hOwn = w:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    hOwn:SetPoint("TOPLEFT", 142, -312)
    hOwn:SetText(L["Mine"])
    local hAll = w:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    hAll:SetPoint("TOPLEFT", 182, -312)
    hAll:SetText(L["All"])

    local sf = CreateFrame("ScrollFrame", "EML" .. CAP .. "SlotsScroll", w, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 14, -326)
    sf:SetPoint("BOTTOMRIGHT", -32, 82)
    w.child = CreateFrame("Frame", nil, sf)
    w.child:SetSize(290, 24)
    sf:SetScrollChild(w.child)
    w.rows = {}

    -- add a spell: type a name or an id, the matching spells are listed
    local al = w:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    al:SetPoint("BOTTOMLEFT", 16, 58)
    al:SetText(L["Spell name or id"])
    w.add = FlatEdit(w, 250, 24)
    w.add:SetPoint("BOTTOMLEFT", 16, 32)
    w.add:SetMaxLetters(60)
    local addBtn = CreateFrame("Button", nil, w, "UIPanelButtonTemplate")
    addBtn:SetSize(60, 24)
    addBtn:SetPoint("LEFT", w.add, "RIGHT", 6, 0)
    addBtn:SetText(L["Add"])
    local ids = ns.FlatButton(w, L["List of boss debuff ids"], 170, 20, function() RF:ShowIDs() end)
    ids:SetPoint("BOTTOMLEFT", 14, 8)

    -- the list of matches (opens above the box)
    w.sugg = CreateFrame("Frame", nil, w)
    w.sugg:SetSize(326, 8 * 22 + 4)
    w.sugg:SetPoint("BOTTOMLEFT", w.add, "TOPLEFT", 0, 4)
    w.sugg:SetFrameLevel(w:GetFrameLevel() + 20)
    w.sugg:SetBackdrop(FLAT)
    w.sugg:SetBackdropColor(0.02, 0.02, 0.02, 1)
    w.sugg:SetBackdropBorderColor(0.6, 0.5, 0.2, 1)
    w.sugg:Hide()
    w.sugg.rows = {}
    -- a scroll bar for the long lists (every rank of every spell with that name)
    w.sugg.sf = CreateFrame("ScrollFrame", "EML" .. CAP .. "SlotSuggScroll", w.sugg, "FauxScrollFrameTemplate")
    w.sugg.sf:SetPoint("TOPLEFT", 2, -2)
    w.sugg.sf:SetPoint("BOTTOMRIGHT", -24, 2)
    w.sugg.sf:SetScript("OnVerticalScroll", function(self, offset) FauxScrollFrame_OnVerticalScroll(self, offset, 22, function() RF:FillSugg() end) end)
    w.sugg:EnableMouseWheel(true)
    w.sugg:SetScript("OnMouseWheel", function(_, delta)
        local bar = _G[w.sugg.sf:GetName() .. "ScrollBar"]
        if bar then bar:SetValue(bar:GetValue() - delta * 44) end
    end)
    w.results = {}
    for i = 1, 8 do
        local r = CreateFrame("Button", nil, w.sugg)
        r:SetSize(312, 22)
        r:SetPoint("TOPLEFT", 2, -2 - (i - 1) * 22)
        r:SetHighlightTexture("Interface\\Buttons\\UI-Listbox-Highlight2")
        r.icon = r:CreateTexture(nil, "ARTWORK")
        r.icon:SetSize(18, 18)
        r.icon:SetPoint("LEFT", 2, 0)
        r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        r.text:SetPoint("LEFT", 26, 0)
        r.text:SetWidth(220)
        r.text:SetJustifyH("LEFT")
        r.idtext = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        r.idtext:SetPoint("RIGHT", -4, 0)
        r:SetScript("OnClick", function(self) if self.spell then RF:AddSpell(self.spell) end end)
        w.sugg.rows[i] = r
    end
    w.add:SetScript("OnTextChanged", function(self, user) if user then RF:Suggest() end end)
    w.add:SetScript("OnEditFocusGained", function(self)
        self:SetBackdropBorderColor(1, 0.82, 0, 1)
        BuildIndex()
        RF:Suggest()
    end)
    w.add:SetScript("OnEditFocusLost", function(self)
        self:SetBackdropBorderColor(0.4, 0.34, 0.2, 1)
        ns:After(0.25, function() if not self:HasFocus() then w.sugg:Hide() end end)   -- time for a click on the list
    end)
    w.add:SetScript("OnEscapePressed", function(s) s:SetText(""); s:ClearFocus(); w.sugg:Hide() end)
    local function Enter()
        local first = w.sugg.rows[1]
        if w.sugg:IsShown() and first and first.spell then
            RF:AddSpell(first.spell)
        else
            local text = (w.add:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
            if text ~= "" then RF:AddSpell(tonumber(text) and { id = tonumber(text) } or { name = text }) end
        end
    end
    w.add:SetScript("OnEnterPressed", Enter)
    addBtn:SetScript("OnClick", Enter)
    return w
end

function RF:Suggest()
    local w = self.slotWin
    if not w or not w.add then return end
    local text = w.add:GetText() or ""
    if text:gsub("%s", "") == "" then w.sugg:Hide() return end
    w.results = Search(text, 100)
    if #w.results > 0 then
        w.sugg:SetHeight(min(#w.results, 8) * 22 + 4)
        w.sugg:Show()
        FauxScrollFrame_SetOffset(w.sugg.sf, 0)
        w.sugg.sf:SetVerticalScroll(0)
        self:FillSugg()
    else
        w.sugg:Hide()
    end
end

-- the rows of the list of matches (the visible part, with its scroll bar)
function RF:FillSugg()
    local w = self.slotWin
    if not w or not w.sugg or not w.results then return end
    local res = w.results
    FauxScrollFrame_Update(w.sugg.sf, #res, 8, 22)
    local off = FauxScrollFrame_GetOffset(w.sugg.sf)
    for i, r in ipairs(w.sugg.rows) do
        local s = res[off + i]
        if s then
            r.spell = s
            r.icon:SetTexture(select(3, GetSpellInfo(s.id)) or QUESTION)
            r.text:SetText(s.name .. (s.rank and (" |cff9a9a9a(" .. s.rank .. ")|r") or ""))
            r.idtext:SetText(s.id)
            r:Show()
        else
            r.spell = nil
            r:Hide()
        end
    end
end

-- add a spell to the chosen area; it is yours ("Mine") until you change it
function RF:AddSpell(spell)
    local w = self.slotWin
    if not w or not spell then return end
    local e = spell.id and { id = spell.id } or { name = spell.name }
    e.own = true
    table.insert(Cfg().areas[w.sel].spells, e)
    w.add:SetText("")
    w.add:ClearFocus()
    w.sugg:Hide()
    Changed()
end

function RF:RefreshSlotWin()
    local w = self.slotWin
    if not w or not w:IsShown() or not ns.db then return end
    local c = Cfg()
    for key, b in pairs(w.cells) do
        local a = c.areas[key]
        b.label:SetText(RF.AREA_LABEL[key])
        local sel = key == w.sel
        if sel then b:SetBackdropBorderColor(1, 0.82, 0, 1) else b:SetBackdropBorderColor(0.3, 0.3, 0.3, 1) end
        if a.on then b:SetBackdropColor(0.1, 0.16, 0.1, 1) else b:SetBackdropColor(0.04, 0.04, 0.04, 1) end
        local shown = a.on and min(#a.spells, a.max or 4, 6) or 0
        -- the label fades when there are icons in the cell
        if shown > 0 then b.label:SetTextColor(1, 1, 1, 0.0) elseif a.on then b.label:SetTextColor(0.9, 0.9, 0.9, 1) else b.label:SetTextColor(0.5, 0.5, 0.5, 1) end
        for i, t in ipairs(b.icons) do
            if i <= shown then
                t:SetTexture(IconOf(a.spells[i]))
                PlaceIconIn(t, b.inner, 100, key, i, shown, 14, a.grow)
                t:Show()
            else
                t:Hide()
            end
        end
    end
    local a = c.areas[w.sel]
    w.head:SetText(RF.AREA_LABEL[w.sel])
    w.enable:SetChecked(a.on and true or false)
    if not w.sizeBox:HasFocus() then w.sizeBox:SetText(a.size) end
    if not w.maxBox:HasFocus() then w.maxBox:SetText(a.max) end
    for _, b in ipairs(w.grow) do
        if b.value == a.grow then
            b:SetBackdropColor(0.26, 0.2, 0.08, 1); b:SetBackdropBorderColor(1, 0.82, 0, 1)
        else
            b:SetBackdropColor(0.08, 0.07, 0.06, 1); b:SetBackdropBorderColor(0.3, 0.3, 0.3, 1)
        end
    end
    local n = #a.spells
    for i = 1, max(n, #w.rows) do
        local row = w.rows[i]
        if i <= n then
            if not row then row = MakeRow(w, i); w.rows[i] = row end
            local sp = a.spells[i]
            row.sp, row.index = sp, i
            row.icon:SetTexture(IconOf(sp))
            row.name:SetText(SpellName(sp) or "?")
            row.own:SetChecked(sp.own and not sp.all and true or false)
            row.all:SetChecked(sp.all and true or false)
            row:Show()
        elseif row then
            row.sp, row.index = nil, nil
            row:Hide()
        end
    end
    w.child:SetHeight(max(24, n * 24))
end

function RF:OpenSlotEditor(key)
    if not ns.db then return end
    if not self.slotWin then self.slotWin = BuildSlotWin() end
    local w = self.slotWin
    if key then w.sel = key end
    w:Show()
    self:RefreshSlotWin()
end

--------------------------------------------------------------------------
-- export / import of the settings of these frames only (not the rest of the layout)
--------------------------------------------------------------------------
local SHARE_PREFIX = "EMR1:"

local function Clamp(v, lo, hi, def)
    v = tonumber(v)
    if not v then return def end
    return max(lo, min(hi, v))
end

function RF:OpenShare(kind)
    if not ns.db then return end
    local w = self.shareWin
    if not w then
        w = CreateFrame("Frame", "EML" .. CAP .. "Share", UIParent)
        w:SetSize(440, 300)
        w:SetPoint("CENTER")
        w:SetFrameStrata("FULLSCREEN_DIALOG")
        w:SetFrameLevel(100)   -- (levels much above 100 hide the child frames in this client)
        w:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 2, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
        w:SetBackdropColor(0.06, 0.055, 0.05, 0.98)
        w:SetBackdropBorderColor(0.55, 0.45, 0.2, 1)
        w:EnableMouse(true)
        w:SetMovable(true)
        w:RegisterForDrag("LeftButton")
        w:SetScript("OnDragStart", function(self) self:StartMoving() end)
        w:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
        w:Hide()
        tinsert(UISpecialFrames, w:GetName())
        w.title = w:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        w.title:SetPoint("TOP", 0, -12)
        local close = CreateFrame("Button", nil, w, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", 2, 2)
        w.hint = w:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        w.hint:SetPoint("TOPLEFT", 16, -40)
        w.hint:SetWidth(408)
        w.hint:SetJustifyH("LEFT")
        local sf = CreateFrame("ScrollFrame", "EML" .. CAP .. "ShareScroll", w, "UIPanelScrollFrameTemplate")
        sf:SetPoint("TOPLEFT", 16, -68)
        sf:SetPoint("BOTTOMRIGHT", -34, 52)
        w.eb = CreateFrame("EditBox", nil, sf)
        w.eb:SetMultiLine(true)
        w.eb:SetAutoFocus(false)
        w.eb:SetFontObject(ChatFontNormal)
        w.eb:SetWidth(380)
        w.eb:SetMaxLetters(0)
        w.eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        sf:SetScrollChild(w.eb)
        local bg = CreateFrame("Frame", nil, w)
        bg:SetPoint("TOPLEFT", sf, "TOPLEFT", -4, 4)
        bg:SetPoint("BOTTOMRIGHT", sf, "BOTTOMRIGHT", 26, -4)
        bg:SetBackdrop(FLAT)
        bg:SetBackdropColor(0.02, 0.02, 0.02, 1)
        bg:SetBackdropBorderColor(0.4, 0.34, 0.2, 1)
        bg:SetFrameLevel(sf:GetFrameLevel() - 1)
        w.go = ns.FlatButton(w, L["Import"], 120, 24, function() RF:DoImport() end)
        w.go:SetPoint("BOTTOMLEFT", 16, 14)
        w.done = ns.FlatButton(w, L["Close"], 120, 24, function() w:Hide() end)
        w.done:SetPoint("BOTTOMRIGHT", -16, 14)
        self.shareWin = w
    end
    w.kind = kind
    local what = (MODE == "raid") and L["Raid Frames"] or L["Party Frames (raid style)"]
    if kind == "export" then
        w.title:SetText(L["Export"] .. ": " .. what)
        w.hint:SetText(L["Select all (Ctrl+A), copy (Ctrl+C) and send it. Only these frames' settings are in it."])
        w.eb:SetText(ns:EncodeTable(SHARE_PREFIX, { mode = MODE, cfg = Cfg() }))
        w.go:Hide()
        w:Show()
        w.eb:SetFocus()
        w.eb:HighlightText()
    else
        w.title:SetText(L["Import"] .. ": " .. what)
        w.hint:SetText(L["Paste the text here and press Import. It replaces the settings of these frames."])
        w.eb:SetText("")
        w.go:Show()
        w:Show()
        w.eb:SetFocus()
    end
end

function RF:DoImport()
    local w = self.shareWin
    if not w or not ns.db then return end
    local data = ns:DecodeTable(SHARE_PREFIX, w.eb:GetText())
    if not data or type(data.cfg) ~= "table" then ns.Print(L["Invalid import string."]) return end
    if data.mode ~= MODE then ns.Print(L["That text is for the other kind of frames."]) return end
    local new = ns.deepcopy(data.cfg)
    ns.fill(new, ns.layoutDefaults[MODE])
    new.width = Clamp(new.width, 40, 200, 80)
    new.height = Clamp(new.height, 20, 100, 44)
    new.maxGroups = Clamp(new.maxGroups, 1, 8, 8)
    new.spacing = Clamp(new.spacing, 0, 20, 3)
    new.groupSpacing = Clamp(new.groupSpacing, 0, 40, 6)
    ns:Layout()[MODE] = new
    ns:Touch()
    self:Apply()
    if ns.Panel and ns.Panel.RefreshRaid then ns.Panel:RefreshRaid() end
    if ns.editing and ns.PlaceOverlays then ns:PlaceOverlays() end
    w:Hide()
    ns.Print(L["Settings imported."])
end

--------------------------------------------------------------------------
-- aura colors window: the buffs that color the health bar
--------------------------------------------------------------------------
local AURA_PALETTE = { { 0.1, 0.8, 0.56 }, { 0.9, 0.3, 0.9 }, { 1, 0.8, 0.2 }, { 0.3, 0.7, 1 }, { 1, 0.45, 0.2 }, { 0.6, 1, 0.3 } }
local MAX_RULES = 10

function RF:OpenAuraColors()
    if not ns.db then return end
    local w = self.auraWin
    if not w then
        w = CreateFrame("Frame", "EML" .. CAP .. "AuraColors", UIParent)
        w:SetSize(400, 100 + MAX_RULES * 28 + 40)
        w:SetPoint("CENTER")
        w:SetFrameStrata("FULLSCREEN_DIALOG")
        w:SetFrameLevel(100)   -- (levels much above 100 hide the child frames in this client)
        w:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 2, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
        w:SetBackdropColor(0.06, 0.055, 0.05, 0.98)
        w:SetBackdropBorderColor(0.55, 0.45, 0.2, 1)
        w:EnableMouse(true)
        w:SetMovable(true)
        w:RegisterForDrag("LeftButton")
        w:SetScript("OnDragStart", function(self) self:StartMoving() end)
        w:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
        w:Hide()
        tinsert(UISpecialFrames, w:GetName())
        local title = w:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOP", 0, -12)
        title:SetText(L["Aura colors"])
        local close = CreateFrame("Button", nil, w, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", 2, 2)
        local hint = w:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        hint:SetPoint("TOPLEFT", 16, -38)
        hint:SetWidth(368)
        hint:SetJustifyH("LEFT")
        hint:SetText(L["The health bar takes the color of the first aura of this list that the player has."])
        local hm = w:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        hm:SetPoint("TOPLEFT", 16 + 196 + 4, -60)
        hm:SetText(L["Mine"])
        local ha = w:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        ha:SetPoint("TOPLEFT", 16 + 236 + 6, -60)
        ha:SetText(L["All"])
        w.rows = {}
        local function Rules() return Cfg().auraColors end
        local function Changed() RF:Set("auraColors", Rules()); RF:RefreshAuraWin() end
        local function Pick(rule, swatch)
            local prev = { rule.r or 1, rule.g or 1, rule.b or 1 }
            ColorPickerFrame:SetFrameStrata("FULLSCREEN_DIALOG")
            ColorPickerFrame:SetFrameLevel(115)
            ColorPickerFrame.hasOpacity = false
            ColorPickerFrame.previousValues = prev
            ColorPickerFrame.func = function()
                rule.r, rule.g, rule.b = ColorPickerFrame:GetColorRGB()
                swatch:SetBackdropColor(rule.r, rule.g, rule.b, 1)
                RF:Set("auraColors", Rules())
            end
            ColorPickerFrame.cancelFunc = function()
                rule.r, rule.g, rule.b = prev[1], prev[2], prev[3]
                swatch:SetBackdropColor(rule.r, rule.g, rule.b, 1)
                RF:Set("auraColors", Rules())
            end
            ColorPickerFrame:SetColorRGB(prev[1], prev[2], prev[3])
            ColorPickerFrame:Hide()
            ColorPickerFrame:Show()
        end
        for i = 1, MAX_RULES do
            local row = CreateFrame("Frame", nil, w)
            row:SetSize(368, 26)
            row:SetPoint("TOPLEFT", 16, -76 - (i - 1) * 28)
            row.sw = CreateFrame("Button", nil, row)
            row.sw:SetSize(22, 22)
            row.sw:SetPoint("LEFT", 0, 0)
            row.sw:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } })
            row.sw:SetBackdropBorderColor(0.8, 0.7, 0.3, 1)
            row.icon = row:CreateTexture(nil, "ARTWORK")
            row.icon:SetSize(18, 18)
            row.icon:SetPoint("LEFT", row.sw, "RIGHT", 6, 0)
            row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            row.text:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
            row.text:SetWidth(130)
            row.text:SetJustifyH("LEFT")
            row.own = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
            row.own:SetSize(22, 22)
            row.own:SetPoint("LEFT", row, "LEFT", 196, 0)
            row.all = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
            row.all:SetSize(22, 22)
            row.all:SetPoint("LEFT", row, "LEFT", 236, 0)
            row.up = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
            row.up:SetSize(24, 20)
            row.up:SetPoint("LEFT", row, "LEFT", 274, 0)
            row.up:SetText("^")
            row.down = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
            row.down:SetSize(24, 20)
            row.down:SetPoint("LEFT", row.up, "RIGHT", 2, 0)
            row.down:SetText("v")
            row.del = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
            row.del:SetSize(24, 20)
            row.del:SetPoint("LEFT", row.down, "RIGHT", 2, 0)
            row.del:SetText("x")
            row.sw:SetScript("OnClick", function(self) local r = Rules()[i]; if r then Pick(r, self) end end)
            row.own:SetScript("OnClick", function(self) local r = Rules()[i]; if r then r.own = self:GetChecked() and true or false; Changed() end end)
            row.all:SetScript("OnClick", function(self) local r = Rules()[i]; if r then r.all = self:GetChecked() and true or false; Changed() end end)
            row.up:SetScript("OnClick", function()
                local l = Rules()
                if i > 1 and l[i] then l[i - 1], l[i] = l[i], l[i - 1]; Changed() end
            end)
            row.down:SetScript("OnClick", function()
                local l = Rules()
                if l[i] and l[i + 1] then l[i + 1], l[i] = l[i], l[i + 1]; Changed() end
            end)
            row.del:SetScript("OnClick", function() local l = Rules(); if l[i] then table.remove(l, i); Changed() end end)
            w.rows[i] = row
        end
        local al = w:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        al:SetPoint("BOTTOMLEFT", 16, 44)
        al:SetText(L["Spell name or id"])
        w.eb = FlatEdit(w, 290, 22)
        w.eb:SetPoint("BOTTOMLEFT", 16, 14)
        w.eb:SetMaxLetters(60)
        -- add a spell to the list: { id = number } or { name = text }
        local function AddRule(spell)
            if not spell then return end
            local l = Rules()
            if #l >= MAX_RULES then ns.Print(L["Too many aura colors."]) return end
            local rule = { own = true, all = false }
            if spell.id then
                if not GetSpellInfo(spell.id) then ns.Print(L["Unknown spell."]) return end
                rule.id = spell.id
            else
                rule.name = spell.name
            end
            local pal = AURA_PALETTE[(#l % #AURA_PALETTE) + 1]
            rule.r, rule.g, rule.b = pal[1], pal[2], pal[3]
            l[#l + 1] = rule
            w.eb:SetText(""); w.eb:ClearFocus(); w.sugg:Hide()
            Changed()
        end
        -- the list of matches (the same search as the slot editor), opens above the box
        w.sugg = CreateFrame("Frame", nil, w)
        w.sugg:SetSize(340, 8 * 22 + 4)
        w.sugg:SetPoint("BOTTOMLEFT", w.eb, "TOPLEFT", 0, 4)
        w.sugg:SetFrameLevel(w:GetFrameLevel() + 20)
        w.sugg:SetBackdrop(FLAT)
        w.sugg:SetBackdropColor(0.02, 0.02, 0.02, 1)
        w.sugg:SetBackdropBorderColor(0.6, 0.5, 0.2, 1)
        w.sugg:Hide()
        w.sugg.rows = {}
        -- a scroll bar for the long lists (every rank of every spell with that name)
        local sf = CreateFrame("ScrollFrame", "EML" .. CAP .. "AuraSuggScroll", w.sugg, "FauxScrollFrameTemplate")
        sf:SetPoint("TOPLEFT", 2, -2)
        sf:SetPoint("BOTTOMRIGHT", -24, 2)
        w.sugg.sf = sf
        w.results = {}
        local function Fill()
            local res = w.results
            FauxScrollFrame_Update(sf, #res, 8, 22)
            local off = FauxScrollFrame_GetOffset(sf)
            for i, r in ipairs(w.sugg.rows) do
                local s = res[off + i]
                if s then
                    r.spell = s
                    r.icon:SetTexture(select(3, GetSpellInfo(s.id)) or "Interface\\Icons\\INV_Misc_QuestionMark")
                    r.text:SetText(s.name .. (s.rank and (" |cff9a9a9a(" .. s.rank .. ")|r") or ""))
                    r.idtext:SetText(s.id)
                    r:Show()
                else
                    r.spell = nil
                    r:Hide()
                end
            end
        end
        sf:SetScript("OnVerticalScroll", function(self, offset) FauxScrollFrame_OnVerticalScroll(self, offset, 22, Fill) end)
        w.sugg:EnableMouseWheel(true)
        w.sugg:SetScript("OnMouseWheel", function(_, delta)
            local bar = _G[sf:GetName() .. "ScrollBar"]
            if bar then bar:SetValue(bar:GetValue() - delta * 44) end
        end)
        for i = 1, 8 do
            local r = CreateFrame("Button", nil, w.sugg)
            r:SetSize(312, 22)
            r:SetPoint("TOPLEFT", 2, -2 - (i - 1) * 22)
            r:SetHighlightTexture("Interface\\Buttons\\UI-Listbox-Highlight2")
            r.icon = r:CreateTexture(nil, "ARTWORK")
            r.icon:SetSize(18, 18)
            r.icon:SetPoint("LEFT", 2, 0)
            r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            r.text:SetPoint("LEFT", 26, 0)
            r.text:SetWidth(220)
            r.text:SetJustifyH("LEFT")
            r.idtext = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            r.idtext:SetPoint("RIGHT", -4, 0)
            r:SetScript("OnClick", function(self) if self.spell then AddRule(self.spell) end end)
            w.sugg.rows[i] = r
        end
        function w.Suggest()
            local text = w.eb:GetText() or ""
            if text:gsub("%s", "") == "" then w.sugg:Hide() return end
            w.results = Search(text, 100)
            if #w.results == 0 then w.sugg:Hide() return end
            w.sugg:SetHeight(min(#w.results, 8) * 22 + 4)
            w.sugg:Show()
            FauxScrollFrame_SetOffset(sf, 0)
            sf:SetVerticalScroll(0)
            Fill()
        end
        w.eb:SetScript("OnTextChanged", function(self, user) if user then w.Suggest() end end)
        w.eb:SetScript("OnEditFocusGained", function(self)
            self:SetBackdropBorderColor(1, 0.82, 0, 1)
            BuildIndex()
            w.Suggest()
        end)
        w.eb:SetScript("OnEditFocusLost", function(self)
            self:SetBackdropBorderColor(0.4, 0.34, 0.2, 1)
            ns:After(0.25, function() if not self:HasFocus() then w.sugg:Hide() end end)   -- time for a click on the list
        end)
        w.eb:SetScript("OnEscapePressed", function(s) s:SetText(""); s:ClearFocus(); w.sugg:Hide() end)
        local function Enter()
            local first = w.sugg.rows[1]
            if w.sugg:IsShown() and first and first.spell then
                AddRule(first.spell)
            else
                local text = (w.eb:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
                if text ~= "" then AddRule(tonumber(text) and { id = tonumber(text) } or { name = text }) end
            end
        end
        w.eb:SetScript("OnEnterPressed", Enter)
        local addBtn = ns.FlatButton(w, L["Add"], 70, 22, Enter)
        addBtn:SetPoint("LEFT", w.eb, "RIGHT", 10, 0)
        self.auraWin = w
    end
    w:Show()
    self:RefreshAuraWin()
end

function RF:RefreshAuraWin()
    local w = self.auraWin
    if not w or not ns.db then return end
    local list = Cfg().auraColors
    for i, row in ipairs(w.rows) do
        local rule = list[i]
        if rule then
            local n = RuleName(rule) or tostring(rule.name or rule.id)
            local icon = rule.id and select(3, GetSpellInfo(rule.id)) or select(3, GetSpellInfo(n))
            row.sw:SetBackdropColor(rule.r or 1, rule.g or 1, rule.b or 1, 1)
            row.icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
            local rk = rule.id and select(2, GetSpellInfo(rule.id))
            row.text:SetText(n .. ((rk and rk ~= "") and (" |cff9a9a9a(" .. rk .. ")|r") or ""))
            row.own:SetChecked(rule.own and true or false)
            row.all:SetChecked(rule.all and true or false)
            row:Show()
        else
            row:Hide()
        end
    end
end

--------------------------------------------------------------------------
-- boss debuff list window
--------------------------------------------------------------------------
function RF:ShowIDs()
    local w = self.idWin
    if not w then
        w = CreateFrame("Frame", "EML" .. CAP .. "DebuffIDs", UIParent)
        w:SetSize(420, 460)
        w:SetPoint("CENTER")
        w:SetFrameStrata("FULLSCREEN_DIALOG")
        w:SetFrameLevel(110)
        w:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 2, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
        w:SetBackdropColor(0.06, 0.055, 0.05, 0.98)
        w:SetBackdropBorderColor(0.55, 0.45, 0.2, 1)
        w:EnableMouse(true)
        w:SetMovable(true)
        w:RegisterForDrag("LeftButton")
        w:SetScript("OnDragStart", function(self) self:StartMoving() end)
        w:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
        local title = w:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOP", 0, -12)
        title:SetText(L["Boss debuff ids (WotLK raids)"])
        local close = CreateFrame("Button", nil, w, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", 2, 2)
        local sf = CreateFrame("ScrollFrame", "EML" .. CAP .. "DebuffIDsScroll", w, "UIPanelScrollFrameTemplate")
        sf:SetPoint("TOPLEFT", 14, -40)
        sf:SetPoint("BOTTOMRIGHT", -34, 14)
        local eb = CreateFrame("EditBox", nil, sf)
        eb:SetMultiLine(true)
        eb:SetFontObject(ChatFontNormal)
        eb:SetWidth(360)
        eb:SetAutoFocus(false)
        eb:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
        sf:SetScrollChild(eb)
        local lines = {}
        for _, z in ipairs(ns.RaidDebuffs or {}) do
            lines[#lines + 1] = "== " .. z.zone .. " =="
            for _, id in ipairs(z.ids) do
                lines[#lines + 1] = id .. "   " .. (GetSpellInfo(id) or "?")
            end
            lines[#lines + 1] = ""
        end
        local text = table.concat(lines, "\n")
        eb:SetText(text)
        eb:SetScript("OnTextChanged", function(s, user) if user then s:SetText(text) end end)
        w.eb = eb
        self.idWin = w
    end
    if w:IsShown() then w:Hide() else w:Show() end
end

--------------------------------------------------------------------------
-- events
--------------------------------------------------------------------------
-- unit token -> button, built once (matching the text of every event of every unit made garbage)
local unitMap, unitMapBuilt = {}, false
local function ButtonForUnit(unit)
    if not unitMapBuilt and buttons[MAX] then
        for i = 1, MAX do
            local x = buttons[i]
            if x and x.unit then unitMap[x.unit] = x end
        end
        unitMapBuilt = true
    end
    if unitMapBuilt then
        local f = unitMap[unit]
        if f then return f end
        -- the vehicle of a member
        local owner
        local o = unit:match("^raidpet(%d+)$")
        if o then owner = "raid" .. o else
            o = unit:match("^partypet(%d)$")
            if o then owner = "party" .. o elseif unit == "pet" then owner = "player" end
        end
        if owner and UnitHasVehicleUI and UnitHasVehicleUI(owner) then return unitMap[owner] end
        return nil
    end
    if MODE == "raid" then
        local idx = unit:match("^raid(%d+)$")
        return idx and buttons[tonumber(idx)]
    end
    if unit == "player" then return buttons[1] end
    local n = unit:match("^party(%d)$")
    return n and buttons[tonumber(n) + 1]
end

local ev = CreateFrame("Frame")
ns:Probe(MODE .. " frames", ev)
for _, e in ipairs({ "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_POWER", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER", "UNIT_AURA",
    "UNIT_NAME_UPDATE", "UNIT_THREAT_SITUATION_UPDATE", "UNIT_FLAGS", "PLAYER_TARGET_CHANGED", "RAID_ROSTER_UPDATE",
    "PARTY_MEMBERS_CHANGED", "RAID_TARGET_UPDATE", "READY_CHECK", "READY_CHECK_CONFIRM", "READY_CHECK_FINISHED",
    "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "PLAYER_REGEN_ENABLED", "SPELLS_CHANGED", "PARTY_LEADER_CHANGED",
    "UNIT_ENTERED_VEHICLE", "UNIT_EXITED_VEHICLE" }) do
    ev:RegisterEvent(e)
end
ev:SetScript("OnEvent", ns.GC("RaidFrames:1796 OnEvent", function(_, event, unit)
    if not ns.db or not ns.ready then return end
    if event == "RAID_ROSTER_UPDATE" or event == "PARTY_MEMBERS_CHANGED" or event == "PLAYER_ENTERING_WORLD"
        or event == "ZONE_CHANGED_NEW_AREA" or event == "PARTY_LEADER_CHANGED" then
        RecalcHidden()
        RF:Layout()
    elseif event == "PLAYER_REGEN_ENABLED" then
        if RF.needLayout then RF:Layout() end
        if RF.sizePending then RF:SizeContainer() end
    elseif event == "SPELLS_CHANGED" then
        RefreshDispel(); RefreshRangeSpell(); RF:RegisterHC(); RF:UpdateAll()
    elseif event == "PLAYER_TARGET_CHANGED" or event == "RAID_TARGET_UPDATE" or event == "READY_CHECK"
        or event == "READY_CHECK_CONFIRM" or event == "READY_CHECK_FINISHED" then
        RF:UpdateAll()
    elseif unit then
        -- the frame is redrawn once on the next tick, however many events of that unit came in between
        local f = ButtonForUnit(unit)
        if f then f.dirty = true; pendingDirty = true end
    end
end))

-- range fade (nothing fires an event for it) and a slow refresh of the rest
local acc, slow, tick = 0, 0, 0
ev:SetScript("OnUpdate", ns.GC("RaidFrames:1817 OnUpdate", function(_, el)
    tick = tick + el
    if pendingDirty and tick >= 0.1 then
        pendingDirty = false
        for i = 1, MAX do
            local b = buttons[i]
            if b and b.dirty then
                b.dirty = false
                if b:IsShown() then Update(b) end
            end
        end
    end
    if tick >= 0.1 then tick = 0 end
    acc = acc + el
    if acc < 0.25 then return end
    slow = slow + acc
    acc = 0
    if not ns.db or not ns.ready or not Cfg().enable then return end
    local full = slow >= 2
    if full then slow = 0 end
    for i = 1, MAX do
        local b = buttons[i]
        if b and b:IsShown() then
            UpdateRange(b)
            if full then Update(b) else UpdateHeal(b) end
        end
    end
end))

--------------------------------------------------------------------------
-- the movable element
--------------------------------------------------------------------------
ns:Register({
    key = MODE .. "frames", label = (MODE == "raid") and L["Raid Frames"] or L["Party Frames (raid style)"], group = L["Frames"],
    frameName = "EML" .. CAP .. "Frames", secure = true,
    noAlpha = false,
    afterApply = function() end,
    options = {
        { type = "button", label = L["Edit slots..."], func = function() RF:OpenSlotEditor() end },
        { type = "button", label = L["Aura colors..."], func = function() RF:OpenAuraColors() end },
        { type = "header", label = L["Size"] },
        -- vertical: the members of a group one under another; horizontal: next to each other (the same as "Growth" in the Raid / Party tab)
        { type = "dropdown", label = L["Orientation"],
          values = { { value = "DOWN", text = L["Vertical"] }, { value = "RIGHT", text = L["Horizontal"] } },
          get = function() return RF:Get("growth") end,
          set = function(v) RF:Set("growth", v); if ns.editing and ns.PlaceOverlays then ns:PlaceOverlays() end
              if ns.Panel and ns.Panel.RefreshRaid then ns.Panel:RefreshRaid() end end },
        -- the same size as in the Raid / Party tab
        { type = "slider", label = L["Width"], min = 40, max = 200, step = 1, fmt = "%d",
          get = function() return RF:Get("width") end,
          set = function(v) RF:Set("width", v); if ns.editing and ns.PlaceOverlays then ns:PlaceOverlays() end
              if ns.Panel and ns.Panel.RefreshRaid then ns.Panel:RefreshRaid() end end },
        { type = "slider", label = L["Height"], min = 20, max = 100, step = 1, fmt = "%d",
          get = function() return RF:Get("height") end,
          set = function(v) RF:Set("height", v); if ns.editing and ns.PlaceOverlays then ns:PlaceOverlays() end
              if ns.Panel and ns.Panel.RefreshRaid then ns.Panel:RefreshRaid() end end },
        { type = "header", label = L["Export / Import"] },
        { type = "button", label = L["Export these frames..."], func = function() RF:OpenShare("export") end },
        { type = "button", label = L["Import these frames..."], func = function() RF:OpenShare("import") end },
    },
})

return RF
end

ns.RaidFrames = Create("raid")
ns.PartyFrames = Create("party")
