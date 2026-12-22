"""Loads the addon in Lua 5.1 with a stubbed game API and checks routing and bundled data.

Usage:  pip install lupa
        python tools/test_addon.py
"""
import pathlib

from lupa import lua51

ROOT = pathlib.Path(__file__).resolve().parent.parent

STUBS = r"""
-- Frames, textures and font strings: any method exists and returns another such object.
local function Object()
    local methods = {}
    return setmetatable({}, { __index = function(self, key)
        if not key:find("^%u") then return nil end
        methods[key] = methods[key] or function() return self end
        return methods[key]
    end })
end

log, frames, menus = {}, {}, {}
function CreateFrame(kind)
    local frame = Object()
    frame.scripts = {}
    frame.SetScript = function(self, name, fn) self.scripts[name] = fn end
    frame.CreateFontString = function()
        local fs = Object()
        fs.SetText = function(self, text) self.value = text end
        return fs
    end
    if kind == "DropdownButton" then frame.SetupMenu = function(_, build) menus[#menus + 1] = build end end
    frames[#frames + 1] = frame
    return frame
end
UIParent, Minimap, UISpecialFrames, SlashCmdList, Enum = Object(), Object(), {}, {}, { UIMapType = { Zone = 3, Continent = 2 } }
UNKNOWN = "Unknown"
tinsert, wipe = table.insert, function(t) for k in pairs(t) do t[k] = nil end end
function strsplit(sep, text)
    local out = {}
    for part in (text .. sep):gmatch("(.-)%" .. sep) do out[#out + 1] = part end
    return unpack(out)
end
function print(text) log[#log + 1] = "print " .. text end
function CreateVector2D(x, y) return { x = x, y = y, GetXY = function() return x, y end } end
UiMapPoint = { CreateFromCoordinates = function(m, x, y) return { m = m, x = x, y = y } end }
faction = "Alliance"
function UnitFactionGroup() return faction end
function GetExpansionLevel() return 12 end
function GetBindLocation() return "Stormwind City" end
function UnitRace() return "Human", "Human", 1 end
function IsInInstance() return false end
function debugstack() return "Interface\\AddOns\\TransmogRoutePlanner\\Libs\\FarstriderLib\\FarstriderLib~Init.lua:1: test" end
function GetLocale() return "enUS" end
WOW_PROJECT_MAINLINE, WOW_PROJECT_ID = 1, 1
C_Timer = { NewTicker = function() return { Cancel = function() end } end, After = function(_, fn) fn() end }
C_CVar = { GetCVarBool = function() return cvar end }
C_Map = {
    CanSetUserWaypointOnMap = function() return true end,
    SetUserWaypoint = function(p) pin = string.format("%d:%.3f:%.3f", p.m, p.x, p.y) end,
    ClearUserWaypoint = function() pin = nil end,
    GetBestMapForUnit = function() return 84 end,
    GetPlayerMapPosition = function() return CreateVector2D(0.5, 0.5) end,
    GetMapInfo = function(id) return { name = "Map" .. id } end,
}
C_SuperTrack = { SetSuperTrackedUserWaypoint = function(on) tracked = on end }
C_Navigation = { GetNextWaypointForMap = function() if gameStep then return 0.1, 0.2, "Take the portal" end end }
function FakeTomTom()
    return {
        AddWaypoint = function(_, m, x, y) arrow = string.format("%d:%.3f:%.3f", m, x, y); return {} end,
        RemoveWaypoint = function() arrow = nil end,
    }
end
function Reset() pin, arrow, tracked, gameStep, TomTom, FarstriderLib_API, cvar = nil; cvar = true; wipe(log) end
"""

