-- Frames335.lua
-- Reemplazo en Lua de las plantillas XML (parentKey / mixin / KeyValues no existen en 3.3.5a).
-- Debe cargarse DESPUES de todos los modulos (al final), igual que el <Frame name="sArena"> del XML original.

-- every frame of this addon is made by sArenaMixin.CreateFrame (defined below) so that it gets its own compat methods
local origCreateFrame = _G.CreateFrame   -- the real one (never replaced)
local CreateFrame = function(...) return (sArenaMixin.CreateFrame or _G.CreateFrame)(...) end
local ARTWORK_FONT = "Interface\\AddOns\\Laykov_Sarena\\Textures\\arialn.ttf"
local FALLBACK_FONT = "GameFontNormalSmall"

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
local noop = function() end
local dummyMeta = { __index = function() return noop end }

local function Tex(parent, key, layer, file)
    local t = parent:CreateTexture(nil, layer or "ARTWORK")
    if file then t:SetTexture(file) end
    if key then parent[key] = t end
    return t
end

local function FS(parent, key, layer, inherits)
    local fs = parent:CreateFontString(nil, layer or "ARTWORK", inherits or FALLBACK_FONT)
    if key then parent[key] = fs end
    return fs
end

-- 3.3.5a no tiene MaskTexture: devolvemos un objeto inerte para que el resto del codigo no falle
local function Mask(parent, key)
    -- mascara que recuerda su textura (ver Compat335: las circulares recortan con SetPortraitToTexture)
    local m = sArenaMixin.NewMask335("Interface\\CharacterFrame\\TempPortraitAlphaMask")
    if key then parent[key] = m end
    return m
end

local function Cooldown(parent, key)
    local cd = CreateFrame("Cooldown", nil, parent)
    cd:SetAllPoints(parent)
    if cd.SetDrawBling then cd:SetDrawBling(false) end
    if key then parent[key] = cd end
    cd.Text = cd:GetCountdownFontString()
    if cd.Text then cd.Text.fontFile = cd.Text:GetFont() end
    return cd
end

-- ClassicAPI emula el borde del swipe con un frame + animacion de rotacion por cooldown. Es caro (muchos cooldowns de DR).
-- Se desactiva solo en los cooldowns de sArena; el swipe en si se mantiene.
local function NoEdge(cd)
    cd.SetDrawEdge = function() end
    cd.SetUseCircularEdge = function() end
    return cd
end

local function SameLevel(frame, parent)
    frame:SetFrameLevel(parent:GetFrameLevel())
end

local function StatusBar(parent, key)
    local sb = CreateFrame("StatusBar", nil, parent)
    sb:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    SameLevel(sb, parent)
    local bg = sb:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(sb)
    bg:SetTexture(0, 0, 0, 0.6)
    if key then parent[key] = sb end
    return sb, bg
end

-- Barras de prediccion/absorcion: texturas simples ocultas (las absorciones las da la libreria de Laykov_Frames)
local function PredictionBar(parent, key, layer)
    local t = parent:CreateTexture(nil, layer or "BORDER")
    t:Hide()
    t.UpdateFillPosition = function() return nil end
    if key then parent[key] = t end
    return t
end

local SHIELD = "Interface\\AddOns\\!!!ClassicAPI\\Texture\\RAIDFRAME\\Shield-"
local function AbsorbTextures(f)
    f.totalAbsorbBar:SetParent(f.HealthBar)
    f.totalAbsorbBar:SetTexture(SHIELD .. "Fill")
    f.totalAbsorbBarOverlay:SetParent(f.HealthBar)
    f.totalAbsorbBarOverlay:SetDrawLayer("OVERLAY")
    f.totalAbsorbBarOverlay:SetTexture(SHIELD .. "Overlay", true, true)
    f.totalAbsorbBarOverlay.tileSize = 32
    f.overAbsorbGlow:SetParent(f.HealthBar)
    f.overAbsorbGlow:SetDrawLayer("OVERLAY")
    f.overAbsorbGlow:SetTexture(SHIELD .. "Overshield")
    f.overAbsorbGlow:SetBlendMode("ADD")
    f.overAbsorbGlow:SetWidth(13)
