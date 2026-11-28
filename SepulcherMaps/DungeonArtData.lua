local _, S = ...
-- Game map IDs (GetInstanceInfo), not UiMap IDs. These are legacy Blizzard
-- loading-screen filenames. Wide/HD variants are probes, not promises that
-- Forever ships the corresponding Retail artwork. Never ship copied BLPs.
local function entry(id, name, stems, aliases)
    return {id=id, name=name, stems=stems, aliases=aliases or {}}
end
S.DungeonArtData = {
    entry(389,"Ragefire Chasm",{"LoadScreenRFC","LoadScreenRagefireChasm"}),
    entry(36,"The Deadmines",{"LoadScreenDeadmines"},{"Deadmines"}),
    entry(43,"Wailing Caverns",{"LoadScreenWailingCaverns"}),
    entry(33,"Shadowfang Keep",{"LoadScreenShadowfangKeep"}),
    entry(34,"The Stockade",{"LoadScreenStormwindStockade","LoadScreenStockades"},{"Stormwind Stockade","Stockades","The Stockades"}),
    entry(48,"Blackfathom Deeps",{"LoadScreenBlackfathomDeeps"}),
    entry(90,"Gnomeregan",{"LoadScreenGnomeregan"}),
    entry(47,"Razorfen Kraul",{"LoadScreenRazorfenKraul"}),
    entry(189,"Scarlet Monastery",{"LoadScreenScarletMonastery"},{"Scarlet Monastery - Graveyard","Scarlet Monastery - Library","Scarlet Monastery - Armory","Scarlet Monastery - Cathedral"}),
    entry(70,"Uldaman",{"LoadScreenUldaman"}),
    entry(129,"Razorfen Downs",{"LoadScreenRazorfenDowns"}),
    entry(209,"Zul'Farrak",{"LoadScreenZulFarrak"}),
    entry(349,"Maraudon",{"LoadScreenMaraudon"}),
    entry(109,"The Temple of Atal'Hakkar",{"LoadScreenSunkenTemple"},{"Sunken Temple"}),
    entry(230,"Blackrock Depths",{"LoadScreenBlackrockDepths"}),
    entry(229,"Blackrock Spire",{"LoadScreenBlackrockSpire"},{"Lower Blackrock Spire","Upper Blackrock Spire"}),
}
