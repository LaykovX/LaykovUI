local ADDON, ns = ...

-- Cataclysm 4.3.4 compatibility: the few APIs of the 3.3.5 client that the addon used and that changed or went away.
-- (This file is loaded first.)
ns.IS_CATA = (select(4, GetBuildInfo()) or 0) >= 40000

-- the spell book: GetSpellName(index, book) became GetSpellBookItemName
if not GetSpellName and GetSpellBookItemName then
    GetSpellName = function(index, book) return GetSpellBookItemName(index, book or "spell") end
end

-- the old party / raid questions
if not IsInRaid then
    IsInRaid = function() return (GetNumRaidMembers and GetNumRaidMembers() or 0) > 0 end
end

-- honor / conquest points became currencies (ids 392 and 390); the arena points are gone
if not GetHonorCurrency and GetCurrencyInfo then
    GetHonorCurrency = function() local _, n = GetCurrencyInfo(392) return n or 0 end
end

-- the macro icons: GetNumMacroIcons / GetMacroIconInfo became GetMacroIcons(table) / GetMacroItemIcons(table)
-- (the names come without the folder, in capitals)
local macroIcons
function ns:MacroIconList()
    if macroIcons then return macroIcons end
    macroIcons = {}
    if GetMacroIcons then
        pcall(GetMacroIcons, macroIcons)
        if GetMacroItemIcons then pcall(GetMacroItemIcons, macroIcons) end
    elseif GetNumMacroIcons and GetMacroIconInfo then
        for i = 1, GetNumMacroIcons() do macroIcons[i] = GetMacroIconInfo(i) end
    end
    return macroIcons
end

-- the texture path of an icon of that list
function ns:MacroIconTexture(i)
    local t = self:MacroIconList()[i]
    if not t or t == "" then return nil end
    t = tostring(t)
    if not t:find("[/\\]") then t = "Interface\\Icons\\" .. t end
    return t
end

-- GetBinding(i) returns different values depending on the client (Cataclysm adds a category): the command is the first
-- value and its keys are asked with GetBindingKey, which is the same everywhere
function ns.GetBinding(i)
    local cmd = GetBinding(i)
    if not cmd then return end
    local k1, k2 = GetBindingKey(cmd)
    return cmd, k1, k2
end

-- puts a spell book spell on the cursor (Cataclysm: PickupSpellBookItem; PickupSpell takes the spell ID there)
function ns.PickupBookSpell(index, book)
    if PickupSpellBookItem then return PickupSpellBookItem(index, book or "spell") end
    return PickupSpell(index, book or "spell")
end
