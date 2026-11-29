local _, S = ...
-- Static public location reference data adapted from MIT-licensed OpenMap.
-- Source: https://github.com/openmap-world/openmap/blob/main/OpenMap/Data/Forever/Places.lua
-- Upstream blob: 1891d4d7a6ae585625d9c3e9e08040f0175a311b
-- World coordinates are ordinary static landmark coordinates, never player positions.
-- Some instance coordinates are shared entrance/ghost-return points; newer
-- map-local entries are approximate. See TravelData-LICENSE.txt.
S.TravelInstances = {
		{ 0, -231.0, 1571.6, { { 33, "Shadowfang Keep", false, 20, 30 } } },
		{ 0, -8762.4, 848.0, { { 34, "Stormwind Stockade", false, 24, 32 } } },
		{ 0, -11207.8, 1681.2, { { 36, "Deadmines", false, 17, 26 } } },
		{ 1, -751.1, -2209.2, { { 43, "Wailing Caverns", false, 15, 24 } } },
		{ 1, -4459.4, -1660.2, { { 47, "Razorfen Kraul", false, 29, 38 } } },
		{ 1, 4249.1, 748.4, { { 48, "Blackfathom Deeps", false, 24, 32 } } },
		{ 0, -6060.2, -2955.0, { { 70, "Uldaman", false, 41, 51 } } },
		{ 0, -5162.7, 931.6, { { 90, "Gnomeregan", false, 29, 38 } } },
		{ 0, -10170.1, -3996.0, { { 109, "Sunken Temple", false, 50, 60 } } },
		{ 1, -4662.9, -2535.9, { { 129, "Razorfen Downs", false, 37, 46 } } },
		{ 0, 2892.2, -811.3, { { 189, "Scarlet Monastery - Graveyard", false, 30, 38, "sm_graveyard" }, { 189, "Scarlet Monastery - Library", false, 33, 41, "sm_library" }, { 189, "Scarlet Monastery - Armory", false, 36, 44, "sm_armory" }, { 189, "Scarlet Monastery - Cathedral", false, 38, 46, "sm_cathedral" } } },
		{ 1, -6790.6, -2891.3, { { 209, "Zul'Farrak", false, 44, 54 } } },
		{ 0, -7522.5, -1233.0, { { 229, "Lower Blackrock Spire", false, 55, 60, "lowerblackrock" }, { 229, "Upper Blackrock Spire", false, 59, 60, "upperblackrock" }, { 409, "Molten Core", true, 60, 60 }, { 469, "Blackwing Lair", true, 60, 60 } } },
		{ 0, -7178.1, -928.6, { { 230, "Blackrock Depths", false, 52, 60 } } },
		{ 1, -4753.3, -3752.4, { { 249, "Onyxia's Lair", true, 60, 60 } } },
		{ 0, 1274.8, -2552.6, { { 289, "Scholomance", false, 58, 60 } } },
		{ 0, -11916.1, -1224.6, { { 309, "Zul'Gurub", true, 60, 60 } } },
		{ 0, 3392.3, -3378.5, { { 329, "Stratholme", false, 58, 60 } } },
		{ 1, -1432.7, 2925.0, { { 349, "Maraudon", false, 46, 55 } } },
		{ 1, 1816.8, -4423.4, { { 389, "Ragefire Chasm", false, 13, 18 } } },
		{ 1, -3908.0, 1130.0, { { 429, "Dire Maul - East", false, 54, 60, "diremaul_east" }, { 429, "Dire Maul - West", false, 56, 60, "diremaul_west" }, { 429, "Dire Maul - North", false, 56, 60, "diremaul_north" } } },
		{ 1, -8114.5, 1526.4, { { 509, "Ruins of Ahn'Qiraj", true, 60, 60 }, { 531, "Ahn'Qiraj Temple", true, 60, 60 } } },
		{ nil, 0.085, 0.593, { { 2959, "City of Dalaran", false, 28, 35 } }, map = 1416 },
		{ nil, 0.213, 0.278, { { 2970, "The Drowned City", false, 35, 42 } }, map = 1434 },
		{ nil, 0.386, 0.332, { { 2974, "Blackmaw Hold", false, 55, 60 } }, map = 1447 },
		{ nil, 0.753, 0.141, { { 2994, "Alcaz Prison", false, 48, 55 } }, map = 1445 },
		{ nil, 0.478, 0.562, { { 2998, "Excavation Site: Wetlands", false, 26, 33 } }, map = 1437 },
		{ nil, 0.725, 0.114, { { 2999, "Ruins of Lordaeron", false, 15, 22 } }, map = 1458 },
		{ nil, 0.481, 0.061, { { 3001, "Shaper's Terrace", false, 58, 60 } }, map = 1449 },
		{ nil, 0.375, 0.373, { { 3039, "Krol'dok Stronghold", false, 40, 47 } }, map = 2548 },
		{ nil, 0.277, 0.479, { { 3065, "The Hall of Thanes", false, 13, 20 } }, map = 1455 },
}
-- kind, departure, next stop(s), intended faction, continent, world x/y.
-- Directional route labels cross-checked with Wowhead Forever travel guide
-- updated 2026-11-24 and https://foreverwow.com/boats-and-zeppelins/.
S.TravelStops = {
    {"boat", "Ratchet", "Booty Bay", "Neutral", 1, -1005.6, -3841.6},
    {"boat", "Booty Bay", "Ratchet", "Neutral", 0, -14277.7, 582.9},
    {"zeppelin", "Grom'gol", "Orgrimmar", "Horde", 0, -12464.0, 231.6},
    {"zeppelin", "Orgrimmar", "Grom'gol", "Horde", 1, 1360.9, -4631.3},
    {"boat", "Menethil Harbor", "Theramore Isle", "Alliance", 0, -3905.2, -585.8},
    {"boat", "Theramore Isle", "Menethil Harbor", "Alliance", 1, -4016.4, -4740.6},
    {"boat", "Rut'theran Village", "Auberdine", "Alliance", 1, 8532.0, 1023.7},
    {"boat", "Auberdine", "Rut'theran Village", "Alliance", 1, 6594.4, 759.8},
    {"zeppelin", "Grom'gol", "Undercity", "Horde", 0, -12406.9, 211.8},
    {"zeppelin", "Undercity", "Grom'gol", "Horde", 0, 2062.6, 235.3},
    {"zeppelin", "Orgrimmar", "Undercity", "Horde", 1, 1318.1, -4658.0},
    {"zeppelin", "Undercity", "Orgrimmar", "Horde", 0, 2062.4, 293.0},
    {"boat", "Feathermoon Stronghold", "Forgotten Coast", "Alliance", 1, -4197.3, 3286.6},
    {"boat", "Forgotten Coast", "Feathermoon Stronghold", "Alliance", 1, -4347.8, 2444.4},
    {"boat", "Menethil Harbor", "Southshore; then Auberdine", "Alliance", 0, -3709.5, -575.1},
    {"boat", "Southshore", "Auberdine; then Menethil Harbor", "Alliance", 0, -1102.6, -554.7},
    {"boat", "Auberdine", "Menethil Harbor; then Southshore", "Alliance", 1, 6406.2, 823.1},
    {"boat", "Steamwheedle Port", "Powderfuse Port", "Neutral", 1, -6932.6, -4950.8},
    {"boat", "Powderfuse Port", "Steamwheedle Port", "Neutral", 0, -8232.3, -5800.8},
    {"airship", "Dalaran", "Valanaar Skydocks", "Alliance", 0, 544.8, 424.2},
    {"airship", "Valanaar Skydocks", "Dalaran", "Alliance", 2991, 1848.3, 569.1},
    {"airship", "Skywatcher Plateau", "Valanaar Skydocks", "Horde", 1, -802.0, 366.5},
    {"airship", "Valanaar Skydocks", "Skywatcher Plateau", "Horde", 2991, 1952.5, 1019.1},
    {"boat", "Auberdine", "Stormwind Harbor", "Alliance", 1, 6548.3, 942.2},
    {"boat", "Stormwind Harbor", "Auberdine", "Alliance", 0, -8654.5, 1344.4},
    {"tram", "Ironforge", "Stormwind City", "Alliance", nil, .636, .293, map=1426},
    {"tram", "Stormwind City", "Ironforge", "Alliance", nil, .696, .303, map=1453},
}