end

---------------------------------------------------------------------------
-- sArenaDRFrameTemplate
---------------------------------------------------------------------------
local function BuildDRFrame(f)
    f:SetSize(40, 40)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:Hide()

    local border = Tex(f, "Border", "OVERLAY", "Interface\\Buttons\\UI-Quickslot-Depress")
    border:SetAllPoints(f)

    local icon = Tex(f, "Icon", "ARTWORK")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    icon:SetAllPoints(f)

    local cd = NoEdge(CreateFrame("Cooldown", nil, f))
    cd:SetAllPoints(f)
    f.Cooldown = cd
    if cd.SetDrawBling then cd:SetDrawBling(false) end
    if cd.SetReverse then cd:SetReverse(true) end
    cd.Text = cd:GetCountdownFontString()
    if cd.Text then cd.Text.fontFile = cd.Text:GetFont() end
    cd.parent = f
    cd:SetScript("OnShow", function(self)
        local p = self.parent:GetParent()
        if p and p.UpdateDRPositions then p:UpdateDRPositions() end
    end)
    cd:SetScript("OnHide", function(self)
        if self:IsShown() or self.parent.ccActive then return end
        self.parent:Hide()
        self.parent.DRSeverity = 0
        local p = self.parent:GetParent()
        if p and p.UpdateDRPositions then p:UpdateDRPositions() end
    end)

    local textFrame = CreateFrame("Frame", nil, f)
    textFrame:SetFrameStrata("HIGH")
    textFrame:SetAllPoints(f)
    f.DRTextFrame = textFrame
    local drText = textFrame:CreateFontString(nil, "OVERLAY")
    drText:SetFont(ARTWORK_FONT, 14, "OUTLINE")
    drText:SetJustifyH("RIGHT")
    drText:SetJustifyV("BOTTOM")
    drText:SetPoint("BOTTOMRIGHT", 4, -4)
    textFrame.DRText = drText

    f.DRSeverity = 0
end

---------------------------------------------------------------------------
-- sArenaIconFrameTemplate / sArenaWidgetFrameTemplate
---------------------------------------------------------------------------
local function BuildIconFrame(f)
    f:EnableMouse(true)
    f:SetMovable(true)
    local t = Tex(f, "Texture", "OVERLAY")
    t:SetAllPoints(f)
    local cd = NoEdge(CreateFrame("Cooldown", nil, f))
    cd:SetAllPoints(f)
    f.Cooldown = cd
    if cd.SetDrawBling then cd:SetDrawBling(false) end
    cd.Text = cd:GetCountdownFontString()
    if cd.Text then cd.Text.fontFile = cd.Text:GetFont() end
end

local function BuildWidgetFrame(f)
    f:SetFrameStrata("MEDIUM")
    f:SetFrameLevel(100)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:Hide()
    local t = Tex(f, "Texture", "OVERLAY")
    t:SetAllPoints(f)
end

---------------------------------------------------------------------------
-- sArenaCastBarFrameTemplate (barra de casteo propia; el CastingBarFrame de 3.3.5a depende de nombres globales)
---------------------------------------------------------------------------
local CASTBAR_EVENTS = {
    "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED",
    "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_CHANNEL_START",
    "UNIT_SPELLCAST_CHANNEL_UPDATE", "UNIT_SPELLCAST_CHANNEL_STOP",
    "UNIT_SPELLCAST_INTERRUPTIBLE", "UNIT_SPELLCAST_NOT_INTERRUPTIBLE",
    "PLAYER_ENTERING_WORLD", "ARENA_OPPONENT_UPDATE",
}

