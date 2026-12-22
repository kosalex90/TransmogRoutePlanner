"""Smoke-tests the bundled Farstrider runtime and Retail navigation graph.

This does not talk to a WoW client. It supplies small, permissive stand-ins for
the game APIs used while FarstriderLib builds its graph and asks it for a real
route inside one map. The regular routing tests live in test_addon.py.
"""
import sys

from lupa import lua51

import test_addon


NAVIGATION_STUBS = r"""
bit = {}
function bit.band(a, b)
    local result, bitValue = 0, 1
    while a > 0 and b > 0 do
        if a % 2 == 1 and b % 2 == 1 then result = result + bitValue end
        a, b, bitValue = math.floor(a / 2), math.floor(b / 2), bitValue * 2
    end
    return result
end

function GetTime() return 0 end
function UnitLevel() return 90 end
function UnitFactionGroup() return "Alliance" end
function UnitRace() return "Human", "Human", 1 end
function UnitClass() return "Warrior", "Warrior", 1 end
function UnitClassBase() return "WARRIOR", 1 end
function IsIndoors() return false end
function InCombatLockdown() return false end
function PlayerHasToy() return false end
function GetSubZoneText() return "" end
C_QuestLog = { IsQuestFlaggedCompleted = function() return false end, IsOnQuest = function() return false end }
C_UnitAuras = { GetPlayerAuraBySpellID = function() return nil end }
C_Garrison = { GetGarrisonInfo = function() return nil end }
Enum.GarrisonType = { Type_6_0_Garrison = 1 }
C_SpellBook = { IsSpellInSpellBook = function() return false end }
C_Item = { GetItemCount = function() return 0 end, IsUsableItem = function() return false end }
C_Housing = nil

-- Enough map geometry for graph nodes and a same-map route to resolve.
local realMapInfo = C_Map.GetMapInfo
C_Map.GetMapInfo = function(id) return { mapID = id, name = realMapInfo(id).name, mapType = 2 } end
C_Map.GetWorldPosFromMapPos = function(_, v) return 1, { x = v.x, y = v.y, z = 0 } end
C_Map.GetMapPosFromWorldPos = function(id, v) return id, { x = v.x, y = v.y, z = 0 } end
C_Map.GetMapInfoAtPosition = function(id) return { mapID = id, mapType = 3 } end
C_Map.GetAreaInfo = function(id) return "Area" .. id end
"""


def main():
    lua = lua51.LuaRuntime(register_eval=False, register_builtins=False)
    lua.execute(test_addon.STUBS)
    lua.execute(NAVIGATION_STUBS)
    lua.execute("ns = {}")
    load = lua.eval("function(src, name) assert(loadstring(src, '@' .. name))('TransmogRoutePlanner', ns) end")
    root = test_addon.ROOT
    toc = (root / "TransmogRoutePlanner.toc").read_text(encoding="utf-8")
    for line in toc.splitlines():
        if line.strip() and not line.startswith("#"):
            path = line.strip().replace("\\", "/")
            load((root / path).read_text(encoding="utf-8"), path)

    ns = lua.globals().ns
    ns.Pathfinding.Rebuild(ns.Pathfinding)
    count = lua.eval("function(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end")
    assert count(ns.Pathfinding.allNodes) > 400, "Retail travel graph did not initialize"

    # Call the same values-only API that TransmogRoutePlanner's Route.lua uses.
    lua.execute("optimized, path, edges = ns.EmbeddedFarstriderAPI.FindTrailTo(84, 0.30, 0.40, 0)")
    g = lua.globals()
    assert g.path is not None, "No route returned within Elwynn Forest"
    assert len(g.path) >= 2 and len(g.optimized) >= 1
    print("OK: %d navigation nodes, route with %d nodes and %d optimized steps" % (
        count(ns.Pathfinding.allNodes), len(g.path), len(g.optimized)))


if __name__ == "__main__":
    try:
        main()
    except Exception as error:
        print(f"FAILED: {error}", file=sys.stderr)
        raise
