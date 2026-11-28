# Ground navigation — Alpha 16 test release

Base: Alpha 15, source commit `06dd4b4d0e4a7f1612c95f06e7fa55ec9763ec29`, release index commit `8497298446ba853cb957d41bba1b303514484c52`.

## Behavior

The original, bounded Lua graph router finds the shortest connected path along manually verified walkable segments in the same zone or city. Links are bidirectional and join only at explicitly shared endpoints (rounded to six normalized decimals); crossings are not implicit junctions. Routes use map dimensions to weight edges and can snap endpoints to the graph within four yards. No unverified connector is drawn. Distance is a horizontal estimate, not measured terrain distance or an ETA. Exact duplicate links are rejected; a map can have at most 240 vertices and 480 links, and at most 64 maps can be authored locally. Existing optional ShortestPathForever WalkPath integration is preserved for locations without a local route. There is no gold straight-line fallback. The green waypoint remains and its tooltip reports missing route data or the calculated route. Current map, combat/Edit Mode guards and the existing visible-map refresh lifecycle remain in effect.

## Manual verified-link authoring

No bundled terrain or walkable-link dataset is supplied. For the first in-game test, manually walk a short path in Thunder Bluff or another city/zone. Note the public map cursor coordinates at each bend, bridge endpoint, or junction. Only enter links whose entire straight segment you have checked is walkable in both directions; add short segments at curves. Use the same coordinate pairs at junctions. Do not encode lifts, jumps, one-way drops, inaccessible paths, or crossing levels as a shared node.

With the corresponding map open outside combat and Edit Mode:

- `/sm nav` — display the number of locally stored links and syntax.
- `/sm nav link x1 y1 x2 y2` — manually enter a verified link using percentages (0–100), **not** normalized fractions. These are manually entered map points, not recorded player coordinates.
- `/sm nav clear confirm` — clear only the current map's links.

Set a normal waypoint on the mapped path with Shift+right-click. A verified route should appear green and follow the entered links. Set a destination outside the verified graph (and disable the optional provider) to verify that the marker persists with an unavailable-route tooltip and no misleading line. Test a crossing whose links do not share a node, a missing bridge link, and a route that loops around a barrier. These commands are development authoring tools, not a complete end-user navigation workflow.

## Limitations and release gate

No game archive extraction, network access, automatic movement, live path recording, or restricted-position inference. The authoring commands are explicit user actions and store only entered map coordinates in the existing SavedVariables. No automatic sharing. Standalone coverage requires a lawful, verified ground-link dataset; no whole-world coverage, terrain analysis, multi-floor routing, cross-map routing or ETA is claimed. The existing provider may offer broader coverage but remains optional. Data licensing and provenance must be reviewed before redistribution. The project owner approved publication of Alpha 16 for in-game testing. The release workflow must pass the full Lua 5.1 and companion validation before publication. All Lua files syntax checked with Lua 5.4, and ground-nav, waypoints, walk-route, alpha15, travel-pins and floor-markers tests passed locally. Full Lua 5.1 build and live testing remain outstanding. Marker visual polish is separate and unchanged.
