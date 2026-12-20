local ADDON, ns = ...
local L = ns.L
local floor = math.floor

local UF = {}
ns.UnitFrames = UF
ns:RegisterModule(UF)

-- Text formats (shared by health and power)
ns.TextFormats = {
    { value = 1, text = L["Blizzard Default"] },
    { value = 2, text = L["Hidden"] },
    { value = 3, text = L["Value  (24K)"] },
    { value = 4, text = L["Percentage  (100%)"] },
    { value = 5, text = L["Value + Percentage  (24K - 100%)"] },
    { value = 6, text = L["Percentage + Value  (100% - 24K)"] },
    { value = 7, text = L["Current / Maximum  (24K / 30K)"] },
    { value = 8, text = L["Missing  (-6K)"] },
    { value = 9, text = L["Value and Percentage  (24K (100%))"] },
}

ns.UnitFrameOptions = {
    { type = "header", label = L["Colors"] },
    { key = "classColor", type = "check", label = L["Class color on health bar"], default = false },
    { key = "nameColor", type = "check", label = L["Class color on name"], default = false },
    { key = "nameBgHidden", type = "check", label = L["Hide name background"], default = false },
    { key = "classPortrait", type = "check", label = L["Class icon on portrait"], default = false },
    { key = "darkMode", type = "check", label = L["Dark mode (dark frame border)"], default = false },
    { type = "header", label = L["Text"] },
    { key = "healthFmt", type = "dropdown", label = L["Health Text Format"], default = 1, values = ns.TextFormats },
    { key = "powerFmt", type = "dropdown", label = L["Power Text Format"], default = 1, values = ns.TextFormats },
    { key = "shortNum", type = "check", label = L["Abbreviate numbers (24K)"], default = true },
    { key = "textSize", type = "slider", label = L["Text size"], min = 8, max = 20, step = 1, default = 11, fmt = "%d" },
}

local DEFS = {
    player = { { unit = "player", health = "PlayerFrameHealthBar", power = "PlayerFrameManaBar", name = "PlayerName" } },
    target = { { unit = "target", health = "TargetFrameHealthBar", power = "TargetFrameManaBar", name = "TargetFrameTextureFrameName" } },
    focus = { { unit = "focus", health = "FocusFrameHealthBar", power = "FocusFrameManaBar", name = "FocusFrameTextureFrameName" } },
    tot = { { unit = "targettarget", health = "TargetFrameToTHealthBar", power = "TargetFrameToTManaBar", name = "TargetFrameToTTextureFrameName" } },
    fot = { { unit = "focustarget", health = "FocusFrameToTHealthBar", power = "FocusFrameToTManaBar", name = "FocusFrameToTTextureFrameName" } },
    pet = { { unit = "pet", health = "PetFrameHealthBar", power = "PetFrameManaBar", name = "PetName" } },
    party = {},
}
for i = 1, 4 do
    DEFS.party[i] = { unit = "party" .. i, health = "PartyMemberFrame" .. i .. "HealthBar",
        power = "PartyMemberFrame" .. i .. "ManaBar", name = "PartyMemberFrame" .. i .. "Name" }
end

local function Abbrev(n)
    if n >= 1000000 then
        return (string.format("%.1fM", n / 1000000):gsub("%.0M", "M"))
    elseif n >= 1000 then
        return (string.format("%.1fK", n / 1000):gsub("%.0K", "K"):gsub("^(%d%d)%.%dK", "%1K"))
    end
    return tostring(floor(n))
end

local function Comma(n)
    local s, k = tostring(floor(n)), nil
    repeat s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2") until k == 0
    return s
end

