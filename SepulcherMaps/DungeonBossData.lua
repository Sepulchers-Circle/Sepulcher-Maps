local _,S=...
-- Approximate static locations from the owner-approved numbered map preview.
-- Coordinates normalized to the full 1002 x 668 reference paper, not Riverglades.
-- Source: owner-confirmed visual mockup, November 29, 2026.
-- Encounter names/type: https://wowbocho.com/forever/dungeon/kroldok/
-- Five main encounters and the distinct Toof bridge event; no unverified rare pins.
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
}
