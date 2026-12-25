-- Compat335.lua
-- Capa de compatibilidad para WoW 3.3.5a (servidores privados).
-- Requiere !!!ClassicAPI (Mixin, C_Timer, C_Spell, SetColorTexture, SetAtlas, swipe de Cooldown, etc.)
-- Aqui solo se define lo que ClassicAPI NO cubre.

local _G = _G
local select, type, pairs, ipairs = select, type, pairs, ipairs

sArenaMixin = sArenaMixin or {}
sArenaMixin.is335 = true

-- Scoped compat. Wrappers around methods that EXIST in 3.3.5a (SetTexture, SetGradient, SetFont, SetWidth, SetStatusBarColor...)
-- must never be written into the shared widget method tables: Blizzard's own secure code calls those methods all the time
-- (the stance / pet bar update calls icon:SetTexture), the call goes through addon code and the whole execution turns
-- tainted ("ShapeshiftButton1:Show() blocked"). Here they live in a private method table that only the objects of this
-- addon use (Scope(obj) gives an object its own metatable that looks in that table first, then in the shared one).
-- Methods that do not exist in 3.3.5a (SetShown, SetColorTexture...) stay in the shared tables: Blizzard never calls them.
local scopedIndex, scopedMeta = {}, {}
local function ScopedIdx(obj)
    local shared = getmetatable(obj).__index
    local c = scopedIndex[shared]
    if not c then c = setmetatable({}, { __index = shared }); scopedIndex[shared] = c end
    return c
end
local HAND_BACK = { "CreateTexture", "CreateFontString", "GetStatusBarTexture", "GetNormalTexture", "GetPushedTexture",
    "GetHighlightTexture", "GetCheckedTexture", "GetDisabledTexture", "GetFontString", "GetThumbTexture" }
local function Scope(obj)
    if type(obj) ~= "table" then return obj end
    local m = getmetatable(obj)
    if type(m) ~= "table" or m.sArenaScoped then return obj end
    local shared = m.__index
    if type(shared) ~= "table" then return obj end
    local nm = scopedMeta[shared]
    if not nm then
        local c = scopedIndex[shared]
        if not c then c = setmetatable({}, { __index = shared }); scopedIndex[shared] = c end
        -- the regions this object creates / returns are scoped too
        for _, name in ipairs(HAND_BACK) do
            local f = shared[name]
            if f and rawget(c, name) == nil then
                c[name] = function(self, ...) return Scope((f(self, ...))) end
            end
        end
        nm = { __index = c, sArenaScoped = true }
        scopedMeta[shared] = nm
    end
    if not pcall(setmetatable, obj, nm) and not sArenaMixin.scopeFailed then
        sArenaMixin.scopeFailed = true
        print("|cffff4040Laykov_Sarena:|r this client does not allow per-object method tables; some frames will not look right. Please report it.")
    end
    return obj
end
sArenaMixin.Scope = Scope

---------------------------------------------------------------------------
-- Globales sueltas
---------------------------------------------------------------------------
if not issecretvalue then
    function issecretvalue() return false end
end

if not UnitClassBase then
    function UnitClassBase(unit)
        return (select(2, UnitClass(unit)))
    end
end

if not WOW_PROJECT_ID then
    WOW_PROJECT_ID = 99
    WOW_PROJECT_MAINLINE = 1
end

if not GetNumGroupMembers then
    function GetNumGroupMembers()
        local n = GetNumRaidMembers()
        if n > 0 then return n end
        n = GetNumPartyMembers()
        if n > 0 then return n + 1 end
        return 0
    end
end

if not UnitFullName then
    function UnitFullName(unit)
        local name, realm = UnitName(unit)
        return name, realm
    end
end

-- Mixin de respaldo si ClassicAPI no estuviera cargado
if not Mixin then
    function Mixin(obj, ...)
        for i = 1, select("#", ...) do
            local m = select(i, ...)
            for k, v in pairs(m) do obj[k] = v end
        end
        return obj
    end
end

---------------------------------------------------------------------------
-- C_AddOns
---------------------------------------------------------------------------
if not C_AddOns then
    C_AddOns = {
        IsAddOnLoaded = function(name) return IsAddOnLoaded(name) end,
        GetAddOnMetadata = function(name, field) return GetAddOnMetadata(name, field) end,
        EnableAddOn = function(name) return EnableAddOn(name) end,
        DisableAddOn = function(name) return DisableAddOn(name) end,
    }
end

---------------------------------------------------------------------------
-- C_ClassColor
---------------------------------------------------------------------------
if not C_ClassColor then
    C_ClassColor = {}
end
if not C_ClassColor.GetClassColor then
    function C_ClassColor.GetClassColor(class)
        local c = (CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[class]) or RAID_CLASS_COLORS[class]
        if not c then return nil end
        if CreateColor then
            local col = CreateColor(c.r, c.g, c.b, 1)
            col.colorStr = string.format("ff%02x%02x%02x", c.r * 255, c.g * 255, c.b * 255)
            if not col.GenerateHexColor then
                col.GenerateHexColor = function(self) return self.colorStr end
            end
            return col
        end
        return { r = c.r, g = c.g, b = c.b, a = 1,
            GetRGB = function(s) return s.r, s.g, s.b end,
            GetRGBA = function(s) return s.r, s.g, s.b, s.a end,
            GenerateHexColor = function(s) return string.format("ff%02x%02x%02x", s.r * 255, s.g * 255, s.b * 255) end,
        }
    end
end
if not GetClassColor then
    function GetClassColor(class)
        local c = RAID_CLASS_COLORS[class]
        if not c then return 1, 1, 1, "ffffffff" end
        return c.r, c.g, c.b, string.format("ff%02x%02x%02x", c.r * 255, c.g * 255, c.b * 255)
    end
end

---------------------------------------------------------------------------
-- C_CVar
---------------------------------------------------------------------------
if not C_CVar then
    C_CVar = {
        SetCVar = function(n, v) return SetCVar(n, v) end,
        GetCVar = function(n) return GetCVar(n) end,
        GetCVarBool = function(n) return GetCVar(n) == "1" end,
    }
end

---------------------------------------------------------------------------
-- C_PvP (3.3.5a no tiene Solo Shuffle ni match state)
---------------------------------------------------------------------------
C_PvP = C_PvP or {}
C_PvP.IsSoloShuffle = C_PvP.IsSoloShuffle or function() return false end
-- OJO: NO definir C_PvP.GetActiveMatchState ni GetActiveMatchDuration. El addon usa su existencia para elegir
-- la rama de Retail/MoP; en 3.3.5a debe tomar la rama clasica (CheckMatchStatus con el respaldo por oponentes).

