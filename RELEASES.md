# Releases and updater infrastructure

Standing product requirements: [AGENTS.md](AGENTS.md). Read them before changing any addon or companion.

## Initial source import
The complete Maps Alpha 5 and Companion v0.4.0 source files have been imported directly into Git. No bootstrap source archive is required. CI generates the embedded addon ZIP from the checked-in Lua source before compiling the companion.

Repository Actions must be enabled and the publishing job must be allowed `contents: write`. The workflow requests that permission only for publication; build jobs have read access. No personal access token is needed. Follow organization policy for approving workflows.

## Normal future releases
1. Prepare changes to the relevant addon or companion and its tests. Review before a single atomic commit directly to `main`; no pull requests.
2. Bump the corresponding source version: `SepulcherMaps/SepulcherMaps.toc` (and matching Lua version if applicable) or `selfupdate.go` (companion version). Update `release-request.json` to match. Keep the unchanged product's version unchanged.
3. Commit the version bump and source changes directly to `main`. A push changing release-request.json triggers automated validation and publishing; failure blocks publication. The Actions tab also permits a manual run on main. Never report a release as available until its published tag and asset are verified.
4. The build validates versions, Lua syntax, Python syntax, Go tests and vet; packages exactly the addon folder and embeds it in the built Linux x64 companion. A failed build cannot publish.
5. The publish job creates drafts, checks GitHub asset size and SHA-256 metadata, then publishes. Existing published versions are not overwritten. A failed digest check leaves a draft for review; resolve the issue before deleting/retrying that draft. Keep alpha/beta releases marked prerelease.
6. The installed companion checks the public release feed. Use **Check companion / Update companion** to update the app itself; use the development channel for Maps alpha/beta updates. Only publish new versions when intentionally shipping.

## Artifact contract
| Product | Tag | Release asset |
|---|---|---|
| Maps | v0.1.0-alpha.5 | SepulcherMaps-v0.1.0-alpha.5.zip |
| Companion | companion-v0.4.0 | Sepulchers-Circle-Update-Companion-v0.4.0-Linux-x64 |
The companion self-update requires the raw ELF executable, not the tar.gz. GitHub provides the asset digest. No binary downloads or manual extraction should be required for routine updates after the initial release.

## Future addons
Register a repository and its unique addon folder in [addon-catalog.json](addon-catalog.json). Keep repositories under Sepulchers-Circle, use matching TOC versions and release ZIPs, and follow AGENTS.md. Each project can publish independently through its own CI. The companion discovers the catalog on checks; it updates installed catalog entries without requiring its own version bump. No silent installations.

## Verification
The initial CI setup is not proof that the first release exists. Confirm both release tags/assets and live updating in the installed companion. Separately test the addon in WoW Forever, especially zoom and native Edit Mode, and the companion in CachyOS/KDE. Keep release notes honest about remaining issues.

When only Maps changes, retain the current companion's pinned `bootstrapVersion` and build its embedded ZIP from that published Maps tag; do not republish its existing version. When intentionally releasing a new companion version, update `bootstrapVersion` to the desired Maps version.

## Release index (companion v0.4.1)
After publishing both requested products, CI regenerates `release-index.json` from actual published release asset metadata (including digests and sizes), then updates only that file on main. The raw GitHub URL is the companion's primary discovery source, independent of anonymous REST quotas. Index-only commits do not trigger a build loop. Older registered repositories without an index use normal REST discovery on HTTP 404 only. Missing/corrupt index metadata is not treated as a successful update check. If v0.4.0 cannot self-update because REST is blocked, download the raw v0.4.1 Linux x64 binary once and replace the existing executable, preserving its original location/name and executable permission. No changes to installed addon or companion configuration.

## Companion v0.4.2 monitoring
Optional monitoring now checks every 30 minutes, or 60 minutes after failure, only while the GUI is open. The former SavedVariables modification-time trigger is removed; queued requests are read during the next check. CLI watch uses the same periodic cadence. Manual checks and startup checks remain available. Indexed repositories use the raw verified release index rather than the anonymous REST feed.

## Companion v0.4.3 — startup/manual only
Supersedes v0.4.2 monitoring: the checkbox, periodic scheduler and CLI watch option are removed. Startup performs one check for configured addons and one for the companion; subsequent checks or updates are explicit actions only. No retry timers or folder/channel-change polling. In-game queued requests are visible on the next permitted check. Maps alpha 13 only corrects the old in-game watch-mode instruction.

