# Sepulchers Circle — permanent development requirements

Read this file before changing code, assets, UI, data, packaging or release infrastructure. It is the project owner's standing specification, not a suggestion. Apply it to Sepulcher Maps, the Update Companion and future Sepulchers Circle addons. Explicit newer owner instructions supersede conflicting older requirements; update this file when that happens. Do not silently remove features or change agreed behavior.

## Product principles
- Seamless integration, modern behavior, easy on the eyes, extremely lightweight, authentic World of Warcraft artwork.
- Prefer native Blizzard map/UI frames, fonts, textures, tooltips and conventions. No generic flat UI in-game, unnecessary assets, clutter, popups or large dependency libraries. Use restrained gold accents and a green waypoint arrow.
- Native Blizzard compatibility is mandatory. Never override unrelated UI, corrupt layout settings, or interfere with native Edit Mode. Respect game sandbox and combat restrictions.
- Event-driven work, pooled/reused frames, no continuous background scans, no needless per-frame updates. Stop addon timers when hidden or disabled. Measure actual CPU/memory; do not claim targets as results.
- Original implementation; Leatrix Maps is a functional reference, not a source to redistribute.

## Sepulcher Maps
Target: WoW Forever (verify client interface/API against actual build; initial interface 16001). Standalone addon folder SepulcherMaps. Slash commands /sm and /sepulchermaps; /sm reset restores default window layout.
- Fast, responsive cursor-centered wheel zoom (initial tuning 45% per notch), bounded pan and no jumps, blank-map drift or pan at zoom limits. Every zone/continent/world/dungeon map transition and map opening starts at 100% fit. Never persist zoom or pan coordinates, including per-zone state. Clear obsolete saved zoom state during migration.
- Windowed map moves by dragging its title bar and resizes by dragging its lower-right corner. Save screen position and dimensions, not zoom. Keep art aspect ratio, dynamically refit the canvas; do not scale text and whole UI merely to resize. Preserve native fullscreen and quest-log behavior.
- When inside a dungeon, open the current floor by default when native map data exists. Right-click out to its associated outdoor zone, then continent/world using native parent navigation. Missing dungeon/floor/parent data must be explicitly tracked; no fake coordinates or maps.
- Custom waypoints: green arrow button directly on the map toggles functionality, muted when disabled; Shift+right-click to place/relocate; right-click marker to remove. Hide visuals and stop associated work when disabled. Preserve Blizzard's own waypoints. Avoid extra floating UI.
- Player and cursor coordinates unobtrusive; settings compact and accessible from map. Adjustable opacity (100% default).
- Remaining agreed scope: reveal unexplored areas, adjustable subtle shading for undiscovered areas, flight master pins, dungeon/raid entrance pins, dungeon interior maps, boat/zeppelin routes, zone level ranges, zoom-aware icon visibility. Verify all dataset coverage for Forever. Contextual, low-clutter presentation and faction-appropriate flight master icons.
- Feature toggles and settings persist; preserve SavedVariables and migrations. Current implemented status is recorded separately in changelog/release notes; scope here does not imply features have shipped.

## Native Edit Mode (non-negotiable across all addons)
- Check native EditModeManagerFrame:IsEditModeActive() and use supported EditMode.Enter / EditMode.Exit events when available; verify APIs against Forever.
- While Edit Mode is active, suspend custom movement, resizing, zoom interception, waypoint interactions, overlays, coordinate timers and layout restoration. Do not fight Blizzard's own handlers or force a competing layout.
- If Blizzard manages a frame through Edit Mode, yield its placement/size to Blizzard. Never overwrite its saved layouts or patch the manager itself. Respect save, cancel, switching layouts, reload and combat.
- Test entering/exiting Edit Mode, map open/closed, moving/resizing and native layout save/cancel. Automated tests alone cannot establish in-game compatibility.

## Sepulchers Circle - Update Companion
- Companion is supporting infrastructure, not the main product. Keep it simple and prioritize map/addon development.
- GUI-first: double-click to open, graphical path selection, no terminal for normal use, readable modern layout, high-DPI/responsive controls, no clipping. Primary verified user environment: CachyOS x86-64 / KDE Plasma. Test Wayland/Dolphin on actual target where possible. Windows support can be maintained but is not a reason to delay Linux.
- Branded compass icon: gold with green accent; use in application, window/taskbar, app menu and visible Dolphin .desktop launcher. Raw ELF files have generic icons; hide implementation binary where practical. A relocatable launcher and registration must remain usable after updates.
- One companion manages the whole ecosystem: shared root addon-catalog.json, per-addon repository, folder, release/version and installation validation. Adding a catalog entry must not require a new companion release. Never auto-install new uninstalled addons without consent. Maps initial-install exception only. Per-addon failures must not block other updates.
- Self-update the companion in place from GitHub, preserving settings and launcher/icon; validate official assets and SHA-256, keep rollback backup, restart safely. Separate companion and addon versions; never downgrade or overwrite unrelated files.
- Download and install validated ZIPs safely; reject path traversal and unexpected folders, preserve settings and backups. Do not install addon files while WoW is running. No tokens or credentials needed for public releases. No permanent background service required; optional watch mode only.
- In-game update status/request UI communicates through SavedVariables and generated status files; WoW Lua cannot download/write its own source. Explain reload/logout/closed-game requirements accurately.
- No repeated archive downloads for routine updates. Publish versioned GitHub Releases so installed companion can update itself and all registered addons.