---------------------------------------------------------------------------
-- C_Spell: rellenar lo que falte
---------------------------------------------------------------------------
C_Spell = C_Spell or {}
if not C_Spell.GetSpellName then
    function C_Spell.GetSpellName(id) return (GetSpellInfo(id)) end
end
if not C_Spell.GetSpellTexture then
    function C_Spell.GetSpellTexture(id) return (select(3, GetSpellInfo(id))) end
end
if not C_Spell.GetSpellInfo then
    function C_Spell.GetSpellInfo(id)
        local name, _, icon, castTime, minRange, maxRange = GetSpellInfo(id)
        if not name then return nil end
        return { name = name, iconID = icon, originalIconID = icon, castTime = castTime,
                 minRange = minRange, maxRange = maxRange, spellID = id }
    end
end
C_Spell.RequestLoadSpellData = C_Spell.RequestLoadSpellData or function() end
C_Spell.GetSpellDescription = C_Spell.GetSpellDescription or function() return "" end
-- IsSpellCrowdControl no existe: queda nil (el addon ya lo comprueba)

-- Compatibilidad: los modulos llaman a GetSpellTexture(id) y esperan (texture, textureNoOverride)
-- GetSpellTexture nativo de 3.3.5a recibe id/nombre/indice; devolvemos igual icono dos veces.
do
    local nativeGetSpellTexture = GetSpellTexture
    local nativeGetSpellInfo = GetSpellInfo
    sArenaMixin.GetSpellTexture335 = function(id)
        local tex = select(3, nativeGetSpellInfo(id))
        return tex, tex
    end
end

---------------------------------------------------------------------------
-- Eventos de combate: 3.3.5a pasa los argumentos directamente en OnEvent
---------------------------------------------------------------------------
if not CombatLogGetCurrentEventInfo then
    function CombatLogGetCurrentEventInfo(timestamp, subEvent, srcGUID, srcName, srcFlags, dstGUID, dstName, dstFlags, ...)
        return timestamp, subEvent, false, srcGUID, srcName, srcFlags, 0, dstGUID, dstName, dstFlags, 0, ...
    end
end

---------------------------------------------------------------------------
-- Cooldown: texto de cuenta atras (GetCountdownFontString)
-- ClassicAPI ya aporta swipe/reverse/SetDrawBling. OmniCC (si esta) usa noCooldownCount; nuestro texto, _sArenaNoText.
---------------------------------------------------------------------------
do
    local probe = CreateFrame("Cooldown", nil, UIParent)
    local meta = getmetatable(probe)
    local idx = meta and meta.__index
    if idx then
        if not idx.GetCountdownFontString then
            local function format_time(t, decimalsBelow)
                if t >= 3600 then return string.format("%dh", t / 3600)
                elseif t >= 60 then return string.format("%dm", t / 60)
                elseif t >= decimalsBelow then return string.format("%d", math.max(1, t))
                else return string.format("%.1f", t) end
            end

            -- Un unico frame recorre solo los cooldowns activos (antes: un OnUpdate por cooldown, siempre encendido)
            local active = {}
            sArenaMixin._cdActive335 = active

            local function ensureText(self)
                if self._sArenaText then return self._sArenaText end
                -- (not a child of the cooldown: hiding the swipe makes the cooldown transparent and would hide the text too)
                local holder = CreateFrame("Frame", nil, self:GetParent() or self)
                holder:SetAllPoints(self)
                holder:SetFrameLevel(self:GetFrameLevel() + 3)
                local fs = holder:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
                fs:SetPoint("CENTER", holder, "CENTER", 0, 0)
                fs:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
                self._sArenaText = fs
                self._sArenaTextHolder = holder
                return fs
            end

            local GetTime, next, pairs, pcall = GetTime, next, pairs, pcall
            local acc = 0
            local driver = CreateFrame("Frame")
            driver:SetScript("OnUpdate", function(_, elapsed)
                acc = acc + elapsed
                if acc < 0.05 then return end
                acc = 0
                if next(active) == nil then return end
                local now = GetTime()
                for cd in pairs(active) do
                    local at = cd._sArenaEnd
                    if not at then
                        active[cd] = nil
                    else
                        local txt = cd._sArenaText
                        if not cd:IsShown() and now < at - 0.15 then
                            -- ocultado a mano (Clear/Hide): cancelar sin disparar "done"
                            active[cd] = nil
                            cd._sArenaEnd = nil
                            if txt then txt:SetText("") end
                        else
                            if txt then
                                if cd._sArenaNoText or cd._sArenaHideNumbers or not cd:IsVisible() then
                                    txt:SetText("")
                                else
                                    local remain = at - now
                                    if remain > 0 then txt:SetText(format_time(remain, cd._sArenaMs or 5)) else txt:SetText("") end
                                end
                            end
                            if now >= at then
                                active[cd] = nil
                                cd._sArenaEnd = nil
                                if txt then txt:SetText("") end
                                local handlers = cd._sArenaDoneHandlers
                                if handlers then
                                    for i = 1, #handlers do
                                        local ok, err = pcall(handlers[i], cd)
                                        if not ok then geterrorhandler()(err) end
                                    end
                                end
                            end
                        end
                    end
                end
            end)

            idx.GetCountdownFontString = function(self) return ensureText(self) end
            -- Un solo hook; salida inmediata para los cooldowns que no nos interesan (barras de accion, otros addons)
            hooksecurefunc(idx, "SetCooldown", function(self, start, duration)
                if not (self._sArenaText or self._sArenaDoneHandlers) then return end
                if start and duration and start > 0 and duration > 0 then
                    self._sArenaEnd = start + duration
                    active[self] = true
                else
                    self._sArenaEnd = nil
                    active[self] = nil
                    if self._sArenaText then self._sArenaText:SetText("") end
                end
            end)
        end
        if not idx.SetCooldownFromExpirationTime then
            idx.SetCooldownFromExpirationTime = function(self, expiration, duration)
                self:SetCooldown(expiration - duration, duration)
            end
        end
        if not idx.SetReverse then
            idx.SetReverse = function(self, v) self._sArenaReverse = v end
            idx.GetReverse = idx.GetReverse or function(self) return self._sArenaReverse end
        end
        if not idx.SetCooldownDuration then
            idx.SetCooldownDuration = function(self, duration) self:SetCooldown(GetTime(), duration) end
        end
    end
    probe:Hide()