## Companion v0.4.4 — manual check cooldown
Both check buttons share a local 60-second cooldown following completed operations, including startup and failures. Countdown expiration only re-enables buttons; never polls. Confirmed installs are still immediate. KDE fallback enforces the same check interval. Also removes duplicated GUI source left by the unpublished v0.4.3 build; no validation skipped.

## Companion v0.4.5 — manual-only networking
Removes all automatic GUI launch/restart checks in GTK and KDE. Checks and confirmed installs are explicit. Metadata requests expire after 10 seconds; asset downloads are paced at 256 KiB/s with a 180-second total deadline. Connection/TLS timeouts are 5 seconds, response headers 8 seconds. Existing verification and local cooldown are preserved. Application read pacing is not a system-wide bandwidth guarantee; live connection testing is outstanding.

## Maps Alpha 18 — marker preferences and dungeon arrow compatibility
Persistent Small/Medium/Large sizes for custom travel markers, faction-colored transport rings, and Classic player arrow texture compatibility for supported calibrated reference maps. Existing native Blizzard pins remain unchanged. Prior CI passed on the feature commit; release CI must pass again before publication. In-game marker tracking and combat map-opening issue remain unverified/unresolved, respectively. Companion version unchanged.

## Maps Alpha 19 — calibrated styled dungeon navigation
Krol’dok defaults to native reference geometry with warm styling and shared calibrated player marker rendering. Plain Reference and untracked Artwork remain selectable. The regenerated raster is not installed because landmark alignment is not verified. CI validation gates publication; live tracking is unverified. Companion unchanged.

## Legacy release cleanup
Owner approved removal of the 21 published Maps alpha releases older than v0.1.3-alpha.17. The publish workflow retires only their recorded release IDs after validation and after confirming Alpha 17–19 and current companion remain published, then regenerates the release index. Source tags and commit history are retained, including v0.1.0-alpha.5 required for the companion bootstrap; all companion releases remain untouched. Retired release ZIPs are no longer available through GitHub Releases. This is a fixed, idempotent cleanup, not a rolling deletion policy.

## Maps Alpha 20 — combat presentation and illustration priority
Full available illustrations open by default, with calibrated Navigation and Reference modes available. Addon-owned dungeon views, static markers, floor navigation and waypoint markers remain available in combat; protected native window changes and walking route providers remain guarded. Uncalibrated artwork does not show live player markers. Feature CI passed; release CI and in-game combat verification remain required. Companion unchanged.

## Maps Alpha 21 — automatic dungeon tracking
Illustrated maps automatically start tracking on a calibrated native-reference inset where available, with an optional full-size Reference view. No Navigation mode or diagnostic command is required. Unregistered paintings are not used as positional geometry. Feature CI passed; release CI and in-game player-arrow visibility remain to be verified. Companion unchanged.

## Maps Alpha 22 — single full-size dungeon map
Retire the uncalibrated illustration and inset, including the unused BLP. Use native dungeon maps or validated full-size native reference geometry with automatic player tracking and combat-safe presentation. No mode switch or diagnostic command needed. Feature regression CI passed (46268234562); release CI and live player visibility still require verification. Companion unchanged. Owner approved publication.

## Maps Alpha 23 — numbered boss markers
Six owner-confirmed approximate Krol’dok encounter locations, reusable floor-specific dataset and renderer, hover details, shared icon sizes and visibility toggle. Defeat status only from readable successful encounter events in the current visit. No position guesses or restricted-data access. Owner approved publication; release gated on full CI, live verification required. Companion unchanged.

## Maps Alpha 24 — expanded dungeon coverage and compact markers
198 additional Forever encounter markers on 56 matched floors across 24 additional instance IDs. Smaller custom travel/entrance/flight and boss pins, optional opposite-faction transport/flight markers (off by default). Generalized player tracking with 45 exact legacy UI map identities and 15 new static affine references, subject to public coordinate availability and floor identity. Scope includes all Classic-origin and new dungeons present in Forever; unmatched floor layouts and unavailable positions remain unsupported. Feature CI passed for boss expansion; calibration CI initially failed because the synthetic test fixture omitted S.Point, now corrected. Full release CI and live dungeon validation remain required. Companion unchanged. Owner approved publication.

