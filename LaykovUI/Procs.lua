local ADDON, ns = ...
local AB = ns.ActionBars

-- Action Bars > "Light up the action buttons of procs": this client has no event for it, so the player's buffs are compared with these lists
-- (taken from the client's own spell data). Buttons are matched by spell name: any rank is fine.
-- Left out on purpose: Clearcasting, Backdraft and Empowered Imp change nearly every spell of the class.
local PROCS = {   -- { spells that light up, the buffs that do it, min = stacks }
    WARRIOR = {
        { { 1464 }, { 46916 } },                          -- Slam: Slam! (Bloodsurge)
        { { 5308 }, { 52437 } },                          -- Execute: Sudden Death
        { { 23922 }, { 50227 } },                         -- Shield Slam: Sword and Board
        { { 7384 }, { 60503 } },                          -- Overpower: Taste for Blood
        { { 78 }, { 58363 } },                            -- Heroic Strike: Glyph of Revenge
    },
    PALADIN = {
        { { 879, 19750 }, { 53489, 59578 } },             -- Exorcism, Flash of Light: The Art of War
        { { 19750, 635 }, { 53672, 54149 } },             -- Flash of Light, Holy Light: Infusion of Light
    },
    HUNTER = {
        { { 53301, 3044 }, { 56453 } },                   -- Explosive Shot, Arcane Shot: Lock and Load
        { { 19434, 3044, 53209 }, { 53220 } },            -- Aimed, Arcane and Chimera Shot: Improved Steady Shot
    },
    PRIEST = {
        { { 585, 2061 }, { 33151 } },                     -- Smite, Flash Heal: Surge of Light
        { { 2060, 596 }, { 63731, 63735, 63734 }, min = 3 },   -- Greater Heal, Prayer of Healing: Serendipity
    },
    DEATHKNIGHT = {
        { { 49184 }, { 59052 } },                         -- Howling Blast: Freezing Fog (Rime)
        { { 45477, 49143, 49184 }, { 51124 } },           -- Icy Touch, Frost Strike, Howling Blast: Killing Machine
        { { 45477, 49143, 49184, 49020 }, { 49796 } },    -- the same and Obliterate: Deathchill
    },
    SHAMAN = {
        { { 403, 421, 331, 8004, 1064, 51514 }, { 53817 }, min = 5 },   -- bolts, heals and Hex: Maelstrom Weapon
        { { 331, 8004 }, { 53390 } },                     -- Healing Wave, Lesser Healing Wave: Tidal Waves
    },
    MAGE = {
        { { 30455, 44572 }, { 44544, 74396 } },           -- Ice Lance, Deep Freeze: Fingers of Frost
        { { 133, 44614 }, { 57761 } },                    -- Fireball, Frostfire Bolt: Fireball! (Brain Freeze)
        { { 11366 }, { 48108 } },                         -- Pyroblast: Hot Streak
        { { 5143 }, { 44401 } },                          -- Arcane Missiles: Missile Barrage
        { { 2120 }, { 54741 } },                          -- Flamestrike: Firestarter
        { { 2136 }, { 64343 } },                          -- Fire Blast: Impact
    },
    WARLOCK = {
        { { 686 }, { 17941 } },                           -- Shadow Bolt: Shadow Trance (Nightfall)
        { { 686, 29722 }, { 34936 } },                    -- Shadow Bolt, Incinerate: Backlash
        { { 29722, 6353 }, { 47383, 71162, 71165 } },     -- Incinerate, Soul Fire: Molten Core
        { { 6353 }, { 63165, 63167 } },                   -- Soul Fire: Decimation
    },
    DRUID = {
        { { 5176 }, { 48517 } },                          -- Wrath: Eclipse (Solar)
        { { 2912 }, { 48518, 64823 } },                   -- Starfire: Eclipse (Lunar), Elune's Wrath (tier 8)
        { { 5185, 8936, 50464, 20484, 339, 33786 }, { 69369 } },   -- heals, Rebirth, Roots, Cyclone: Predator's Swiftness
        { { 33878 }, { 50334 } },                         -- Mangle (Bear): Berserk
    },
}
-- no buff: they light up while the game lets you use them (a dodge, a kill, a target low on health...)
local REACTIVE = {
    WARRIOR = { 5308, 7384, 6572, 34428 },   -- Execute, Overpower, Revenge, Victory Rush
    PALADIN = { 24275 },                     -- Hammer of Wrath
    HUNTER = { 53351, 19306 },               -- Kill Shot, Counterattack
    ROGUE = { 14251 },                       -- Riposte
    DEATHKNIGHT = { 56815 },                 -- Rune Strike
}

local _, CLASS = UnitClass("player")
local byBuff, reactive = {}, {}   -- [buff id] = { names, min = stacks }; names
for _, p in ipairs(PROCS[CLASS] or {}) do
    local names = { min = p.min or 0 }
    for _, id in ipairs(p[1]) do names[#names + 1] = GetSpellInfo(id) end
    for _, id in ipairs(p[2]) do byBuff[id] = names end
end
for _, id in ipairs(REACTIVE[CLASS] or {}) do reactive[#reactive + 1] = GetSpellInfo(id) end

-- a spell on its own cooldown does not light up (the runes of a death knight also count as a cooldown: not looked at)
local function Ready(name)
    if CLASS == "DEATHKNIGHT" then return true end
    local start, dur = GetSpellCooldown(name)
    return not (start and start > 0 and dur > 1.5)
end

-- fills `lit` with the names of the spells to light up now
local lit = {}
local function Collect()
    wipe(lit)
    for i = 1, 40 do
        local name, _, _, count, _, _, _, _, _, _, id = UnitBuff("player", i)
        if not name then break end
        local names = byBuff[id]
        if names and (count or 0) >= names.min then
            for _, n in ipairs(names) do if Ready(n) then lit[n] = true end end
        end
    end
    for _, n in ipairs(reactive) do if IsUsableSpell(n) and Ready(n) then lit[n] = true end end
end

-- the spell that a button casts now (a macro: the one it shows)
local function SpellOf(btn)
    local c = btn.content
    if c then   -- special bars
        if c.t == "spell" then return c.name end
        local idx = c.t == "macro" and GetMacroIndexByName(c.name) or 0
        return idx > 0 and GetMacroSpell(idx) or nil
    end
    if not btn.action then return end
    local kind, id, _, spell = GetActionInfo(btn.action)
    if kind == "spell" then return spell and GetSpellInfo(spell) end
    if kind == "macro" then return (GetMacroSpell(id)) end
end

-- The glow of Retail, with its own textures and times: a flash that closes on the button (0.7 s), then the border, a turn per second.
-- Each sheet has 30 frames, 5 per row: { file, width and height of a frame in the sheet, size next to the button }
local MEDIA = "Interface\\AddOns\\LaykovUI\\Media\\"
local START = { MEDIA .. "ProcStart", 842 / 5 / 1024, 1010 / 6 / 1024, 3.54 }
local LOOP = { MEDIA .. "ProcLoop", 333 / 5 / 512, 400 / 6 / 512, 1.4 }
local START_TIME = 0.7

local function Step(self, el)
    self.t = self.t + el
    local starting = self.t < START_TIME
    local sheet = starting and START or LOOP
    local i = floor(starting and self.t / START_TIME * 30 or (self.t - START_TIME) % 1 * 30)
    if self.sheet ~= sheet then
        self.sheet = sheet
        self.tex:SetTexture(sheet[1])
        self:SetSize(self.w * sheet[4], self.h * sheet[4])
    end
    local col, row = i % 5, floor(i / 5)
    self.tex:SetTexCoord(col * sheet[2], (col + 1) * sheet[2], row * sheet[3], (row + 1) * sheet[3])
end

local glows = {}   -- [button] = its glow
local function Glow(btn, on)
    local f = glows[btn]
    if on and not f then
        f = CreateFrame("Frame", nil, btn)
        f:SetPoint("CENTER")
        f:Hide()
        f.tex = f:CreateTexture(nil, "OVERLAY")
        f.tex:SetAllPoints()
        f:SetScript("OnUpdate", Step)
        glows[btn] = f
    end
    if on and not f:IsShown() then
        f.t, f.sheet, f.w, f.h = 0, nil, btn:GetWidth(), btn:GetHeight()
        Step(f, 0)
        f:Show()
    elseif not on and f then
        f:Hide()
    end
end

local function Paint(btn)
    local name = next(lit) and btn:IsVisible() and SpellOf(btn)
    Glow(btn, name and lit[name] or false)
end

if next(byBuff) or reactive[1] then
    local acc, wasLit = 0, false
    CreateFrame("Frame"):SetScript("OnUpdate", function(_, el)
        acc = acc + el
        if acc < 0.1 then return end
        acc = 0
        if ns.db and ns.db.settings.procGlow then Collect() else wipe(lit) end
        local any = next(lit) ~= nil
        if any or wasLit then AB:ForEachButton(Paint) end   -- (one last pass puts them out)
        wasLit = any
    end)
end
