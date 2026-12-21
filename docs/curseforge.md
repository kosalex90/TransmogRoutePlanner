# CurseForge project page

Text to paste when creating the project at https://authors.curseforge.com (not part of the addon package).

## Name

Transmog Route Planner

## Summary (short description)

Browse transmog sets and items, see what you are missing, where it drops or is sold, and get a route there.

## Category

Transmogrification, or the closest category CurseForge offers (secondary: Map & Minimap)

## License

MIT License

## Game version

12.1.7 (Retail)

## Relations (all optional)

- TomTom (`tomtom`): waypoints and arrow
- FarstriderLib (`farstriderlib`) + FarstriderLib Data (`farstriderlib-data`): step-by-step travel routes through portals and flights
- All The Things (`all-the-things`): vendor and quest giver coordinates the addon has not learned yet

## Description

**Transmog Route Planner** does for transmog what route planners do for mounts: pick an appearance you like, see which pieces you are missing, click one and get a route to where it comes from.

**Required addons**
For full and correct operation, install these addons too (they are not bundled):
- [TomTom](https://www.curseforge.com/wow/addons/tomtom): route waypoints and an arrow to the target. Without it you only get a Blizzard map pin.
- [FarstriderLib](https://www.curseforge.com/wow/addons/farstriderlib) and [FarstriderLib Data](https://www.curseforge.com/wow/addons/farstriderlib-data): step-by-step travel through portals and flights. Without them you only get a direct waypoint.
- [All The Things](https://www.curseforge.com/wow/addons/all-the-things): vendor, quest giver and zone coordinates. Without it, routes lead only to vendors and quest givers you have already opened.

Browsing, previews and routes to dungeon and raid entrances work without them.

**Browse**
- All transmog sets with collected counters ("5/9"), or every item of one slot (helms, chests...) or weapon type, just like the default collection.
- Filters: expansion, armor type (cloth, leather, mail, plate), your class or all classes, hide completed, search.
- Sort by expansion, name, or fewest missing pieces.
- Your character model wears the set; Ctrl-click a piece to try it on, Shift-click to link it.

**Where does it come from?**
Click a piece to see every way to get that appearance, including other items with the same look:
- **Dungeon / raid drop**: instance, boss and difficulties. Tier pieces from tokens use the set's raid.
- **Vendor**: NPC and zone.
- **Quest**: quest, quest giver and zone.
- A Wowhead link for anything else.

**Route**
The *Route* button sends you there: to the dungeon or raid entrance, the vendor or the quest giver. With FarstriderLib you get step-by-step travel through portals and flights; waypoints go to TomTom, or to the Blizzard map pin without it.

**Data**
No bundled item database: sets, sources, boss drops and entrances come from the Blizzard API. Blizzard has no NPC coordinates, so the addon remembers every vendor and quest giver you open (account-wide), and uses All The Things' database when it is installed.

**Commands**
- `/tmrp` open / close (also the minimap button and the addon compartment)
- `/tmrp item <shift-click item>` where to get any item
- `/tmrp stop` stop the route
- `/tmrp minimap` show / hide the minimap button

Source and issues: https://github.com/kosalex90/TransmogRoutePlanner

## Releasing (automatic upload)

`.github/workflows/release.yml` runs the BigWigs packager when a tag `v*` is pushed.

One-time setup:
1. Create the project on CurseForge (first file uploaded by hand from `dist/`).
2. Add `## X-Curse-Project-ID: <project id>` to `TransmogRoutePlanner.toc` (and `## X-Wago-ID: <id>` for Wago). The packager uploads only where an ID is set.
3. CurseForge API token: https://legacy.curseforge.com/account/api-tokens, then in GitHub: repo Settings > Secrets and variables > Actions > New repository secret, name `CF_API_KEY`. For Wago: `WAGO_API_TOKEN`.
4. Repo Settings > Actions > General > Workflow permissions: "Read and write permissions".

Each release: bump `## Version` in the .toc, commit, then `git tag v0.6.0 && git push --tags`.
