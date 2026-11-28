# Alpha 14 — navigation and scaling test release

Owner-approved in-game testing build. Includes the pending waypoint anchor, once-per-second route refresh, single native coordinate panel, larger travel and entrance pins, native aspect-window sizing, and candidate floor identity changes. No companion update.

- Test Badlands and Uldaman with the quest log open, including old saved wide-window dimensions, resize, zoom and reopen.
- Inside Uldaman, verify current floor selection and native arrow visibility. Exact client artwork and allowed position rendering remain prerequisites.
- Shift-right-click a waypoint on a zone map. Verify anchor at multiple zoom levels, movement, arrival and right-click removal. Gold is direct direction; green is the optional documented ShortestPathForever walking route on matching maps. No automatic install or movement.
- Krol'dok illustration still has no verified position transform. Other maps lacking permitted positions do not get invented arrows.
- Standalone walking mesh is not included. Native entrance pins remain unchanged; addon pins are enlarged.

Floor candidate IDs adapted from MIT ForeverDungeonRoutes/Data/Floors.lua (blob 316a2dc1e82d6899389be75a0c56d9ee1971ffb8), notice in DungeonPlayerMap-LICENSE.txt. Optional routing API: https://github.com/cjber/shortest-path-forever/blob/main/docs/api.md.
