local _,S=...
-- Approximate static locations from the owner-approved numbered map preview.
-- Coordinates normalized to the full 1002 x 668 reference paper, not Riverglades.
-- Source: owner-confirmed visual mockup, November 29, 2026.
-- Encounter names/type: https://wowbocho.com/forever/dungeon/kroldok/
-- Five main encounters and the distinct Toof bridge event; no unverified rare pins.
-- Additional data from MIT ForeverDungeonRoutes, pinned tree fdc80043ead0784703a5d0636f509dbde5e0139c
-- Cross-checked with Forever 1.60.1.70862 encounter names/IDs and exact existing floor art.
-- Guide-derived approximate encounter positions; not verified exact spawns.
-- See DungeonBossData-LICENSE.txt and docs/DUNGEON-BOSS-DATA.md.
S.DungeonBossData={
    [3039]={
        ["kroldok-reference-v1"]={
            {1,"Slavecrusher Grox",.325,.676},
            {2,"Twilight Commander Zarmok",.397,.700},
            {3,"War Handler Ashka",.626,.520},
            {4,"Nar'gurk",.376,.568},
            {5,"Bossman Toof",.605,.451,"event"},
            {6,"Overlord Mugg",.676,.172},
        },
    },
    [3065]={ -- hallofthanes
        ["forever-1030651-v1"]={
            {1,"Faldrim Anvilmar",0.5029,0.6662},
            {2,"Infurnus",0.7207,0.4729},
            {3,"Plunder",0.5088,0.5183},
            {4,"Durgen Dirgehammer",0.5078,0.164},
        },
    },
    [2999]={ -- ruinsoflordaeron
        ["forever-1029991-v1"]={
            {1,"Witherfang",0.7012,0.3953},
            {2,"The Butcher",0.5889,0.7013},
            {3,"Viktor the Vile",0.376,0.6442},
            {4,"The Abandoned",0.4082,0.5198},
            {5,"Bjork",0.4023,0.3514},
            {6,"Rath'mael",0.4639,0.6223},
            {7,"Lordaeron Captain",0.3418,0.3777,"rare"},
        },
    },
    [2998]={ -- excavationsite
        ["forever-1029981-v1"]={
            {1,"Saltspine",0.5469,0.3953},
            {2,"Shadetooth",0.3174,0.4714},
            {3,"Highland Horror",0.0811,0.3734,"optional"},
            {4,"Relic Guardian",0.3369,0.6589},
        },
    },
    [2959]={ -- dalaran
        ["forever-1029591-v1"]={
            {3,"Arcane Anomaly",0.5322,0.8375},
            {4,"Mana Devourer",0.4141,0.7262},
            {5,"Fel Ancient",0.5186,0.5534},
            {6,"Mana Elemental",0.6738,0.5051},
            {7,"Unstable Sentinel",0.6152,0.4187},
            {8,"Shade of the Archmage",0.5127,0.2196},
        },
    },
    [2970]={ -- drownedcity
        ["forever-1029701-v1"]={
            {1,"Zul'Alai",0.7178,0.5622},
            {3,"Var'Taka",0.5146,0.7057},
            {6,"Captain Dreadrise",0.5449,0.3602},
            {7,"Deathless Guardians",0.3467,0.5168},
            {8,"Min'loth the Serpent",0.2002,0.5051},
        },
        ["forever-1029702-v1"]={
            {4,"Primeval Elemental",0.6719,0.5578,"optional"},
        },
    },
    [2994]={ -- alcazprison
        ["forever-1029941-v1"]={
            {1,"Tidemistress Ca'zass",0.3389,0.6881},
            {2,"Overseer Wrex",0.6504,0.3367},
            {6,"The Questioner",0.2461,0.1449},
        },
        ["forever-1029942-v1"]={
            {3,"Katerina the Cleaner",0.3809,0.5344},
            {5,"Blazeroar",0.6582,0.7086},
        },
    },
    [2974]={ -- blackmawhold
        ["forever-1029741-v1"]={
            {2,"Impaan the Imprisoner",0.4307,0.7116,"optional"},
            {3,"Bonesnout the Unbroken",0.6387,0.5769},
        },
        ["forever-1029742-v1"]={
            {1,"Withermaw",0.2344,0.4773},
        },
        ["forever-1029743-v1"]={
            {9,"Unbound Spirit",0.5547,0.3031},
        },
        ["forever-1029744-v1"]={
            {8,"Elder Shaman Bloodmane",0.4307,0.3529},
        },
        ["forever-1029745-v1"]={
            {5,"Blackmaw Behemoth",0.5645,0.3514},
        },
        ["forever-1029746-v1"]={
            {6,"Varrox Bleakhoof",0.582,0.5681},
        },
    },
    [3001]={ -- shapersterrace
        ["forever-1030011-v1"]={
            {1,"Titanosaur",0.1836,0.4422},
            {2,"Cinder",0.1582,0.675,"optional"},
            {3,"Ravasaur Hunters",0.6396,0.3807},
            {4,"Direhorn Matriarch",0.8369,0.5886},
            {5,"Thunderhoof",0.6338,0.7174},
            {6,"Venomridge",0.4219,0.6691},
            {7,"Bolt",0.4414,0.6471,"optional"},
            {8,"Snowtalon",0.1328,0.1977,"optional"},
            {9,"Vitrix",0.5283,0.3119,"optional"},
            {10,"Nanaya",0.7334,0.5695},
            {11,"King Op",0.9326,0.8785,"rare"},
        },
    },
    [33]={ -- shadowfang
        ["forever-310-v1"]={
            {1,"Rethilgore",0.6641,0.7219},
            {4,"Commander Springvale",0.2792,0.6045},
        },
        ["forever-311-v1"]={
            {2,"Razorclaw the Butcher",0.4973,0.2387},
            {3,"Baron Silverlaine",0.3006,0.768},
        },
        ["forever-313-v1"]={
            {7,"Fenrus the Devourer",0.5423,0.5291},
        },
        ["forever-315-v1"]={
            {8,"Wolf Master Nandos",0.5622,0.6259},
            {9,"Archmage Arugal",0.6803,0.3313},
        },
        ["forever-316-v1"]={
            {5,"Odo the Blindwatcher",0.5975,0.8192},
        },
    },
    [34]={ -- stockade
        ["forever-225-v1"]={
            {1,"Targorr the Dread",0.5021,0.2075},
            {2,"Dextren Ward",0.2192,0.2552},
            {4,"Kam Deepfury",0.6922,0.2984},
            {5,"Hamhock",0.7828,0.4582},
            {6,"Bazil Thredd",0.8545,0.5123},
        },
    },
    [36]={ -- deadmines
        ["forever-291-v1"]={
            {1,"Rhahk'Zor",0.3653,0.6173},
            {2,"Miner Johnson",0.5266,0.5019,"rare"},
            {3,"Sneed",0.5025,0.8664},
            {4,"Gilnid",0.6121,0.5957},
        },
        ["forever-292-v1"]={
            {5,"Mr. Smite",0.5527,0.2548},
            {6,"Captain Greenskin",0.6055,0.3765},
            {7,"Cookie",0.6758,0.4012,"optional"},
            {8,"Edwin VanCleef",0.6067,0.4487},
        },
    },
    [47]={ -- razorfenkraul
        ["forever-301-v1"]={
            {1,"Roogug",0.6637,0.4417},
            {2,"Aggem Thorncurse",0.8074,0.515},
            {3,"Death Speaker Jargba",0.8743,0.4178},
            {5,"Overlord Ramtusk",0.5719,0.3085},
            {7,"Agathelos the Raging",0.0798,0.6826},
            {9,"Charlga Razorflank",0.2186,0.2965},
        },
    },
    [48]={ -- blackfathom
        ["forever-221-v1"]={
            {1,"Ghamoo-ra",0.3301,0.6068},
            {2,"Lady Sarevess",0.1119,0.3942},
            {3,"Geilhast",0.545,0.5692},
        },
        ["forever-222-v1"]={
            {4,"Lorgus Jett",0.3806,0.3959},
            {7,"Twilight Lord Kelris",0.5245,0.7801},
            {8,"Aku'mai",0.8593,0.865},
        },
        ["forever-223-v1"]={
            {6,"Old Serra'kis",0.5881,0.3077,"optional"},
        },
    },
    [70]={ -- uldaman
        ["forever-230-v1"]={
            {1,"The Lost Dwarves",0.5838,0.9217},
            {2,"Revelosh",0.5339,0.7242},
            {3,"Ironaya",0.3703,0.7347},
            {4,"Obsidian Sentinel",0.2894,0.6},
            {5,"Ancient Stone Keeper",0.477,0.4429},
            {6,"Galgann Firehammer",0.2655,0.3202},
            {7,"Grimlok",0.2205,0.2604},
        },
        ["forever-231-v1"]={
            {8,"Archaedas",0.554,0.5093},
        },
    },
    [90]={ -- gnomeregan
        ["forever-226-v1"]={
            {1,"Grubbis",0.7747,0.6708},
        },
        ["forever-227-v1"]={
            {2,"Viscous Fallout",0.7589,0.4599},
            {3,"Electrocutioner 6000",0.2443,0.6798},
        },
        ["forever-228-v1"]={
            {4,"Crowd Pummeler 9-60",0.4331,0.8811},
        },
        ["forever-229-v1"]={
            {6,"Mekgineer Thermaplugg",0.3123,0.2962},
        },
    },
    [129]={ -- razorfendowns
        ["forever-300-v1"]={
            {1,"Plaguemaw the Rotting",0.4801,0.2007,"optional"},
            {2,"Tuten'kash",0.5918,0.3384},
            {3,"Mordresh Fire Eye",0.8593,0.4491},
            {4,"Glutton",0.3473,0.6721},
            {5,"Ragglesnout",0.528,0.6945,"rare"},
            {6,"Amnennar the Coldbringer",0.4431,0.6003},
        },
    },
    [189]={ -- sm_graveyard/sm_library/sm_armory/sm_cathedral
        ["forever-302-v1"]={
            {1,"Interrogator Vishas",0.7236,0.593},
            {4,"Bloodmage Thalnos",0.2402,0.5637},
        },
        ["forever-303-v1"]={
            {6,"Houndmaster Loksey",0.293,0.8433},
            {7,"Arcanist Doan",0.833,0.7467},
        },
        ["forever-304-v1"]={
            {8,"Herod",0.7864,0.1078},
        },
        ["forever-305-v1"]={
            {9,"High Inquisitor Whitemane",0.488,0.2785},
            {11,"High Inquisitor Fairbanks",0.5509,0.247,"optional"},
        },
    },
    [209]={ -- zulfarrak
        ["forever-219-v1"]={
            {2,"Theka the Martyr",0.5429,0.2664},
            {3,"Antu'sul",0.6445,0.2738},
            {4,"Witch Doctor Zum'rah",0.4424,0.1757},
            {5,"Nekrum Gutchewer",0.2969,0.1625},
            {6,"Shadowpriest Sezz'ziz",0.315,0.178},
            {8,"Hydromancer Velratha",0.2949,0.3807},
            {9,"Gahz'rilla",0.3125,0.407,"optional"},
            {12,"Chief Ukorz Sandscalp",0.4248,0.3338},
        },
    },
    [229]={ -- lowerblackrock/upperblackrock
        ["forever-251-v1"]={
            {4,"War Master Voone",0.5234,0.549},
            {6,"Shadow Hunter Vosh'gajin",0.555,0.6977},
            {7,"Mother Smolderweb",0.6211,0.7408},
        },
        ["forever-252-v1"]={
            {2,"Highlord Omokk",0.3857,0.5892},
        },
        ["forever-253-v1"]={
            {9,"Urok Doomhowl",0.4508,0.5452},
        },
        ["forever-1002297-v1"]={
            {20,"Warchief Rend Blackhand",0.4842,0.2551},
            {21,"The Beast",0.6349,0.3102},
            {22,"Lord Valthalak",0.6458,0.3736,"optional"},
            {23,"General Drakkisath",0.3462,0.5019},
        },
    },
    [230]={ -- blackrockdepths
        ["forever-242-v1"]={
            {1,"Bael'Gar",0.2532,0.5258},
            {2,"Lord Incendius",0.5636,0.3093},
            {3,"Fineous Darkvire",0.6339,0.2069},
            {4,"High Interrogator Gerstahn",0.4757,0.921},
            {5,"Houndmaster Grebmar",0.5285,0.5815},
            {6,"Lord Roccor",0.5576,0.6691},
            {7,"Ring of Law",0.5089,0.6547},
        },
        ["forever-243-v1"]={
            {8,"Pyromancer Loregrain",0.5405,0.9677},
            {9,"Warder Stilgiss",0.6025,0.6603,"rare"},
            {10,"General Angerforge",0.3648,0.833},
            {11,"Golem Lord Argelmach",0.3628,0.6456},
            {12,"Plugger Spazzring",0.4775,0.6574},
            {13,"Hurley Blackbreath",0.5132,0.6735},
            {14,"Phalanx",0.5283,0.6208},
            {15,"Ribbly Screwspigot",0.4961,0.6325,"optional"},
            {16,"Ambassador Flamelash",0.5415,0.4832},
            {18,"The Seven",0.5357,0.2446},
            {19,"Magmus",0.8032,0.1159},
            {20,"Emperor Dagran Thaurissan",0.9165,0.1145},
            {21,"Princess Moira Bronzebeard",0.915,0.146,"optional"},
            {22,"The Vault",0.6113,0.6764,"optional"},
        },
    },
    [329]={ -- stratholme
        ["forever-317-v1"]={
            {1,"Skul",0.5728,0.6518,"rare"},
            {2,"Hearthsinger Forresten",0.6056,0.3231},
            {3,"Postmaster Malown",0.708,0.396,"optional"},
            {4,"The Unforgiven",0.731,0.179},
            {5,"Timmy the Cruel",0.35,0.2511},
            {6,"Malor the Zealous",0.2984,0.4102},
            {7,"Crimson Hammersmith",0.078,0.46,"optional"},
            {8,"Cannon Master Willey",0.0382,0.4954},
            {9,"Archivist Galford",0.2774,0.7397},
            {10,"Balnazzar",0.2047,0.8205},
            {11,"Ezra Grimm",0.5728,0.7045,"optional"},
        },
        ["forever-318-v1"]={
            {12,"Nerub'enkan",0.5751,0.4578},
            {13,"Stonespine",0.6641,0.5105,"rare"},
            {14,"Baroness Anastari",0.7415,0.4578},
            {15,"Black Guard Swordsmith",0.72,0.495,"optional"},
            {16,"Maleki the Pallid",0.677,0.2135},
            {17,"Magistrate Barthilas",0.5684,0.1537},
            {18,"Ramstein the Gorger",0.4531,0.1959},
            {19,"Baron Rivendare",0.391,0.203},
        },
    },
    [349]={ -- maraudon
        ["forever-280-v1"]={
            {1,"Lord Vyletongue",0.3773,0.7011},
            {8,"Noxxion",0.3575,0.098},
            {9,"Razorlash",0.1663,0.3392},
        },
        ["forever-281-v1"]={
            {3,"Celebras the Cursed",0.2456,0.1385},
            {4,"Landslide",0.4125,0.4822},
            {5,"Princess Theradras",0.2545,0.7894},
            {6,"Rotgrip",0.4124,0.8145},
            {7,"Tinkerer Gizlock",0.5384,0.6666},
        },
    },
    [389]={ -- ragefire
        ["forever-213-v1"]={
            {1,"Oggleflint",0.6953,0.6484},
            {2,"Taragaman the Hungerer",0.4072,0.5737},
            {3,"Bazzalan",0.4199,0.8635},
            {4,"Jergosh the Invoker",0.3418,0.8167},
        },
    },
    [429]={ -- diremaul_east/diremaul_west/diremaul_north
        ["forever-235-v1"]={
            {14,"Guard Mol'dar",0.6946,0.7571},
            {15,"Stomper Kreeg",0.6078,0.6808},
            {16,"Guard Fengus",0.495,0.7781},
            {17,"Guard Slip'kik",0.2615,0.5566},
            {18,"Captain Kromcrush",0.3174,0.4998},
            {19,"Cho'Rush the Observer",0.32,0.304},
            {20,"King Gordok",0.3164,0.2648},
        },
        ["forever-236-v1"]={
            {7,"Tendris Warpwood",0.3318,0.531},
            {8,"Illyanna Ravenoak",0.2087,0.7794},
        },
        ["forever-237-v1"]={
            {9,"Magister Kalendris",0.3354,0.4454},
            {10,"Tsu'zee",0.3291,0.216,"rare"},
        },
        ["forever-238-v1"]={
            {11,"Immol'thar",0.3477,0.5727},
            {12,"Lord Hel'nurath",0.36,0.605,"optional"},
            {13,"Prince Tortheldrin",0.616,0.2296},
        },
        ["forever-239-v1"]={
            {1,"Pusillin",0.7839,0.4493},
            {2,"Lethtendris",0.4397,0.4773},
        },
        ["forever-240-v1"]={
            {3,"Hydrospawn",0.5333,0.7152},
            {4,"Zevrim Thornhoof",0.5716,0.7414},
            {6,"Alzzin the Wildshaper",0.5584,0.2842},
        },
    },
}