end

---------------------------------------------------------------------------
-- Frames: metodos faltantes (por si ClassicAPI no los dio)
---------------------------------------------------------------------------
do
    local f = CreateFrame("Frame")
    local idx = getmetatable(f).__index
    if not idx.SetShown then
        idx.SetShown = function(self, show) if show then self:Show() else self:Hide() end end
    end
    if not idx.SetIgnoreParentAlpha then idx.SetIgnoreParentAlpha = function() end end
    if not idx.SetIgnoreParentScale then idx.SetIgnoreParentScale = function() end end
    if not idx.SetPropagateKeyboardInput then idx.SetPropagateKeyboardInput = function() end end

    local t = f:CreateTexture()
    local tidx = getmetatable(t).__index
    if not tidx.SetColorTexture then
        tidx.SetColorTexture = function(self, r, g, b, a)
            self:SetTexture(r, g, b, a or 1)
        end
    end
    if not tidx.SetShown then
        tidx.SetShown = function(self, show) if show then self:Show() else self:Hide() end end
    end
    if not tidx.SetAtlas then
        -- ClassicAPI normalmente lo aporta; si no, no hacemos nada visible.
        tidx.SetAtlas = function() end
    end
    if not tidx.AddMaskTexture then tidx.AddMaskTexture = function() end end
    if not tidx.SetDesaturated then tidx.SetDesaturated = function() end end

    local fs = f:CreateFontString()
    local fidx = getmetatable(fs).__index
    if not fidx.SetShown then
        fidx.SetShown = function(self, show) if show then self:Show() else self:Hide() end end
    end
end

if not CreateTexturePool then
    -- Pool minimo para texturas
    function CreateTexturePool(parent, layer, subLevel, template, resetter)
        local pool = { active = {}, inactive = {} }
        function pool:Acquire()
            local tex = table.remove(self.inactive)
            if not tex then tex = parent:CreateTexture(nil, layer or "ARTWORK", template) end
            self.active[tex] = true
            tex:Show()
            return tex
        end
        function pool:Release(tex)
            if not self.active[tex] then return end
            self.active[tex] = nil
            tex:Hide()
            tex:ClearAllPoints()
            if resetter then resetter(self, tex) end
            table.insert(self.inactive, tex)
        end
        function pool:ReleaseAll()
            for tex in pairs(self.active) do self:Release(tex) end
        end
        return pool
    end
end

---------------------------------------------------------------------------
-- FileDataID -> ruta (3.3.5a no entiende IDs numericos en SetTexture)
---------------------------------------------------------------------------
do
    local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"
    local function trinketIcon()
        return select(3, GetSpellInfo(42292)) or "Interface\\Icons\\INV_Jewelry_Trinket_04"
    end
    local fileIDMap = {
        [133452] = "Interface\\Icons\\INV_Jewelry_TrinketPVP_01", -- Alianza
        [133453] = "Interface\\Icons\\INV_Jewelry_TrinketPVP_02", -- Horda
        [330124] = "Interface\\CastingBar\\UI-CastingBar-Arena-Shield",
        [134148] = QUESTION,
        [137017] = "Interface\\Tooltips\\UI-Tooltip-Background",
        [135726] = "Interface\\Icons\\Racial_Orc_BerserkerStrength",
        [136225] = "Interface\\Icons\\Ability_Ambush",
        [132089] = "Interface\\Icons\\Spell_Shadow_DemonBreath",
        [136048] = "Interface\\Icons\\Spell_Nature_Lightning",
        [136052] = "Interface\\Icons\\Spell_Nature_MagicImmunity",
        [136041] = "Interface\\Icons\\Spell_Nature_Regeneration",
        [136085] = "Interface\\Icons\\Spell_Nature_ResistNature",
        [132222] = "Interface\\Icons\\Ability_Marksmanship",
        [132164] = "Interface\\Icons\\Ability_Hunter_BeastTaming",
        [132215] = "Interface\\Icons\\Ability_Hunter_SwiftStrike",
        [132355] = "Interface\\Icons\\Ability_Rogue_Eviscerate",
        [136145] = "Interface\\Icons\\Spell_Shadow_ShadowBolt",
        [135940] = "Interface\\Icons\\Spell_Holy_HolyBolt",
        [135846] = "Interface\\Icons\\Spell_Frost_FrostBolt02",
        [135810] = "Interface\\Icons\\Spell_Fire_FlameBolt",
        [135932] = "Interface\\Icons\\Spell_Holy_PowerWordShield",
        [135873] = "Interface\\Icons\\Spell_Holy_GuardianSpirit",
        [132320] = "Interface\\Icons\\Ability_Warrior_SavageBlow",
        [132115] = "Interface\\Icons\\Ability_Warrior_OffensiveStance",
    }
    sArenaMixin.fileIDMap = fileIDMap

    local function resolve(v)
        local m = fileIDMap[v]
        if type(m) == "function" then m = m() end
        return m or QUESTION
    end
    sArenaMixin.ResolveFileID = resolve

    local probe = UIParent:CreateTexture()
    local tidx = ScopedIdx(probe)
    local origSetTexture = tidx.SetTexture
    tidx.SetTexture = function(self, a, ...)
        -- Un fileID es un numero > 1 que NO va seguido de otro numero (SetTexture(r,g,b,a) es el modo color)
        if type(a) == "number" and a > 1 and type((...)) ~= "number" then
            return origSetTexture(self, resolve(a))
        end
        return origSetTexture(self, a, ...)
    end
end

