local ADDON, ns = ...
local L = ns.L

-- ==========================================================================
-- DR Tracker (PvP tab). The layout of the icons follows DR Tracker Forever (one icon per category with diminishing returns: the
-- last spell of that category, a border and a text that tell how long the NEXT one lasts, and a spiral for the reset); the data
-- are the ones of WotLK 3.3.5, read from the combat log (full / 50% / 25% / immune, reset 18 s after the aura fades).
-- ==========================================================================
local DR = {}
ns.DRTracker = DR
ns:RegisterModule(DR)

local RESET = 18            -- seconds from the moment the aura fades until the category is back to full
local STUCK = 120           -- an aura never seen fading is dropped after this long
local MAXI = 6              -- icons in a row
local GAP = 3
local CONTROL_PLAYER = 0x00000100   -- COMBATLOG_OBJECT_CONTROL_PLAYER: players and the pets they control
local band = bit.band

local ORDER = ns.DRORDER
local ICON = {
    ctrlstun = "Interface\\Icons\\Ability_Rogue_KidneyShot", openstun = "Interface\\Icons\\Ability_CheapShot",
    disorient = "Interface\\Icons\\Spell_Nature_Polymorph", fear = "Interface\\Icons\\Spell_Shadow_Possession",
    horror = "Interface\\Icons\\Spell_Shadow_DeathCoil", silence = "Interface\\Icons\\Ability_Rogue_Garrote",
    cyclone = "Interface\\Icons\\Spell_Nature_EarthBind", ctrlroot = "Interface\\Icons\\Spell_Nature_StrangleVines",
    sleep = "Interface\\Icons\\Spell_Nature_Sleep", disarm = "Interface\\Icons\\Ability_Warrior_Disarm",
    entrapment = "Interface\\Icons\\Spell_Nature_Web", scatter = "Interface\\Icons\\Ability_GolemStormBolt",
    mc = "Interface\\Icons\\Spell_Shadow_ShadowWordDominate", banish = "Interface\\Icons\\Spell_Shadow_Cripple",
    intimidation = "Interface\\Icons\\Ability_Devour",
}
-- Per number of controls already taken: text (duration of the next one) and color of the border
local STAGE = { { "50%", 0.25, 1, 0.25 }, { "25%", 1, 0.8, 0 }, { "0%", 1, 0.15, 0.15 } }

local BARS = {
    { key = "drtarget", unit = "target", frame = "EMLDRTarget", opt = "drtTarget", anchor = "TargetFrame", label = L["DR Tracker - Target"] },
    { key = "drfocus", unit = "focus", frame = "EMLDRFocus", opt = "drtFocus", anchor = "FocusFrame", label = L["DR Tracker - Focus"] },
    { key = "drplayer", unit = "player", frame = "EMLDRPlayer", opt = "drtPlayer", anchor = "PlayerFrame", label = L["DR Tracker - Player"] },
    -- the party members: under their compact raid / party frame (or under the party frame of the game when there is none)
    { key = "drparty1", unit = "party1", frame = "EMLDRParty1", opt = "drtParty", anchor = "PartyMemberFrame1", compact = true, label = L["DR Tracker - Party 1"] },
    { key = "drparty2", unit = "party2", frame = "EMLDRParty2", opt = "drtParty", anchor = "PartyMemberFrame2", compact = true, label = L["DR Tracker - Party 2"] },
}
DR.BARS = BARS

-- spell -> category (by id, and by name for the ranks the list does not have; a name shared by two categories is not used)
local byID, byName = {}, {}
do
    local clash = {}
    for cat, ids in pairs(ns.DRSPELLS) do
        for _, id in ipairs(ids) do
            byID[id] = cat
            local name = GetSpellInfo(id)
            if name then
                if byName[name] and byName[name] ~= cat then clash[name] = true end
                byName[name] = cat
            end
        end
    end
    for name in pairs(clash) do byName[name] = nil end
end

-- db[guid][category] = { count, active, at, endAt, resetAt, spell }
local db = {}
local preview = false

local function Cfg() return ns.db and ns.db.settings end
-- on, and in one of the kinds of instance ticked in "Instance Size Type" (PvP tab) when that filter is on
function DR:Enabled()
    local s = Cfg()
    if not (s and s.drtEnable) then return false end
    if not s.compactFilter then return true end
    return (s.compactWhere and ns.CompactPlace and s.compactWhere[ns:CompactPlace()]) and true or false
end

--------------------------------------------------------------------------
-- The combat log
--------------------------------------------------------------------------
local function Applied(guid, cat, spell, now)
    local rec = db[guid]
    if not rec then rec = {}; db[guid] = rec end
    local s = rec[cat]
    if s and not s.active and now >= s.resetAt then s = nil end
    if not s then s = { count = 0 }; rec[cat] = s end
    if s.active and s.spell == spell and now - s.at < 0.2 then return end   -- the same cast reported twice
    s.count = math.min(s.count + 1, 3)
    s.active, s.at, s.spell = true, now, spell
    s.endAt, s.resetAt = nil, nil
