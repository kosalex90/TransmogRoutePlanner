# CurseForge project page

Text to paste when creating the project at https://authors.curseforge.com (not part of the addon package).

## Name

Transmog Route Planner

## Summary (short description)

Browse transmog sets and items, see what you are missing, where it drops or is sold, and get a route there.

## Category

Transmogrification, or the closest category CurseForge offers (secondary: Map & Minimap)

## License

Choose **GNU GPLv3** for the project/release. The original TransmogRoutePlanner code remains available
under MIT (see `LICENSE-MIT.txt`), but this self-contained distribution embeds GPLv3 FarstriderLib and
FarstriderLibData, so the combined package is conveyed under GPLv3 (full text in `LICENSE`).

## Game version

12.1.7 (Retail)

## Relations (all optional)

- TomTom (`tomtom`): its arrow to the target
- All The Things (`all-the-things`): newer vendor and quest giver coordinates than the bundled copy

FarstriderLib and FarstriderLib Data are embedded; no relation or separate installation is needed.

## Description

**Transmog Route Planner** does for transmog what route planners do for mounts: pick an appearance you like, see which pieces you are missing, click one and get a route to where it comes from.

**Self-contained, with optional integrations**
The addon works on its own. FarstriderLib and its Retail Standard navigation data are embedded, and vendor, quest giver and zone coordinates are bundled:
- [TomTom](https://www.curseforge.com/wow/addons/tomtom): the TomTom arrow to the target. Without it you get the Blizzard map pin and the game's own arrow.
- [All The Things](https://www.curseforge.com/wow/addons/all-the-things): if installed, its newer coordinates are preferred; otherwise the bundled copy is used.
- The bundled [FarstriderLib](https://www.curseforge.com/wow/addons/farstriderlib) runtime and [FarstriderLib Data](https://www.curseforge.com/wow/addons/farstriderlib-data) graph provide full step-by-step travel through portals and flights without separate installation.

**Options**
- *Blizzard arrow and map pin*: show the game's own map pin and on-screen arrow next to TomTom (always used without TomTom).
- *Bundled AllTheThings locations*: use the coordinates that come with this addon (on by default).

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
The *Route* button sends you there: to the dungeon or raid entrance, the vendor or the quest giver. Follow the Blizzard map pin and arrow, optionally together with TomTom's arrow. The bundled FarstriderLib gives you step-by-step travel through portals and flights.

**Data**
Sets, sources, boss drops and entrances come from the Blizzard API. Blizzard has no NPC coordinates, so the addon remembers every vendor and quest giver you open (account-wide). Other places come from the All The Things database: the installed addon, or else the bundled copy of its coordinates.

**Commands**
- `/tmrp` open / close (also the minimap button and the addon compartment)
- `/tmrp item <shift-click item>` where to get any item
- `/tmrp stop` stop the route
- `/tmrp minimap` show / hide the minimap button

**Credits**
Bundled locations: [AllTheThings](https://github.com/ATTWoWAddon/AllTheThings), Copyright (c) 2026 AllTheThings WoW Addon, MIT License. Thanks to its team and contributors.

Bundled navigation runtime and Retail graph: FarstriderLib and FarstriderLibData, Copyright Savi, Deathwing, GNU GPLv3. Local namespace-isolation changes are documented in `THIRD_PARTY_NOTICES.md`.

Source and issues: https://github.com/kosalex90/TransmogRoutePlanner

Licence texts and complete corresponding source for the bundled components ship with the release archive. The full project source is also published in the tagged source archive.

## Releasing (automatic upload)

`.github/workflows/release.yml` runs the BigWigs packager when a tag `v*` is pushed.

One-time setup:
1. Create the project on CurseForge (first file uploaded by hand from `dist/`).
2. Add `## X-Curse-Project-ID: <project id>` to `TransmogRoutePlanner.toc` (and `## X-Wago-ID: <id>` for Wago). The packager uploads only where an ID is set.
3. CurseForge API token: https://legacy.curseforge.com/account/api-tokens, then in GitHub: repo Settings > Secrets and variables > Actions > New repository secret, name `CF_API_KEY`. For Wago: `WAGO_API_TOKEN`.
4. Repo Settings > Actions > General > Workflow permissions: "Read and write permissions".

Each release: bump `## Version` in the .toc, commit, then `git tag v0.6.0 && git push --tags`.