local function CastBar_Finish(self)
    self.casting = nil
    self.channeling = nil
    self.reverseChanneling = nil
    self.fadeOut = true
    self.holdTime = self.holdTime or 0
    if self.TimerText then self.TimerText:SetText("") end
end

local function CastBar_Refresh(self)
    local unit = self.unit
    if not unit or not UnitExists(unit) or sArena:InPreparation335() then
        self.casting, self.channeling, self.fadeOut = nil, nil, nil
        self:Hide()
        return
    end
    local name, _, text, texture, startTime, endTime, _, _, notInterruptible = UnitCastingInfo(unit)
    if name then
        self.casting, self.channeling, self.fadeOut = true, nil, nil
        self.value = (GetTime() - (startTime / 1000))
        self.maxValue = (endTime - startTime) / 1000
        self:SetMinMaxValues(0, self.maxValue)
        self:SetValue(self.value)
        self.Text:SetText(text or name)
        self.Icon:SetTexture(texture)
        self.barType = notInterruptible and "uninterruptable" or "standard"
        self.BorderShield:SetShown(notInterruptible and true or false)
        self.Spark:Show()
        self:SetAlpha(1)
        self.holdTime = 0
        self:Show()
        return
    end
    name, _, text, texture, startTime, endTime, _, notInterruptible = UnitChannelInfo(unit)
    if name then
        self.casting, self.channeling, self.fadeOut = nil, true, nil
        self.value = (endTime / 1000) - GetTime()
        self.maxValue = (endTime - startTime) / 1000
        self:SetMinMaxValues(0, self.maxValue)
        self:SetValue(self.value)
        self.Text:SetText(text or name)
        self.Icon:SetTexture(texture)
        self.barType = notInterruptible and "uninterruptable" or "channel"
        self.BorderShield:SetShown(notInterruptible and true or false)
        self.Spark:Show()
        self:SetAlpha(1)
        self.holdTime = 0
        self:Show()
        return
    end
    self.casting, self.channeling, self.fadeOut = nil, nil, nil
    self:Hide()
end

local function CastBar_OnEvent(self, event, eventUnit)
    if event == "PLAYER_ENTERING_WORLD" or event == "ARENA_OPPONENT_UPDATE" then
        CastBar_Refresh(self)
        return
    end
    if eventUnit ~= self.unit then return end

    if event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_CHANNEL_START"
        or event == "UNIT_SPELLCAST_DELAYED" or event == "UNIT_SPELLCAST_CHANNEL_UPDATE" then
        CastBar_Refresh(self)
    elseif event == "UNIT_SPELLCAST_STOP" or event == "UNIT_SPELLCAST_CHANNEL_STOP" then
        if self:IsShown() and (self.casting or self.channeling) then
            -- Si ya hay otro casteo en curso lo recogemos, si no desvanecemos la barra
            local cast = UnitCastingInfo(self.unit)
            local chan = UnitChannelInfo(self.unit)
            if cast or chan then
                CastBar_Refresh(self)
            else
                self:SetValue(self.maxValue or 0)
                self.Spark:Hide()
                CastBar_Finish(self)
            end
        end
    elseif event == "UNIT_SPELLCAST_FAILED" or event == "UNIT_SPELLCAST_INTERRUPTED" then
        if self:IsShown() and (self.casting or self.channeling) and not self.fadeOut then
            self:SetValue(self.maxValue or 0)
            self.Spark:Hide()
            self.Text:SetText(event == "UNIT_SPELLCAST_INTERRUPTED" and (INTERRUPTED or "Interrupted") or (FAILED or "Failed"))
            self.stoppedCast = true
            self.barType = "interrupted"
            CastBar_Finish(self)
            self.holdTime = 1
        end
    elseif event == "UNIT_SPELLCAST_INTERRUPTIBLE" then
        self.barType = self.channeling and "channel" or "standard"
        self.BorderShield:Hide()
    elseif event == "UNIT_SPELLCAST_NOT_INTERRUPTIBLE" then
        self.barType = "uninterruptable"
        self.BorderShield:Show()
    end
