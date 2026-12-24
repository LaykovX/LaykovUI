local CreateFrame = function(...) return (sArenaMixin.CreateFrame or _G.CreateFrame)(...) end   -- (scoped compat: see Compat335)
-- Copyright (c) 2026 Bodify. All rights reserved.
-- This file is part of the sArena Reloaded addon.
-- No portion of this file may be copied, modified, redistributed, or used
-- in other projects without explicit prior written permission from the author.

local interruptList = sArenaMixin.interruptList
if sArenaMixin.is335 then sArenaMixin.AddNameFallback335(interruptList) end -- Kick r5=38768, Shield Bash r2..4, etc.

local function GetInterruptSpell()
    for spellID, _ in pairs(interruptList) do
        if IsSpellKnownOrOverridesKnown(spellID) or (UnitExists("pet") and IsSpellKnownOrOverridesKnown(spellID, true)) or IsPlayerSpell(spellID) then
            return spellID
        end
    end
    return nil
end

local isMidnight = sArenaMixin.isMidnight
local playerKick = GetInterruptSpell()

function sArenaMixin:UpdatePlayerInterrupt()
    playerKick = GetInterruptSpell()
    self:UpdateInterruptTracking()
    self:UpdateCastbarInterruptStatus()
end

function sArenaMixin:UpdateCastbarInterruptStatus()
    for i = 1, self.maxArenaOpponents do
        local frame = self["arena" .. i]
        local castBar = frame.CastBar
        if castBar:IsShown() then
            self:CastbarOnEvent(castBar)
        end
    end
end

function sArenaMixin:UpdateInterruptTracking()
    if not playerKick then
        playerKick = GetInterruptSpell()
    end
    if playerKick then
        if isMidnight then
            local cooldownInfo = C_Spell.GetSpellCooldownDuration(playerKick)
            if cooldownInfo then
                self.interruptIcon.cooldown:SetCooldownFromDurationObject(cooldownInfo)
                self.interruptReady = not self.interruptIcon.cooldown:IsShown()
            end
        else
            local cooldownInfo = C_Spell.GetSpellCooldown((GetSpellInfo(playerKick)))   -- (by name: the rank the player has)
            if cooldownInfo then
                -- up to 1.5 s it is only the global cooldown
                self.interruptReady = cooldownInfo.duration <= 1.5
                if not self.interruptReady and self.interruptIcon then
                    self.interruptIcon.cooldown:SetCooldown(cooldownInfo.startTime, cooldownInfo.duration)
                    self.interruptIcon.cooldown:Show()
                end
            end
        end
    else
        self.interruptReady = nil
    end
end

function sArenaMixin:InterruptTracker()
    self.interruptIcon = CreateFrame("Frame")
    self.interruptIcon.cooldown = CreateFrame("Cooldown", nil, self.interruptIcon, "CooldownFrameTemplate")
    self.interruptIcon.cooldown:HookScript("OnCooldownDone", function()
        self.interruptReady = true
        self:UpdateCastbarInterruptStatus()
    end)

    -- The warlock's interrupt belongs to the pet: look again when the pet or the talents change
    local function OnPetEvent()
        C_Timer.After(0.1, function()
            self:UpdatePlayerInterrupt()
        end)
    end

    local cooldownFrame = CreateFrame("Frame")
    cooldownFrame:RegisterEvent("SPELL_UPDATE_COOLDOWN")
    cooldownFrame:RegisterEvent("SPELL_UPDATE_USABLE")
    cooldownFrame:SetScript("OnEvent", function(frame, event, spellID)
        if not self.interruptStatusColorOn then return end
        -- (3.3.5a sends no spellID with SPELL_UPDATE_COOLDOWN)
        if event == "SPELL_UPDATE_COOLDOWN" and spellID and spellID ~= playerKick then return end
        local oldInterruptStatus = self.interruptReady
        self:UpdateInterruptTracking()
        if oldInterruptStatus ~= self.interruptReady then
            self:UpdateCastbarInterruptStatus()
        end
    end)

    self.interruptSpellUpdate = CreateFrame("Frame")
    self.interruptSpellUpdate:SetScript("OnEvent", OnPetEvent)
end

function sArenaMixin:RegisterInterruptEvents()
    if not self.interruptSpellUpdate then return end
    self.interruptSpellUpdate:RegisterUnitEvent("UNIT_PET", "player")
    self.interruptSpellUpdate:RegisterEvent("PLAYER_TALENT_UPDATE")

    self:UpdateInterruptTracking()
end

function sArenaMixin:UnregisterInterruptEvents()
    if not self.interruptSpellUpdate then return end
    self.interruptSpellUpdate:UnregisterAllEvents()
end