# Sepulcher Maps 0.1.3-alpha.15

## Changes
- Global native-managed waypoint and route rendering levels above terrain, including fog of war.
- Larger centered gold travel/entrance rings, aspect-fitted glyphs, missing-atlas fallback and stable zoom sizing.
- Flight master fallback with separate settings toggle, native taxi nodes first and 69 MIT-licensed static reference nodes when absent. Static discovery status is explicitly unknown.
- Contextual city/zone and dungeon menu for overlapping markers, based on native map links and child rectangles.
- Prefer permitted readable player positions on calibrated reference floors; retain the native display-only fallback when no readable position exists.

## Verification
Local Lua 5.4 syntax checks and targeted alpha15, travel-pins, waypoints and floor-markers mocked regressions passed. The existing Krol'dok artwork SHA-256 is unchanged. The release workflow must pass the full Lua 5.1 and companion suite before publishing.

## In-game checks required
1. Place waypoints and inspect direct and optional green route lines in discovered/undiscovered terrain, then zoom and resize.
2. Verify travel rings, icon alignment, tooltips, flight master discovery labels and no duplicate native pins in zones, cities and continents.
3. Check Ruins of Lordaeron/Undercity and other supported city/dungeon overlaps for both navigation choices.
4. Test Krol'dok Reference mode and Uldaman. If the player marker is absent, send /sm player and /sm dungeon outputs. No live position is claimed where the client withholds it.
5. Repeat combat/Edit Mode, resize, quest log and map close/reopen tests.

No companion version change. No live client validation is claimed.