---------------------------------------------------------------------------
-- Metodos de widgets que no existen en 3.3.5a
---------------------------------------------------------------------------
do
    local f = CreateFrame("Frame")
    local idx = getmetatable(f).__index

    -- RegisterUnitEvent (5.x): en 3.3.5a registramos el evento completo; los handlers ya filtran por unidad.
    if not idx.RegisterUnitEvent then
        idx.RegisterUnitEvent = function(self, event, ...)
            return self:RegisterEvent(event)
        end
    end

    -- Los frames de 3.3.5a heredan de Button/StatusBar etc. con su propio __index: parchear tambien esos.
    for _, ftype in ipairs({ "Button", "StatusBar", "Cooldown", "ScrollFrame", "Slider", "EditBox", "CheckButton" }) do
        local ok, obj = pcall(CreateFrame, ftype, nil, UIParent)
        if ok and obj then
            local m = getmetatable(obj)
            local i2 = m and m.__index
            if i2 and not i2.RegisterUnitEvent then
                i2.RegisterUnitEvent = idx.RegisterUnitEvent
            end
            obj:Hide()
        end
    end

    -- Texture:SetGradient aceptando objetos de color (API moderna) o rgb (3.3.5a)
    local t = f:CreateTexture()
    local tm = ScopedIdx(t)
    local origGradient = tm.SetGradient
    local origGradientAlpha = tm.SetGradientAlpha
    tm.SetGradient = function(self, orientation, a, b, ...)
        if type(a) == "table" and type(b) == "table" then
            local r1, g1, b1, a1 = a.r, a.g, a.b, a.a or 1
            local r2, g2, b2, a2 = b.r, b.g, b.b, b.a or 1
            if origGradientAlpha then
                return origGradientAlpha(self, orientation, r1, g1, b1, a1, r2, g2, b2, a2)
            end
            return origGradient(self, orientation, r1, g1, b1, r2, g2, b2)
        end
        return origGradient(self, orientation, a, b, ...)
    end
end

---------------------------------------------------------------------------
-- Stubs de APIs de arena / especializaciones modernas
---------------------------------------------------------------------------
C_PvP.RequestCrowdControlSpell = C_PvP.RequestCrowdControlSpell or function() end
C_PvP.GetArenaCrowdControlInfo = C_PvP.GetArenaCrowdControlInfo or function() return nil end

-- The player's spec: the talent tree with the most points (nil below level 10)
local SPEC_IDS = {
    WARRIOR = { 71, 72, 73 }, PALADIN = { 65, 66, 70 }, HUNTER = { 253, 254, 255 }, ROGUE = { 259, 260, 261 },
    PRIEST = { 256, 257, 258 }, DEATHKNIGHT = { 250, 251, 252 }, SHAMAN = { 262, 263, 264 }, MAGE = { 62, 63, 64 },
    WARLOCK = { 265, 266, 267 }, DRUID = { 102, 103, 105 },
}
C_SpecializationInfo = C_SpecializationInfo or {}
C_SpecializationInfo.GetSpecialization = C_SpecializationInfo.GetSpecialization or function()
    local best, most = nil, 0
    for tab = 1, GetNumTalentTabs() do
        local _, _, points = GetTalentTabInfo(tab, false, false, GetActiveTalentGroup())
        if points and points > most then best, most = tab, points end
    end
    return best
end
C_SpecializationInfo.GetSpecializationInfo = C_SpecializationInfo.GetSpecializationInfo or function(tab)
    local ids = SPEC_IDS[select(2, UnitClass("player"))]
    return ids and ids[tab], (GetTalentTabInfo(tab))
end

C_PlayerInfo = C_PlayerInfo or {}
C_PlayerInfo.GUIDIsPlayer = C_PlayerInfo.GUIDIsPlayer or function(guid)
    return type(guid) == "string" and guid:sub(1, 3) == "0x0"
end

if not UnitIsNPCAsPlayer then function UnitIsNPCAsPlayer() return false end end
if not GetNumArenaOpponentSpecs then function GetNumArenaOpponentSpecs() return 0 end end
if not GetArenaOpponentSpec then function GetArenaOpponentSpec() return nil end end
if not GetSpecializationInfoByID then function GetSpecializationInfoByID() return nil end end

if not IsPlayerSpell then
    function IsPlayerSpell(id)
        local name = GetSpellInfo(id)
        return name and GetSpellInfo(name) ~= nil or false
    end
end
if not IsSpellKnown then
    function IsSpellKnown(id) return IsPlayerSpell(id) end
end
if not IsSpellKnownOrOverridesKnown then
    function IsSpellKnownOrOverridesKnown(id, isPet)
        if not isPet then return IsPlayerSpell(id) end
        local name = GetSpellInfo(id)
        for i = 1, name and HasPetSpells() or 0 do
            if GetSpellName(i, BOOKTYPE_PET) == name then return true end
        end
        return false
    end
end

if not AbbreviateNumbers then
    function AbbreviateNumbers(value)
        if value >= 1e6 then return string.format("%.1fM", value / 1e6)
        elseif value >= 1e3 then return string.format("%.1fK", value / 1e3) end
        return tostring(value)
    end
end
if not AbbreviateLargeNumbers then AbbreviateLargeNumbers = AbbreviateNumbers end
if not FormatLargeNumber then
    function FormatLargeNumber(v)
        local s = tostring(math.floor(v))
        local k
        repeat s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2") until k == 0
        return s
    end
end

if not CopyTable then
    function CopyTable(t, seen)
        seen = seen or {}
        if seen[t] then return seen[t] end
        local c = {}
        seen[t] = c
        for k, v in pairs(t) do
            c[type(k) == "table" and CopyTable(k, seen) or k] = type(v) == "table" and CopyTable(v, seen) or v
        end
        return setmetatable(c, getmetatable(t))
    end
end

if not string.trim then
    function string.trim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
end

---------------------------------------------------------------------------
-- Iconos de especializacion (fileID -> ruta) para SpecSpells_Wrath
---------------------------------------------------------------------------
do
    local P = "Interface\\Icons\\"
    local m = sArenaMixin.fileIDMap
    local function add(id, name) m[id] = P .. name end
    add(135770, "Spell_Deathknight_BloodPresence"); add(135773, "Spell_Deathknight_FrostPresence"); add(135775, "Spell_Deathknight_UnholyPresence")
    add(136096, "Spell_Nature_StarFall"); add(132115, "Ability_Racial_BearForm"); add(136041, "Spell_Nature_HealingTouch")
    add(132164, "Ability_Hunter_BeastTaming"); add(132222, "Ability_Marksmanship"); add(132215, "Ability_Hunter_SwiftStrike")
    add(135932, "Spell_Holy_MagicalSentry"); add(135812, "Spell_Fire_FireBolt02"); add(135846, "Spell_Frost_FrostBolt02")
    add(135920, "Spell_Holy_HolyBolt"); add(135893, "Spell_Holy_DevotionAura"); add(135873, "Spell_Holy_AuraOfLight")
    add(135940, "Spell_Holy_PowerWordShield"); add(237542, "Spell_Holy_GuardianSpirit"); add(136207, "Spell_Shadow_ShadowWordPain")
    add(132292, "Ability_Rogue_Eviscerate"); add(132090, "Ability_BackStab"); add(132320, "Ability_Stealth")
    add(136048, "Spell_Nature_Lightning"); add(136051, "Spell_Nature_LightningShield"); add(136052, "Spell_Nature_MagicImmunity")
    add(136145, "Spell_Shadow_DeathCoil"); add(136172, "Spell_Shadow_Metamorphosis"); add(136186, "Spell_Shadow_RainOfFire")
    add(132355, "Ability_Rogue_Eviscerate"); add(132347, "Ability_Warrior_InnerRage"); add(132341, "Ability_Warrior_DefensiveStance")
