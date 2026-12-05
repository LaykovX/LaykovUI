-- AuraOverrides_335.lua
-- Ajustes de prioridad de auras solo para 3.3.5a (se cargan despues de AuraList_Wrath.lua).
--
-- Orden de lo que se muestra en el icono de clase (mayor prioridad gana; a igual prioridad gana el que mas dura):
--   9    CC duro (stun, fear, polymorph, horror, hibernate, trampas, etc.)
--   7    Inmunidades (Ice Block, Divine Shield, Deterrence, Cloak of Shadows, Dispersion, Hand of Protection...)
--   6.9  Spell Reflection / Grounding Totem
--   6    Silencios / desarmes   (CC blando)
--   5.5  Bursts ofensivos (Icy Veins, Bloodlust, Heroism, Berserk, Death Wish, Recklessness, Bladestorm...)
--   5-4  Raices
--   <=3  Defensivos y resto
--
-- Referencia: prioridades de Gladdy (CC 40 > raices/inmunidades 30 > defensivos 25 > silencios y bursts 20).

if not sArenaMixin.is335 then return end

local list = sArenaMixin.auraList
if not list then return end

-- Demoralizing Roar (reduccion de AP del druida feral) estaba como CC ("Disorienting Roar" es de MoP)
list[99] = nil

-- Cambia la prioridad conservando la categoria que ya tuviera la entrada
local function SetPriority(priority, ids)
    for i = 1, #ids do
        local id = ids[i]
        local entry = list[id]
        if type(entry) == "table" then
            list[id] = { priority, entry[2] }
        elseif entry ~= nil then
            list[id] = { priority }
        end
    end
end

-- Spell Reflection / Grounding Totem: debajo de las inmunidades (antes estaban por encima de todo, con 10)
SetPriority(6.9, {
    23920,  -- Spell Reflection
    8178,   -- Grounding Totem Effect
})

-- Bursts ofensivos: justo debajo de silencios y por encima de raices y defensivos
SetPriority(5.5, {
    12472,  -- Icy Veins
    2825,   -- Bloodlust
    32182,  -- Heroism
    50334,  -- Berserk
    12292,  -- Death Wish
    1719,   -- Recklessness
    46924,  -- Bladestorm
    51713,  -- Shadow Dance
    13750,  -- Adrenaline Rush
    12042,  -- Arcane Power
    31884,  -- Avenging Wrath
    10060,  -- Power Infusion
    3045,   -- Rapid Fire
    14177,  -- Cold Blood
    47241,  -- Metamorphosis
    19574,  -- Bestial Wrath
    34692,  -- The Beast Within
    34471,  -- The Beast Within (efecto)
    16166,  -- Elemental Mastery
})

-- Auras que faltaban (detectadas comparando con BigDebuffs): se anaden con su prioridad ya en el esquema de arriba
local function AddAura(id, priority, category)
    if list[id] == nil then
        list[id] = category and { priority, category } or { priority }
    end
end

-- CC / control
AddAura(12798, 9,   "cc")   -- Revenge Stun (Warrior, Improved Revenge)
AddAura(64346, 6,   "cc")   -- Fiery Payback (Mage, desarme)
AddAura(12494, 4)           -- Frostbite (raiz)

-- Bursts ofensivos
AddAura(13877, 5.5)         -- Blade Flurry
AddAura(49028, 5.5)         -- Dancing Rune Weapon
AddAura(20572, 5.5)         -- Blood Fury (AP)
AddAura(33697, 5.5)         -- Blood Fury (AP + SP)
AddAura(33702, 5.5)         -- Blood Fury (SP)
AddAura(20600, 5.5)         -- Perception

-- Ofensivos adicionales (buffs de burst de Gladdy/Wrath): se muestran sobre defensivos y raices.
-- Solo se sube la prioridad si estaba por debajo de 5.5 (no se baja un CC/inmunidad).
local function Offensive(ids)
    for i = 1, #ids do
        local id = ids[i]
        local entry = list[id]
        if entry == nil then
            list[id] = { 5.5 }
        elseif type(entry) == "table" then
            if (entry[1] or 0) < 5.5 then list[id] = { 5.5, entry[2] } end
        end
    end
end
Offensive({
    26297,  -- Berserking (Troll)
    51690,  -- Killing Spree
    51662,  -- Hunger for Blood
    12328,  -- Sweeping Strikes
    20230,  -- Retaliation
    11129,  -- Combustion
    12043,  -- Presence of Mind
    47193,  -- Demonic Empowerment
    50213,  -- Tiger's Fury
    17116,  -- Nature's Swiftness (Druid)
    16188,  -- Nature's Swiftness (Shaman)
    30823,  -- Shamanistic Rage
    51271,  -- Unbreakable Armor
    49016,  -- Hysteria
    47568,  -- Empower Rune Weapon
    63560,  -- Ghoul Frenzy / Dark Transformation
    31842,  -- Divine Illumination
    54428,  -- Divine Plea
    14751,  -- Inner Focus
    54758,  -- Hyperspeed Acceleration / engineering burst
})