end

local function CastBar_OnUpdate(self, elapsed)
    if self.casting then
        self.value = (self.value or 0) + elapsed
        if self.value >= (self.maxValue or 0) then
            self:SetValue(self.maxValue or 0)
            self.Spark:Hide()
            CastBar_Finish(self)
            return
        end
        self:SetValue(self.value)
        if self.TimerText then self.TimerText:SetFormattedText("%.1f", self.maxValue - self.value) end
        local pos = (self.value / self.maxValue) * self:GetWidth()
        self.Spark:SetPoint("CENTER", self, "LEFT", pos, 0)
    elseif self.channeling then
        self.value = (self.value or 0) - elapsed
        if self.value <= 0 then
            self.Spark:Hide()
            CastBar_Finish(self)
            return
        end
        self:SetValue(self.value)
        if self.TimerText then self.TimerText:SetFormattedText("%.1f", self.value) end
        local pos = (self.value / self.maxValue) * self:GetWidth()
        self.Spark:SetPoint("CENTER", self, "LEFT", pos, 0)
    elseif self.fadeOut then
        if self.holdTime and self.holdTime > 0 then
            self.holdTime = self.holdTime - elapsed
        else
            local a = self:GetAlpha() - elapsed * 2.5
            if a > 0 then
                self:SetAlpha(a)
            else
                self.fadeOut = nil
                self:Hide()
                self:SetAlpha(1)
            end
        end
    end
end

local function BuildCastBar(f, parent)
    f:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    f:SetStatusBarColor(1.0, 0.7, 0.0)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:Hide()
    f:SetMinMaxValues(0, 1)

    local bg = Tex(f, "Background", "BACKGROUND")
    bg:SetAllPoints(f)
    bg:SetTexture(0, 0, 0, 0.5)

    local shield = Tex(f, "BorderShield", "ARTWORK", "Interface\\CastingBar\\UI-CastingBar-Arena-Shield")
    shield:SetSize(42, 42)
    shield:SetPoint("LEFT", -25, 0)
    shield:Hide()

    local text = FS(f, "Text", "ARTWORK", "GameFontHighlightSmall")
    text:SetAllPoints(f)

    local icon = Tex(f, "Icon", "ARTWORK")
    icon:SetSize(16, 16)
    icon:SetPoint("RIGHT", f, "LEFT", -5, 0)

    local spark = Tex(f, "Spark", "OVERLAY", "Interface\\CastingBar\\UI-CastingBar-Spark")
    spark:SetBlendMode("ADD")
    spark:SetSize(14, 37)
    spark:SetPoint("CENTER")

    local flash = Tex(f, "Flash", "OVERLAY")
    flash:SetBlendMode("ADD")
    flash:SetSize(256, 64)
    flash:SetPoint("TOP", 0, 28)
    flash:Hide()

    -- Alias minusculas por si algun modulo usa nombres de Blizzard
    f.borderShield, f.spark, f.flash, f.icon, f.text = shield, spark, flash, icon, text

    f.showTradeSkills = false
    f.showShield = true
    f:SetScript("OnEvent", CastBar_OnEvent)
    f:SetScript("OnUpdate", CastBar_OnUpdate)
    for _, ev in ipairs(CASTBAR_EVENTS) do
        pcall(f.RegisterEvent, f, ev)
    end

    -- Equivalente a CastingBarFrame_SetUnit
    f.SetUnit = function(self, unit)
        self.unit = unit
        CastBar_Refresh(self)
    end
end

---------------------------------------------------------------------------
-- CreateFrame wrapper para plantillas sArena*
---------------------------------------------------------------------------
local TEMPLATES = {
    sArenaDRFrameTemplate = BuildDRFrame,
    sArenaIconFrameTemplate = BuildIconFrame,
    sArenaWidgetFrameTemplate = BuildWidgetFrame,
    sArenaCastBarFrameTemplate = BuildCastBar,
}