end

---------------------------------------------------------------------------
-- Grupo / enumeraciones
---------------------------------------------------------------------------
if not IsInRaid then
    function IsInRaid() return GetNumRaidMembers() > 0 end
end
if not IsInGroup then
    function IsInGroup() return GetNumRaidMembers() > 0 or GetNumPartyMembers() > 0 end
end
if not UnitHasPowerType then
    function UnitHasPowerType() return false end
end
Enum = Enum or {}
Enum.PowerType = Enum.PowerType or { Mana = 0, Rage = 1, Focus = 2, Energy = 3, RunicPower = 6 }
Enum.PvPMatchState = Enum.PvPMatchState or { Inactive = 0, Waiting = 1, StartUp = 2, Engaged = 3, PostRound = 4, Complete = 5 }
if not SetAlphaFromBoolean then
    -- solo se usa en rutas de Midnight; stub por seguridad
    local f = CreateFrame("Frame")
    local idx = getmetatable(f).__index
    idx.SetAlphaFromBoolean = function(self, cond, a, b) self:SetAlpha(cond and (a or 1) or (b or 0)) end
end

---------------------------------------------------------------------------
-- Script "OnCooldownDone" (no existe en 3.3.5a): lo emulamos con un vigilante por Cooldown
---------------------------------------------------------------------------
do
    local probe = CreateFrame("Cooldown", nil, UIParent)
    local idx = ScopedIdx(probe)
    probe:Hide()

    -- (el seguimiento del fin del cooldown lo hace el frame unico de la seccion de texto de cuenta atras)
    local function ensureWatcher(self)
        -- si ya hay un cooldown corriendo, engancharlo al seguimiento
        local active = sArenaMixin._cdActive335
        if active and self._sArenaEnd then active[self] = true end
    end

    local origHook = idx.HookScript
    idx.HookScript = function(self, script, fn, ...)
        if script == "OnCooldownDone" then
            self._sArenaDoneHandlers = self._sArenaDoneHandlers or {}
            table.insert(self._sArenaDoneHandlers, fn)
            ensureWatcher(self)
            return
        end
        return origHook(self, script, fn, ...)
    end

    local origSet = idx.SetScript
    idx.SetScript = function(self, script, fn, ...)
        if script == "OnCooldownDone" then
            self._sArenaDoneHandlers = fn and { fn } or nil
            if fn then ensureWatcher(self) end
            return
        end
        return origSet(self, script, fn, ...)
    end
end

---------------------------------------------------------------------------
-- Metodos modernos de StatusBar / Cooldown / Texture / Frame que faltan en 3.3.5a
---------------------------------------------------------------------------
do
    local function idxOf(frameType)
        local ok, obj = pcall(CreateFrame, frameType, nil, UIParent)
        if not ok or not obj then return nil end
        obj:Hide()
        return getmetatable(obj).__index
    end
    local function def(idx, name, fn)
        if idx and not idx[name] then idx[name] = fn end
    end

    -- StatusBar
    local sb = idxOf("StatusBar")
    def(sb, "SetFillStyle", function() end)

    -- Cooldown
    local cd = idxOf("Cooldown")
    def(cd, "SetMinimumCountdownDuration", function() end)
    def(cd, "SetCountdownMillisecondsThreshold", function(self, seconds) self._sArenaMs = seconds end)
    def(cd, "SetCountdownAbbrevThreshold", function() end)
    def(cd, "SetEdgeTexture", function() end)
    def(cd, "SetEdgeColor", function() end)
    def(cd, "SetBlingTexture", function() end)
    def(cd, "SetCountdownFont", function(self, fontObjectName)
        local fs = self.GetCountdownFontString and self:GetCountdownFontString()
        if fs and fontObjectName and _G[fontObjectName] and fs.SetFontObject then fs:SetFontObject(_G[fontObjectName]) end
    end)
    def(cd, "SetUseCircularEdge", function() end)

    -- Texture
    local probe = UIParent:CreateTexture()
    local tx = getmetatable(probe).__index
    def(tx, "SetTexelSnappingBias", function() end)
    def(tx, "SetSnapToPixelGrid", function() end)
    def(tx, "SetRotation", function() end)

    -- Frame (y subtipos)
    for _, ft in ipairs({ "Frame", "Button", "StatusBar", "Cooldown", "CheckButton", "Slider", "EditBox", "ScrollFrame" }) do
        local i2 = idxOf(ft)
        def(i2, "IsMouseOver", function(self) return MouseIsOver(self) end)
        def(i2, "SetIgnoreParentScale", function() end)
        def(i2, "SetIgnoreParentAlpha", function() end)
        def(i2, "SetClipsChildren", function() end)
        def(i2, "SetMouseClickEnabled", function() end)
        def(i2, "SetMouseMotionEnabled", function() end)
        def(i2, "SetPassThroughButtons", function() end)
    end

    -- FontString
    local fsProbe = UIParent:CreateFontString()
    local fi = getmetatable(fsProbe).__index
    def(fi, "SetShadowOffset", function() end)
end

---------------------------------------------------------------------------
-- Fuentes retail inexistentes en 3.3.5a
---------------------------------------------------------------------------
do
    local function defFont(name, size, outline, base)
        if _G[name] then return end
        local f = CreateFont(name)
        local baseObj = base and _G[base]
        if baseObj then
            f:CopyFontObject(baseObj)
        else
            f:SetFont(STANDARD_TEXT_FONT, size, outline or "")
        end
        local face, _, flags = (baseObj or f):GetFont()
        if face then f:SetFont(face, size, flags or outline or "") end
        f:SetShadowColor(0, 0, 0, 1)
        f:SetShadowOffset(1, -1)
        f:SetTextColor(1, 1, 1)
    end
    defFont("SystemFont_Shadow_Small2", 11, "", "GameFontNormalSmall")
    defFont("SystemFont_Shadow_Small", 10, "", "GameFontNormalSmall")
    defFont("SystemFont_Shadow_Med3", 14, "", "GameFontNormal")
    defFont("GameFontNormalMed2", 14, "", "GameFontNormal")
    defFont("GameFontNormalHuge2", 24, "", "GameFontNormalLarge")
    defFont("GameFontHighlightLarge", 16, "", "GameFontHighlight")

    local probe = UIParent:CreateTexture()
    local tx = getmetatable(probe).__index
    if not tx.RemoveMaskTexture then tx.RemoveMaskTexture = function() end end