end

local function Removed(guid, cat, now)
    local rec = db[guid]
    local s = rec and rec[cat]
    if s and s.active then
        s.active, s.endAt, s.resetAt = false, now, now + RESET
    end
end

-- Cataclysm 4.3.4 combat log: timestamp, event, hideCaster, srcGUID, srcName, srcFlags, srcRaidFlags, dstGUID, dstName, dstFlags, dstRaidFlags, spellID, spellName
local function OnLog(_, sub, _, _, _, _, _, dstGUID, _, dstFlags, _, spellID, spellName)
    if sub ~= "SPELL_AURA_APPLIED" and sub ~= "SPELL_AURA_REFRESH" and sub ~= "SPELL_AURA_REMOVED" and sub ~= "UNIT_DIED" then return end
    if sub == "UNIT_DIED" then db[dstGUID] = nil; return end
    if not dstGUID or band(dstFlags or 0, CONTROL_PLAYER) == 0 then return end
    local cat = byID[spellID] or byName[spellName]
    if not cat then return end
    if sub == "SPELL_AURA_REMOVED" then Removed(dstGUID, cat, GetTime()) else Applied(dstGUID, cat, spellID, GetTime()) end
end

--------------------------------------------------------------------------
-- The rows
--------------------------------------------------------------------------
-- the frame that shows a unit: its compact raid / party frame when there is one on screen
local function FindAnchor(info)
    if info.compact then
        for i = 1, 40 do
            local f = _G["CompactRaidFrame" .. i]
            if not f then break end
            if f.unit == info.unit and f:IsVisible() then return f, "TOPLEFT", "BOTTOMLEFT", 0, -2 end
        end
        for i = 1, 5 do
            local f = _G["CompactPartyFrameMember" .. i]
            if f and f.unit == info.unit and f:IsVisible() then return f, "TOPLEFT", "BOTTOMLEFT", 0, -2 end
        end
    end
    return _G[info.anchor], "BOTTOMLEFT", "TOPLEFT", 20, 2
end

local function ReAnchor(bar)
    local d = ns:FD(bar.info.key)
    if d and d.x then return end   -- moved in the Edit Mode: it stays where it was put
    local a, p, rp, x, y = FindAnchor(bar.info)
    if a and (bar.anchoredTo ~= a or bar.anchoredP ~= p) then
        bar.anchoredTo, bar.anchoredP = a, p
        bar:ClearAllPoints()
        bar:SetPoint(p, a, rp, x, y)
    end
end

local cdCount = 0
local function CreateIcon(bar)
    local i = CreateFrame("Frame", nil, bar)
    i:SetSize(28, 28)   -- never 0 wide: the counter addons look at the size of the parent the first time
    i.border = i:CreateTexture(nil, "BACKGROUND")
    i.border:SetTexture("Interface\\Buttons\\WHITE8X8")
    i.border:SetPoint("TOPLEFT", -2, 2)
    i.border:SetPoint("BOTTOMRIGHT", 2, -2)
    i.tex = i:CreateTexture(nil, "ARTWORK")
    i.tex:SetAllPoints()
    i.tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    -- a name: the "Cooldowns" addon only counts frames that have one
    cdCount = cdCount + 1
    i.cd = CreateFrame("Cooldown", "EMLDRCooldown" .. cdCount, i, "CooldownFrameTemplate")
    i.cd:SetAllPoints()
    i.text = i:CreateFontString(nil, "OVERLAY")
    i.text:SetPoint("BOTTOM", i, "BOTTOM", 0, 1)
    i:Hide()
    return i
end

local function CreateBar(info)
    local bar = CreateFrame("Frame", info.frame, UIParent)
    bar.info = info
    bar:SetFrameStrata("MEDIUM")
    bar:SetSize(MAXI * 28, 28)
    local a = _G[info.anchor]
    if a then bar:SetPoint("BOTTOMLEFT", a, "TOPLEFT", 20, 2) else bar:SetPoint("CENTER", UIParent, "CENTER", 0, -150) end
    bar.icons = {}
    for n = 1, MAXI do bar.icons[n] = CreateIcon(bar) end
    ns:Probe("DR " .. info.unit, bar)
    return bar
end