-- NOT a global override: a global CreateFrame written by the addon taints Blizzard secure code that calls it
local function sArenaCreateFrame(frameType, name, parent, template, id, ...)
    if type(template) == "string" then
        local first, rest = template:match("^([^,%s]+)[,%s]*(.*)$")
        local builder = first and TEMPLATES[first]
        if builder then
            local f = sArenaMixin.Scope(origCreateFrame(frameType, name, parent, (rest ~= "" and rest) or nil, id))
            builder(f, parent)
            return f
        end
    end
    return sArenaMixin.Scope(origCreateFrame(frameType, name, parent, template, id, ...))
end
sArenaMixin.CreateFrame = sArenaCreateFrame
local CreateFrame = sArenaCreateFrame

---------------------------------------------------------------------------
-- sArenaEnemyUnitFrameTemplate
---------------------------------------------------------------------------
local WIDGETS = { "targetIndicator", "focusIndicator", "combatIndicator", "healerIndicator",
    "partyTarget1", "partyTarget2", "partyTarget3", "partyTarget4", "inRangeIcon", "notInRangeIcon" }
local PET_WIDGETS = { "targetIndicator", "focusIndicator", "combatIndicator",
    "partyTarget1", "partyTarget2", "partyTarget3", "partyTarget4", "inRangeIcon", "notInRangeIcon" }
local IGNORE_ALPHA = { inRangeIcon = true, notInRangeIcon = true }

local function BuildBorderFrame(parent)
    local b = CreateFrame("Frame", nil, parent)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(20)
    b:Hide()
    Tex(b, "top", "OVERLAY")
    Tex(b, "right", "OVERLAY")
    Tex(b, "bottom", "OVERLAY")
    Tex(b, "left", "OVERLAY")
    return b
end

local function BuildWidgetOverlay(parent, list, level)
    local ov = CreateFrame("Frame", nil, parent)
    ov:SetFrameStrata("MEDIUM")
    ov:SetFrameLevel(level)
    ov:SetAllPoints(parent)
    for _, key in ipairs(list) do
        local w = CreateFrame("Frame", nil, ov, "sArenaWidgetFrameTemplate")
        if IGNORE_ALPHA[key] then w.ignoreParentAlpha = true end
        if key:find("^partyTarget") then w.desaturated = true end
        ov[key] = w
    end
    return ov
end

local function BuildPetFrame(parent)
    local pet = sArenaCreateFrame("Button", nil, parent, "SecureUnitButtonTemplate")
    pet:SetFrameStrata("MEDIUM")
    pet:SetFrameLevel(5)
    pet:EnableMouse(true)
    pet:SetMovable(true)
    pet:Hide()
    Mixin(pet, sArenaPetFrameMixin)

    PredictionBar(pet, "totalAbsorbBar", "BORDER")
    Tex(pet, "overAbsorbGlow", "ARTWORK"):Hide()
    PredictionBar(pet, "totalAbsorbBarOverlay", "ARTWORK")
    FS(pet, "Name", "ARTWORK")
    FS(pet, "HealthText", "ARTWORK")

    local hb, hpUnder = StatusBar(pet, "HealthBar")
    hb:SetAllPoints(pet)
    AbsorbTextures(pet)
    hb.hpUnderlay = hpUnder
    pet.WidgetOverlay = BuildWidgetOverlay(pet, PET_WIDGETS, 10)
    pet.TargetFocusBorder = BuildBorderFrame(pet)

    pet:SetScript("OnEvent", function(self, ...) if self.OnEvent then self:OnEvent(...) end end)
    return pet
end

