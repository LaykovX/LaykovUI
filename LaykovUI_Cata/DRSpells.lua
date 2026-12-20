local ADDON, ns = ...

-- Spells that share a diminishing-returns category in WotLK 3.3.5 (taken from the DRTracker / DRData list of the 3.3.5 client).
-- ns.DRSPELLS[category] = { spellIDs }; the order of ns.DRORDER is the order of the icons in a row.

ns.DRSPELLS = {
  ctrlstun = {
    -- Intercept
    20253,
    -- Kidney Shot
    8643,
    408,
    -- Hammer of Justice
    10308,
    5589,
    5588,
    853,
    -- Deep Freeze
    44572,
    -- Shadowfury
    47847,
    47846,
    30414,
    30413,
    30283,
    -- Concussion Blow
    12809,
    -- Shockwave
    46968,
    -- Bash
    8983,
    6798,
    5211,
    -- Maim
    49802,
    22570,
    -- Gnaw (Pet)
    47481,
    -- War Stomp (Racial)
    20549,
    -- Holy Wrath
    48817,
    48816,
    27139,
    10318,
    2812,
    -- Bash (Pet)
    58861,
    -- Ravage (Pet)
    53562,
    53561,
    53560,
    53559,
    53558,
    50518,
    -- Sonic Blast (Pet)
    53568,
    53567,
    53566,
    53565,
    53564,
    50519,
    -- Demon Charge
    60995,
    -- Intercept (Pet)
    47995,
    30197,
    30195,
    30153,
    -- Inferno
    22703,
  },
  disorient = {
    -- Sap
    51724,
    11297,
    2070,
    6770,
    -- Gouge
    1776,
    -- Polymorph
    12826,
    28271,
    28272,
    61025,
    61305,
    61721,
    61780,
    12825,
    12824,
    118,
    -- Repentance
    20066,
    -- Hungering Cold
    49203,
    -- Freezing Trap
    14309,
    14308,
    3355,
    -- Freezing Arrow
    60210,
    -- Wyvern Sting
    49012,
    49011,
    27068,
    24133,
    24132,
    19386,
    -- Hex
    51514,
    -- Dragon's Breath
    42950,
    42949,
    33043,
    33042,
    33041,
    31661,
    -- Shackle Undead
    10955,
    9485,
    9484,
  },
  fear = {
    -- Blind
    2094,
    -- Fear
    6215,
    6213,
    5782,
    -- Howl of Terror
    17928,
    5484,
    -- Intimidating Shout
    20511,
    -- Psychic Scream
    10890,
    10888,
    8124,
    8122,
    -- Seduction (Pet)
    6358,
    -- Scare Beast
    14327,
    14326,
    1513,
    -- Turn Evil
    10326,
  },
  horror = {
    -- Psychic Horror
    64044,
    -- Death Coil
    47860,
    47859,
    27223,
    17926,
    17925,
    6789,
  },
  silence = {
    -- Strangulate
    47476,
    -- Silencing Shot
    34490,
    -- Improved Counterspell
    55021,
    18469,
    -- Silence
    15487,
    -- Garrote
    1330,
    -- Spell Lock
    24259,
    -- Gag Order
    18498,
    -- Arcane Torrent (Racial)
    25046,
    28730,
    50613,
    -- Unstable Affliction
    31117,
    -- Shield of the Templar
    63529,
    -- Improved Kick
    18425,
  },
  cyclone = {
    -- Cyclone
    33786,
  },
  ctrlroot = {
    -- Freeze (Pet)
    33395,
    -- Frost Nova
    42917,
    27088,
    10230,
    6131,
    865,
    122,
    -- Entangling Roots
    53308,
    26989,
    9853,
    9852,
    5196,
    5195,
    1062,
    339,
    -- Nature's Grasp
    53313,
    27010,
    19970,
    19971,
    19972,
    19973,
    19974,
    19975,
    -- Pin (Pet)
    53548,
    53547,
    53546,
    53545,
    53544,
    50245,
    -- Web (Pet)
    4167,
    -- Venom Web Spray (Pet)
    55509,
    55508,
    55507,
    55506,
    55505,
    54706,
  },
  sleep = {
    -- Hibernate
    18658,
    18657,
    2637,
  },
  openstun = {
    -- Cheap Shot
    1833,
    -- Pounce
    49803,
    27006,
    9827,
    9823,
    9005,
  },
  disarm = {
    -- Dismantle
    51722,
    -- Psychic Horror
    64058,
    -- Disarm
    676,
    -- Chimera Shot - Scorpid
    53359,
    -- Snatch (Pet)
    53543,
    53542,
    53540,
    53538,
    53537,
    50541,
  },
  entrapment = {
    -- Entrapment
    64804,
    64803,
    19185,
  },
  scatter = {
    -- Scatter Shot
    19503,
  },
  mc = {
    -- Mind Control
    605,
  },
  banish = {
    -- Banish
    18647,
    710,
  },
  intimidation = {
    -- Intimidation
    24394,
  },
}

ns.DRORDER = { "ctrlstun", "disorient", "fear", "horror", "silence", "cyclone", "ctrlroot", "sleep", "openstun", "disarm", "entrapment", "scatter", "mc", "banish", "intimidation" }