local bars = {}
for _, info in ipairs(BARS) do bars[#bars + 1] = CreateBar(info) end

local PREVIEW = { { "ctrlstun", 1, 408 }, { "disorient", 2, 118 }, { "fear", 3, 5782 } }

local function Show(icon, size, cat, spell, count, active, endAt, showText)
    if icon.sid ~= spell or icon.cat ~= cat then
        icon.sid, icon.cat = spell, cat
        icon.tex:SetTexture((spell and GetSpellTexture(spell)) or ICON[cat])
    end
    local st = STAGE[count] or STAGE[3]
    if icon.stage ~= count then
        icon.stage = count
        icon.border:SetVertexColor(st[2], st[3], st[4])
        icon.text:SetTextColor(st[2], st[3], st[4])
        icon.text:SetText(st[1])
    end
    if showText then icon.text:Show() else icon.text:Hide() end
    if active then
        if icon.cdEnd then icon.cdEnd = nil; icon.cd:Hide() end
    elseif icon.cdEnd ~= endAt then
        icon.cdEnd = endAt
        icon.cd:Show()
        -- CooldownFrame_SetTimer (what the action buttons use) is hooked by the counter addons (Cooldowns...);
        -- it calls SetCooldown itself, so OmniCC sees it too
        if CooldownFrame_SetTimer then CooldownFrame_SetTimer(icon.cd, endAt, RESET, 1) else icon.cd:SetCooldown(endAt, RESET) end
    end
    icon:Show()
end

local function Update(bar, now)
    local info = bar.info
    local s = Cfg()
    local n = 0
    local size, showText = s.drtSize or 28, s.drtText ~= false
    if preview and s.drtEnable and s[info.opt] then
        for _, p in ipairs(PREVIEW) do
            n = n + 1
            Show(bar.icons[n], size, p[1], p[3], p[2], p[2] ~= 2, now - 6, showText)
        end
    elseif DR.logOn and s[info.opt] and UnitExists(info.unit) then
        local guid = UnitGUID(info.unit)
        local rec = guid and db[guid]
        if rec then
            for c = 1, #ORDER do
                local cat = ORDER[c]
                local st = rec[cat]
                if st then
                    if st.active and now - st.at > STUCK then st.active, st.endAt, st.resetAt = false, now, now + RESET end
                    if not st.active and now >= st.resetAt then
                        rec[cat] = nil
                    elseif n < MAXI then
                        n = n + 1
                        Show(bar.icons[n], size, cat, st.spell, st.count, st.active, st.endAt, showText)
                    end
                end
            end
        end
    end
    for i = n + 1, MAXI do
        local ic = bar.icons[i]
        if ic:IsShown() then ic:Hide(); ic.cdEnd, ic.sid, ic.stage = nil, nil, nil end
    end
end

local function UpdateAll()
    local now = GetTime()
    for _, bar in ipairs(bars) do
        if bar:IsShown() then Update(bar, now) end
    end
end

function DR:SetPreview(v)
    preview = v and true or false
    self:Apply()
end

-- size, text and visibility of the three rows (every time an option changes)
function DR:Apply()
    local s = Cfg()
    if not s then return end
    local on = DR:Enabled()
    local size = s.drtSize or 28
    for _, bar in ipairs(bars) do
        local info = bar.info
        bar:SetSize(MAXI * (size + GAP) - GAP, size)
        for n, ic in ipairs(bar.icons) do
            ic:SetSize(size, size)
            ic:ClearAllPoints()
            ic:SetPoint("LEFT", bar, "LEFT", (n - 1) * (size + GAP), 0)
            ic.text:SetFont(STANDARD_TEXT_FONT, math.max(9, math.floor(size * 0.42)), "OUTLINE")
        end
        -- not moved in the Edit Mode: it follows its unit frame
        bar.anchoredTo = nil
        ReAnchor(bar)
        -- the preview (Edit Mode) only shows the rows that are switched on
        if s[info.opt] and (on or (preview and s.drtEnable)) then bar:Show() else bar:Hide() end
    end
    if on then
        if not DR.logOn then DR.logOn = true; DR.ev:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED") end
    elseif DR.logOn then
        DR.logOn = false
        DR.ev:UnregisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
        for g in pairs(db) do db[g] = nil end
    end
    UpdateAll()
    if ns.editing and ns.PlaceOverlays then ns:PlaceOverlays() end
end

DR.ev = CreateFrame("Frame")
DR.ev:RegisterEvent("PLAYER_ENTERING_WORLD")
DR.ev:RegisterEvent("ZONE_CHANGED_NEW_AREA")
DR.ev:RegisterEvent("PLAYER_TARGET_CHANGED")
DR.ev:RegisterEvent("PLAYER_FOCUS_CHANGED")
DR.ev:SetScript("OnEvent", ns.GC("DR OnEvent", function(self, event, ...)
    if event == "COMBAT_LOG_EVENT_UNFILTERED" then
        OnLog(...)
    elseif event == "PLAYER_ENTERING_WORLD" then
        for g in pairs(db) do db[g] = nil end
        DR:Apply()
        ns:After(2, function() DR:Apply() end)   -- the kind of instance is known a moment later
    elseif event == "ZONE_CHANGED_NEW_AREA" then
        ns:After(1, function() DR:Apply() end)
    else
        UpdateAll()
    end
end))

local acc, slow = 0, 0
DR.ev:SetScript("OnUpdate", ns.GC("DR OnUpdate", function(_, el)
    acc = acc + el
    if acc < 0.2 then return end
    acc = 0
    if DR.logOn or preview then
        UpdateAll()
        slow = slow + 1
        if slow >= 5 then
            slow = 0
            for _, bar in ipairs(bars) do if bar.info.compact then ReAnchor(bar) end end
        end
    end
end))
