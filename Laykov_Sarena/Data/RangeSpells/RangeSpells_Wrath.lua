-- Icons that exist in 3.3.5a (texture path -> label)
sArenaMixin.rangeTextures = {}
sArenaMixin.rangeTexturesSorting = {
    "Interface\\RaidFrame\\ReadyCheck-Ready",
    "Interface\\RaidFrame\\ReadyCheck-NotReady",
    "Interface\\RaidFrame\\ReadyCheck-Waiting",
    "Interface\\Buttons\\UI-CheckBox-Check",
    "Interface\\Buttons\\UI-GroupLoot-Pass-Up",
    "Interface\\TargetingFrame\\UI-RaidTargetingIcon_4",
    "Interface\\TargetingFrame\\UI-RaidTargetingIcon_7",
    "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8",
    "Interface\\Common\\UI-Searchbox-Icon",
    "Interface\\DialogFrame\\DialogAlertIcon",
    "Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew",
    "Interface\\FriendsFrame\\StatusIcon-DnD",
}
for i, path in ipairs(sArenaMixin.rangeTexturesSorting) do
    sArenaMixin.rangeTextures[path] = "|T" .. path .. ":16|t Icon " .. i
end
sArenaMixin.rangeTextures[""] = "None"
sArenaMixin.rangeTextures["custom"] = "Custom"
table.insert(sArenaMixin.rangeTexturesSorting, "")
table.insert(sArenaMixin.rangeTexturesSorting, "custom")

sArenaMixin.defaultRangeSpellsPerSpec = {
    -- Warrior
    [71]   = 57755,     -- Arms: Heroic Throw
    [72]   = 57755,     -- Fury: Heroic Throw
    [73]   = 57755,     -- Protection: Heroic Throw
    -- Paladin
    [65]   = 853,     -- Holy: Hammer of Justice
    [66]   = 853,     -- Protection: Hammer of Justice
    [70]   = 20066,     -- Retribution: Repentance
    -- Hunter
    [253]  = 5116,     -- Beast Mastery: Concussive Shot
    [254]  = 19503,    -- Marksmanship: Scatter Shot
    [255]  = 5116,     -- Survival: Concussive Shot
    -- Rogue
    [259]  = 2094,     -- Assassination: Blind
    [260]  = 2094,     -- Combat: Blind
    [261]  = 36554,     -- Subtlety: Shadowstep
    -- Priest
    [256]  = 605,       -- Discipline: Mind Control
    [257]  = 605,       -- Holy: Mind Control
    [258]  = 605,       -- Shadow: Mind Control
    -- Death Knight
    [250]  = 49576,     -- Blood: Death Grip
    [251]  = 49576,     -- Frost: Death Grip
    [252]  = 49576,     -- Unholy: Death Grip
    -- Shaman
    [262]  = 51514,     -- Elemental: Hex
    [263]  = 51514,     -- Enhancement: Hex
    [264]  = 51514,     -- Restoration: Hex
    -- Mage
    [62]   = 118,       -- Arcane: Polymorph
    [63]   = 118,       -- Fire: Polymorph
    [64]   = 118,       -- Frost: Polymorph
    -- Warlock
    [265]  = 5782,      -- Affliction: Fear
    [266]  = 5782,      -- Demonology: Fear
    [267]  = 5782,      -- Destruction: Fear
    -- Druid
    [102]  = 33786,     -- Balance: Cyclone
    [103]  = 33786,     -- Feral: Cyclone
    [105]  = 33786,     -- Restoration: Cyclone
}