CHECKS = r"""
local ns = ...
local function eq(got, want, what)
    if got ~= want then error(string.format("%s: got %s, want %s", what, tostring(got), tostring(want)), 2) end
end
assert(type(ns.EmbeddedFarstriderAPI) == "table", "embedded FarstriderLib API")
assert(type(ns.EmbeddedFarstriderDataAPI) == "table", "embedded FarstriderLibData API")
eq(ns.EmbeddedFarstriderAPI.VERSION, 10402, "embedded runtime version")
eq(ns.EmbeddedFarstriderDataAPI.VERSION, 1785024000, "embedded data version")
assert(type(ns.EmbeddedFarstriderAPI.FindTrailTo) == "function", "embedded FindTrailTo")
assert(type(ns.EmbeddedFarstriderDataAPI.WAYPOINTS) == "table" and #ns.EmbeddedFarstriderDataAPI.WAYPOINTS > 500, "embedded waypoint graph")
assert(type(ns.EmbeddedFarstriderDataAPI.CONFIG) == "table", "embedded graph config")
assert(type(ns.Areas) == "table" and next(ns.Areas) ~= nil, "embedded area data")
assert(type(ns.AreaL) == "table" and next(ns.AreaL) ~= nil, "embedded localized area names")
assert(type(ns.WaypointL) == "table" and next(ns.WaypointL) ~= nil, "embedded localized travel steps")
assert(rawget(_G, "FarstriderLib_API") == nil, "no global runtime API leak")
assert(rawget(_G, "FarstriderLibData_API") == nil, "no global data API leak")
assert(rawget(_G, "FarstriderLib") == nil and rawget(_G, "FarstriderLibData") == nil, "no global library table leak")
local target = { mapID = 10, x = 0.3, y = 0.4, title = "Vendor" }
local FAR = { FindTrailTo = function() return {
    { loc = { isUI = true, mapId = 5, pos = { x = 0.6, y = 0.7 } }, loca = "Portal" },
    { loc = { isUI = true, mapId = 10, pos = { x = 0.3, y = 0.4 } } },
} end }
local R, S = ns.Route, ns.Sources

-- Saved variable defaults
TMRP_DB = nil
frames[1].scripts.OnEvent(frames[1], "ADDON_LOADED", "TransmogRoutePlanner") -- Core.lua loads first
eq(TMRP_DB.bundledData, true, "bundled data default")
eq(TMRP_DB.blizzardNav, nil, "Blizzard arrow default")

-- Option off, TomTom installed: TomTom only
Reset(); TomTom = FakeTomTom(); R:Start(target)
eq(arrow, "10:0.300:0.400", "TomTom arrow"); eq(pin, nil, "no pin with TomTom")
-- Switching the option during a route adds and removes the pin
TMRP_DB.blizzardNav = true; R:Refresh()
eq(pin, "10:0.300:0.400", "pin added"); eq(tracked, true, "tracked"); eq(arrow, "10:0.300:0.400", "arrow kept")
TMRP_DB.blizzardNav = false; R:Refresh()
eq(pin, nil, "pin removed"); eq(tracked, false, "untracked"); eq(arrow, "10:0.300:0.400", "arrow kept")
R:Stop(); eq(arrow, nil, "stop"); R:Refresh(); eq(arrow, nil, "refresh without a route")

-- Option off, no TomTom: the pin is the only guidance
Reset(); R:Start(target)
eq(pin, "10:0.300:0.400", "fallback pin"); eq(#log, 0, "no message"); R:Stop(); eq(pin, nil, "stop clears the pin")

-- Game navigation names the next step, TomTom points at it, the pin stays on the target
Reset(); TMRP_DB.blizzardNav = true; TomTom = FakeTomTom(); gameStep = true; R:Start(target)
eq(pin, "10:0.300:0.400", "pin on target"); eq(arrow, "84:0.100:0.200", "arrow on game step"); R:Stop()

-- FarstriderLib steps
Reset(); TomTom = FakeTomTom(); ns.EmbeddedFarstriderAPI = FAR; R:Start(target)
eq(pin, "5:0.600:0.700", "pin on step"); eq(arrow, "5:0.600:0.700", "arrow on step")
R:Skip(); eq(pin, "10:0.300:0.400", "pin on last step"); R:Stop()
TMRP_DB.blizzardNav = false; R:Start(target)
eq(pin, nil, "no pin on step"); eq(arrow, "5:0.600:0.700", "arrow on step"); R:Stop()

-- Blizzard arrow disabled in the game settings
Reset(); cvar = false; R:Start(target); eq(#log, 1, "hint about the game setting"); R:Stop()

-- Bundled data: every line parses to a valid place
local count = 0
for _, line in ipairs(ns.ATT_PLACES) do
    local m, x, y, f, ids = line:match("^(%d+):([%d.]+):([%d.]+):([012]):([%d,]+)$")
    assert(m and tonumber(x) <= 100 and tonumber(y) <= 100 and ids, line)
    count = count + 1
end
assert(count > 1000, "too few places")
-- Faction choice, using a source that has one place per faction
local seen, horde, alliance, id = {}
for _, line in ipairs(ns.ATT_PLACES) do
    local place, f, ids = line:match("^(.*):([012]):([%d,]+)$")
    if f ~= "0" then
        for s in ids:gmatch("%d+") do
            seen[s] = seen[s] or {}
            seen[s][f] = place
            if seen[s]["1"] and seen[s]["2"] and not id then id, horde, alliance = s, seen[s]["1"], seen[s]["2"] end
        end
    end
end
local function At(t) return string.format("%d:%g:%g", t.mapID, t.x * 100, t.y * 100) end
faction = "Horde"; eq(At(S.ATTTarget(tonumber(id), 1)), horde, "Horde place")
faction = "Alliance"; eq(At(S.ATTTarget(tonumber(id), 1)), alliance, "Alliance place")
faction = "Neutral"; assert(S.ATTTarget(tonumber(id), 1), "neutral players still get a place")
eq(S.ATTTarget(-1, 1), nil, "unknown source")
TMRP_DB.bundledData = false; eq(S.ATTTarget(tonumber(id), 1), nil, "bundled data off")
TMRP_DB.bundledData = true
AllTheThings = { SearchForField = function() return { { coords = { [7] = { { 50, 60 } } } } } end }
eq(At(S.ATTTarget(tonumber(id), 1)), "7:50:60", "the installed addon goes first")
AllTheThings = nil

-- Options menu
local boxes = {}
local root = { CreateCheckbox = function(_, text, get, set)
    boxes[#boxes + 1] = { get = get, set = set }
    return { SetTooltip = function() end }
end }
menus[1](nil, root)
eq(#boxes, 2, "two options")
for i, key in ipairs({ "blizzardNav", "bundledData" }) do
    TMRP_DB[key] = false; boxes[i].set(); eq(TMRP_DB[key], true, key); eq(boxes[i].get(), true, key)
end
"""


def main():
    lua = lua51.LuaRuntime(register_eval=False, register_builtins=False)
    lua.execute(STUBS)
    lua.execute("ns = {}")
    load = lua.eval("function(src, name) assert(loadstring(src, '@' .. name))('TransmogRoutePlanner', ns) end")
    toc = (ROOT / "TransmogRoutePlanner.toc").read_text(encoding="utf-8")
    for line in toc.splitlines():
        if line.strip() and not line.startswith("#"):
            load((ROOT / line.strip().replace("\\", "/")).read_text(encoding="utf-8"), line.strip())
    lua.execute(CHECKS, lua.globals().ns)
    print("OK")


if __name__ == "__main__":
    main()