local function BuildUnitFrame(arena, id)
    local f = sArenaCreateFrame("Button", "sArenaEnemyFrame" .. id, arena, "SecureActionButtonTemplate")
    f:SetID(id)
    f:SetFrameStrata("MEDIUM")
    f:SetFrameLevel(3)
    f:Hide()
    Mixin(f, sArenaFrameMixin)
    arena["arena" .. id] = f

    -- Capas
    PredictionBar(f, "myHealPredictionBar", "BORDER")
    PredictionBar(f, "otherHealPredictionBar", "BORDER")
    PredictionBar(f, "totalAbsorbBar", "BORDER")
    PredictionBar(f, "healAbsorbBar", "ARTWORK")

    local frameTexture = Tex(f, "frameTexture", "ARTWORK")
    frameTexture:Hide()

    FS(f, "Name", "ARTWORK")
    FS(f, "SpecNameText", "ARTWORK")
    FS(f, "HealthText", "ARTWORK")
    FS(f, "PowerText", "ARTWORK")
    Tex(f, "overAbsorbGlow", "ARTWORK"):Hide()
    Tex(f, "overHealAbsorbGlow", "ARTWORK"):Hide()
    PredictionBar(f, "totalAbsorbBarOverlay", "ARTWORK")

    local death = Tex(f, "DeathIcon", "OVERLAY", "Interface\\TargetingFrame\\UI-TargetingFrame-Skull")
    death:Hide()
    local dc = Tex(f, "DisconnectedIcon", "OVERLAY", "Interface\\CharacterFrame\\Disconnect-Icon")
    dc:SetSize(35, 35)
    dc:SetPoint("CENTER", death, "CENTER")
    dc:Hide()
    FS(f, "AuraStacks", "OVERLAY")

    -- Barras
    local hb, hpUnder = StatusBar(f, "HealthBar")
    hb:SetFrameStrata("LOW")
    AbsorbTextures(f)
    hb.hpUnderlay = hpUnder
    local pb, ppUnder = StatusBar(f, "PowerBar")
    pb.ppUnderlay = ppUnder

    -- Class icon
    local ci = CreateFrame("Frame", nil, f)
    ci:SetFrameLevel(7)
    ci:EnableMouse(true)
    ci:SetMovable(true)
    f.ClassIcon = ci
    local cit = Tex(ci, "Texture", "BORDER")
    cit:SetAllPoints(ci)
    Mask(ci, "Mask")
    local ccd = NoEdge(CreateFrame("Cooldown", nil, ci))
    ccd:SetAllPoints(ci)
    ci.Cooldown = ccd
    if ccd.SetReverse then ccd:SetReverse(true) end
    if ccd.SetDrawBling then ccd:SetDrawBling(false) end
    if ccd.SetSwipeColor then ccd:SetSwipeColor(0, 0, 0, 0.55) end
    ccd.Text = ccd:GetCountdownFontString()
    if ccd.Text then ccd.Text.fontFile = ccd.Text:GetFont() end

    -- Spec icon
    local si = CreateFrame("Frame", nil, f)
    si:SetFrameStrata("MEDIUM")
    si:SetFrameLevel(50)
    si:EnableMouse(true)
    si:SetMovable(true)
    f.SpecIcon = si
    local sit = Tex(si, "Texture", "ARTWORK")
    sit:SetAllPoints(si)
    Mask(si, "Mask")

    f.WidgetOverlay = BuildWidgetOverlay(f, WIDGETS, 50)
    f.TargetFocusBorder = BuildBorderFrame(f)

    f.Trinket = CreateFrame("Frame", nil, f, "sArenaIconFrameTemplate")
    f.Racial = CreateFrame("Frame", nil, f, "sArenaIconFrameTemplate")
    -- Ancho/alto propios de trinket y racial: el tamano del usuario gana al que fija el layout con SetSize
    for _, icon in ipairs({ f.Trinket, f.Racial }) do
        local orig = icon.SetSize
        icon.SetSize = function(self, w, h)
            if not self._internalSize then self._layoutW, self._layoutH = w, h end
            if self._userW then w = self._userW end
            if self._userH then h = self._userH end
            return orig(self, w, h)
        end
    end

    f.PetFrame = BuildPetFrame(f)

    f:SetScript("OnEvent", function(self, event, ...) self:OnEvent(event, ...) end)
    f:SetScript("OnEnter", function(self, ...) if self.OnEnter then self:OnEnter(...) end end)
    f:SetScript("OnLeave", function(self, ...) if self.OnLeave then self:OnLeave(...) end end)
    return f
