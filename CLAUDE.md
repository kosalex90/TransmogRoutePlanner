# Transmog Route Planner (WoW Retail addon)

## Checks

- `python tools/test_addon.py` runs the addon in a stubbed Lua 5.1 (needs `lupa`). It prints `OK` on success.
- WoW cannot be run from here and the stub only imitates its API. Say which parts of a change still need a check in the game after `/reload`.

## Constraints

- Item, set and source data come from the Blizzard API; do not add a hand-written item database, because it would go stale with every patch. Blizzard has no API for NPC coordinates, so those are learned in the game (`TMRP_DB`) or come from AllTheThings.
- `Data/AllTheThings.lua` is generated and over 500 KB. Do not read it whole or edit it; rebuild it with `python tools/build_att_data.py <commit>`.
- `TMRP_DB` holds data players have collected. When its format changes, migrate it on load, as `Core.lua` does.
- TomTom, FarstriderLib and AllTheThings are optional. Every feature has to work without them.
- The addon UI is in English only: the enUS client's standard fonts have no Cyrillic.

## Release

- A `v*` tag publishes to CurseForge, Wago and GitHub. The tag has to match `## Version` in the `.toc`.
- The release workflow does not run the tests, so run them before tagging.
- New files that players do not need go into `ignore` in `.pkgmeta`.
- README is in Ukrainian and English; update both parts.