local function Fmt(id, cur, maxv, short)
    if id == 2 or maxv <= 0 then return "" end
    local f = short and Abbrev or Comma
    local pct = floor(cur / maxv * 100 + 0.5)
    if id == 3 then return f(cur)
    elseif id == 4 then return pct .. "%"
    elseif id == 5 then return f(cur) .. " - " .. pct .. "%"
    elseif id == 6 then return pct .. "% - " .. f(cur)
    elseif id == 7 then return f(cur) .. " / " .. f(maxv)
    elseif id == 8 then
        local def = maxv - cur
        return def > 0 and ("-" .. f(def)) or ""
    elseif id == 9 then return f(cur) .. " (" .. pct .. "%)"
    end
    return ""
end

local function UnitColor(unit)
    if not UnitExists(unit) then return end
    if UnitIsPlayer(unit) then
        local _, class = UnitClass(unit)
        local c = class and RAID_CLASS_COLORS[class]
        if c then return c.r, c.g, c.b end
    else
        if UnitIsTapped(unit) and not UnitIsTappedByPlayer(unit) then return 0.5, 0.5, 0.5 end
        local reaction = UnitReaction(unit, "player")
        local c = reaction and FACTION_BAR_COLORS[reaction]
        if c then return c.r, c.g, c.b end
    end
end

local barMap = {}

-- one table per entry, filled again each time (the ticker runs ten times a second)
local function GetOpts(entry)
    local o = entry.ufo
    if not o then o = {}; entry.ufo = o end
    o.cc = ns:GetOpt(entry, "classColor")
    o.nc = ns:GetOpt(entry, "nameColor")
    o.hf = ns:GetOpt(entry, "healthFmt")
    o.pf = ns:GetOpt(entry, "powerFmt")
    o.short = ns:GetOpt(entry, "shortNum")
    o.size = ns:GetOpt(entry, "textSize")
    return o
end

-- Blizzard draws bar text in several regions (center text and the left/right numeric+percent pair).
local function BlizzTexts(bar)
    local n = bar:GetName()
    return bar.TextString, bar.LeftText, bar.RightText,
        n and _G[n .. "Text"], n and _G[n .. "TextLeft"], n and _G[n .. "TextRight"]
end

local function AlphaOf(t, a) if t and t.SetAlpha then t:SetAlpha(a) end end
local function SetBlizzAlpha(bar, a)
    local names = bar.emlTxtNames
    if not names then
        local n = bar:GetName()
        names = n and { n .. "Text", n .. "TextLeft", n .. "TextRight" } or {}
        bar.emlTxtNames = names
    end
    AlphaOf(bar.TextString, a); AlphaOf(bar.LeftText, a); AlphaOf(bar.RightText, a)
    for i = 1, #names do AlphaOf(_G[names[i]], a) end
end

local function SetBarText(u, bar, field, id, cur, maxv, o, exists)
    local fs = u[field]
    if id == 1 then
        if fs then fs:Hide(); if fs.holder then fs.holder:Hide() end end
        if u[field .. "Hidden"] then SetBlizzAlpha(bar, 1); u[field .. "Hidden"] = nil end
        return
    end
    u[field .. "Hidden"] = true
    if not fs then
        -- the text sits on its own frame above the bar and the frame art, centered on the bar
        local holder = CreateFrame("Frame", nil, bar)
        holder:SetAllPoints(bar)
        holder:SetFrameLevel(bar:GetFrameLevel() + 10)
        fs = holder:CreateFontString(nil, "OVERLAY")
        fs:SetPoint("CENTER", holder, "CENTER", 0, 0)
        fs.holder = holder
        u[field] = fs
    end
    SetBlizzAlpha(bar, 0)
    -- only the really small bars (the pet frame) get a smaller font so the text stays on the bar;
    -- the normal bars (12 px) follow the chosen size, whatever it is
    local h = bar:GetHeight() or 0
    local size = o.size
    if h > 0 and h < 10 then size = math.max(8, math.min(o.size, math.floor(h) + 1)) end
    if fs.size ~= size then
        fs:SetFont(STANDARD_TEXT_FONT, size, "OUTLINE")
        fs.size = size
    end
    if fs.holder then fs.holder:Show() end
    -- the text is worked out again only when a number or the format changes
    if not exists then
        if fs.lastKey ~= false then fs.lastKey = false; fs:SetText("") end
    elseif fs.lastId ~= id or fs.lastCur ~= cur or fs.lastMax ~= maxv or fs.lastShort ~= o.short or fs.lastKey ~= true then
        fs.lastKey, fs.lastId, fs.lastCur, fs.lastMax, fs.lastShort = true, id, cur, maxv, o.short
        fs:SetText(Fmt(id, cur, maxv, o.short))
    end
    fs:Show()
