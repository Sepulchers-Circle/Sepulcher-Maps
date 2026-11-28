# Zone level ranges — 0.1.2-alpha.1

The map displays a small gold level range beside its existing toolbar for the viewed outdoor zone. Toggle **Zone level ranges** in `/sm`. Uses only the currently viewed map's documented C_Map.GetMapLevels and C_Map.GetMapInfo. No static data, background scans, game state changes or textures. Invalid or missing ranges, non-zone maps and very narrow canvases hide the label. Combat and Edit Mode suspend it; it refreshes on map changes, canvas resize, settings and resume. The native API may omit ranges on some Forever zones; live verification remains required.

Full unexplored-map reveal is deferred until a verified permissible dataset exists; the client exploration API supplies explored textures only. No attempt is made to circumvent that restriction. The native flight-point provider already offers faction-filtered taxi nodes.

API reference: https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/MapDocumentation.lua

Test in game: open outdoor zone map, navigate to continent and another zone, resize, toggle settings, enter/exit Edit Mode and combat, verify ranges against native data. No companion version bump.
