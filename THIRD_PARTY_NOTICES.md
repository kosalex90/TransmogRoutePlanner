# Third-party components

This standalone build of TransmogRoutePlanner includes the components below.

- `LICENSE` is the full GNU General Public License version 3, under which this combined
  distribution is conveyed.
- `LICENSE-MIT.txt` is the original MIT licence for TransmogRoutePlanner's own code,
  Copyright (c) 2026 kosalex90. That code stays available under MIT; recipients also receive it as
  part of the GPLv3-covered combined work.
- `Data/AllTheThings-LICENSE.txt` is the MIT licence and copyright notice for the bundled
  AllTheThings location data.
- `Libs/FarstriderLib/LICENSE` and `Libs/FarstriderLibData/LICENSE` are the upstream GPLv3 texts
  shipped with the bundled Farstrider components.

The notices below describe the origin, scope and modifications of every third-party component.

## FarstriderLib 1.4.2

- Source: the locally installed `FarstriderLib` addon, version `10402` (`1.4.2`), by Savi and Deathwing.
- Home: <https://github.com/Deathwing/FarstriderLib>
- Licence: GNU General Public License, version 3. The unmodified licence text is in `LICENSE` at the
  package root and in `Libs/FarstriderLib/LICENSE`; the upstream changelog and README are kept beside it.
- Bundled files: the runtime Lua modules `Init`, `Data`, `Stub`, `NavNode`, `Pathfinding`, `Core`, and
  `Finalizer`. Unused standalone metadata and debug media are omitted.
- Modified 2026-12-23: the standalone global API was changed to a field on the host addon's private
  namespace so the library can be embedded without clashing with another copy. Specifically:
  `FarstriderLib~Init.lua` checks `FarstriderLib.EmbeddedFarstriderAPI`;
  `FarstriderLib~Data.lua` reads/writes `FarstriderLib.EmbeddedFarstriderDataAPI` instead of global
  `FarstriderLibData_API`; and `FarstriderLib~Finalizer.lua` publishes
  `EmbeddedFarstriderAPI` on the private namespace instead of assigning `FarstriderLib_API` and
  `_G.FarstriderLib`. These changes only isolate names; the pathfinding logic is untouched.

## FarstriderLib Data (version 1785024000, Retail Standard data)

- Source: the locally installed `FarstriderLibData` addon, by Savi and Deathwing.
- Home: <https://github.com/Deathwing/FarstriderLib>
- Licence: GNU General Public License, version 3. The unmodified licence text is in
  `Libs/FarstriderLibData/LICENSE`; the upstream changelog and README are kept beside it.
- Bundled files: the core data loader/config/utility/connections modules, the base locale strings,
  and the complete `Areas/Standard` and `Waypoints/Standard` Retail datasets, including every locale
  file shipped for those datasets. The other game versions (Vanilla, TBC, Wrath, Cata, Mists) are not
  used by this Retail-only addon and are omitted to keep the package small.
- Modified 2026-12-23: `FarstriderLibData~Init.lua` checks and
  `FarstriderLibData~Finalizer.lua` publishes `EmbeddedFarstriderDataAPI` on the host's private
  namespace instead of assigning global `FarstriderLibData_API` and `_G.FarstriderLibData`. The data
  files themselves are byte-for-byte copies of the installed sources.

The embedded libraries do not register slash commands, addon-list entries, saved variables, or global
`FarstriderLib` / `FarstriderLibData` tables. The host calls the embedded API from `Route.lua`.

## AllTheThings location data

- Source: the locally installed AllTheThings 5.5.9, `db/Standard/Categories`, Copyright (c) 2026
  AllTheThings WoW Addon.
- Home: <https://github.com/ATTWoWAddon/AllTheThings>
- Licence: MIT, Copyright (c) 2026 AllTheThings WoW Addon; see `Data/AllTheThings-LICENSE.txt`.
- `Data/AllTheThings.lua` contains only transformed coordinates and source IDs needed for routing,
  produced by `tools/build_att_data.py --local ... --merge-existing`. The refresh added 40 newer
  source IDs and preserved 1,945 older source placements absent from the installed snapshot, so the
  existing bundle's coverage was not reduced. No AllTheThings code or UI is included.

## TomTom

TomTom is **not** bundled. Its installed manifest declares `All Rights Reserved`, so its code is not
copied into this MIT/GPL project. It is not required: the addon already uses Blizzard's native map pin
and in-game navigation arrow when the TomTom global API is absent. If the user installs TomTom
separately, the existing optional integration can still use its arrow.
