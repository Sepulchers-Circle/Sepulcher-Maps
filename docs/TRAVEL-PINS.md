# Travel and entrance pins — 0.1.3-alpha.1

31 reference entrance sites (classic and Forever-specific, dungeon and raid wings can share a site) and 27 boarding locations for 13 transport routes: boats, zeppelins, airships and Deeprun Tram. Hover to see departure, destination(s) in order and intended faction. The Menethil loop is directional. No live travel times or moving vehicles. Flight masters remain Blizzard's own pins; individual flight destinations and additional portals are not yet added. Native art atlas availability, world map rectangle projection and marker alignment need in-game testing; unavailable projection suppresses a marker. Entrance data includes approximate/shared locations, not guaranteed exact portals. Two independent settings toggles. Group nearby markers when zoomed out; mouseover group lists every stop. No polling, no external game modifications, no copied artwork. 

Static coordinate reference: MIT OpenMap Places.lua (blob 1891d4d7a6ae585625d9c3e9e08040f0175a311b); route labels and tram /way coordinates cross-checked with https://www.wowhead.com/forever/guide/flight-points-zeppelins-and-ships and https://foreverwow.com/boats-and-zeppelins/. License included in addon. This does not assert Blizzard endorsement. 

Test: hover Ratchet, Booty Bay, Menethil's two docks, Grom'gol towers, Dalaran and both tram endpoints; zoom and navigate world/continent/zone, toggle separately, compare actual entrance positions and native pin duplicates, combat/Edit Mode, close, and static dungeon floor overlay. No new companion release. Direct-to-main workflow at owner's request.

## Alpha 2 — Forever-specific entrances and map clicks
All nine new dungeon entries already existed in the dataset; map-local coordinates now project through public ancestor map rectangles before trying world coordinates. Unrelated nearby native pins no longer suppress them. Left-click opens a verified native journal dungeon UiMap or the existing static floor reference, if present; shared pins use a selection menu. Native click behavior remains in place for identity-matched native pins. New Forever interior maps are not guaranteed: public reports and the OpenMap data describe absent native art and separately permissioned player-drawn maps. No such artwork has been imported. If the client lacks both native and verified reference art, the click reports the missing map. Live coordinate placement, native pin click and client API behavior must be verified.

## Alpha 3 — Zone and city marker continuity
Direct world-coordinate conversion may return an ancestor or no position for a zone even when the continent projection works. Reuse the public normalized continent position of the static landmark and invert native map rectangles along the selected zone/city's parent chain. Map-local entries can project to an ancestor or a contained child. Reject unrelated continents, degenerate rectangles, and out-of-bounds results instead of clamping or guessing. The feature does not read player coordinates. Tests model direct conversion failure, ancestor results, nested maps, world overview and out-of-bounds rejection. Live client rectangle coverage and exact alignment remain unverified.

## Alpha 18 — marker sizing and transport factions
Small/Medium/Large max glyph sizes 23/29/35, rings 29/36/44 and cluster spacing 32/40/49. Saved selection defaults to Medium; changes apply immediately without changing map positions. Transport markers use blue Alliance, red Horde or original gold for neutral routes; mixed clusters stay gold. Native glyph artwork and Blizzard pins remain unchanged. Faction is an intended-access hint, not a restriction. In-game verification pending.

## Alpha 20 — combat presentation
Static custom markers and permitted dungeon entrance actions remain visible in combat. Native map mutation and new native pin hooks are deferred. Waypoint locations remain visible; walking route providers pause until combat ends. Edit Mode still suspends custom presentation.

## Unreleased — compact icons and faction visibility
Custom travel, flight and dungeon entrance pins are substantially smaller (12/16/20 glyph, 16/20/24 ring). Boss pins 14/18/22. Opposite-faction custom transport and fallback flight markers are hidden by default, configurable via Settings. Neutral routes remain visible. Native Blizzard and live player markers unchanged.