end

---------------------------------------------------------------------------
-- SetScale / GetScale en FontString y Texture (solo existen en Frame en 3.3.5a)
---------------------------------------------------------------------------
do
    -- FontString: escala = tamano de fuente
    local fsProbe = UIParent:CreateFontString()
    local fi = getmetatable(fsProbe).__index
    local fc = ScopedIdx(fsProbe)   -- (SetFont / SetFontObject / GetFont exist: scoped; SetScale / GetScale do not: shared)
    if not fi.SetScale then
        local origSetFont = fi.SetFont
        local origGetFont = fi.GetFont
        -- La escala persiste aunque despues se vuelva a asignar la fuente (como un SetScale real)
        fc.SetFont = function(self, face, size, flags)
            if self._sArenaInScale then
                return origSetFont(self, face, size, flags)
            end
            self._sArenaBaseSize = size
            local sc = self._sArenaScale or 1
            return origSetFont(self, face, math.max(1, (size or 12) * sc), flags)
        end
        local origSetFontObject = fi.SetFontObject
        if origSetFontObject then
            fc.SetFontObject = function(self, obj)
                local r = origSetFontObject(self, obj)
                -- el objeto de fuente define un tamano nuevo: recalcular base y reaplicar la escala
                local face, size, flags = origGetFont(self)
                self._sArenaBaseSize = size
                local sc = self._sArenaScale
                if sc and sc ~= 1 and face and size then
                    self._sArenaInScale = true
                    origSetFont(self, face, math.max(1, size * sc), flags)
                    self._sArenaInScale = nil
                end
                return r
            end
        end
        fi.SetScale = function(self, scale)
            scale = tonumber(scale) or 1
            self._sArenaScale = scale
            local face, size, flags = origGetFont(self)
            if not face then return end
            if not self._sArenaBaseSize then self._sArenaBaseSize = size end
            self._sArenaInScale = true
            origSetFont(self, face, math.max(1, self._sArenaBaseSize * scale), flags)
            self._sArenaInScale = nil
        end
        fi.GetScale = function(self) return self._sArenaScale or 1 end
        -- Como en Retail, GetFont devuelve el tamano SIN escalar. Si devolviera el escalado, el codigo que hace
        -- SetFont(GetFont()) multiplicaba la escala en cada refresco (texto cada vez mas grande).
        fc.GetFont = function(self)
            local face, size, flags = origGetFont(self)
            local sc = self._sArenaScale
            if sc and sc ~= 1 and self._sArenaBaseSize then
                return face, self._sArenaBaseSize, flags
            end
            return face, size, flags
        end
        fi.GetEffectiveScale = fi.GetEffectiveScale or function(self)
            local p = self.GetParent and self:GetParent()
            return (p and p.GetEffectiveScale and p:GetEffectiveScale() or 1) * (self._sArenaScale or 1)
        end
    end

    -- Texture: escala = tamano
    local tProbe = UIParent:CreateTexture()
    local ti = getmetatable(tProbe).__index
    local tc = ScopedIdx(tProbe)   -- (SetWidth / SetHeight / SetSize exist: scoped; SetScale / GetScale do not: shared)
    if not ti.SetScale then
        local oSize, oW, oH = ti.SetSize, ti.SetWidth, ti.SetHeight
        -- La escala persiste aunque despues se reasigne el tamano
        tc.SetWidth = function(self, w)
            if self._sArenaInScale then return oW(self, w) end
            self._sArenaBaseW = w
            return oW(self, (w or 0) * (self._sArenaScale or 1))
        end
        tc.SetHeight = function(self, h)
            if self._sArenaInScale then return oH(self, h) end
            self._sArenaBaseH = h
            return oH(self, (h or 0) * (self._sArenaScale or 1))
        end
        if oSize then
            tc.SetSize = function(self, w, h)
                if self._sArenaInScale then return oSize(self, w, h) end
                self._sArenaBaseW, self._sArenaBaseH = w, h
                local sc = self._sArenaScale or 1
                return oSize(self, (w or 0) * sc, (h or 0) * sc)
            end
        end
        ti.SetScale = function(self, scale)
            scale = tonumber(scale) or 1
            self._sArenaScale = scale
            if not self._sArenaBaseW or not self._sArenaBaseH then
                local w, h = self:GetWidth(), self:GetHeight()
                if not w or not h or w <= 0 or h <= 0 then return end
                self._sArenaBaseW = self._sArenaBaseW or w
                self._sArenaBaseH = self._sArenaBaseH or h
            end
            self._sArenaInScale = true
            oW(self, self._sArenaBaseW * scale)
            oH(self, self._sArenaBaseH * scale)
            self._sArenaInScale = nil
        end
        ti.GetScale = function(self) return self._sArenaScale or 1 end
    end
end

---------------------------------------------------------------------------
-- CreateMaskTexture: devolver un objeto inerte (ClassicAPI devuelve nil)
---------------------------------------------------------------------------
do
    local dummyMeta = { __index = function() return function() end end }
    local function createMask() return setmetatable({}, dummyMeta) end
    for _, ft in ipairs({ "Frame", "Button", "StatusBar", "Cooldown", "CheckButton", "Slider", "EditBox", "ScrollFrame" }) do
        local ok, obj = pcall(CreateFrame, ft, nil, UIParent)
        if ok and obj then
            getmetatable(obj).__index.CreateMaskTexture = createMask
            obj:Hide()
        end
    end
end