## Maps Alpha 25 — distinct dungeon wings and native UI isolation
Grouped entrance choices preserve exact Forever wing identities (Dire Maul, Scarlet Monastery and Blackrock Spire). Explicit wing selection never substitutes another wing when assets are missing. Reduce native UI taint risk by removing native wheel script replacement and zoom table extension, removing hooks on pooled native entrance pins, and guarding/defering native mutations. Native zoom limits replace the custom outdoor extension; custom dungeon zoom remains. Native and custom entrance pins may coexist. Feature CI passed (46272280647); root cause of Set Focus popup is unconfirmed and requires live testing. Owner approved publication; release CI gates publication. Companion unchanged.

## Maps Alpha 26 — verified single-floor native arrow fallback
Owner approved publication. When public player/minimap IDs are unavailable, verified single-floor Forever reference maps may request the client-controlled native arrow without reading or reconstructing live coordinates on that path. Normal icon visibility policy, exact map identity, conflict checks and combat safeguards remain. Multi-floor ambiguity remains unsupported. Feature CI was in progress at release request; publication requires successful full release CI. Live visibility must be tested, starting with Zul'Farrak. Companion unchanged.

## Maps Alpha 27 — experimental dungeon self-position
Owner approved publication for in-game testing. Optional navigation-distance position estimation using the MIT-licensed ForeverDungeonRoutes solver and Forever flight-node data. Disabled by default; only own position, visible dungeon map, outside combat. Bounded samples, tracking restoration and failure guards; approximate gold dot, no fabricated facing, ambiguous floors withheld. Existing native tracking retained. Feature CI was in progress at release request; publication requires passing full release CI. Live accuracy, tracking restoration behavior and Blizzard policy acceptance are not established. Companion unchanged.

## Maps Alpha 28 — experimental player marker visibility
Asset-independent cyan YOU marker above boss pins, normalized map coordinates in status, and improved one-shot estimate diagnostics. Feature CI passed (46274752386). Experimental estimate remains opt-in, with existing combat and tracking safeguards. Live position accuracy and visibility remain unverified. Owner approved publication; release CI gates publication. Companion unchanged.

## Maps Alpha 29 — combat-safe held position and arrow marker
Keep a fresh last known estimate visible as a grey LAST arrow during combat, resume automatically after combat. No combat sampling or protected tracking writes. Hold expires four seconds after combat if no new fix. Replace the square with original bundled outlined arrow art (cyan YOU / grey LAST); fixed upright position symbol, not inferred facing. Combat feature CI passed (46275565631); final release checks and in-game validation pending. Owner approved publication; companion unchanged.

## Maps Alpha 30 — smooth estimated marker motion
Ease between accepted positions over 0.9 seconds at up to 30 visual updates/sec. No increase in sampling, no extrapolation, no combat navigation writes. Snap major relocations and held fixes; clean up animation handlers. Owner approved publication gated on CI. Companion unchanged.

## Maps Alpha 31 — quicker updates and Warcraft-style arrow
Successful estimate cooldown reduced to 0.5s (nominal 2s fix interval), 0.4s visual easing, observed interval diagnostics, blue-and-gold arrow with grey held art, and floor-projected readable facing. Facing unavailable means position-only marker; no inferred heading or live combat sampling. Combined feature CI passed (46277963493). Owner approved publication; release CI and live verification remain required. Companion unchanged.

## Release housekeeping — Alpha 17–28
Owner approved retiring the twelve obsolete Maps alpha 17–28 release packages. The existing exact-ID retirement workflow retains alpha 29–31 and all companion releases, preserves Git tags and source history, and regenerates the verified release index. No version change. Completion requires successful workflow and verified live release list.

## Maps Alpha 32 — automatic floor switching, remembered reference and party markers
Follow verified floor identity or unambiguous fresh self-estimate floor hints, preserve manual browsing, and remember one selected reference identity locally. Party markers work independently of player positioning, with client-controlled native display fallback on calibrated axis-aligned floors. No party position estimation, communication, or saved coordinates. Combined feature CI passed (46309343483); owner approved publication gated on release CI. In-game validation remains required. Companion unchanged.