end

local function UpdateUnit(u, o)
    local hb, pb, nm = _G[u.health], _G[u.power], _G[u.name]
    -- the frame knows which unit it shows right now: in a vehicle the player frame shows the vehicle, the pet frame you
    local unit = (hb and hb.unit) or u.unit
    local exists = UnitExists(unit)
    u.cc = o.cc
    if hb then
        barMap[hb] = u
        if o.cc then
            hb.lockColor = true
            local r, g, b = UnitColor(unit)
            if r then hb:SetStatusBarColor(r, g, b) end
        elseif u.ccApplied then
            hb.lockColor = nil
            if exists and UnitFrameHealthBar_Update then pcall(UnitFrameHealthBar_Update, hb, unit) end
        end
        u.ccApplied = o.cc
        local cur, mx = 0, 0
        if exists then cur, mx = UnitHealth(unit), UnitHealthMax(unit) end
        SetBarText(u, hb, "htext", o.hf, cur, mx, o, exists)
    end
    if pb then
        local cur, mx = 0, 0
        if exists then cur, mx = UnitPower(unit), UnitPowerMax(unit) end
        SetBarText(u, pb, "ptext", o.pf, cur, mx, o, exists)
    end
    if nm then
        if o.nc then
            local r, g, b = UnitColor(unit)
            if r then nm:SetTextColor(r, g, b) end
        elseif u.ncApplied then
            nm:SetTextColor(1, 0.82, 0)
        end
        u.ncApplied = o.nc
    end
end

function UF:UpdateEntry(entry)
    local list = DEFS[entry.key]
    if not list then return end
    local o = GetOpts(entry)
    entry.ufActive = o.cc or o.nc or o.hf ~= 1 or o.pf ~= 1
    local was = entry.ufWasActive
    entry.ufWasActive = entry.ufActive
    if not entry.ufActive and not was then return end
    for _, u in ipairs(list.unit and { list } or list) do UpdateUnit(u, o) end
end

-- the colored plate behind the name (target / focus ...): removed when the option is on
local NAME_BG = {
    target = { "TargetFrameNameBackground" },
    focus = { "FocusFrameNameBackground" },
    tot = { "TargetFrameToTNameBackground" },
    fot = { "FocusFrameToTNameBackground" },
    pet = { "PetFrameNameBackground" },
    party = { "PartyMemberFrame1NameBackground", "PartyMemberFrame2NameBackground",
              "PartyMemberFrame3NameBackground", "PartyMemberFrame4NameBackground" },
}
function UF:ApplyNameBg()
    if not ns.db then return end
    for key, names in pairs(NAME_BG) do
        local e = ns.entryByKey[key]
        if e then
            local hide = ns:GetOpt(e, "nameBgHidden")
            for _, n in ipairs(names) do
                local t = _G[n]
                if t and t.SetAlpha then
                    if not t.emlNameHook and t.Show then
                        t.emlNameHook = true
                        -- Blizzard shows it again when the target / reaction changes
                        hooksecurefunc(t, "Show", function(self) if self.emlNameBg then self:Hide() end end)
                    end
                    if hide then
                        t.emlNameBg = true
                        if t:IsShown() then t:Hide() end
                    elseif t.emlNameBg then
                        t.emlNameBg = nil
                        t:Show()
                    end
                end
            end
        end
    end
end