---------------------------------------------------------------------------
-- Iconos de DR y test (fileID -> ruta)
---------------------------------------------------------------------------
do
    local P = "Interface\\Icons\\"
    local m = sArenaMixin.fileIDMap
    local function add(id, name) m[id] = P .. name end
    add(136071, "Spell_Nature_Polymorph"); add(132298, "Ability_Rogue_KidneyShot"); add(133477, "Spell_Frost_Stun")
    add(136183, "Spell_Shadow_PsychicScream"); add(136184, "Spell_Shadow_PsychicScream"); add(135848, "Spell_Frost_FrostNova")
    add(135852, "Spell_Nature_StrangleVines"); add(136206, "Spell_Shadow_ShadowWordDominate")
    add(132343, "Ability_Warrior_Disarm"); add(132153, "Ability_GolemStormBolt"); add(132336, "Ability_Warrior_Challange")
    add(136164, "Spell_Shadow_ImpPhaseShift"); add(458230, "Spell_Shadow_ImpPhaseShift"); add(136147, "Spell_Shadow_DeathCoil")
    add(136022, "Spell_Nature_EarthBind"); add(132337, "Ability_Warrior_Charge"); add(136098, "Spell_Nature_Slow")
    add(132211, "Ability_Hunter_ImprovedSteadyShot"); add(133690, "INV_Misc_Bandage_02"); add(132314, "Ability_Rogue_Sprint")
    add(135972, "Spell_Holy_HolyBolt"); add(237545, "Spell_Holy_HolyBolt"); add(135735, "Spell_Frost_FrostBolt02")
    add(135808, "Spell_Fire_Fireball02"); add(133029, "Spell_Nature_Lightning"); add(132273, "Ability_Warrior_Rampage")
    add(136085, "Spell_Nature_ResistNature"); add(132469, "Ability_Druid_Cyclone")
end

---------------------------------------------------------------------------
---------------------------------------------------------------------------
-- Iconos de DR/test obtenidos del propio cliente (GetSpellInfo) para garantizar rutas validas
---------------------------------------------------------------------------
do
    local m = sArenaMixin.fileIDMap
    local function spell(fileID, spellID)
        local old = m[fileID]
        m[fileID] = function()
            local icon = select(3, GetSpellInfo(spellID))
            if icon then return icon end
            if type(old) == "function" then return old() end
            return old
        end
    end
    spell(136071, 118)     -- Incapacitate: Polymorph
    spell(132298, 408)     -- Stun: Kidney Shot
    spell(133477, 12809)   -- RandomStun: Concussion Blow
    spell(136183, 8122)    -- Fear: Psychic Scream
    spell(136184, 8122)
    spell(135848, 122)     -- Root: Frost Nova
    spell(135852, 339)     -- RandomRoot: Entangling Roots
    spell(136206, 605)     -- MindControl
    spell(132343, 676)     -- Disarm
    spell(132153, 19503)   -- Scatter Shot
    spell(132336, 19306)   -- Counterattack
    spell(132090, 1833)    -- OpenerStun: Cheap Shot
    spell(136164, 15487)   -- Silence
    spell(458230, 15487)
    spell(136147, 6789)    -- Horror: Death Coil
    spell(136022, 33786)   -- Cyclone
    spell(132337, 100)     -- Charge
end

---------------------------------------------------------------------------
-- C_UnitAuras (API moderna de auras) sobre UnitAura de 3.3.5a
---------------------------------------------------------------------------
do
    local function auraData(unit, index, filter)
        local name, _, icon, count, debuffType, duration, expirationTime, caster, isStealable, _, spellId = UnitAura(unit, index, filter)
        if not name then return nil end
        local helpful = filter and filter:find("HELPFUL") and true or false
        return {
            name = name, icon = icon, applications = count or 0, dispelName = debuffType,
            duration = duration or 0, expirationTime = expirationTime or 0, sourceUnit = caster,
            isStealable = isStealable, spellId = spellId, isHelpful = helpful, isHarmful = not helpful,
            auraInstanceID = nil, timeMod = 1,
        }
    end

    C_UnitAuras = C_UnitAuras or {}
    C_UnitAuras.GetAuraDataByIndex = C_UnitAuras.GetAuraDataByIndex or auraData
    C_UnitAuras.GetPlayerAuraBySpellID = C_UnitAuras.GetPlayerAuraBySpellID or function(spellID)
        for _, filter in ipairs({ "HELPFUL", "HARMFUL" }) do
            for i = 1, 40 do
                local data = auraData("player", i, filter)
                if not data then break end
                if data.spellId == spellID then return data end
            end
        end
        return nil
    end
end

-- GetCooldownTimes en milisegundos (como la API moderna). ClassicAPI lo devuelve en segundos.
sArenaMixin.GetCooldownTimesMS = function(cooldown)
    local s, d = cooldown:GetCooldownTimes()
    return (s or 0) * 1000, (d or 0) * 1000
end

---------------------------------------------------------------------------
-- Degradado de barras: en 3.3.5a SetStatusBarColor no elimina un SetGradient previo.
-- (SetPreGatesUnknownPlayer aplica un degradado negro->rojo oscuro que luego tapaba el color de clase.)
---------------------------------------------------------------------------
do
    local probe = CreateFrame("StatusBar", nil, UIParent)
    probe:Hide()
    local sbi = ScopedIdx(probe)
    local origSetColor = sbi.SetStatusBarColor
    local tprobe = UIParent:CreateTexture()
    local ti = ScopedIdx(tprobe)
    local origGradient = ti.SetGradient
    local origGradientAlpha = ti.SetGradientAlpha

    sbi.SetStatusBarColor = function(self, r, g, b, a)
        local tex = self:GetStatusBarTexture()
        if tex then
            tex._sArenaGradient = nil
            -- degradado blanco uniforme = sin degradado; despues el color se aplica plano
            if origGradientAlpha then
                origGradientAlpha(tex, "HORIZONTAL", 1, 1, 1, 1, 1, 1, 1, 1)
            else
                origGradient(tex, "HORIZONTAL", 1, 1, 1, 1, 1, 1)
            end
            tex:SetVertexColor(r or 1, g or 1, b or 1, a or 1)
        end
        return origSetColor(self, r, g, b, a)
    end
end

---------------------------------------------------------------------------
-- API de porcentaje de Midnight (usada por SetStatusText con "usePercentage")
---------------------------------------------------------------------------
CurveConstants = CurveConstants or { ScaleTo100 = 1, ScaleTo1 = 2, Reverse = 3, ReverseTo100 = 4 }
if not UnitHealthPercent then
    function UnitHealthPercent(unit)
        local max = UnitHealthMax(unit)
        if not max or max <= 0 then return 0 end
        return (UnitHealth(unit) or 0) / max * 100
    end
end
if not UnitPowerPercent then
    function UnitPowerPercent(unit, powerType)
        local max = UnitPowerMax(unit, powerType)
        if not max or max <= 0 then return 0 end
        return (UnitPower(unit, powerType) or 0) / max * 100
    end
end

