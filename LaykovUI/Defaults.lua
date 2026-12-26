-- Generated: what the addon ships. defaultLayout is the "Default" layout (it is never edited by hand: the changes made to it
-- are saved as another layout); layouts are the extra ones, each added once to an account (a layout with the same name is kept).
local ADDON, ns = ...

ns.shipped = {
    defaultVersion = "0c7707da386b-2",   -- changes with the Default layout: every account gets the new one
    defaultLayout = {
        ["bagsColsReset"] = true,
        ["buffsCorner"] = true,
        ["buffsHolder"] = true,
        ["dispelBarMig"] = true,
        ["frames"] = {
            ["bags"] = {
                ["x"] = 1707.5,
                ["y"] = 78.5,
            },
            ["buffs"] = {
                ["x"] = 1460.5,
                ["y"] = 967,
            },
            ["castbar"] = {
                ["x"] = 757.5,
                ["y"] = 392,
            },
            ["chat"] = {
                ["fadeAlpha"] = 0,
                ["fadeCombat"] = false,
                ["fadeDelay"] = 5,
                ["fadeMouse"] = false,
                ["x"] = 38,
                ["y"] = 194,
            },
            ["drparty1"] = {
                ["x"] = 150,
                ["y"] = 771.5,
            },
            ["drparty2"] = {
                ["x"] = 156.5,
                ["y"] = 702,
            },
            ["durability"] = {
                ["x"] = 1560.5,
                ["y"] = 732,
            },
            ["extra10"] = {
                ["x"] = 631,
                ["y"] = 903.5,
            },
            ["extra11"] = {
                ["x"] = 631,
                ["y"] = 944.5,
            },
            ["extra12"] = {
                ["x"] = 631,
                ["y"] = 980.5,
            },
            ["extra2"] = {
                ["x"] = 631,
                ["y"] = 791.5,
            },
            ["extra7"] = {
                ["x"] = 631,
                ["y"] = 828.5,
            },
            ["extra8"] = {
                ["x"] = 631,
                ["y"] = 867.5,
            },
            ["extra9"] = {
                ["x"] = 631,
                ["y"] = 751.5,
            },
            ["focuscast"] = {
                ["x"] = 250,
                ["y"] = 644.5,
            },
            ["fps"] = {
                ["scale"] = 1,
                ["x"] = 1566.5,
                ["y"] = 97.5,
            },
            ["loot"] = {
                ["x"] = 1141,
                ["y"] = 569.5,
            },
            ["mainbar"] = {
                ["x"] = 619,
                ["y"] = 68,
            },
            ["mbfframe"] = {
                ["x"] = 1554.5,
                ["y"] = 791.5,
            },
            ["micro"] = {
                ["x"] = 1492.5,
                ["y"] = 60,
            },
            ["minimap"] = {
                ["locked"] = true,
                ["x"] = 1551,
                ["y"] = 984.5,
            },
            ["mirror"] = {
                ["x"] = 779.5,
                ["y"] = 896.5,
            },
            ["multibl"] = {
                ["x"] = 626,
                ["y"] = 98,
            },
            ["multibr"] = {
                ["x"] = 625,
                ["y"] = 138.5,
            },
            ["multir"] = {
                ["locked"] = true,
            },
            ["party"] = {
                ["hidden"] = true,
                ["locked"] = true,
                ["x"] = 9,
                ["y"] = 492.5,
            },
            ["partyframes"] = {
                ["x"] = 31,
                ["y"] = 849.5,
            },
            ["petbar"] = {
                ["scale"] = 0.7,
                ["x"] = 841,
                ["y"] = 170,
            },
            ["raidframes"] = {
                ["hidden"] = false,
                ["x"] = 1141,
                ["y"] = 393,
            },
            ["stance"] = {
                ["x"] = 616.5,
                ["y"] = 172,
            },
            ["targetcast"] = {
                ["x"] = 250,
                ["y"] = 876.5,
            },
            ["tooltip"] = {
                ["locked"] = true,
            },
            ["totem"] = {
                ["x"] = 625,
                ["y"] = 179,
            },
            ["tracker"] = {
                ["locked"] = true,
                ["x"] = 1394,
                ["y"] = 597.5,
            },
            ["vehicle"] = {
                ["x"] = 1622.5,
                ["y"] = 733.5,
            },
            ["vehicleleave"] = {
                ["x"] = 591,
                ["y"] = 175,
            },
            ["xpbar"] = {
                ["scale"] = 1,
                ["x"] = 626,
                ["y"] = 16,
            },
        },
        ["opts"] = {
            ["castbar"] = {
                ["quartz"] = true,
            },
            ["chat"] = {
                ["width"] = 420,
            },
            ["fps"] = {
                ["display"] = "BOTH",
                ["fontSize"] = 14,
            },
            ["mainbar"] = {
                ["hideArt"] = true,
                ["hideGryphons"] = true,
                ["hideRightArt"] = true,
                ["paging"] = false,
            },
            ["tracker"] = {
                ["height"] = 500,
                ["width"] = 270,
            },
            ["xpbar"] = {
                ["height"] = 14,
                ["width"] = 500,
            },
        },
        ["pagingMigrated"] = true,
        ["party"] = {
            ["aggro"] = true,
            ["aggroColor"] = {
                ["b"] = 0.1,
                ["g"] = 0.15,
                ["r"] = 1,
            },
            ["aggroStyle"] = "BAR",
            ["areas"] = {
                ["BC"] = {
                    ["grow"] = "CENTER",
                    ["max"] = 4,
                    ["on"] = true,
                    ["size"] = 14,
                    ["spells"] = {},
                },
                ["BL"] = {
                    ["grow"] = "RIGHT",
                    ["max"] = 3,
                    ["on"] = true,
                    ["size"] = 14,
                    ["spells"] = {
                        [1] = {
                            ["all"] = true,
                            ["id"] = 16237,
                        },
                        [2] = {
                            ["all"] = true,
                            ["id"] = 15359,
                        },
                        [3] = {
                            ["all"] = true,
                            ["id"] = 25771,
                        },
                    },
                },
                ["BR"] = {
                    ["grow"] = "LEFT",
                    ["max"] = 6,
                    ["on"] = true,
                    ["size"] = 14,
                    ["spells"] = {
                        [1] = {
                            ["id"] = 48068,
                            ["own"] = true,
                        },
                        [2] = {
                            ["id"] = 61301,
                            ["own"] = true,
                        },
                        [3] = {
                            ["id"] = 48441,
                            ["own"] = true,
                        },
                        [4] = {
                            ["all"] = true,
                            ["id"] = 53601,
                        },
                        [5] = {
                            ["id"] = 66922,
                            ["own"] = true,
                        },
                        [6] = {
                            ["id"] = 56161,
                            ["own"] = true,
                        },
                        [7] = {
                            ["id"] = 48443,
                            ["own"] = true,
                        },
                    },
                },
                ["C"] = {
                    ["grow"] = "CENTER",
                    ["max"] = 4,
                    ["on"] = true,
                    ["size"] = 14,
                    ["spells"] = {
                        [1] = {
                            ["all"] = true,
                            ["id"] = 70337,
                        },
                        [2] = {
                            ["all"] = true,
                            ["id"] = 69409,
                        },
                        [3] = {
                            ["all"] = true,
                            ["id"] = 70126,
                        },
                        [4] = {
                            ["all"] = true,
                            ["id"] = 70541,
                        },
                        [5] = {
                            ["all"] = true,
                            ["id"] = 69065,
                        },
                        [6] = {
                            ["all"] = true,
                            ["id"] = 71289,
                        },
                        [7] = {
                            ["all"] = true,
                            ["id"] = 66013,
                        },
                        [8] = {
                            ["all"] = true,
                            ["id"] = 68980,
                        },
                        [9] = {
                            ["all"] = true,
                            ["id"] = 70157,
                        },
                        [10] = {
                            ["all"] = true,
                            ["id"] = 37727,
                        },
                        [11] = {
                            ["all"] = true,
                            ["id"] = 65950,
                        },
                        [12] = {
                            ["all"] = true,
                            ["id"] = 66237,
                        },
                        [13] = {
                            ["all"] = true,
                            ["id"] = 66197,
                        },
                        [14] = {
                            ["all"] = true,
                            ["id"] = 67574,
                        },
                        [15] = {
                            ["all"] = true,
                            ["id"] = 66823,
                        },
                        [16] = {
                            ["all"] = true,
                            ["id"] = 66406,
                        },
                        [17] = {
                            ["all"] = true,
                            ["id"] = 74562,
                        },
                        [18] = {
                            ["all"] = true,
                            ["id"] = 74567,
                        },
                        [19] = {
                            ["all"] = true,
                            ["id"] = 74792,
                        },
                        [20] = {
                            ["all"] = true,
                            ["id"] = 74795,
                        },
                        [21] = {
                            ["all"] = true,
                            ["id"] = 70215,
                        },
                        [22] = {
                            ["all"] = true,
                            ["id"] = 70911,
                        },
                    },
                },
                ["CL"] = {
                    ["grow"] = "RIGHT",
                    ["max"] = 6,
                    ["on"] = true,
                    ["size"] = 14,
                    ["spells"] = {
                        [1] = {
                            ["all"] = true,
                            ["id"] = 33206,
                        },
                        [2] = {
                            ["all"] = true,
                            ["id"] = 20236,
                        },
                        [3] = {
                            ["all"] = true,
                            ["id"] = 70940,
                        },
                        [4] = {
                            ["all"] = true,
                            ["id"] = 10060,
                        },
                        [5] = {
                            ["all"] = true,
                            ["id"] = 10278,
                        },
                        [6] = {
                            ["all"] = true,
                            ["id"] = 29166,
                        },
                        [7] = {
                            ["all"] = true,
                            ["id"] = 75494,
                        },
                        [8] = {
                            ["all"] = true,
                            ["id"] = 1038,
                        },
                        [9] = {
                            ["all"] = true,
                            ["id"] = 26470,
                        },
                        [10] = {
                            ["all"] = true,
                            ["id"] = 47883,
                        },
                        [11] = {
                            ["all"] = true,
                            ["id"] = 1044,
                        },
                        [12] = {
                            ["all"] = true,
                            ["id"] = 6940,
                        },
                        [13] = {
                            ["all"] = true,
                            ["id"] = 47788,
                        },
                        [14] = {
                            ["all"] = true,
                            ["id"] = 49016,
                        },
                        [15] = {
                            ["all"] = true,
                            ["id"] = 50720,
                        },
                        [16] = {
                            ["all"] = true,
                            ["id"] = 57933,
                        },
                    },
                },
                ["CR"] = {
                    ["grow"] = "LEFT",
                    ["max"] = 4,
                    ["on"] = true,
                    ["size"] = 14,
                    ["spells"] = {},
                },
                ["TC"] = {
                    ["grow"] = "CENTER",
                    ["max"] = 3,
                    ["on"] = true,
                    ["size"] = 14,
                    ["spells"] = {
                        [1] = {
                            ["all"] = true,
                            ["debuff"] = true,
                            ["id"] = 6788,
                        },
                    },
                },
                ["TL"] = {
                    ["grow"] = "RIGHT",
                    ["max"] = 4,
                    ["on"] = true,
                    ["size"] = 14,
                    ["spells"] = {
                        [1] = {
                            ["all"] = true,
                            ["id"] = 69762,
                        },
                        [2] = {
                            ["all"] = true,
                            ["id"] = 71340,
                        },
                        [3] = {
                            ["all"] = true,
                            ["id"] = 72151,
                        },
                        [4] = {
                            ["all"] = true,
                            ["id"] = 69766,
                        },
                        [5] = {
                            ["all"] = true,
                            ["id"] = 65686,
                        },
                        [6] = {
                            ["all"] = true,
                            ["id"] = 65684,
                        },
                        [7] = {
                            ["all"] = true,
                            ["id"] = 72549,
                        },
                    },
                },
                ["TR"] = {
                    ["grow"] = "LEFT",
                    ["max"] = 6,
                    ["on"] = true,
                    ["size"] = 14,
                    ["spells"] = {
                        [1] = {
                            ["id"] = 48066,
                            ["own"] = true,
                        },
                        [2] = {
                            ["all"] = true,
                            ["id"] = 49284,
                        },
                        [3] = {
                            ["id"] = 48111,
                            ["own"] = true,
                        },
                        [4] = {
                            ["id"] = 53251,
                            ["own"] = true,
                        },
                        [5] = {
                            ["all"] = true,
                            ["id"] = 53563,
                        },
                        [6] = {
                            ["id"] = 48451,
                            ["own"] = true,
                        },
                    },
                },
            },
            ["auraColors"] = {
                [1] = {
                    ["all"] = false,
                    ["b"] = 0.3254901961,
                    ["g"] = 0.462745098,
                    ["id"] = 48066,
                    ["own"] = true,
                    ["r"] = 0.05882352941,
                },
                [2] = {
                    ["all"] = false,
                    ["b"] = 0.9,
                    ["g"] = 0.3,
                    ["id"] = 48441,
                    ["own"] = true,
                    ["r"] = 0.9,
                },
            },
            ["bgAlpha"] = 1,
            ["bgClassColor"] = false,
            ["bossCustom"] = "",
            ["bossDebuffs"] = false,
            ["bossOff"] = true,
            ["bossSize"] = 22,
            ["castAlpha"] = 0.5,
            ["castColor"] = {
                ["b"] = 1,
                ["g"] = 0.85,
                ["r"] = 0.6,
            },
            ["castHighlight"] = false,
            ["classColor"] = true,
            ["debuffColorBar"] = true,
            ["debuffPos"] = "CENTER",
            ["debuffSize"] = 18,
            ["dispelHighlight"] = true,
            ["dyn"] = "26470, 75494, 47883, 1044, 1038, 20236, 70940, 10278, 6940, 29166, 47788, 10060, 33206, 49016, 50720, 57933",
            ["dynMax"] = 6,
            ["dynPerRow"] = 3,
            ["dynSize"] = 14,
            ["enable"] = true,
            ["filter"] = true,
            ["flat"] = true,
            ["groupSpacing"] = 0,
            ["growth"] = "DOWN",
            ["healAlpha"] = 0.5,
            ["healHots"] = true,
            ["healMineColor"] = {
                ["b"] = 0.5,
                ["g"] = 1,
                ["r"] = 0.2,
            },
            ["healOtherColor"] = {
                ["b"] = 1,
                ["g"] = 0.8,
                ["r"] = 0.3,
            },
            ["healOthers"] = true,
            ["healPrediction"] = true,
            ["healWindow"] = 4,
            ["healthColorMode"] = "CLASS",
            ["healthGradient"] = false,
            ["healthText"] = "NONE",
            ["healthTextSize"] = 10,
            ["height"] = 76,
            ["hideBlizzard"] = false,
            ["iconSize"] = 12,
            ["indicatorSize"] = 6,
            ["maxDebuffs"] = 3,
            ["maxGroups"] = 1,
            ["nameClassColor"] = true,
            ["nameLength"] = 8,
            ["nameSize"] = 11,
            ["onlyDispellable"] = true,
            ["outOfRangeAlpha"] = 0.45,
            ["powerHeight"] = 3,
            ["rangeFade"] = true,
            ["shieldColor"] = {
                ["b"] = 0.3254901961,
                ["g"] = 0.462745098,
                ["r"] = 0.05882352941,
            },
            ["shieldColorBar"] = true,
            ["showDebuffs"] = false,
            ["showDispelText"] = true,
            ["showIndicators"] = true,
            ["showLeader"] = false,
            ["showPower"] = true,
            ["showRaidIcon"] = false,
            ["showReady"] = true,
            ["showRole"] = true,
            ["singleColor"] = {
                ["b"] = 0.1843137255,
                ["g"] = 0.1843137255,
                ["r"] = 0.1843137255,
            },
            ["slotCooldown"] = true,
            ["slotSize"] = 14,
            ["slots"] = {
                ["BL1"] = "16237, *15359",
                ["BL2"] = "",
                ["BR1"] = "48068, 61301, 48441, *53601",
                ["BR2"] = "66922, 56161, 48443",
                ["TC"] = "!*6788",
                ["TL1"] = "",
                ["TL2"] = "",
                ["TR1"] = "*49284, 48111, 53251, 53563",
                ["TR2"] = "48451",
            },
            ["spacing"] = 0,
            ["targetHighlight"] = true,
            ["threatHighlight"] = true,
            ["threatStyle"] = "BORDER",
            ["where"] = {
                ["arena"] = false,
                ["battleground"] = false,
                ["none"] = true,
                ["party"] = true,
                ["raid10"] = true,
                ["raid20"] = true,
                ["raid25"] = true,
                ["raid40"] = true,
            },
            ["width"] = 119,
        },
        ["qol"] = {
            ["classColor"] = false,
            ["classPortrait"] = false,
            ["eliteFrame"] = 1,
            ["healthFmt"] = 1,
            ["nameBgHidden"] = false,
            ["nameColor"] = false,
            ["powerFmt"] = 1,
            ["shortNum"] = true,
            ["textSize"] = 11,
        },
        ["qolMigrated"] = true,
        ["raid"] = {
            ["aggro"] = true,
            ["aggroColor"] = {
                ["b"] = 0.1,
                ["g"] = 0.15,
                ["r"] = 1,
            },
            ["aggroStyle"] = "BAR",
            ["areas"] = {
                ["BC"] = {
                    ["grow"] = "CENTER",
                    ["max"] = 4,
                    ["on"] = true,
                    ["size"] = 14,
                    ["spells"] = {},
                },
                ["BL"] = {
                    ["grow"] = "RIGHT",
                    ["max"] = 3,
                    ["on"] = true,
                    ["size"] = 14,
                    ["spells"] = {
                        [1] = {
                            ["all"] = true,
                            ["id"] = 16237,
                        },
                        [2] = {
                            ["all"] = true,
                            ["id"] = 15359,
                        },
                        [3] = {
                            ["all"] = true,
                            ["id"] = 25771,
                        },
                    },
                },
                ["BR"] = {
                    ["grow"] = "LEFT",
                    ["max"] = 6,
                    ["on"] = true,
                    ["size"] = 14,
                    ["spells"] = {
                        [1] = {
                            ["id"] = 48068,
                            ["own"] = true,
                        },
                        [2] = {
                            ["id"] = 61301,
                            ["own"] = true,
                        },
                        [3] = {
                            ["id"] = 48441,
                            ["own"] = true,
                        },
                        [4] = {
                            ["all"] = true,
                            ["id"] = 53601,
                        },
                        [5] = {
                            ["id"] = 66922,
                            ["own"] = true,
                        },
                        [6] = {
                            ["id"] = 56161,
                            ["own"] = true,
                        },
                        [7] = {
                            ["id"] = 48443,
                            ["own"] = true,
                        },
                    },
                },
                ["C"] = {
                    ["grow"] = "CENTER",
                    ["max"] = 4,
                    ["on"] = true,
                    ["size"] = 14,
                    ["spells"] = {
                        [1] = {
                            ["all"] = true,
                            ["id"] = 70337,
                        },
                        [2] = {
                            ["all"] = true,
                            ["id"] = 69409,
                        },
                        [3] = {
                            ["all"] = true,
                            ["id"] = 70126,
                        },
                        [4] = {
                            ["all"] = true,
                            ["id"] = 70541,
                        },
                        [5] = {
                            ["all"] = true,
                            ["id"] = 69065,
                        },
                        [6] = {
                            ["all"] = true,
                            ["id"] = 71289,
                        },
                        [7] = {
                            ["all"] = true,
                            ["id"] = 66013,
                        },
                        [8] = {
                            ["all"] = true,
                            ["id"] = 68980,
                        },
                        [9] = {
                            ["all"] = true,
                            ["id"] = 70157,
                        },
                        [10] = {
                            ["all"] = true,
                            ["id"] = 37727,
                        },
                        [11] = {
                            ["all"] = true,
                            ["id"] = 65950,
                        },
                        [12] = {
                            ["all"] = true,
                            ["id"] = 66237,
                        },
                        [13] = {
                            ["all"] = true,
                            ["id"] = 66197,
                        },
                        [14] = {
                            ["all"] = true,
                            ["id"] = 67574,
                        },
                        [15] = {
                            ["all"] = true,
                            ["id"] = 66823,
                        },
                        [16] = {
                            ["all"] = true,
                            ["id"] = 66406,
                        },
                        [17] = {
                            ["all"] = true,
                            ["id"] = 74562,
                        },
                        [18] = {
                            ["all"] = true,
                            ["id"] = 74567,
                        },
                        [19] = {
                            ["all"] = true,
                            ["id"] = 74792,
                        },
                        [20] = {
                            ["all"] = true,
                            ["id"] = 74795,
                        },
                        [21] = {
                            ["all"] = true,
                            ["id"] = 70215,
                        },
                        [22] = {
                            ["all"] = true,
                            ["id"] = 70911,
                        },
                    },
                },
                ["CL"] = {
                    ["grow"] = "RIGHT",
                    ["max"] = 6,
                    ["on"] = true,
                    ["size"] = 14,
                    ["spells"] = {
                        [1] = {
                            ["all"] = true,
                            ["id"] = 33206,
                        },
                        [2] = {
                            ["all"] = true,
                            ["id"] = 20236,
                        },
                        [3] = {
                            ["all"] = true,
                            ["id"] = 70940,
                        },
                        [4] = {
                            ["all"] = true,
                            ["id"] = 10060,
                        },
                        [5] = {
                            ["all"] = true,
                            ["id"] = 10278,
                        },
                        [6] = {
                            ["all"] = true,
                            ["id"] = 29166,
                        },
                        [7] = {
                            ["all"] = true,
                            ["id"] = 75494,
                        },
                        [8] = {
                            ["all"] = true,
                            ["id"] = 1038,
                        },
                        [9] = {
                            ["all"] = true,
                            ["id"] = 26470,
                        },
                        [10] = {
                            ["all"] = true,
                            ["id"] = 47883,
                        },
                        [11] = {
                            ["all"] = true,
                            ["id"] = 1044,
                        },
                        [12] = {
                            ["all"] = true,
                            ["id"] = 6940,
                        },
                        [13] = {
                            ["all"] = true,
                            ["id"] = 47788,
                        },
                        [14] = {
                            ["all"] = true,
                            ["id"] = 49016,
                        },
                        [15] = {
                            ["all"] = true,
                            ["id"] = 50720,
                        },
                    },
                },
                ["CR"] = {
                    ["grow"] = "LEFT",
                    ["max"] = 4,
                    ["on"] = true,
                    ["size"] = 14,
                    ["spells"] = {},
                },
                ["TC"] = {
                    ["grow"] = "CENTER",
                    ["max"] = 3,
                    ["on"] = true,
                    ["size"] = 14,
                    ["spells"] = {
                        [1] = {
                            ["all"] = true,
                            ["debuff"] = true,
                            ["id"] = 6788,
                        },
                        [2] = {
                            ["all"] = true,
                            ["id"] = 34477,
                        },
                        [3] = {
                            ["all"] = true,
                            ["id"] = 57933,
                        },
                    },
                },
                ["TL"] = {
                    ["grow"] = "RIGHT",
                    ["max"] = 4,
                    ["on"] = true,
                    ["size"] = 14,
                    ["spells"] = {
                        [1] = {
                            ["all"] = true,
                            ["id"] = 69762,
                        },
                        [2] = {
                            ["all"] = true,
                            ["id"] = 71340,
                        },
                        [3] = {
                            ["all"] = true,
                            ["id"] = 72151,
                        },
                        [4] = {
                            ["all"] = true,
                            ["id"] = 69766,
                        },
                        [5] = {
                            ["all"] = true,
                            ["id"] = 65686,
                        },
                        [6] = {
                            ["all"] = true,
                            ["id"] = 65684,
                        },
                        [7] = {
                            ["all"] = true,
                            ["id"] = 72549,
                        },
                    },
                },
                ["TR"] = {
                    ["grow"] = "LEFT",
                    ["max"] = 6,
                    ["on"] = true,
                    ["size"] = 14,
                    ["spells"] = {
                        [1] = {
                            ["id"] = 48066,
                            ["own"] = true,
                        },
                        [2] = {
                            ["all"] = true,
                            ["id"] = 49284,
                        },
                        [3] = {
                            ["id"] = 48111,
                            ["own"] = true,
                        },
                        [4] = {
                            ["id"] = 53251,
                            ["own"] = true,
                        },
                        [5] = {
                            ["all"] = true,
                            ["id"] = 53563,
                        },
                        [6] = {
                            ["id"] = 48451,
                            ["own"] = true,
                        },
                    },
                },
            },
            ["auraColors"] = {
                [1] = {
                    ["all"] = false,
                    ["b"] = 0.3254901961,
                    ["g"] = 0.462745098,
                    ["id"] = 48066,
                    ["own"] = true,
                    ["r"] = 0.05882352941,
                },
                [2] = {
                    ["all"] = false,
                    ["b"] = 0.9,
                    ["g"] = 0.3,
                    ["id"] = 48441,
                    ["own"] = true,
                    ["r"] = 0.9,
                },
            },
            ["bgAlpha"] = 1,
            ["bgClassColor"] = false,
            ["bossCustom"] = "",
            ["bossDebuffs"] = false,
            ["bossOff"] = true,
            ["bossSize"] = 22,
            ["castAlpha"] = 0.5,
            ["castColor"] = {
                ["b"] = 1,
                ["g"] = 0.85,
                ["r"] = 0.6,
            },
            ["castHighlight"] = false,
            ["classColor"] = true,
            ["debuffColorBar"] = true,
            ["debuffPos"] = "CENTER",
            ["debuffSize"] = 18,
            ["dispelHighlight"] = true,
            ["dyn"] = "26470, 75494, 47883, 1044, 1038, 20236, 70940, 10278, 6940, 29166, 47788, 10060, 33206, 49016, 50720, 57933",
            ["dynMax"] = 6,
            ["dynPerRow"] = 3,
            ["dynSize"] = 14,
            ["enable"] = true,
            ["filter"] = true,
            ["flat"] = true,
            ["groupSpacing"] = 0,
            ["growth"] = "DOWN",
            ["healAlpha"] = 0.5,
            ["healHots"] = true,
            ["healMineColor"] = {
                ["b"] = 0.5,
                ["g"] = 1,
                ["r"] = 0.2,
            },
            ["healOtherColor"] = {
                ["b"] = 1,
                ["g"] = 0.8,
                ["r"] = 0.3,
            },
            ["healOthers"] = true,
            ["healPrediction"] = true,
            ["healWindow"] = 4,
            ["healthColorMode"] = "CLASS",
            ["healthGradient"] = false,
            ["healthText"] = "NONE",
            ["healthTextSize"] = 10,
            ["height"] = 50,
            ["hideBlizzard"] = true,
            ["iconSize"] = 12,
            ["indicatorSize"] = 6,
            ["maxDebuffs"] = 3,
            ["maxGroups"] = 5,
            ["nameClassColor"] = true,
            ["nameLength"] = 8,
            ["nameSize"] = 11,
            ["onlyDispellable"] = true,
            ["outOfRangeAlpha"] = 0.45,
            ["powerHeight"] = 3,
            ["rangeFade"] = true,
            ["shieldColor"] = {
                ["b"] = 0.3254901961,
                ["g"] = 0.462745098,
                ["r"] = 0.05882352941,
            },
            ["shieldColorBar"] = true,
            ["showDebuffs"] = false,
            ["showDispelText"] = true,
            ["showIndicators"] = true,
            ["showLeader"] = false,
            ["showPower"] = true,
            ["showRaidIcon"] = false,
            ["showReady"] = true,
            ["showRole"] = true,
            ["singleColor"] = {
                ["b"] = 0.1843137255,
                ["g"] = 0.1843137255,
                ["r"] = 0.1843137255,
            },
            ["slotCooldown"] = true,
            ["slotSize"] = 14,
            ["slots"] = {
                ["BL1"] = "16237, *15359",
                ["BL2"] = "",
                ["BR1"] = "48068, 61301, 48441, *53601",
                ["BR2"] = "66922, 56161, 48443",
                ["TC"] = "!*6788",
                ["TL1"] = "",
                ["TL2"] = "",
                ["TR1"] = "*49284, 48111, 53251, 53563",
                ["TR2"] = "48451",
            },
            ["spacing"] = 0,
            ["targetHighlight"] = true,
            ["threatHighlight"] = true,
            ["threatStyle"] = "BORDER",
            ["where"] = {
                ["arena"] = false,
                ["battleground"] = false,
                ["none"] = true,
                ["party"] = true,
                ["raid10"] = true,
                ["raid20"] = true,
                ["raid25"] = true,
                ["raid40"] = true,
            },
            ["width"] = 100,
        },
        ["skin"] = {
            ["bars"] = true,
            ["bgAlpha"] = 0.5,
            ["buttonSize"] = 38,
            ["hideHotkey"] = false,
            ["hideMacro"] = false,
            ["hotkeyPos"] = "TOPRIGHT",
            ["sizeVer"] = 6,
        },
    },
    layouts = {
        {
            name = "Laykov Profile",
            class = "PRIEST",
            qolSettings = {
                ["bagsHidden"] = {
                    [-2] = true,
                },
                ["bulkBuy"] = true,
                ["bulkBuyQty"] = 255,
                ["buttonFlash"] = true,
                ["cameraFactor"] = 5,
                ["castOnPress"] = true,
                ["chatClassColor"] = true,
                ["chatClassIcon"] = false,
                ["chatCopy"] = true,
                ["chatHideButtons"] = false,
                ["chatHideCombatLog"] = false,
                ["chatLinks"] = true,
                ["chatScrollButtons"] = false,
                ["clearCombatLog"] = true,
                ["compactFilter"] = true,
                ["compactFrames"] = true,
                ["compactWhere"] = {
                    ["arena"] = true,
                    ["battleground"] = true,
                    ["none"] = false,
                    ["party"] = false,
                },
                ["dispelBuff"] = true,
                ["drtEnable"] = true,
                ["drtFocus"] = false,
                ["drtParty"] = true,
                ["drtPlayer"] = true,
                ["drtSize"] = 28,
                ["drtTarget"] = false,
                ["drtText"] = true,
                ["guildBank"] = true,
                ["idTip"] = true,
                ["mailOpenAll"] = true,
                ["mbfEnabled"] = true,
                ["mbfReleased"] = {},
                ["sArenaFrames"] = true,
                ["sortButton"] = true,
                ["unifyBags"] = true,
                ["watchedCurrencies"] = {
                    ["Arena Points"] = {
                        ["count"] = 762,
                        ["extra"] = 1,
                        ["icon"] = "Interface\\Icons\\Spell_Holy_ChampionsBond",
                        ["itemID"] = 43307,
                        ["name"] = "Arena Points",
                    },
                    ["Emblem of Frost"] = {
                        ["count"] = 41,
                        ["extra"] = 0,
                        ["icon"] = "Interface\\Icons\\inv_misc_frostemblem_01",
                        ["itemID"] = 49426,
                        ["name"] = "Emblem of Frost",
                    },
                    ["Honor Points"] = {
                        ["count"] = 17880,
                        ["extra"] = 2,
                        ["icon"] = "Interface\\Icons\\Spell_Holy_ChampionsBond",
                        ["itemID"] = 43308,
                        ["name"] = "Honor Points",
                    },
                    ["Stone Keeper's Shard"] = {
                        ["count"] = 50,
                        ["extra"] = 0,
                        ["icon"] = "Interface\\Icons\\INV_Misc_Platnumdisks",
                        ["itemID"] = 43228,
                        ["name"] = "Stone Keeper's Shard",
                    },
                    ["Wintergrasp Mark of Honor"] = {
                        ["count"] = 13,
                        ["extra"] = 0,
                        ["icon"] = "Interface\\Icons\\INV_Jewelry_Ring_66",
                        ["itemID"] = 43589,
                        ["name"] = "Wintergrasp Mark of Honor",
                    },
                },
            },
            layout = {
                ["bagsColsReset"] = true,
                ["buffsCorner"] = true,
                ["buffsHolder"] = true,
                ["compactProfile"] = {
                    [1] = {
                        ["bottomOffset"] = 134.9002790267757,
                        ["bottomPoint"] = "BOTTOM",
                        ["displayAggroHighlight"] = true,
                        ["displayMainTankAndAssist"] = true,
                        ["displayNonBossDebuffs"] = true,
                        ["displayPets"] = 1,
                        ["displayPowerBar"] = 1,
                        ["frameHeight"] = 88,
                        ["frameWidth"] = 168,
                        ["healthText"] = "none",
                        ["leftOffset"] = 254.0826362679005,
                        ["leftPoint"] = "LEFT",
                        ["locked"] = true,
                        ["name"] = "Primary",
                        ["playerFirst"] = 1,
                        ["shown"] = true,
                        ["sortBy"] = "role",
                        ["topOffset"] = 330.0997295216292,
                        ["topPoint"] = "TOP",
                        ["useClassColors"] = 1,
                    },
                    ["ACTIVE_CUF_PROFILE"] = "Primary",
                    ["useCompactPartyFrames"] = "1",
                },
                ["dispelBarMig"] = true,
                ["frames"] = {
                    ["bags"] = {
                        ["hidden"] = false,
                        ["ovAlpha"] = 1,
                        ["x"] = 1707.5,
                        ["y"] = 48.5,
                    },
                    ["bagsframe"] = {
                        ["scale"] = 1,
                        ["x"] = 1212.668703284249,
                        ["y"] = 704.6522413815153,
                    },
                    ["bankframe"] = {
                        ["x"] = 257.9132495557736,
                        ["y"] = 818.8846755206714,
                    },
                    ["buffs"] = {
                        ["scale"] = 0.9,
                        ["x"] = 1441,
                        ["y"] = 903,
                    },
                    ["castbar"] = {
                        ["x"] = 783.5,
                        ["y"] = 329,
                    },
                    ["chat"] = {
                        ["scale"] = 1,
                        ["x"] = 43.5,
                        ["y"] = 199,
                    },
                    ["chatedit"] = {
                        ["locked"] = true,
                        ["x"] = 692.5,
                        ["y"] = 357,
                    },
                    ["debuffs"] = {
                        ["ax"] = 1.5,
                        ["ay"] = -146.5,
                        ["scale"] = 0.9,
                        ["x"] = 1442.5,
                        ["y"] = 756.5,
                    },
                    ["drfocus"] = {
                        ["hidden"] = true,
                        ["x"] = 3.5,
                        ["y"] = 615.5,
                    },
                    ["drparty1"] = {
                        ["scale"] = 0.85,
                        ["x"] = 429,
                        ["y"] = 554.5,
                    },
                    ["drparty2"] = {
                        ["scale"] = 0.85,
                        ["x"] = 428,
                        ["y"] = 475,
                    },
                    ["drplayer"] = {
                        ["locked"] = true,
                        ["scale"] = 1.1,
                        ["x"] = 345,
                        ["y"] = 804,
                    },
                    ["drtarget"] = {
                        ["hidden"] = true,
                        ["x"] = 4,
                        ["y"] = 643.5,
                    },
                    ["durability"] = {
                        ["locked"] = true,
                        ["x"] = 196,
                        ["y"] = 784,
                    },
                    ["extra10"] = {
                        ["hidden"] = true,
                        ["x"] = 4,
                        ["y"] = 908.5,
                    },
                    ["extra11"] = {
                        ["hidden"] = false,
                        ["scale"] = 0.86,
                        ["x"] = 1358,
                        ["y"] = 137.5,
                    },
                    ["extra12"] = {
                        ["hidden"] = false,
                        ["x"] = 1112.5,
                        ["y"] = 119,
                    },
                    ["extra13"] = {
                        ["x"] = 621,
                        ["y"] = 859,
                    },
                    ["extra2"] = {
                        ["hidden"] = true,
                        ["x"] = 4,
                        ["y"] = 984.5,
                    },
                    ["extra7"] = {
                        ["hidden"] = true,
                        ["x"] = 632,
                        ["y"] = 965.5,
                    },
                    ["extra8"] = {
                        ["hidden"] = true,
                        ["x"] = 632,
                        ["y"] = 927.5,
                    },
                    ["extra9"] = {
                        ["hidden"] = true,
                        ["x"] = 4,
                        ["y"] = 946.5,
                    },
                    ["focus"] = {
                        ["hidden"] = false,
                        ["locked"] = true,
                        ["scale"] = 1,
                        ["x"] = 513,
                        ["y"] = 492.5,
                    },
                    ["focuscast"] = {
                        ["hidden"] = false,
                        ["locked"] = true,
                        ["x"] = 513,
                        ["y"] = 389.5,
                    },
                    ["fot"] = {
                        ["alpha"] = 1,
                        ["ax"] = 129.5000525213999,
                        ["ay"] = -63.5,
                        ["hidden"] = false,
                        ["ovAlpha"] = 1,
                        ["x"] = 642.5000525213999,
                        ["y"] = 429,
                    },
                    ["fps"] = {
                        ["x"] = 1392,
                        ["y"] = 161.5,
                    },
                    ["loot"] = {
                        ["x"] = 1104,
                        ["y"] = 467.5,
                    },
                    ["mainbar"] = {
                        ["x"] = 480.5,
                        ["y"] = 50,
                    },
                    ["mbfframe"] = {
                        ["fadeAlpha"] = 0.5,
                        ["fadeMouse"] = true,
                        ["x"] = 1520.5,
                        ["y"] = 773,
                    },
                    ["micro"] = {
                        ["alpha"] = 1,
                        ["fadeAlpha"] = 1,
                        ["fadeCombat"] = false,
                        ["fadeMouse"] = false,
                        ["hidden"] = false,
                        ["scale"] = 0.9,
                        ["x"] = 1524.5,
                        ["y"] = 191.5,
                    },
                    ["minimap"] = {
                        ["locked"] = true,
                        ["x"] = 1552.5,
                        ["y"] = 976.5,
                    },
                    ["mirror"] = {
                        ["hidden"] = true,
                        ["x"] = 771,
                        ["y"] = 885,
                    },
                    ["multibl"] = {
                        ["x"] = 489,
                        ["y"] = 78,
                    },
                    ["multibr"] = {
                        ["fadeAlpha"] = 0.65,
                        ["fadeMouse"] = false,
                        ["scale"] = 1,
                        ["x"] = 992.5,
                        ["y"] = 78,
                    },
                    ["multil"] = {
                        ["locked"] = true,
                    },
                    ["multir"] = {
                        ["locked"] = true,
                        ["x"] = 1712.5,
                        ["y"] = 649,
                    },
                    ["party"] = {
                        ["hidden"] = true,
                        ["x"] = 58.5,
                        ["y"] = 445.5,
                    },
                    ["partyframes"] = {
                        ["locked"] = true,
                        ["x"] = 613,
                        ["y"] = 304,
                    },
                    ["pet"] = {
                        ["ax"] = 48.5,
                        ["ay"] = -80,
                        ["locked"] = true,
                        ["scale"] = 1.2,
                        ["x"] = 281,
                        ["y"] = 712.5,
                    },
                    ["petbar"] = {
                        ["scale"] = 0.7,
                        ["x"] = 195.5,
                        ["y"] = 707,
                    },
                    ["player"] = {
                        ["alpha"] = 1,
                        ["scale"] = 1.1,
                        ["x"] = 232.5,
                        ["y"] = 792.5,
                    },
                    ["possess"] = {
                        ["scale"] = 1,
                        ["x"] = 490,
                        ["y"] = 114.5,
                    },
                    ["pvpframes"] = {
                        ["x"] = 4,
                        ["y"] = 769,
                    },
                    ["raidframes"] = {
                        ["hidden"] = false,
                        ["scale"] = 0.9,
                        ["x"] = 650,
                        ["y"] = 304.5,
                    },
                    ["runes"] = {
                        ["ax"] = 112,
                        ["ay"] = -73.5,
                        ["scale"] = 1.1,
                        ["x"] = 344.5,
                        ["y"] = 719,
                    },
                    ["stance"] = {
                        ["alpha"] = 1,
                        ["fadeAlpha"] = 0,
                        ["fadeCombat"] = true,
                        ["fadeMouse"] = true,
                        ["hidden"] = false,
                        ["scale"] = 0.9,
                        ["x"] = 490,
                        ["y"] = 137,
                    },
                    ["target"] = {
                        ["locked"] = true,
                        ["scale"] = 1.1,
                        ["x"] = 508,
                        ["y"] = 792.5,
                    },
                    ["targetcast"] = {
                        ["hidden"] = true,
                        ["x"] = 507,
                        ["y"] = 677.5,
                    },
                    ["tooltip"] = {
                        ["x"] = 1323,
                        ["y"] = 281.5,
                    },
                    ["tot"] = {
                        ["ax"] = 140.5,
                        ["ay"] = -70.5,
                        ["locked"] = true,
                        ["x"] = 648.5,
                        ["y"] = 722,
                    },
                    ["totem"] = {
                        ["hidden"] = false,
                        ["locked"] = true,
                        ["x"] = 488,
                        ["y"] = 110,
                    },
                    ["totemtimers"] = {
                        ["locked"] = true,
                    },
                    ["tracker"] = {
                        ["x"] = 1432,
                        ["y"] = 649,
                    },
                    ["vehicle"] = {
                        ["x"] = 1535,
                        ["y"] = 643.5,
                    },
                    ["vehicleleave"] = {
                        ["x"] = 450,
                        ["y"] = 114.5,
                    },
                    ["xpbar"] = {
                        ["alpha"] = 0.15,
                        ["hidden"] = false,
                        ["x"] = 685.5,
                        ["y"] = 984.5,
                    },
                },
                ["opts"] = {
                    ["bags"] = {
                        ["hideBags"] = true,
                        ["hideKey"] = true,
                    },
                    ["bagsframe"] = {
                        ["alpha"] = 1,
                        ["cols"] = 9,
                        ["rows"] = 0,
                    },
                    ["bankframe"] = {
                        ["cols"] = 14,
                    },
                    ["buffs"] = {
                        ["perRow"] = 11,
                        ["rowGap"] = -14,
                    },
                    ["castbar"] = {
                        ["color"] = "DEFAULT",
                        ["icon"] = true,
                        ["lag"] = true,
                        ["lagMs"] = false,
                        ["layout"] = "SIDES",
                        ["quartz"] = true,
                        ["target"] = false,
                        ["ticks"] = true,
                        ["width"] = 195,
                    },
                    ["chat"] = {
                        ["height"] = 169,
                        ["width"] = 365,
                    },
                    ["chatedit"] = {
                        ["bgAlpha"] = 0,
                        ["borderAlpha"] = 0,
                        ["mode"] = "FREE",
                        ["width"] = 340,
                    },
                    ["debuffs"] = {
                        ["perRow"] = 10,
                        ["rowGap"] = -14,
                    },
                    ["extra11"] = {
                        ["alwaysShow"] = false,
                        ["count"] = 4,
                        ["orient"] = "V",
                    },
                    ["extra12"] = {
                        ["alwaysShow"] = false,
                        ["count"] = 3,
                    },
                    ["extra2"] = {
                        ["alwaysShow"] = true,
                        ["count"] = 12,
                        ["rows"] = 1,
                    },
                    ["extra7"] = {
                        ["count"] = 12,
                        ["rows"] = 1,
                    },
                    ["focus"] = {
                        ["mirror"] = false,
                    },
                    ["focuscast"] = {
                        ["height"] = 20,
                        ["mirror"] = false,
                        ["quartz"] = false,
                        ["width"] = 250,
                    },
                    ["fot"] = {
                        ["attach"] = true,
                        ["classColor"] = true,
                        ["nameBgHidden"] = true,
                        ["nameColor"] = true,
                    },
                    ["fps"] = {
                        ["display"] = "BOTH",
                    },
                    ["mainbar"] = {
                        ["alwaysShow"] = false,
                        ["hideArt"] = true,
                        ["hideGryphons"] = true,
                        ["hideRightArt"] = true,
                        ["paging"] = true,
                        ["pagingRetail"] = true,
                    },
                    ["micro"] = {
                        ["mouseoverOnly"] = true,
                    },
                    ["multibl"] = {
                        ["alwaysShow"] = false,
                    },
                    ["multibr"] = {
                        ["alwaysShow"] = false,
                        ["rows"] = 2,
                    },
                    ["pet"] = {
                        ["textSize"] = 11,
                    },
                    ["petbar"] = {
                        ["count"] = 10,
                        ["rows"] = 3,
                    },
                    ["stance"] = {
                        ["alwaysShow"] = false,
                        ["count"] = 6,
                        ["invert"] = true,
                        ["mouseoverOnly"] = false,
                        ["orient"] = "H",
                        ["rows"] = 2,
                    },
                    ["tracker"] = {
                        ["height"] = 478,
                        ["width"] = 235,
                    },
                    ["xpbar"] = {
                        ["height"] = 14,
                        ["segments"] = 20,
                        ["textSize"] = 11,
                        ["width"] = 355,
                    },
                },
                ["pagingMigrated"] = true,
                ["party"] = {
                    ["aggro"] = true,
                    ["aggroColor"] = {
                        ["b"] = 0.1,
                        ["g"] = 0.15,
                        ["r"] = 1,
                    },
                    ["aggroStyle"] = "BAR",
                    ["areas"] = {
                        ["BC"] = {
                            ["grow"] = "CENTER",
                            ["max"] = 4,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {},
                        },
                        ["BL"] = {
                            ["grow"] = "RIGHT",
                            ["max"] = 3,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {
                                [1] = {
                                    ["all"] = true,
                                    ["id"] = 16237,
                                },
                                [2] = {
                                    ["all"] = true,
                                    ["id"] = 15359,
                                },
                                [3] = {
                                    ["all"] = true,
                                    ["id"] = 25771,
                                },
                            },
                        },
                        ["BR"] = {
                            ["grow"] = "LEFT",
                            ["max"] = 6,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {
                                [1] = {
                                    ["id"] = 48068,
                                    ["own"] = true,
                                },
                                [2] = {
                                    ["id"] = 61301,
                                    ["own"] = true,
                                },
                                [3] = {
                                    ["id"] = 48441,
                                    ["own"] = true,
                                },
                                [4] = {
                                    ["all"] = true,
                                    ["id"] = 53601,
                                },
                                [5] = {
                                    ["id"] = 66922,
                                    ["own"] = true,
                                },
                                [6] = {
                                    ["id"] = 56161,
                                    ["own"] = true,
                                },
                                [7] = {
                                    ["id"] = 48443,
                                    ["own"] = true,
                                },
                            },
                        },
                        ["C"] = {
                            ["grow"] = "CENTER",
                            ["max"] = 4,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {
                                [1] = {
                                    ["all"] = true,
                                    ["id"] = 70337,
                                },
                                [2] = {
                                    ["all"] = true,
                                    ["id"] = 69409,
                                },
                                [3] = {
                                    ["all"] = true,
                                    ["id"] = 70126,
                                },
                                [4] = {
                                    ["all"] = true,
                                    ["id"] = 70541,
                                },
                                [5] = {
                                    ["all"] = true,
                                    ["id"] = 69065,
                                },
                                [6] = {
                                    ["all"] = true,
                                    ["id"] = 71289,
                                },
                                [7] = {
                                    ["all"] = true,
                                    ["id"] = 66013,
                                },
                                [8] = {
                                    ["all"] = true,
                                    ["id"] = 68980,
                                },
                                [9] = {
                                    ["all"] = true,
                                    ["id"] = 70157,
                                },
                                [10] = {
                                    ["all"] = true,
                                    ["id"] = 37727,
                                },
                                [11] = {
                                    ["all"] = true,
                                    ["id"] = 65950,
                                },
                                [12] = {
                                    ["all"] = true,
                                    ["id"] = 66237,
                                },
                                [13] = {
                                    ["all"] = true,
                                    ["id"] = 66197,
                                },
                                [14] = {
                                    ["all"] = true,
                                    ["id"] = 67574,
                                },
                                [15] = {
                                    ["all"] = true,
                                    ["id"] = 66823,
                                },
                                [16] = {
                                    ["all"] = true,
                                    ["id"] = 66406,
                                },
                                [17] = {
                                    ["all"] = true,
                                    ["id"] = 74562,
                                },
                                [18] = {
                                    ["all"] = true,
                                    ["id"] = 74567,
                                },
                                [19] = {
                                    ["all"] = true,
                                    ["id"] = 74792,
                                },
                                [20] = {
                                    ["all"] = true,
                                    ["id"] = 74795,
                                },
                                [21] = {
                                    ["all"] = true,
                                    ["id"] = 70215,
                                },
                                [22] = {
                                    ["all"] = true,
                                    ["id"] = 70911,
                                },
                                [23] = {
                                    ["all"] = true,
                                    ["id"] = 70447,
                                },
                                [24] = {
                                    ["all"] = true,
                                    ["id"] = 70645,
                                },
                                [25] = {
                                    ["all"] = true,
                                    ["id"] = 70410,
                                },
                                [26] = {
                                    ["all"] = true,
                                    ["id"] = 72293,
                                },
                                [27] = {
                                    ["all"] = true,
                                    ["id"] = 74453,
                                },
                            },
                        },
                        ["CL"] = {
                            ["grow"] = "RIGHT",
                            ["max"] = 6,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {
                                [1] = {
                                    ["all"] = true,
                                    ["id"] = 33206,
                                },
                                [2] = {
                                    ["all"] = true,
                                    ["id"] = 20236,
                                },
                                [3] = {
                                    ["all"] = true,
                                    ["id"] = 70940,
                                },
                                [4] = {
                                    ["all"] = true,
                                    ["id"] = 10060,
                                },
                                [5] = {
                                    ["all"] = true,
                                    ["id"] = 10278,
                                },
                                [6] = {
                                    ["all"] = true,
                                    ["id"] = 29166,
                                },
                                [7] = {
                                    ["all"] = true,
                                    ["id"] = 75494,
                                },
                                [8] = {
                                    ["all"] = true,
                                    ["id"] = 1038,
                                },
                                [9] = {
                                    ["all"] = true,
                                    ["id"] = 26470,
                                },
                                [10] = {
                                    ["all"] = true,
                                    ["id"] = 47883,
                                },
                                [11] = {
                                    ["all"] = true,
                                    ["id"] = 1044,
                                },
                                [12] = {
                                    ["all"] = true,
                                    ["id"] = 6940,
                                },
                                [13] = {
                                    ["all"] = true,
                                    ["id"] = 47788,
                                },
                                [14] = {
                                    ["all"] = true,
                                    ["id"] = 49016,
                                },
                                [15] = {
                                    ["all"] = true,
                                    ["id"] = 50720,
                                },
                            },
                        },
                        ["CR"] = {
                            ["grow"] = "LEFT",
                            ["max"] = 4,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {},
                        },
                        ["TC"] = {
                            ["grow"] = "CENTER",
                            ["max"] = 3,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {
                                [1] = {
                                    ["all"] = true,
                                    ["debuff"] = true,
                                    ["id"] = 6788,
                                },
                                [2] = {
                                    ["all"] = true,
                                    ["id"] = 34477,
                                },
                                [3] = {
                                    ["all"] = true,
                                    ["id"] = 57933,
                                },
                            },
                        },
                        ["TL"] = {
                            ["grow"] = "RIGHT",
                            ["max"] = 4,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {
                                [1] = {
                                    ["all"] = true,
                                    ["id"] = 69762,
                                },
                                [2] = {
                                    ["all"] = true,
                                    ["id"] = 71340,
                                },
                                [3] = {
                                    ["all"] = true,
                                    ["id"] = 72151,
                                },
                                [4] = {
                                    ["all"] = true,
                                    ["id"] = 69766,
                                },
                                [5] = {
                                    ["all"] = true,
                                    ["id"] = 65686,
                                },
                                [6] = {
                                    ["all"] = true,
                                    ["id"] = 65684,
                                },
                                [7] = {
                                    ["all"] = true,
                                    ["id"] = 72549,
                                },
                                [8] = {
                                    ["all"] = true,
                                    ["id"] = 71204,
                                },
                                [9] = {
                                    ["all"] = true,
                                    ["id"] = 72408,
                                },
                                [10] = {
                                    ["all"] = true,
                                    ["id"] = 70873,
                                },
                                [11] = {
                                    ["all"] = true,
                                    ["id"] = 70106,
                                },
                                [12] = {
                                    ["all"] = true,
                                    ["id"] = 74297,
                                },
                                [13] = {
                                    ["all"] = true,
                                    ["id"] = 70432,
                                },
                                [14] = {
                                    ["all"] = true,
                                    ["id"] = 71443,
                                },
                            },
                        },
                        ["TR"] = {
                            ["grow"] = "LEFT",
                            ["max"] = 6,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {
                                [1] = {
                                    ["id"] = 48066,
                                    ["own"] = true,
                                },
                                [2] = {
                                    ["all"] = true,
                                    ["id"] = 49284,
                                },
                                [3] = {
                                    ["id"] = 48111,
                                    ["own"] = true,
                                },
                                [4] = {
                                    ["id"] = 53251,
                                    ["own"] = true,
                                },
                                [5] = {
                                    ["all"] = true,
                                    ["id"] = 53563,
                                },
                                [6] = {
                                    ["id"] = 48451,
                                    ["own"] = true,
                                },
                            },
                        },
                    },
                    ["auraColors"] = {
                        [1] = {
                            ["all"] = false,
                            ["b"] = 0.3254901961,
                            ["g"] = 0.462745098,
                            ["id"] = 48066,
                            ["own"] = true,
                            ["r"] = 0.05882352941,
                        },
                        [2] = {
                            ["all"] = false,
                            ["b"] = 0.9,
                            ["g"] = 0.3,
                            ["id"] = 48441,
                            ["own"] = true,
                            ["r"] = 0.9,
                        },
                    },
                    ["bgAlpha"] = 1,
                    ["bgClassColor"] = false,
                    ["bossCustom"] = "",
                    ["bossDebuffs"] = false,
                    ["bossOff"] = true,
                    ["bossSize"] = 22,
                    ["castAlpha"] = 0.5,
                    ["castColor"] = {
                        ["b"] = 1,
                        ["g"] = 0.85,
                        ["r"] = 0.6,
                    },
                    ["castHighlight"] = false,
                    ["classColor"] = true,
                    ["debuffColorBar"] = true,
                    ["debuffPos"] = "CENTER",
                    ["debuffSize"] = 18,
                    ["dispelHighlight"] = true,
                    ["dyn"] = "26470, 75494, 47883, 1044, 1038, 20236, 70940, 10278, 6940, 29166, 47788, 10060, 33206, 49016, 50720, 57933",
                    ["dynMax"] = 6,
                    ["dynPerRow"] = 3,
                    ["dynSize"] = 14,
                    ["enable"] = true,
                    ["filter"] = true,
                    ["flat"] = true,
                    ["groupSpacing"] = 0,
                    ["growth"] = "RIGHT",
                    ["healAlpha"] = 0.5,
                    ["healHots"] = true,
                    ["healMineColor"] = {
                        ["b"] = 0.5,
                        ["g"] = 1,
                        ["r"] = 0.2,
                    },
                    ["healOtherColor"] = {
                        ["b"] = 1,
                        ["g"] = 0.8,
                        ["r"] = 0.3,
                    },
                    ["healOthers"] = true,
                    ["healPrediction"] = true,
                    ["healWindow"] = 4,
                    ["healthColorMode"] = "CLASS",
                    ["healthGradient"] = false,
                    ["healthText"] = "NONE",
                    ["healthTextSize"] = 10,
                    ["height"] = 50,
                    ["hideBlizzard"] = true,
                    ["iconSize"] = 12,
                    ["indicatorSize"] = 6,
                    ["maxDebuffs"] = 3,
                    ["maxGroups"] = 1,
                    ["nameClassColor"] = true,
                    ["nameLength"] = 8,
                    ["nameSize"] = 13,
                    ["onlyDispellable"] = true,
                    ["outOfRangeAlpha"] = 0.45,
                    ["powerHeight"] = 3,
                    ["rangeFade"] = true,
                    ["shieldColor"] = {
                        ["b"] = 0.3254901961,
                        ["g"] = 0.462745098,
                        ["r"] = 0.05882352941,
                    },
                    ["shieldColorBar"] = true,
                    ["showDebuffs"] = true,
                    ["showDispelText"] = true,
                    ["showIndicators"] = true,
                    ["showLeader"] = false,
                    ["showPower"] = true,
                    ["showRaidIcon"] = false,
                    ["showReady"] = true,
                    ["showRole"] = true,
                    ["singleColor"] = {
                        ["b"] = 0.1843137255,
                        ["g"] = 0.1843137255,
                        ["r"] = 0.1843137255,
                    },
                    ["slotCooldown"] = true,
                    ["slotSize"] = 14,
                    ["slots"] = {
                        ["BL1"] = "16237, *15359",
                        ["BL2"] = "",
                        ["BR1"] = "48068, 61301, 48441, *53601",
                        ["BR2"] = "66922, 56161, 48443",
                        ["TC"] = "!*6788",
                        ["TL1"] = "",
                        ["TL2"] = "",
                        ["TR1"] = "*49284, 48111, 53251, 53563",
                        ["TR2"] = "48451",
                    },
                    ["spacing"] = 0,
                    ["strata"] = "MEDIUM",
                    ["targetHighlight"] = true,
                    ["threatHighlight"] = true,
                    ["threatStyle"] = "BORDER",
                    ["where"] = {
                        ["arena"] = false,
                        ["battleground"] = false,
                        ["none"] = false,
                        ["party"] = true,
                        ["raid10"] = false,
                        ["raid20"] = false,
                        ["raid25"] = false,
                        ["raid40"] = false,
                    },
                    ["width"] = 100,
                },
                ["pvp"] = {
                    ["active"] = "BG",
                    ["compactParty"] = true,
                    ["display"] = "ALWAYS",
                    ["profiles"] = {
                        [1] = {
                            ["autoActivate2Players"] = true,
                            ["autoActivate3Players"] = true,
                            ["displayAggroHighlight"] = false,
                            ["displayBorder"] = false,
                            ["displayHealPrediction"] = true,
                            ["displayMainTankAndAssist"] = false,
                            ["displayNonBossDebuffs"] = true,
                            ["displayOnlyDispellableDebuffs"] = false,
                            ["displayPets"] = true,
                            ["displayPowerBar"] = true,
                            ["frameHeight"] = 80,
                            ["frameWidth"] = 160,
                            ["healthText"] = "none",
                            ["horizontalGroups"] = false,
                            ["keepGroupsTogether"] = false,
                            ["name"] = "Primary",
                            ["shown"] = true,
                            ["sortBy"] = "role",
                            ["useClassColors"] = true,
                        },
                        [2] = {
                            ["autoActivate2Players"] = true,
                            ["autoActivate3Players"] = true,
                            ["displayAggroHighlight"] = false,
                            ["displayBorder"] = false,
                            ["displayHealPrediction"] = true,
                            ["displayMainTankAndAssist"] = false,
                            ["displayNonBossDebuffs"] = true,
                            ["displayOnlyDispellableDebuffs"] = false,
                            ["displayPets"] = true,
                            ["displayPowerBar"] = true,
                            ["frameHeight"] = 55,
                            ["frameWidth"] = 95,
                            ["healthText"] = "none",
                            ["horizontalGroups"] = false,
                            ["keepGroupsTogether"] = false,
                            ["name"] = "BG",
                            ["shown"] = true,
                            ["sortBy"] = "role",
                            ["useClassColors"] = true,
                        },
                    },
                    ["rev"] = 136,
                },
                ["qol"] = {
                    ["classColor"] = true,
                    ["classPortrait"] = false,
                    ["eliteFrame"] = 1,
                    ["healthFmt"] = 9,
                    ["nameBgHidden"] = true,
                    ["nameColor"] = true,
                    ["powerFmt"] = 9,
                    ["shortNum"] = true,
                    ["textSize"] = 11,
                },
                ["qolMigrated"] = true,
                ["raid"] = {
                    ["aggro"] = true,
                    ["aggroColor"] = {
                        ["b"] = 0.1,
                        ["g"] = 0.15,
                        ["r"] = 1,
                    },
                    ["aggroStyle"] = "BAR",
                    ["areas"] = {
                        ["BC"] = {
                            ["grow"] = "CENTER",
                            ["max"] = 4,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {},
                        },
                        ["BL"] = {
                            ["grow"] = "RIGHT",
                            ["max"] = 3,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {
                                [1] = {
                                    ["all"] = true,
                                    ["id"] = 16237,
                                },
                                [2] = {
                                    ["all"] = true,
                                    ["id"] = 15359,
                                },
                                [3] = {
                                    ["all"] = true,
                                    ["id"] = 25771,
                                },
                            },
                        },
                        ["BR"] = {
                            ["grow"] = "LEFT",
                            ["max"] = 6,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {
                                [1] = {
                                    ["id"] = 48068,
                                    ["own"] = true,
                                },
                                [2] = {
                                    ["id"] = 61301,
                                    ["own"] = true,
                                },
                                [3] = {
                                    ["id"] = 48441,
                                    ["own"] = true,
                                },
                                [4] = {
                                    ["all"] = true,
                                    ["id"] = 53601,
                                },
                                [5] = {
                                    ["id"] = 66922,
                                    ["own"] = true,
                                },
                                [6] = {
                                    ["id"] = 56161,
                                    ["own"] = true,
                                },
                                [7] = {
                                    ["id"] = 48443,
                                    ["own"] = true,
                                },
                            },
                        },
                        ["C"] = {
                            ["grow"] = "CENTER",
                            ["max"] = 4,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {
                                [1] = {
                                    ["all"] = true,
                                    ["id"] = 70337,
                                },
                                [2] = {
                                    ["all"] = true,
                                    ["id"] = 69409,
                                },
                                [3] = {
                                    ["all"] = true,
                                    ["id"] = 70126,
                                },
                                [4] = {
                                    ["all"] = true,
                                    ["id"] = 70541,
                                },
                                [5] = {
                                    ["all"] = true,
                                    ["id"] = 69065,
                                },
                                [6] = {
                                    ["all"] = true,
                                    ["id"] = 71289,
                                },
                                [7] = {
                                    ["all"] = true,
                                    ["id"] = 66013,
                                },
                                [8] = {
                                    ["all"] = true,
                                    ["id"] = 68980,
                                },
                                [9] = {
                                    ["all"] = true,
                                    ["id"] = 70157,
                                },
                                [10] = {
                                    ["all"] = true,
                                    ["id"] = 37727,
                                },
                                [11] = {
                                    ["all"] = true,
                                    ["id"] = 65950,
                                },
                                [12] = {
                                    ["all"] = true,
                                    ["id"] = 66237,
                                },
                                [13] = {
                                    ["all"] = true,
                                    ["id"] = 66197,
                                },
                                [14] = {
                                    ["all"] = true,
                                    ["id"] = 67574,
                                },
                                [15] = {
                                    ["all"] = true,
                                    ["id"] = 66823,
                                },
                                [16] = {
                                    ["all"] = true,
                                    ["id"] = 66406,
                                },
                                [17] = {
                                    ["all"] = true,
                                    ["id"] = 74562,
                                },
                                [18] = {
                                    ["all"] = true,
                                    ["id"] = 74567,
                                },
                                [19] = {
                                    ["all"] = true,
                                    ["id"] = 74792,
                                },
                                [20] = {
                                    ["all"] = true,
                                    ["id"] = 74795,
                                },
                                [21] = {
                                    ["all"] = true,
                                    ["id"] = 70215,
                                },
                                [22] = {
                                    ["all"] = true,
                                    ["id"] = 70911,
                                },
                                [23] = {
                                    ["all"] = true,
                                    ["id"] = 70447,
                                },
                                [24] = {
                                    ["all"] = true,
                                    ["id"] = 70645,
                                },
                                [25] = {
                                    ["all"] = true,
                                    ["id"] = 70410,
                                },
                                [26] = {
                                    ["all"] = true,
                                    ["id"] = 72293,
                                },
                                [27] = {
                                    ["all"] = true,
                                    ["id"] = 74453,
                                },
                                [28] = {
                                    ["all"] = true,
                                    ["id"] = 71001,
                                },
                            },
                        },
                        ["CL"] = {
                            ["grow"] = "RIGHT",
                            ["max"] = 6,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {
                                [1] = {
                                    ["all"] = true,
                                    ["id"] = 33206,
                                },
                                [2] = {
                                    ["all"] = true,
                                    ["id"] = 20236,
                                },
                                [3] = {
                                    ["all"] = true,
                                    ["id"] = 70940,
                                },
                                [4] = {
                                    ["all"] = true,
                                    ["id"] = 10060,
                                },
                                [5] = {
                                    ["all"] = true,
                                    ["id"] = 10278,
                                },
                                [6] = {
                                    ["all"] = true,
                                    ["id"] = 29166,
                                },
                                [7] = {
                                    ["all"] = true,
                                    ["id"] = 75494,
                                },
                                [8] = {
                                    ["all"] = true,
                                    ["id"] = 1038,
                                },
                                [9] = {
                                    ["all"] = true,
                                    ["id"] = 26470,
                                },
                                [10] = {
                                    ["all"] = true,
                                    ["id"] = 47883,
                                },
                                [11] = {
                                    ["all"] = true,
                                    ["id"] = 1044,
                                },
                                [12] = {
                                    ["all"] = true,
                                    ["id"] = 6940,
                                },
                                [13] = {
                                    ["all"] = true,
                                    ["id"] = 47788,
                                },
                                [14] = {
                                    ["all"] = true,
                                    ["id"] = 49016,
                                },
                                [15] = {
                                    ["all"] = true,
                                    ["id"] = 50720,
                                },
                            },
                        },
                        ["CR"] = {
                            ["grow"] = "LEFT",
                            ["max"] = 4,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {},
                        },
                        ["TC"] = {
                            ["grow"] = "CENTER",
                            ["max"] = 3,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {
                                [1] = {
                                    ["all"] = true,
                                    ["debuff"] = true,
                                    ["id"] = 6788,
                                },
                                [2] = {
                                    ["all"] = true,
                                    ["id"] = 34477,
                                },
                                [3] = {
                                    ["all"] = true,
                                    ["id"] = 57933,
                                },
                            },
                        },
                        ["TL"] = {
                            ["grow"] = "RIGHT",
                            ["max"] = 4,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {
                                [1] = {
                                    ["all"] = true,
                                    ["id"] = 69762,
                                },
                                [2] = {
                                    ["all"] = true,
                                    ["id"] = 71340,
                                },
                                [3] = {
                                    ["all"] = true,
                                    ["id"] = 72151,
                                },
                                [4] = {
                                    ["all"] = true,
                                    ["id"] = 69766,
                                },
                                [5] = {
                                    ["all"] = true,
                                    ["id"] = 65686,
                                },
                                [6] = {
                                    ["all"] = true,
                                    ["id"] = 65684,
                                },
                                [7] = {
                                    ["all"] = true,
                                    ["id"] = 72549,
                                },
                                [8] = {
                                    ["all"] = true,
                                    ["id"] = 71204,
                                },
                                [9] = {
                                    ["all"] = true,
                                    ["id"] = 72408,
                                },
                                [10] = {
                                    ["all"] = true,
                                    ["id"] = 70873,
                                },
                                [11] = {
                                    ["all"] = true,
                                    ["id"] = 70106,
                                },
                                [12] = {
                                    ["all"] = true,
                                    ["id"] = 74297,
                                },
                                [13] = {
                                    ["all"] = true,
                                    ["id"] = 70432,
                                },
                                [14] = {
                                    ["all"] = true,
                                    ["id"] = 71443,
                                },
                            },
                        },
                        ["TR"] = {
                            ["grow"] = "LEFT",
                            ["max"] = 6,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {
                                [1] = {
                                    ["id"] = 48066,
                                    ["own"] = true,
                                },
                                [2] = {
                                    ["all"] = true,
                                    ["id"] = 49284,
                                },
                                [3] = {
                                    ["id"] = 48111,
                                    ["own"] = true,
                                },
                                [4] = {
                                    ["id"] = 53251,
                                    ["own"] = true,
                                },
                                [5] = {
                                    ["all"] = true,
                                    ["id"] = 53563,
                                },
                                [6] = {
                                    ["id"] = 48451,
                                    ["own"] = true,
                                },
                            },
                        },
                    },
                    ["auraColors"] = {
                        [1] = {
                            ["all"] = false,
                            ["b"] = 0.2117647058823529,
                            ["g"] = 0.1764705882352941,
                            ["id"] = 48066,
                            ["own"] = true,
                            ["r"] = 0.1254901960784314,
                        },
                        [2] = {
                            ["all"] = false,
                            ["b"] = 0.1764705882352941,
                            ["g"] = 0.1843137254901961,
                            ["id"] = 48441,
                            ["own"] = true,
                            ["r"] = 0.07058823529411765,
                        },
                    },
                    ["bgAlpha"] = 1,
                    ["bgClassColor"] = false,
                    ["bossCustom"] = "",
                    ["bossDebuffs"] = false,
                    ["bossOff"] = true,
                    ["bossSize"] = 22,
                    ["castAlpha"] = 0.5,
                    ["castColor"] = {
                        ["b"] = 1,
                        ["g"] = 0.85,
                        ["r"] = 0.6,
                    },
                    ["castHighlight"] = false,
                    ["classColor"] = true,
                    ["debuffColorBar"] = true,
                    ["debuffPos"] = "CENTER",
                    ["debuffSize"] = 18,
                    ["dispelHighlight"] = true,
                    ["dyn"] = "26470, 75494, 47883, 1044, 1038, 20236, 70940, 10278, 6940, 29166, 47788, 10060, 33206, 49016, 50720, 57933",
                    ["dynMax"] = 6,
                    ["dynPerRow"] = 3,
                    ["dynSize"] = 14,
                    ["enable"] = true,
                    ["filter"] = true,
                    ["flat"] = true,
                    ["groupSpacing"] = 0,
                    ["growth"] = "DOWN",
                    ["healAlpha"] = 0.5,
                    ["healHots"] = false,
                    ["healMineColor"] = {
                        ["b"] = 0.5,
                        ["g"] = 1,
                        ["r"] = 0.2,
                    },
                    ["healOtherColor"] = {
                        ["b"] = 1,
                        ["g"] = 0.8,
                        ["r"] = 0.3,
                    },
                    ["healOthers"] = true,
                    ["healPrediction"] = true,
                    ["healWindow"] = 4,
                    ["healthColorMode"] = "CLASS",
                    ["healthGradient"] = false,
                    ["healthText"] = "NONE",
                    ["healthTextSize"] = 10,
                    ["height"] = 50,
                    ["hideBlizzard"] = true,
                    ["iconSize"] = 12,
                    ["indicatorSize"] = 6,
                    ["maxDebuffs"] = 3,
                    ["maxGroups"] = 5,
                    ["nameClassColor"] = true,
                    ["nameLength"] = 8,
                    ["nameSize"] = 13,
                    ["onlyDispellable"] = true,
                    ["outOfRangeAlpha"] = 0.45,
                    ["powerHeight"] = 3,
                    ["rangeFade"] = true,
                    ["shieldColor"] = {
                        ["b"] = 0.3254901961,
                        ["g"] = 0.462745098,
                        ["r"] = 0.05882352941,
                    },
                    ["shieldColorBar"] = true,
                    ["showDebuffs"] = false,
                    ["showDispelText"] = true,
                    ["showIndicators"] = true,
                    ["showLeader"] = true,
                    ["showPower"] = true,
                    ["showRaidIcon"] = false,
                    ["showReady"] = true,
                    ["showRole"] = false,
                    ["singleColor"] = {
                        ["b"] = 0.1843137255,
                        ["g"] = 0.1843137255,
                        ["r"] = 0.1843137255,
                    },
                    ["slotCooldown"] = true,
                    ["slotSize"] = 14,
                    ["slots"] = {
                        ["BL1"] = "16237, *15359",
                        ["BL2"] = "",
                        ["BR1"] = "48068, 61301, 48441, *53601",
                        ["BR2"] = "66922, 56161, 48443",
                        ["TC"] = "!*6788",
                        ["TL1"] = "",
                        ["TL2"] = "",
                        ["TR1"] = "*49284, 48111, 53251, 53563",
                        ["TR2"] = "48451",
                    },
                    ["spacing"] = 0,
                    ["strata"] = "HIGH",
                    ["targetHighlight"] = true,
                    ["threatHighlight"] = true,
                    ["threatStyle"] = "BORDER",
                    ["where"] = {
                        ["arena"] = false,
                        ["battleground"] = false,
                        ["none"] = true,
                        ["party"] = false,
                        ["raid10"] = true,
                        ["raid20"] = false,
                        ["raid25"] = true,
                        ["raid40"] = false,
                    },
                    ["width"] = 100,
                },
                ["refH"] = 984.6153926956,
                ["refW"] = 1750.427473725452,
                ["skin"] = {
                    ["bars"] = true,
                    ["bgAlpha"] = 0.5,
                    ["buttonSize"] = 38,
                    ["hideHotkey"] = false,
                    ["hideMacro"] = false,
                    ["hotkeyPos"] = "TOPRIGHT",
                    ["sizeVer"] = 6,
                },
            },
        },
        {
            name = "Nowz Profile",
            class = "PRIEST",
            layout = {
                ["bagsColsReset"] = true,
                ["buffsCorner"] = true,
                ["buffsHolder"] = true,
                ["dispelBarMig"] = true,
                ["frames"] = {
                    ["bags"] = {
                        ["hidden"] = false,
                        ["x"] = 1707.5,
                        ["y"] = 78.5,
                    },
                    ["bagsframe"] = {
                        ["x"] = 1135.672331,
                        ["y"] = 795.5228067,
                    },
                    ["buffs"] = {
                        ["fadeAlpha"] = 0.3,
                        ["ovAlpha"] = 0.95,
                        ["scale"] = 1,
                        ["x"] = 1542.5,
                        ["y"] = 885.5,
                    },
                    ["castbar"] = {
                        ["x"] = 757.5,
                        ["y"] = 204,
                    },
                    ["chat"] = {
                        ["fadeAlpha"] = 0,
                        ["fadeCombat"] = false,
                        ["fadeDelay"] = 5,
                        ["fadeMouse"] = false,
                        ["x"] = 38,
                        ["y"] = 232,
                    },
                    ["drfocus"] = {
                        ["x"] = 210,
                        ["y"] = 462.5,
                    },
                    ["drparty1"] = {
                        ["x"] = 150,
                        ["y"] = 771.5,
                    },
                    ["drparty2"] = {
                        ["x"] = 156.5,
                        ["y"] = 702,
                    },
                    ["durability"] = {
                        ["x"] = 1560.5,
                        ["y"] = 732,
                    },
                    ["extra10"] = {
                        ["x"] = 631,
                        ["y"] = 903.5,
                    },
                    ["extra11"] = {
                        ["x"] = 631,
                        ["y"] = 944.5,
                    },
                    ["extra12"] = {
                        ["x"] = 631,
                        ["y"] = 980.5,
                    },
                    ["extra2"] = {
                        ["fade"] = true,
                        ["fadeAlpha"] = 0,
                        ["fadeCombat"] = false,
                        ["fadeMouse"] = true,
                        ["hidden"] = false,
                        ["scale"] = 0.55,
                        ["x"] = 467,
                        ["y"] = 249,
                    },
                    ["extra7"] = {
                        ["hidden"] = true,
                        ["x"] = 631,
                        ["y"] = 828.5,
                    },
                    ["extra8"] = {
                        ["x"] = 631,
                        ["y"] = 867.5,
                    },
                    ["extra9"] = {
                        ["hidden"] = true,
                        ["x"] = 631,
                        ["y"] = 751.5,
                    },
                    ["focus"] = {
                        ["x"] = 208,
                        ["y"] = 439.5,
                    },
                    ["focuscast"] = {
                        ["x"] = 205,
                        ["y"] = 370,
                    },
                    ["fps"] = {
                        ["scale"] = 1,
                        ["x"] = 1566.5,
                        ["y"] = 97.5,
                    },
                    ["loot"] = {
                        ["x"] = 1141,
                        ["y"] = 569.5,
                    },
                    ["mainbar"] = {
                        ["x"] = 619,
                        ["y"] = 68,
                    },
                    ["mbfframe"] = {
                        ["x"] = 1336.5,
                        ["y"] = 944.5,
                    },
                    ["micro"] = {
                        ["x"] = 1492.5,
                        ["y"] = 60,
                    },
                    ["minimap"] = {
                        ["locked"] = true,
                        ["x"] = 1551,
                        ["y"] = 984.5,
                    },
                    ["mirror"] = {
                        ["x"] = 779.5,
                        ["y"] = 896.5,
                    },
                    ["multibl"] = {
                        ["x"] = 626,
                        ["y"] = 98,
                    },
                    ["multibr"] = {
                        ["x"] = 625,
                        ["y"] = 138.5,
                    },
                    ["multir"] = {
                        ["locked"] = true,
                    },
                    ["party"] = {
                        ["hidden"] = true,
                        ["locked"] = true,
                        ["x"] = 9,
                        ["y"] = 492.5,
                    },
                    ["partyframes"] = {
                        ["x"] = 0,
                        ["y"] = 828.5,
                    },
                    ["petbar"] = {
                        ["scale"] = 0.7,
                        ["x"] = 841,
                        ["y"] = 170,
                    },
                    ["player"] = {
                        ["scale"] = 1,
                        ["x"] = 150,
                        ["y"] = 828.5,
                    },
                    ["raidframes"] = {
                        ["hidden"] = false,
                        ["scale"] = 0.7,
                        ["x"] = 696,
                        ["y"] = 379,
                    },
                    ["stance"] = {
                        ["x"] = 616.5,
                        ["y"] = 172,
                    },
                    ["target"] = {
                        ["x"] = 384,
                        ["y"] = 827.5,
                    },
                    ["targetcast"] = {
                        ["x"] = 621,
                        ["y"] = 749.5,
                    },
                    ["tooltip"] = {
                        ["locked"] = true,
                    },
                    ["totem"] = {
                        ["x"] = 625,
                        ["y"] = 179,
                    },
                    ["tracker"] = {
                        ["hidden"] = true,
                        ["locked"] = true,
                        ["x"] = 1394,
                        ["y"] = 597.5,
                    },
                    ["vehicle"] = {
                        ["x"] = 1622.5,
                        ["y"] = 733.5,
                    },
                    ["vehicleleave"] = {
                        ["x"] = 591,
                        ["y"] = 175,
                    },
                    ["xpbar"] = {
                        ["fadeCombat"] = true,
                        ["hidden"] = true,
                        ["scale"] = 1,
                        ["x"] = 626,
                        ["y"] = 16,
                    },
                },
                ["opts"] = {
                    ["bagsframe"] = {
                        ["cols"] = 9,
                    },
                    ["buffs"] = {
                        ["rowGap"] = -13,
                    },
                    ["castbar"] = {
                        ["quartz"] = true,
                    },
                    ["chat"] = {
                        ["width"] = 420,
                    },
                    ["extra2"] = {
                        ["mouseoverOnly"] = true,
                        ["rows"] = 5,
                    },
                    ["focuscast"] = {
                        ["height"] = 19,
                        ["quartz"] = true,
                        ["width"] = 170,
                    },
                    ["fps"] = {
                        ["display"] = "BOTH",
                        ["fontSize"] = 14,
                    },
                    ["mainbar"] = {
                        ["hideArt"] = true,
                        ["hideGryphons"] = true,
                        ["hideRightArt"] = true,
                        ["paging"] = false,
                    },
                    ["targetcast"] = {
                        ["quartz"] = true,
                        ["width"] = 500,
                    },
                    ["tracker"] = {
                        ["height"] = 500,
                        ["width"] = 270,
                    },
                    ["xpbar"] = {
                        ["height"] = 14,
                        ["width"] = 500,
                    },
                },
                ["pagingMigrated"] = true,
                ["party"] = {
                    ["aggro"] = true,
                    ["aggroColor"] = {
                        ["b"] = 0.1,
                        ["g"] = 0.15,
                        ["r"] = 1,
                    },
                    ["aggroStyle"] = "BAR",
                    ["areas"] = {
                        ["BC"] = {
                            ["grow"] = "CENTER",
                            ["max"] = 4,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {},
                        },
                        ["BL"] = {
                            ["grow"] = "RIGHT",
                            ["max"] = 3,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {
                                [1] = {
                                    ["all"] = true,
                                    ["id"] = 16237,
                                },
                                [2] = {
                                    ["all"] = true,
                                    ["id"] = 15359,
                                },
                                [3] = {
                                    ["all"] = true,
                                    ["id"] = 25771,
                                },
                            },
                        },
                        ["BR"] = {
                            ["grow"] = "LEFT",
                            ["max"] = 6,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {
                                [1] = {
                                    ["id"] = 48068,
                                    ["own"] = true,
                                },
                                [2] = {
                                    ["id"] = 61301,
                                    ["own"] = true,
                                },
                                [3] = {
                                    ["id"] = 48441,
                                    ["own"] = true,
                                },
                                [4] = {
                                    ["all"] = true,
                                    ["id"] = 53601,
                                },
                                [5] = {
                                    ["id"] = 66922,
                                    ["own"] = true,
                                },
                                [6] = {
                                    ["id"] = 56161,
                                    ["own"] = true,
                                },
                                [7] = {
                                    ["id"] = 48443,
                                    ["own"] = true,
                                },
                            },
                        },
                        ["C"] = {
                            ["grow"] = "CENTER",
                            ["max"] = 4,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {
                                [1] = {
                                    ["all"] = true,
                                    ["id"] = 70337,
                                },
                                [2] = {
                                    ["all"] = true,
                                    ["id"] = 69409,
                                },
                                [3] = {
                                    ["all"] = true,
                                    ["id"] = 70126,
                                },
                                [4] = {
                                    ["all"] = true,
                                    ["id"] = 70541,
                                },
                                [5] = {
                                    ["all"] = true,
                                    ["id"] = 69065,
                                },
                                [6] = {
                                    ["all"] = true,
                                    ["id"] = 71289,
                                },
                                [7] = {
                                    ["all"] = true,
                                    ["id"] = 66013,
                                },
                                [8] = {
                                    ["all"] = true,
                                    ["id"] = 68980,
                                },
                                [9] = {
                                    ["all"] = true,
                                    ["id"] = 70157,
                                },
                                [10] = {
                                    ["all"] = true,
                                    ["id"] = 37727,
                                },
                                [11] = {
                                    ["all"] = true,
                                    ["id"] = 65950,
                                },
                                [12] = {
                                    ["all"] = true,
                                    ["id"] = 66237,
                                },
                                [13] = {
                                    ["all"] = true,
                                    ["id"] = 66197,
                                },
                                [14] = {
                                    ["all"] = true,
                                    ["id"] = 67574,
                                },
                                [15] = {
                                    ["all"] = true,
                                    ["id"] = 66823,
                                },
                                [16] = {
                                    ["all"] = true,
                                    ["id"] = 66406,
                                },
                                [17] = {
                                    ["all"] = true,
                                    ["id"] = 74562,
                                },
                                [18] = {
                                    ["all"] = true,
                                    ["id"] = 74567,
                                },
                                [19] = {
                                    ["all"] = true,
                                    ["id"] = 74792,
                                },
                                [20] = {
                                    ["all"] = true,
                                    ["id"] = 74795,
                                },
                                [21] = {
                                    ["all"] = true,
                                    ["id"] = 70215,
                                },
                                [22] = {
                                    ["all"] = true,
                                    ["id"] = 70911,
                                },
                            },
                        },
                        ["CL"] = {
                            ["grow"] = "RIGHT",
                            ["max"] = 6,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {
                                [1] = {
                                    ["all"] = true,
                                    ["id"] = 33206,
                                },
                                [2] = {
                                    ["all"] = true,
                                    ["id"] = 20236,
                                },
                                [3] = {
                                    ["all"] = true,
                                    ["id"] = 70940,
                                },
                                [4] = {
                                    ["all"] = true,
                                    ["id"] = 10060,
                                },
                                [5] = {
                                    ["all"] = true,
                                    ["id"] = 10278,
                                },
                                [6] = {
                                    ["all"] = true,
                                    ["id"] = 29166,
                                },
                                [7] = {
                                    ["all"] = true,
                                    ["id"] = 75494,
                                },
                                [8] = {
                                    ["all"] = true,
                                    ["id"] = 1038,
                                },
                                [9] = {
                                    ["all"] = true,
                                    ["id"] = 26470,
                                },
                                [10] = {
                                    ["all"] = true,
                                    ["id"] = 47883,
                                },
                                [11] = {
                                    ["all"] = true,
                                    ["id"] = 1044,
                                },
                                [12] = {
                                    ["all"] = true,
                                    ["id"] = 6940,
                                },
                                [13] = {
                                    ["all"] = true,
                                    ["id"] = 47788,
                                },
                                [14] = {
                                    ["all"] = true,
                                    ["id"] = 49016,
                                },
                                [15] = {
                                    ["all"] = true,
                                    ["id"] = 50720,
                                },
                                [16] = {
                                    ["all"] = true,
                                    ["id"] = 57933,
                                },
                            },
                        },
                        ["CR"] = {
                            ["grow"] = "LEFT",
                            ["max"] = 4,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {},
                        },
                        ["TC"] = {
                            ["grow"] = "CENTER",
                            ["max"] = 3,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {
                                [1] = {
                                    ["all"] = true,
                                    ["debuff"] = true,
                                    ["id"] = 6788,
                                },
                            },
                        },
                        ["TL"] = {
                            ["grow"] = "RIGHT",
                            ["max"] = 4,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {
                                [1] = {
                                    ["all"] = true,
                                    ["id"] = 69762,
                                },
                                [2] = {
                                    ["all"] = true,
                                    ["id"] = 71340,
                                },
                                [3] = {
                                    ["all"] = true,
                                    ["id"] = 72151,
                                },
                                [4] = {
                                    ["all"] = true,
                                    ["id"] = 69766,
                                },
                                [5] = {
                                    ["all"] = true,
                                    ["id"] = 65686,
                                },
                                [6] = {
                                    ["all"] = true,
                                    ["id"] = 65684,
                                },
                                [7] = {
                                    ["all"] = true,
                                    ["id"] = 72549,
                                },
                            },
                        },
                        ["TR"] = {
                            ["grow"] = "LEFT",
                            ["max"] = 6,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {
                                [1] = {
                                    ["id"] = 48066,
                                    ["own"] = true,
                                },
                                [2] = {
                                    ["all"] = true,
                                    ["id"] = 49284,
                                },
                                [3] = {
                                    ["id"] = 48111,
                                    ["own"] = true,
                                },
                                [4] = {
                                    ["id"] = 53251,
                                    ["own"] = true,
                                },
                                [5] = {
                                    ["all"] = true,
                                    ["id"] = 53563,
                                },
                                [6] = {
                                    ["id"] = 48451,
                                    ["own"] = true,
                                },
                            },
                        },
                    },
                    ["auraColors"] = {
                        [1] = {
                            ["all"] = false,
                            ["b"] = 0.3254901961,
                            ["g"] = 0.462745098,
                            ["id"] = 48066,
                            ["own"] = true,
                            ["r"] = 0.05882352941,
                        },
                        [2] = {
                            ["all"] = false,
                            ["b"] = 0.9,
                            ["g"] = 0.3,
                            ["id"] = 48441,
                            ["own"] = true,
                            ["r"] = 0.9,
                        },
                    },
                    ["bgAlpha"] = 1,
                    ["bgClassColor"] = false,
                    ["bossCustom"] = "",
                    ["bossDebuffs"] = false,
                    ["bossOff"] = true,
                    ["bossSize"] = 22,
                    ["castAlpha"] = 0.5,
                    ["castColor"] = {
                        ["b"] = 1,
                        ["g"] = 0.85,
                        ["r"] = 0.6,
                    },
                    ["castHighlight"] = false,
                    ["classColor"] = true,
                    ["debuffColorBar"] = true,
                    ["debuffPos"] = "CENTER",
                    ["debuffSize"] = 18,
                    ["dispelHighlight"] = true,
                    ["dyn"] = "26470, 75494, 47883, 1044, 1038, 20236, 70940, 10278, 6940, 29166, 47788, 10060, 33206, 49016, 50720, 57933",
                    ["dynMax"] = 6,
                    ["dynPerRow"] = 3,
                    ["dynSize"] = 14,
                    ["enable"] = true,
                    ["filter"] = true,
                    ["flat"] = true,
                    ["groupSpacing"] = 0,
                    ["growth"] = "DOWN",
                    ["healAlpha"] = 0.5,
                    ["healHots"] = true,
                    ["healMineColor"] = {
                        ["b"] = 0.5,
                        ["g"] = 1,
                        ["r"] = 0.2,
                    },
                    ["healOtherColor"] = {
                        ["b"] = 1,
                        ["g"] = 0.8,
                        ["r"] = 0.3,
                    },
                    ["healOthers"] = true,
                    ["healPrediction"] = true,
                    ["healWindow"] = 4,
                    ["healthColorMode"] = "CLASS",
                    ["healthGradient"] = false,
                    ["healthText"] = "NONE",
                    ["healthTextSize"] = 10,
                    ["height"] = 76,
                    ["hideBlizzard"] = false,
                    ["iconSize"] = 12,
                    ["indicatorSize"] = 6,
                    ["maxDebuffs"] = 3,
                    ["maxGroups"] = 1,
                    ["nameClassColor"] = true,
                    ["nameLength"] = 8,
                    ["nameSize"] = 11,
                    ["onlyDispellable"] = true,
                    ["outOfRangeAlpha"] = 0.45,
                    ["powerHeight"] = 3,
                    ["rangeFade"] = true,
                    ["shieldColor"] = {
                        ["b"] = 0.3254901961,
                        ["g"] = 0.462745098,
                        ["r"] = 0.05882352941,
                    },
                    ["shieldColorBar"] = true,
                    ["showDebuffs"] = false,
                    ["showDispelText"] = true,
                    ["showIndicators"] = true,
                    ["showLeader"] = false,
                    ["showPower"] = true,
                    ["showRaidIcon"] = false,
                    ["showReady"] = true,
                    ["showRole"] = true,
                    ["singleColor"] = {
                        ["b"] = 0.1843137255,
                        ["g"] = 0.1843137255,
                        ["r"] = 0.1843137255,
                    },
                    ["slotCooldown"] = true,
                    ["slotSize"] = 14,
                    ["slots"] = {
                        ["BL1"] = "16237, *15359",
                        ["BL2"] = "",
                        ["BR1"] = "48068, 61301, 48441, *53601",
                        ["BR2"] = "66922, 56161, 48443",
                        ["TC"] = "!*6788",
                        ["TL1"] = "",
                        ["TL2"] = "",
                        ["TR1"] = "*49284, 48111, 53251, 53563",
                        ["TR2"] = "48451",
                    },
                    ["spacing"] = 0,
                    ["targetHighlight"] = true,
                    ["threatHighlight"] = true,
                    ["threatStyle"] = "BORDER",
                    ["where"] = {
                        ["arena"] = false,
                        ["battleground"] = false,
                        ["none"] = false,
                        ["party"] = true,
                        ["raid10"] = true,
                        ["raid20"] = true,
                        ["raid25"] = true,
                        ["raid40"] = true,
                    },
                    ["width"] = 119,
                },
                ["qol"] = {
                    ["classColor"] = false,
                    ["classPortrait"] = false,
                    ["eliteFrame"] = 1,
                    ["healthFmt"] = 1,
                    ["nameBgHidden"] = false,
                    ["nameColor"] = false,
                    ["powerFmt"] = 1,
                    ["shortNum"] = true,
                    ["textSize"] = 11,
                },
                ["qolMigrated"] = true,
                ["raid"] = {
                    ["aggro"] = true,
                    ["aggroColor"] = {
                        ["b"] = 0.1,
                        ["g"] = 0.15,
                        ["r"] = 1,
                    },
                    ["aggroStyle"] = "BAR",
                    ["areas"] = {
                        ["BC"] = {
                            ["grow"] = "CENTER",
                            ["max"] = 4,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {},
                        },
                        ["BL"] = {
                            ["grow"] = "RIGHT",
                            ["max"] = 3,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {
                                [1] = {
                                    ["all"] = true,
                                    ["id"] = 16237,
                                },
                                [2] = {
                                    ["all"] = true,
                                    ["id"] = 15359,
                                },
                                [3] = {
                                    ["all"] = true,
                                    ["id"] = 25771,
                                },
                            },
                        },
                        ["BR"] = {
                            ["grow"] = "LEFT",
                            ["max"] = 6,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {
                                [1] = {
                                    ["id"] = 48068,
                                    ["own"] = true,
                                },
                                [2] = {
                                    ["id"] = 61301,
                                    ["own"] = true,
                                },
                                [3] = {
                                    ["id"] = 48441,
                                    ["own"] = true,
                                },
                                [4] = {
                                    ["all"] = true,
                                    ["id"] = 53601,
                                },
                                [5] = {
                                    ["id"] = 66922,
                                    ["own"] = true,
                                },
                                [6] = {
                                    ["id"] = 56161,
                                    ["own"] = true,
                                },
                                [7] = {
                                    ["id"] = 48443,
                                    ["own"] = true,
                                },
                            },
                        },
                        ["C"] = {
                            ["grow"] = "CENTER",
                            ["max"] = 4,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {
                                [1] = {
                                    ["all"] = true,
                                    ["id"] = 70337,
                                },
                                [2] = {
                                    ["all"] = true,
                                    ["id"] = 69409,
                                },
                                [3] = {
                                    ["all"] = true,
                                    ["id"] = 70126,
                                },
                                [4] = {
                                    ["all"] = true,
                                    ["id"] = 70541,
                                },
                                [5] = {
                                    ["all"] = true,
                                    ["id"] = 69065,
                                },
                                [6] = {
                                    ["all"] = true,
                                    ["id"] = 71289,
                                },
                                [7] = {
                                    ["all"] = true,
                                    ["id"] = 66013,
                                },
                                [8] = {
                                    ["all"] = true,
                                    ["id"] = 68980,
                                },
                                [9] = {
                                    ["all"] = true,
                                    ["id"] = 70157,
                                },
                                [10] = {
                                    ["all"] = true,
                                    ["id"] = 37727,
                                },
                                [11] = {
                                    ["all"] = true,
                                    ["id"] = 65950,
                                },
                                [12] = {
                                    ["all"] = true,
                                    ["id"] = 66237,
                                },
                                [13] = {
                                    ["all"] = true,
                                    ["id"] = 66197,
                                },
                                [14] = {
                                    ["all"] = true,
                                    ["id"] = 67574,
                                },
                                [15] = {
                                    ["all"] = true,
                                    ["id"] = 66823,
                                },
                                [16] = {
                                    ["all"] = true,
                                    ["id"] = 66406,
                                },
                                [17] = {
                                    ["all"] = true,
                                    ["id"] = 74562,
                                },
                                [18] = {
                                    ["all"] = true,
                                    ["id"] = 74567,
                                },
                                [19] = {
                                    ["all"] = true,
                                    ["id"] = 74792,
                                },
                                [20] = {
                                    ["all"] = true,
                                    ["id"] = 74795,
                                },
                                [21] = {
                                    ["all"] = true,
                                    ["id"] = 70215,
                                },
                                [22] = {
                                    ["all"] = true,
                                    ["id"] = 70911,
                                },
                            },
                        },
                        ["CL"] = {
                            ["grow"] = "RIGHT",
                            ["max"] = 6,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {
                                [1] = {
                                    ["all"] = true,
                                    ["id"] = 33206,
                                },
                                [2] = {
                                    ["all"] = true,
                                    ["id"] = 20236,
                                },
                                [3] = {
                                    ["all"] = true,
                                    ["id"] = 70940,
                                },
                                [4] = {
                                    ["all"] = true,
                                    ["id"] = 10060,
                                },
                                [5] = {
                                    ["all"] = true,
                                    ["id"] = 10278,
                                },
                                [6] = {
                                    ["all"] = true,
                                    ["id"] = 29166,
                                },
                                [7] = {
                                    ["all"] = true,
                                    ["id"] = 75494,
                                },
                                [8] = {
                                    ["all"] = true,
                                    ["id"] = 1038,
                                },
                                [9] = {
                                    ["all"] = true,
                                    ["id"] = 26470,
                                },
                                [10] = {
                                    ["all"] = true,
                                    ["id"] = 47883,
                                },
                                [11] = {
                                    ["all"] = true,
                                    ["id"] = 1044,
                                },
                                [12] = {
                                    ["all"] = true,
                                    ["id"] = 6940,
                                },
                                [13] = {
                                    ["all"] = true,
                                    ["id"] = 47788,
                                },
                                [14] = {
                                    ["all"] = true,
                                    ["id"] = 49016,
                                },
                                [15] = {
                                    ["all"] = true,
                                    ["id"] = 50720,
                                },
                            },
                        },
                        ["CR"] = {
                            ["grow"] = "LEFT",
                            ["max"] = 4,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {},
                        },
                        ["TC"] = {
                            ["grow"] = "CENTER",
                            ["max"] = 3,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {
                                [1] = {
                                    ["all"] = true,
                                    ["debuff"] = true,
                                    ["id"] = 6788,
                                },
                                [2] = {
                                    ["all"] = true,
                                    ["id"] = 34477,
                                },
                                [3] = {
                                    ["all"] = true,
                                    ["id"] = 57933,
                                },
                            },
                        },
                        ["TL"] = {
                            ["grow"] = "RIGHT",
                            ["max"] = 4,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {
                                [1] = {
                                    ["all"] = true,
                                    ["id"] = 69762,
                                },
                                [2] = {
                                    ["all"] = true,
                                    ["id"] = 71340,
                                },
                                [3] = {
                                    ["all"] = true,
                                    ["id"] = 72151,
                                },
                                [4] = {
                                    ["all"] = true,
                                    ["id"] = 69766,
                                },
                                [5] = {
                                    ["all"] = true,
                                    ["id"] = 65686,
                                },
                                [6] = {
                                    ["all"] = true,
                                    ["id"] = 65684,
                                },
                                [7] = {
                                    ["all"] = true,
                                    ["id"] = 72549,
                                },
                            },
                        },
                        ["TR"] = {
                            ["grow"] = "LEFT",
                            ["max"] = 6,
                            ["on"] = true,
                            ["size"] = 14,
                            ["spells"] = {
                                [1] = {
                                    ["id"] = 48066,
                                    ["own"] = true,
                                },
                                [2] = {
                                    ["all"] = true,
                                    ["id"] = 49284,
                                },
                                [3] = {
                                    ["id"] = 48111,
                                    ["own"] = true,
                                },
                                [4] = {
                                    ["id"] = 53251,
                                    ["own"] = true,
                                },
                                [5] = {
                                    ["all"] = true,
                                    ["id"] = 53563,
                                },
                                [6] = {
                                    ["id"] = 48451,
                                    ["own"] = true,
                                },
                            },
                        },
                    },
                    ["auraColors"] = {
                        [1] = {
                            ["all"] = false,
                            ["b"] = 0.3254901961,
                            ["g"] = 0.462745098,
                            ["id"] = 48066,
                            ["own"] = true,
                            ["r"] = 0.05882352941,
                        },
                        [2] = {
                            ["all"] = false,
                            ["b"] = 0.9,
                            ["g"] = 0.3,
                            ["id"] = 48441,
                            ["own"] = true,
                            ["r"] = 0.9,
                        },
                    },
                    ["bgAlpha"] = 1,
                    ["bgClassColor"] = false,
                    ["bossCustom"] = "",
                    ["bossDebuffs"] = false,
                    ["bossOff"] = true,
                    ["bossSize"] = 22,
                    ["castAlpha"] = 0.5,
                    ["castColor"] = {
                        ["b"] = 1,
                        ["g"] = 0.85,
                        ["r"] = 0.6,
                    },
                    ["castHighlight"] = false,
                    ["classColor"] = true,
                    ["debuffColorBar"] = true,
                    ["debuffPos"] = "CENTER",
                    ["debuffSize"] = 18,
                    ["dispelHighlight"] = true,
                    ["dyn"] = "26470, 75494, 47883, 1044, 1038, 20236, 70940, 10278, 6940, 29166, 47788, 10060, 33206, 49016, 50720, 57933",
                    ["dynMax"] = 6,
                    ["dynPerRow"] = 3,
                    ["dynSize"] = 14,
                    ["enable"] = true,
                    ["filter"] = true,
                    ["flat"] = true,
                    ["groupSpacing"] = 0,
                    ["growth"] = "DOWN",
                    ["healAlpha"] = 0.5,
                    ["healHots"] = true,
                    ["healMineColor"] = {
                        ["b"] = 0.5,
                        ["g"] = 1,
                        ["r"] = 0.2,
                    },
                    ["healOtherColor"] = {
                        ["b"] = 1,
                        ["g"] = 0.8,
                        ["r"] = 0.3,
                    },
                    ["healOthers"] = true,
                    ["healPrediction"] = true,
                    ["healWindow"] = 4,
                    ["healthColorMode"] = "CLASS",
                    ["healthGradient"] = false,
                    ["healthText"] = "NONE",
                    ["healthTextSize"] = 10,
                    ["height"] = 50,
                    ["hideBlizzard"] = true,
                    ["iconSize"] = 12,
                    ["indicatorSize"] = 6,
                    ["maxDebuffs"] = 3,
                    ["maxGroups"] = 5,
                    ["nameClassColor"] = true,
                    ["nameLength"] = 8,
                    ["nameSize"] = 11,
                    ["onlyDispellable"] = true,
                    ["outOfRangeAlpha"] = 0.45,
                    ["powerHeight"] = 3,
                    ["rangeFade"] = true,
                    ["shieldColor"] = {
                        ["b"] = 0.3254901961,
                        ["g"] = 0.462745098,
                        ["r"] = 0.05882352941,
                    },
                    ["shieldColorBar"] = true,
                    ["showDebuffs"] = false,
                    ["showDispelText"] = true,
                    ["showIndicators"] = true,
                    ["showLeader"] = false,
                    ["showPower"] = true,
                    ["showRaidIcon"] = false,
                    ["showReady"] = true,
                    ["showRole"] = true,
                    ["singleColor"] = {
                        ["b"] = 0.1843137255,
                        ["g"] = 0.1843137255,
                        ["r"] = 0.1843137255,
                    },
                    ["slotCooldown"] = true,
                    ["slotSize"] = 14,
                    ["slots"] = {
                        ["BL1"] = "16237, *15359",
                        ["BL2"] = "",
                        ["BR1"] = "48068, 61301, 48441, *53601",
                        ["BR2"] = "66922, 56161, 48443",
                        ["TC"] = "!*6788",
                        ["TL1"] = "",
                        ["TL2"] = "",
                        ["TR1"] = "*49284, 48111, 53251, 53563",
                        ["TR2"] = "48451",
                    },
                    ["spacing"] = 0,
                    ["targetHighlight"] = true,
                    ["threatHighlight"] = true,
                    ["threatStyle"] = "BORDER",
                    ["where"] = {
                        ["arena"] = false,
                        ["battleground"] = false,
                        ["none"] = true,
                        ["party"] = true,
                        ["raid10"] = true,
                        ["raid20"] = true,
                        ["raid25"] = true,
                        ["raid40"] = true,
                    },
                    ["width"] = 100,
                },
                ["refH"] = 984.6153926956,
                ["refW"] = 1750.427473725452,
                ["skin"] = {
                    ["bars"] = false,
                    ["bgAlpha"] = 0.5,
                    ["buttonSize"] = 38,
                    ["hideHotkey"] = false,
                    ["hideMacro"] = false,
                    ["hotkeyPos"] = "TOPRIGHT",
                    ["sizeVer"] = 6,
                },
            },
        },
    },
}