-- Dark mode: the border art of the frame is tinted dark gray (the vertex color survives Blizzard's texture changes)
local DARK_ART = {
    player = { "PlayerFrameTexture" },
    target = { "TargetFrameTextureFrameTexture" },
    focus = { "FocusFrameTextureFrameTexture" },
    tot = { "TargetFrameToTTextureFrameTexture" },
    fot = { "FocusFrameToTTextureFrameTexture" },
    pet = { "PetFrameTexture" },
    party = { "PartyMemberFrame1Texture", "PartyMemberFrame2Texture", "PartyMemberFrame3Texture", "PartyMemberFrame4Texture" },
}
function UF:ApplyDark()
    if not ns.db then return end
    for key, names in pairs(DARK_ART) do
        local e = ns.entryByKey[key]
        if e then
            local on = ns:GetOpt(e, "darkMode") and true or false
            for _, n in ipairs(names) do
                local t = _G[n]
                if t and t.SetVertexColor and (t.emlDark or false) ~= on then
                    t.emlDark = on or nil
                    if on then t:SetVertexColor(0.22, 0.22, 0.22) else t:SetVertexColor(1, 1, 1) end
                end
            end
        end
    end
end

-- Class icon instead of the portrait (players only)
local PORTRAITS = {
    player = { "PlayerFrame", "player" }, target = { "TargetFrame", "target" }, focus = { "FocusFrame", "focus" },
    tot = { "TargetFrameToT", "targettarget" },
    fot = { "FocusFrameToT", "focustarget" },
    party = { "PartyMemberFrame1", "PartyMemberFrame2", "PartyMemberFrame3", "PartyMemberFrame4" },
}
local UNIT_ENTRY = { player = "player", target = "target", focus = "focus", targettarget = "tot", focustarget = "fot",
    party1 = "party", party2 = "party", party3 = "party", party4 = "party" }

local function ClassPortrait(self)
    if not ns.db or not self or not self.portrait or not self.unit then return end
    local key = UNIT_ENTRY[self.unit]
    local e = key and ns.entryByKey[key]
    local on = false
    if e and ns:GetOpt(e, "classPortrait") and UnitExists(self.unit) and UnitIsPlayer(self.unit) then
        local _, class = UnitClass(self.unit)
        local c = class and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
        if c then
            self.portrait:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
            self.portrait:SetTexCoord(c[1], c[2], c[3], c[4])
            self.portrait.emlClass = true
            on = true
        end
    end
    if not on and self.portrait.emlClass then
        self.portrait.emlClass = nil
        self.portrait:SetTexCoord(0, 1, 0, 1)
        if SetPortraitTexture and UnitExists(self.unit) then SetPortraitTexture(self.portrait, self.unit) end
    end
end
if UnitFramePortrait_Update then hooksecurefunc("UnitFramePortrait_Update", ns.GC("hook UnitFramePortrait_Update", ClassPortrait)) end

function UF:ApplyPortraits()
    if not ns.db then return end
    for _, v in pairs(PORTRAITS) do
        for _, name in ipairs(v) do
            local fr = _G[name]
            if fr and fr.unit and fr.portrait then ClassPortrait(fr) end
        end
    end
end

-- Elite player frame: the target frame's dragon art, mirrored (1 = off, 2 = gold elite, 3 = silver rare elite)
local ELITE_TEX = { [2] = "Interface\\TargetingFrame\\UI-TargetingFrame-Elite",
    [3] = "Interface\\TargetingFrame\\UI-TargetingFrame-Rare-Elite" }
local ORIG_TEX = "Interface\\TargetingFrame\\UI-TargetingFrame"
function UF:ApplyElite()
    if not ns.db or not PlayerFrameTexture then return end
    if UnitHasVehicleUI and UnitHasVehicleUI("player") then return end   -- the vehicle art is Blizzard's
    local mode = ns:Layout().qol.eliteFrame or 1
    local tex = ELITE_TEX[mode]
    if tex then
        if PlayerFrameTexture:GetTexture() ~= tex then PlayerFrameTexture:SetTexture(tex) end
        PlayerFrameTexture:SetTexCoord(1, 0.09375, 0, 0.78125)
        PlayerFrameTexture.emlElite = true
    elseif PlayerFrameTexture.emlElite then
        PlayerFrameTexture.emlElite = nil
        PlayerFrameTexture:SetTexture(ORIG_TEX)
        PlayerFrameTexture:SetTexCoord(1, 0.09375, 0, 0.78125)
    end
end
if PlayerFrame_ToPlayerArt then hooksecurefunc("PlayerFrame_ToPlayerArt", function() UF:ApplyElite() end) end
if PlayerFrame_UpdateStatus then hooksecurefunc("PlayerFrame_UpdateStatus", function() UF:ApplyElite() end) end

-- Focus Frame mirrored: the same layout as the Player Frame (portrait on the left). Every piece is moved to its mirror image
-- around the middle of the frame art, and the art itself is flipped.
local MIRROR_PIECES = { "FocusFramePortrait", "FocusFrameBackground", "FocusFrameHealthBar", "FocusFrameManaBar", "FocusFrameNameBackground",
    "FocusFrameTextureFrameName", "FocusFrameTextureFrameLevelText", "FocusFrameTextureFramePVPIcon",
    "FocusFrameTextureFrameLeaderIcon", "FocusFrameTextureFrameRaidTargetIcon", "FocusFrameTextureFrameHighLevelTexture",
    "FocusFrameTextureFrameDeadText", "FocusFrameTextureFrameUnconsciousText",
    "FocusFrameTextureFrameHealthBarText", "FocusFrameTextureFrameManaBarText",
    "FocusFrameTextureFrameHealthBarTextLeft", "FocusFrameTextureFrameHealthBarTextRight",
    "FocusFrameTextureFrameManaBarTextLeft", "FocusFrameTextureFrameManaBarTextRight" }
local ART_NORMAL, ART_MIRROR = { 0.09375, 1, 0, 0.78125 }, { 1, 0.09375, 0, 0.78125 }

local function FlipTexCoord(t)
    if not (t and t.GetTexCoord and t.SetTexCoord) then return end
    local a = { t:GetTexCoord() }
    if #a == 8 then t:SetTexCoord(a[5], a[6], a[7], a[8], a[1], a[2], a[3], a[4])
    elseif #a == 4 then t:SetTexCoord(a[2], a[1], a[3], a[4]) end
end

-- the focus target frame: when the player has given it a position, that position is part of the layout data and is mirrored
-- only when the option is switched (fromUser); otherwise it is just one more piece of the frame
local function ToTPlaced()
    local d = ns.db and ns:FD("fot")
    return d and d.x ~= nil
end

local function MirrorToTData(axisUI)
    local fot, f2, ff = ns.entryByKey.fot, FocusFrameToT, FocusFrame
    local d = fot and ns:FD("fot")
    if not (d and d.x and f2 and ff and ff:GetLeft()) then return end
    local ui = UIParent:GetEffectiveScale()
    local px = ff:GetLeft() * ff:GetEffectiveScale() / ui
    local w = f2:GetWidth() * f2:GetEffectiveScale() / ui
    local ax = d.ax or (d.x - px)
    d.ax = 2 * (axisUI - px) - ax - w
    d.x = px + d.ax
    ns:ApplyEntry(fot)
end

-- the buffs and debuffs of the focus: Blizzard anchors them to the left edge of the frame, which is now the portrait side.
-- Like in the target frame they start under the bars (the side the portrait is not on) and grow towards the portrait: the
-- whole group is moved by the distance the bars moved.
function UF:ShiftAuras()
    local ff = FocusFrame
    local shift = ff and ff.emlMirrored and ff.emlAuraShift
    if not shift or shift == 0 then return end
    local fl, ft = ff:GetLeft(), ff:GetTop()
    if not fl then return end
    local list = {}
    for _, pf in ipairs({ "FocusFrameBuff", "FocusFrameDebuff" }) do
        for i = 1, 40 do
            local b = _G[pf .. i]
            if b and b:IsShown() then
                local cx, cy = b:GetCenter()
                if cx then list[#list + 1] = { b, cx - fl + shift, cy - ft } end
            end
        end
    end
    -- (measured first: each icon is anchored to the one before it)
    for _, m in ipairs(list) do
        m[1]:ClearAllPoints()
        m[1]:SetPoint("CENTER", ff, "TOPLEFT", m[2], m[3])
    end
end
if TargetFrame_UpdateAuras then
    hooksecurefunc("TargetFrame_UpdateAuras", function(frame)
        if frame == FocusFrame and frame.emlMirrored and not InCombatLockdown() then UF:ShiftAuras() end
    end)
end

function UF:ApplyMirror(fromUser)
    local e = ns.entryByKey.focus
    local ff, art = FocusFrame, FocusFrameTextureFrameTexture
    if not (e and ns.db and ff and art) then return end
    local want = ns:GetOpt(e, "mirror") and true or false
    if want == (ff.emlMirrored and true or false) then return end
    if InCombatLockdown() then ns.pending = true return end
    local totPiece = not ToTPlaced()
    local fl, ft = ff:GetLeft(), ff:GetTop()
    local al, ar = art:GetLeft(), art:GetRight()
    if not (fl and ft and al and ar) then return end   -- not laid out yet: tried again when the frame shows
    if want then
        local axis = (al + ar) / 2
        local orig, moves = {}, {}
        local pieces = {}
        for _, n in ipairs(MIRROR_PIECES) do pieces[#pieces + 1] = n end
        if totPiece then pieces[#pieces + 1] = "FocusFrameToT" end
        -- first measure everything (a piece anchored to another one moves with it), then move
        for _, n in ipairs(pieces) do
            local o = _G[n]
            if o and o.GetCenter and o.GetNumPoints and o:GetNumPoints() > 0 then
                local cx, cy = o:GetCenter()
                if cx then
                    local pts = {}
                    for i = 1, o:GetNumPoints() do pts[i] = { o:GetPoint(i) } end
                    orig[n] = pts
                    -- a piece sized by two anchors would collapse with a single one: keep its size
                    local w, h
                    if #pts > 1 and o.GetObjectType and o:GetObjectType() ~= "FontString" then w, h = o:GetWidth(), o:GetHeight() end
                    moves[n] = { 2 * axis - cx - fl, cy - ft, w, h }
                end
            end
        end
        local bar0 = FocusFrameHealthBar and FocusFrameHealthBar:GetLeft()
        for n, m in pairs(moves) do
            local o = _G[n]
            o:ClearAllPoints()
            if m[3] and m[4] then o:SetSize(m[3], m[4]) end
            o:SetPoint("CENTER", ff, "TOPLEFT", m[1], m[2])
        end
        ff.emlOrig = orig
        ff.emlAxisRel = axis - fl
        local bar1 = FocusFrameHealthBar and FocusFrameHealthBar:GetLeft()
        ff.emlAuraShift = (bar0 and bar1) and (bar1 - bar0) or 0
        if fromUser and not totPiece then MirrorToTData(axis * ff:GetEffectiveScale() / UIParent:GetEffectiveScale()) end
        art:SetTexCoord(ART_MIRROR[1], ART_MIRROR[2], ART_MIRROR[3], ART_MIRROR[4])
        if FocusFrameFlash and FocusFrameFlash.SetTexture then
            ff.emlFlashTex = FocusFrameFlash:GetTexture()
            FocusFrameFlash:SetTexture(nil)
            FocusFrameFlash:SetAlpha(0)
        end
        ff.emlMirrored = true
    else
        if fromUser and ToTPlaced() then
            MirrorToTData(((al + ar) / 2) * ff:GetEffectiveScale() / UIParent:GetEffectiveScale())
        end
        for n, pts in pairs(ff.emlOrig or {}) do
            local o = _G[n]
            if o and not (n == "FocusFrameToT" and ToTPlaced()) then
                o:ClearAllPoints()
                for _, p in ipairs(pts) do o:SetPoint(p[1], p[2], p[3], p[4], p[5]) end
            end
        end
        ff.emlOrig = nil
        ff.emlAxisRel = nil
        ff.emlAuraShift = nil
        art:SetTexCoord(ART_NORMAL[1], ART_NORMAL[2], ART_NORMAL[3], ART_NORMAL[4])
        if FocusFrameFlash and ff.emlFlashTex then
            FocusFrameFlash:SetTexture(ff.emlFlashTex)
            FocusFrameFlash:SetAlpha(1)
            ff.emlFlashTex = nil
        end
        ff.emlMirrored = nil
        -- Blizzard lays the auras out again
        if TargetFrame_UpdateAuras then pcall(TargetFrame_UpdateAuras, ff) end
    end
    if want then self:ShiftAuras() end
    if ns.editing and ns.PlaceOverlays then ns:PlaceOverlays() end
end
if FocusFrame and FocusFrame.HookScript then FocusFrame:HookScript("OnShow", function() UF:ApplyMirror() end) end
-- Blizzard sets the art again when the classification changes: keep the flipped one
if TargetFrame_CheckClassification then
    hooksecurefunc("TargetFrame_CheckClassification", function(frame)
        if frame == FocusFrame and frame.emlMirrored and FocusFrameTextureFrameTexture then
            FocusFrameTextureFrameTexture:SetTexCoord(ART_MIRROR[1], ART_MIRROR[2], ART_MIRROR[3], ART_MIRROR[4])
        end
    end)
end

function UF:Apply()
    self:ApplyElite()
    self:ApplyPortraits()
    for _, e in ipairs(ns.entries) do
        if DEFS[e.key] then self:UpdateEntry(e) end
    end
    self:ApplyNameBg()
    self:ApplyDark()
    self:ApplyMirror()
end

-- Keep the colors Blizzard tries to restore
local function Recolor(bar)
    local u = barMap[bar]
    if u and u.cc then
        local r, g, b = UnitColor(bar.unit or u.unit)
        if r then bar:SetStatusBarColor(r, g, b) end
    end
end
if UnitFrameHealthBar_Update then hooksecurefunc("UnitFrameHealthBar_Update", ns.GC("hook UnitFrameHealthBar_Update", Recolor)) end
if HealthBar_OnValueChanged then hooksecurefunc("HealthBar_OnValueChanged", ns.GC("hook HealthBar_OnValueChanged", Recolor)) end

local acc = 0
local ticker = CreateFrame("Frame")
ns:Probe("unit frames text", ticker)
ticker:SetScript("OnUpdate", ns.GC("UnitFrames:339 OnUpdate", function(_, el)
    acc = acc + el
    if acc < 0.1 then return end
    acc = 0
    if not ns.db then return end
    for _, e in ipairs(ns.entries) do
        if e.ufActive then UF:UpdateEntry(e) end
    end
    UF:ApplyNameBg()
    UF:ApplyDark()
end))

-- Party Frames set to hidden: Blizzard shows the frames again (loading screen, group change) and the opacity is lost.
-- After each of its updates the opacity is set again (alpha is no protected action: it works in combat too)
local function KeepPartyHidden()
    local e = ns.db and ns.entryByKey and ns.entryByKey.party
    if e and ns:IsHidden(e) then ns:ApplyAlpha(e) end
end
if PartyMemberFrame_UpdateMember then
    hooksecurefunc("PartyMemberFrame_UpdateMember", ns.GC("hook PartyMemberFrame_UpdateMember", KeepPartyHidden))
end
for i = 1, 4 do
    local pf = _G["PartyMemberFrame" .. i]
    if pf and pf.HookScript then pf:HookScript("OnShow", ns.GC("PartyMemberFrame OnShow", KeepPartyHidden)) end
end