---------------------------------------------------------------------------
-- En 3.3.5a SetStatusBarTexture reinicia el color de la barra (en Retail lo conserva).
-- Guardar y restaurar el color alrededor de la llamada.
---------------------------------------------------------------------------
do
    local probe = CreateFrame("StatusBar", nil, UIParent)
    probe:Hide()
    local sbi = ScopedIdx(probe)
    local origSetTexture = sbi.SetStatusBarTexture
    if origSetTexture then
        sbi.SetStatusBarTexture = function(self, ...)
            local r, g, b, a = self:GetStatusBarColor()
            local res = origSetTexture(self, ...)
            if r then self:SetStatusBarColor(r, g, b, a) end
            return res
        end
    end

    -- SetReverseFill does not exist in 3.3.5a: the real fill is made transparent and a copy grows from the right edge
    local function PaintReverse(self)
        local copy, fill = self._sArenaReverseTex, self:GetStatusBarTexture()
        if not copy or not fill then return end
        if not self._sArenaReverse then copy:Hide(); return end
        local min, max = self:GetMinMaxValues()
        local part = max > min and (self:GetValue() - min) / (max - min) or 0
        fill:SetAlpha(0)
        if part <= 0 then copy:Hide(); return end
        local r, g, b = self:GetStatusBarColor()
        copy:SetTexture(fill:GetTexture())
        copy:SetDrawLayer(fill:GetDrawLayer())
        copy:SetTexCoord(1 - part, 1, 0, 1)
        copy:SetVertexColor(r, g, b)
        copy:SetWidth(self:GetWidth() * part)
        copy:Show()
    end
    for _, name in ipairs({ "SetValue", "SetMinMaxValues", "SetStatusBarTexture", "SetStatusBarColor" }) do
        local orig = sbi[name]
        sbi[name] = function(self, ...)
            local res = orig(self, ...)
            if self._sArenaReverse then PaintReverse(self) end
            return res
        end
    end
    sbi.GetReverseFill = function(self) return self._sArenaReverse or false end
    sbi.SetReverseFill = function(self, reverse)
        reverse = reverse and true or false
        if reverse == self:GetReverseFill() then return end
        self._sArenaReverse = reverse
        if not self._sArenaReverseTex then
            local copy = self:CreateTexture(nil, "ARTWORK")
            copy:SetPoint("TOPRIGHT")
            copy:SetPoint("BOTTOMRIGHT")
            self._sArenaReverseTex = copy
            self:HookScript("OnSizeChanged", PaintReverse)
        end
        PaintReverse(self)
        if not reverse and self:GetStatusBarTexture() then self:GetStatusBarTexture():SetAlpha(1) end
    end
end

---------------------------------------------------------------------------
-- Resolucion por nombre de hechizo para tablas indexadas por spellID (el combat log da el ID del RANGO aplicado)
---------------------------------------------------------------------------
function sArenaMixin.AddNameFallback335(tbl)
    if type(tbl) ~= "table" or getmetatable(tbl) then return end
    local byName
    local miss = {}
    setmetatable(tbl, { __index = function(t, id)
        if type(id) ~= "number" or miss[id] then return nil end
        if not byName then
            byName = {}
            for sid, val in pairs(t) do
                local n = GetSpellInfo(sid)
                if n and byName[n] == nil then byName[n] = val end
            end
        end
        local n = GetSpellInfo(id)
        local val = n and byName[n] or nil
        if val ~= nil then rawset(t, id, val) else miss[id] = true end
        return val
    end })
end

---------------------------------------------------------------------------
-- Atlas de Retail usados por los layouts Blizz*: ClassicAPI no los conoce (SetAtlas no hace nada).
-- Se registran con texturas propias (generadas para 3.3.5a, tamanos potencia de 2).
---------------------------------------------------------------------------
do
    if C_Texture and C_Texture.RegisterAtlas then
        local base = "Interface\\AddOns\\Laykov_Sarena\\Textures\\"
        -- (sin atlas registrados: el borde de slot blanco generado se quito, no gustaba)
    end
end

---------------------------------------------------------------------------
-- Mascaras circulares (3.3.5a no tiene MaskTexture): una textura con la mascara "TempPortraitAlphaMask" se dibuja
-- con SetPortraitToTexture, que recorta en circulo como los retratos de Blizzard. Mascaras de otras formas
-- (cuadrado redondeado, etc.) se ignoran y el icono queda cuadrado.
---------------------------------------------------------------------------
do
    local maskMeta = { __index = function(_, k)
        if k == "SetTexture" then
            return function(self, path) rawset(self, "_path", path) end
        end
        return function() end
    end }

    function sArenaMixin.NewMask335(path)
        local m = setmetatable({}, maskMeta)
        if path then rawset(m, "_path", path) end
        return m
    end

    local function isCircular(mask)
        local p = mask and rawget(mask, "_path")
        return type(p) == "string" and p:lower():find("portraitalphamask", 1, true) ~= nil
    end

    -- CreateMaskTexture devuelve una mascara que recuerda su textura
    for _, ft in ipairs({ "Frame", "Button", "StatusBar", "Cooldown", "CheckButton", "Slider", "EditBox", "ScrollFrame" }) do
        local ok, obj = pcall(CreateFrame, ft, nil, UIParent)
        if ok and obj then
            getmetatable(obj).__index.CreateMaskTexture = function() return sArenaMixin.NewMask335() end
            obj:Hide()
        end
    end

end

---------------------------------------------------------------------------
-- Mascaras circulares: SetPortraitToTexture dejaba los circulos negros (icono invisible) y no se pudo depurar.
-- Se desactiva el recorte: AddMaskTexture / RemoveMaskTexture no hacen nada (los iconos quedan cuadrados).
-- Los layouts Blizz* pintan un fondo oscuro (0.1,0.1,0.1,1) detras del icono, pensado para ir dentro del circulo:
-- sin mascara era un cuadrado negro que tapaba el icono, asi que no se dibuja.
---------------------------------------------------------------------------
do
    local probe = UIParent:CreateTexture()
    local ti = getmetatable(probe).__index
    ti.AddMaskTexture = function() end
    ti.RemoveMaskTexture = function() end

    local tc = ScopedIdx(probe)
    local origSetColorTexture = tc.SetColorTexture
    if origSetColorTexture then
        tc.SetColorTexture = function(self, r, g, b, a)
            if r == 0.1 and g == 0.1 and b == 0.1 and a == 1 then a = 0 end
            return origSetColorTexture(self, r, g, b, a)
        end
    end
end