## Development & release discipline
- Source of truth: this repository and standing guide. Commit directly to main as the owner requested; do not open pull requests. Use one atomic versioned commit, review changes, retain CI validation before publication, and keep main stable. Update this guide when requirements change; record actual shipped functionality and known limitations.
- CI must validate Lua syntax, Go tests/vet, packaging, and version consistency before publishing. Do not overwrite immutable published releases. Release-request.json is the trigger for normal future releases; see RELEASES.md for the procedure and initial bootstrap.
- Addon tags v<version> with asset <Folder>-v<version>.zip and matching TOC version; mark alpha/beta/rc as prereleases. Companion tags companion-v<version> with raw Linux x64 asset Sepulchers-Circle-Update-Companion-v<version>-Linux-x64 and GitHub SHA-256 metadata. Do not confuse raw self-update binary with initial installation archive.
- Report honestly whether files were committed, workflows passed, releases published, and live/in-game testing performed. Do not claim automated tests are real WoW or CachyOS testing. No need to ask the owner to reconfirm standing requirements.

## Branding
Use the Sepulchers Circle guild crest for the organization and the separate cartography emblem for Sepulcher Maps. Store project-specific artwork in the repository. Future addons should have distinct Warcraft-inspired artwork while retaining the shared gold/stone visual identity. Keep large branding assets outside addon packages unless used in-game. Update GitHub organization avatar and repository social preview through their respective settings when needed.

## Loading-screen artwork (removed)
- Owner explicitly cancelled the loading-screen artwork feature. Do not replace actual loading screens, add loading-screen previews, or restore the Art button or related settings. No loading-screen artwork is in scope for any future release unless explicitly requested again. Actual navigable dungeon floor maps are a separate feature and remain required.

## Blizzard compliance — mandatory release gate
- Blizzard's applicable EULA, Terms of Use, UI Add-On Development Policy and client restrictions take precedence over every requested feature. Review them before implementing or releasing new behavior; remove any prohibited feature, and withhold uncertain functionality until clarified. A callable API is not proof of authorization or a guarantee against enforcement.
- Official references: https://us.forums.blizzard.com/en/wow/t/ui-add-on-development-policy/24534 and https://www.blizzard.com/en-gb/legal/08b946df-660a-40e4-a072-1fbde65173b1/blizzard-end-user-license-agreement . Recheck current versions and regional applicability. Blizzard's UI policy provides WoWUI@blizzard.com for questions.
- Keep addons free, source publicly readable, free of ads and in-game donation requests, appropriate to the game's rating, and without adverse performance or effects on other players. No automation of gameplay by the companion, protected action bypasses, restricted/secret data circumvention, injection, memory reading, client-file changes, or unauthorized asset redistribution. The companion is only an addon file manager; do not integrate gameplay controls.

## Zone level ranges and exploration data
- Display outdoor zone level ranges from the current Forever client's documented C_Map.GetMapLevels; never assume Retail level scaling or guess missing ranges. Use a small native font label, an independent toggle and event-driven refresh; hide on unknown/dungeon/continent maps, compact canvas, combat, Edit Mode and map close.
- Full exploration reveal and shading remain pending verified overlay data that may lawfully be used. The native GetExploredMapTextures API exposes explored areas only. Do not bypass this API or extract game archives to fill the gap. Native FlightPointDataProvider already handles faction-specific taxi pins; avoid duplicating them.

## Dungeon floor-plan fallback (Forever)
- On every normal map opening in a party dungeon, prefer the native actual player dungeon UiMap. If the normal player map APIs return an outdoor zone, use a separate static reference floor-plan panel from native shipped texture IDs only, automatically shown when its first floor is available. Keep normal world map and quest log intact. Right-click or Zone map closes the panel and returns to the native map; reopening starts at the first reference floor and 100% fit. Allow manual floor selection and bounded cursor zoom/pan; never persist view state.
- Do not represent a static floor as the player's actual floor or show misleading live location/waypoint markers. No restricted data, position reconstruction, client extraction or copied artwork. Withhold known mismatched layouts and fail closed on missing assets. Legacy map reference may differ from Forever geometry; make this clear. The initial ID-only dataset adapts factual tile references from MIT-licensed OpenMap with attribution, not their UI code or assets. `/sm dungeon` reports only unrestricted current instance identity and reference availability. Live verification is mandatory.

## Transport and entrance markers
- Display boat, zeppelin, airship and tram boarding locations and dungeon/raid reference entrances on outdoor world, continent and zone maps where native coordinate conversion is valid. Every transport marker names its departure and explicit next destination(s), including ordered multi-stop routes. Faction is an intended-access hint, not a hard restriction. Preserve native flight master pins; flight destinations, portals, precise sailing paths and live vehicle tracking require separately verified data and are not claimed by the initial implementation.
- Use static documented locations and ordinary map APIs only, never reconstruct restricted player locations. Use native atlases when present; letter fallback if missing. Reuse pins, group overlaps at wider zoom, hide during combat/Edit Mode/inside static floor plans, and no polling. Do not invent missing locations, destinations or timings. Attribute adapted MIT data. Native entrances take priority; avoid duplicating matching pins. Keep loading-screen artwork removed.

- All nine Forever-specific dungeon entrance locations must appear on their own zone/city maps and supported ancestors via native map rectangles or safe coordinate conversion; never drop unrelated nearby entrances. Left-click a dungeon entrance to open its verified native floor map or available static reference at 100% fit. For shared sites or clusters offer dungeon selection. Native pins retain their normal actions; match journal identity before adding click behavior. If no authentic/permissible map is available, explicitly report this instead of showing fake floor plans. Do not copy player-drawn maps without their creator's authorization. Right-click returns to the originating map when possible.