end

---------------------------------------------------------------------------
-- Frame principal "sArena"
---------------------------------------------------------------------------
local arena = sArenaCreateFrame("Frame", "sArena", UIParent)
arena:SetSize(1, 1)
arena:SetMovable(true)
Mixin(arena, sArenaMixin)

local function Timer(parent, key)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(250, 20)
    f:Hide()
    local t = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    t:SetPoint("CENTER", f, "CENTER", 0, 0)
    t:SetTextColor(1.0, 0.8, 0.0)
    f.Text = t
    parent[key] = f
end

for i = 1, 5 do
    local f = BuildUnitFrame(arena, i)
    if i == 1 then f:SetPoint("CENTER") end
end

Timer(arena, "ShadowsightTimer")

arena:SetScript("OnEvent", function(self, ...) self:OnEvent(...) end)

-- Sondeo de respaldo (10 Hz): en 3.3.5a los eventos de unidad de arena no siempre llegan.
-- Solo dispara el handler normal cuando el valor cambia.
do
    local poller = CreateFrame("Frame")
    local acc, tick = 0, 0
    poller:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        if acc < 0.1 then return end
        acc = 0
        tick = tick + 1
        if not arena.db then return end
        if not arena:IsInArena() then
            arena._matchMarked335 = nil
            arena._arenaEntered335 = nil
            return
        end
        -- Al entrar desde la cola, PLAYER_ENTERING_WORLD puede llegar ANTES de que IsInInstance() devuelva "arena"
        -- (ocurre en servidores privados); el addon lo toma como "no es arena" y no vuelve a evaluarlo, y los frames
        -- no aparecen hasta un /reload. Al detectar la arena por primera vez, repetir la preparacion de entrada.
        if not arena._arenaEntered335 then
            arena._arenaEntered335 = true
            arena:OnEvent("PLAYER_ENTERING_WORLD")
            for i = 1, 5 do
                local fr = arena["arena" .. i]
                if fr then fr:OnEvent("PLAYER_ENTERING_WORLD") end
            end
            return
        end
        -- El buff de Preparacion puede llegar despues de entrar: si la partida ya se dio por empezada, volver a la espera
        if arena.justEnteredArena and arena.engagedInMatch and not arena.arenaMatchStarted and arena:IsWaitingForMatch() then
            arena._matchMarked335, arena.engagedInMatch, arena.waitingForMatch = nil, nil, true
            for i = 1, 5 do
                local fr = arena["arena" .. i]
                if fr then fr:OnEvent("PLAYER_ENTERING_WORLD") end
            end
        end
        -- 3.3.5a: ARENA_OPPONENT_UPDATE solo se atiende una vez y puede llegar antes de que empiece la partida,
        -- dejando waitingForMatch=true para siempre (sin transparencia de sigilo, sin texto de estado).
        -- Al desaparecer el buff de Preparacion, marcar la partida como iniciada y refrescar los frames.
        if not arena._matchMarked335 and arena:IsMatchActive335() then
            arena._matchMarked335 = true
            arena.waitingForMatch = nil
            arena.engagedInMatch = true
            for i = 1, 5 do
                local fr = arena["arena" .. i]
                if fr and fr.unit then
                    fr._pHP, fr._pHPMax, fr._pPT, fr._pPP, fr._pPPMax, fr._pAura, fr._pAbs = nil, nil, nil, nil, nil, nil, nil
                    fr:UpdatePlayer(UnitExists(fr.unit) and "seen" or "unseen")
                end
            end
        end
        for i = 1, 5 do
            local f = arena["arena" .. i]
            local unit = f and f.unit
            if unit and UnitExists(unit) and f.class then
                -- Defensa: si la barra de un oponente VISIBLE con clase conocida no tiene el color de su clase
                -- (blanco por reinicio de textura, o el color de otra clase arrastrado de una partida anterior),
                -- reaplicar el color de clase.
                local prof = arena.db.profile
                if prof.classColors and not f.isDead and f.HealthBar and UnitIsVisible(unit) then
                    local cr, cg, cb = f.HealthBar:GetStatusBarColor()
                    local color = f:GetFrameClassColor(f.class)
                    if cr and color and (math.abs(cr - color.r) > 0.03 or math.abs(cg - color.g) > 0.03 or math.abs(cb - color.b) > 0.03) then
                        f.HealthBar:SetStatusBarColor(color.r, color.g, color.b, 1)
                    end
                end
                local hpMax = UnitHealthMax(unit)
                if hpMax ~= f._pHPMax then f._pHPMax = hpMax; f:OnEvent("UNIT_MAXHEALTH", unit) end
                local hp = UnitHealth(unit)
                if hp ~= f._pHP then f._pHP = hp; f:OnEvent("UNIT_HEALTH", unit) end
                local pt = UnitPowerType(unit)
                if pt ~= f._pPT then f._pPT = pt; f:OnEvent("UNIT_DISPLAYPOWER", unit) end
                local ppMax = UnitPowerMax(unit)
                if ppMax ~= f._pPPMax then f._pPPMax = ppMax; f:OnEvent("UNIT_MAXPOWER", unit) end
                local pp = UnitPower(unit)
                if pp ~= f._pPP then f._pPP = pp; f:OnEvent("UNIT_POWER_UPDATE", unit) end
                local absorb = UnitGetTotalAbsorbs and UnitGetTotalAbsorbs(unit) or 0
                if absorb ~= f._pAbs then f._pAbs = absorb; f:UpdateAbsorb() end
                if tick % 3 == 0 then
                    local sig = ""
                    for n = 1, 40 do
                        local name, _, _, count, _, _, expiration, _, _, _, spellId = UnitAura(unit, n, "HARMFUL")
                        if not name then break end
                        sig = sig .. (spellId or 0) .. ":" .. (count or 0) .. ":" .. math.floor((expiration or 0) * 10) .. ";"
                    end
                    for n = 1, 40 do
                        local name, _, _, count, _, _, expiration, _, _, _, spellId = UnitAura(unit, n, "HELPFUL")
                        if not name then break end
                        sig = sig .. (spellId or 0) .. ":" .. (count or 0) .. ":" .. math.floor((expiration or 0) * 10) .. ";"
                    end
                    if sig ~= f._pAura then f._pAura = sig; f:OnEvent("UNIT_AURA", unit) end
                end
            elseif f then
                f._pHP, f._pHPMax, f._pPT, f._pPP, f._pPPMax, f._pAura, f._pAbs = nil, nil, nil, nil, nil, nil, nil
            end
        end
    end)
end

-- El frame principal registra PLAYER_LOGIN: lo hacemos primero para que un fallo en un hijo no lo impida
local function Safe(label, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then
        DEFAULT_CHAT_FRAME:AddMessage("|cffff0000[sArena 3.3.5a]|r error en " .. label .. ": " .. tostring(err))
    end
end

Safe("arena:OnLoad", arena.OnLoad, arena)
for i = 1, 5 do
    local f = arena["arena" .. i]
    if f.PetFrame.OnLoad then Safe("PetFrame" .. i .. ":OnLoad", f.PetFrame.OnLoad, f.PetFrame) end
    Safe("arena" .. i .. ":OnLoad", f.OnLoad, f)
end
