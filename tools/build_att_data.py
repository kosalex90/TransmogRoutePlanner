"""Build Data/AllTheThings.lua: where appearances come from, taken from AllTheThings.

AllTheThings (https://github.com/ATTWoWAddon/AllTheThings) is MIT licensed since
commit 0f35cf3 (2026-02-16). Its license text is copied next to the data.

Usage:  pip install lupa
        python tools/build_att_data.py <commit sha>

The database files are Lua code, so they run in a Lua 5.1 state without os, io,
package, debug or access to Python.
"""
import collections
import json
import pathlib
import re
import sys
import urllib.parse
import urllib.request

from lupa import lua51

REPO = "ATTWoWAddon/AllTheThings"
LICENSED_SINCE = "0f35cf36b0b4fc90ebdc1e31a83024860904f5b7"
DB_DIR = "db/Standard/Categories/"
OUT_DIR = pathlib.Path(__file__).resolve().parent.parent / "Data"

# Categories without a place to go to, or with things players cannot get.
SKIPPED = {
    "NeverImplemented", "Sourceless", "Unsorted",
    "HiddenAchievementTriggers", "HiddenCurrencyTriggers", "HiddenQuestTriggers",
}

LUA_LOADER = r"""
local loadstring, setfenv, setmetatable, pcall = loadstring, setfenv, setmetatable, pcall
local pairs, ipairs, type, select, unpack = pairs, ipairs, type, select, unpack
os, io, package, require, module, dofile, loadfile, debug = nil

-- Stands in for every addon value the database only passes along (names, icons).
local any = {}
setmetatable(any, {
    __index = function() return any end,
    __call = function() return any end,
    __concat = function() return "" end,
})
-- Game API used by a few item tweaks: "the player has none of it".
local gameApi = setmetatable({}, { __index = function() return function() return 0 end end })

-- Every constructor is Create<Kind>(id, [itemID,] [fields or children]).
local function Node(kind)
    return function(...)
        local last = select(select("#", ...), ...)
        local node = type(last) == "table" and last or {}
        if kind == "ItemSource" then node.sourceID = (...) end
        return node
    end
end

local handlers = {}
local app = setmetatable({
    L = any,
    WOWAPI = gameApi,
    AddEventHandler = function(_, handler) handlers[#handlers + 1] = handler end,
    ResolveQuestData = function(node) return node end,
}, {
    __index = function(_, key)
        local kind = key:match("^Create(.+)$")
        return kind and Node(kind) or any
    end,
})
local env = setmetatable({ pairs = pairs, ipairs = ipairs, type = type }, { __index = function() return any end })

-- REMOVED: phases "never implemented" and "removed from game".
local REMOVED = { [1] = true, [2] = true }

local function Walk(node, depth, places, faction, emit, seen)
    if type(node) ~= "table" or node == any or seen[node] then return end
    seen[node] = true
    if not REMOVED[node.u] then
        faction = type(node.r) == "number" and node.r or faction
        local own = {}
        local function AddPlaces(coords, r)
            if type(coords) ~= "table" then return end
            for mapID, list in pairs(coords) do
                for _, c in ipairs(type(list) == "table" and list or {}) do
                    if type(c) == "table" and c[1] and c[2] then
                        own[#own + 1] = { mapID, c[1], c[2], r or 0 }
                    end
                end
            end
        end
        AddPlaces(node.coords, faction)
        -- Quests with a different giver per faction (ATT: r = 1 Horde, 2 Alliance).
        if type(node.hqd) == "table" then AddPlaces(node.hqd.coords, 1) end
        if type(node.aqd) == "table" then AddPlaces(node.aqd.coords, 2) end
        if #own > 0 then places, depth = own, 0 end
        if type(node.sourceID) == "number" and places then
            for _, p in ipairs(places) do emit(node.sourceID, depth, p[1], p[2], p[3], p[4]) end
        end
        for _, child in ipairs(type(node.g) == "table" and node.g or node) do
            Walk(child, depth + 1, places, faction, emit, seen)
        end
    end
    seen[node] = nil
end

return function(source, name, emit)
    local chunk, err = loadstring(source, "=" .. name)
    if not chunk then return err end
    setfenv(chunk, env)
    local categories = {}
    handlers = {}
    local ok, failure = pcall(chunk, "AllTheThings", app)
    if not ok then return failure end
    for _, handler in ipairs(handlers) do
        ok, failure = pcall(handler, categories)
        if not ok then return failure end
    end
    for _, category in pairs(categories) do
        Walk(category, 0, nil, nil, emit, {})
    end
end
"""


def fetch(url):
    request = urllib.request.Request(url, headers={"User-Agent": "att-data-builder"})
    with urllib.request.urlopen(request, timeout=120) as response:
        return response.read()


def raw(commit, path):
    return fetch(f"https://raw.githubusercontent.com/{REPO}/{commit}/{urllib.parse.quote(path)}")


def collect(commit):
    """sourceID -> set of (depth, mapID, x, y, faction)."""
    tree = json.loads(fetch(f"https://api.github.com/repos/{REPO}/git/trees/{commit}?recursive=1"))
    if tree.get("truncated"):
        sys.exit("GitHub returned a truncated file list")
    files = [e["path"] for e in tree["tree"] if e["path"].startswith(DB_DIR) and e["path"].endswith(".lua")]
    if not files:
        sys.exit(f"No files in {DB_DIR}: the AllTheThings layout has changed")

    found = collections.defaultdict(set)

    def emit(source_id, depth, map_id, x, y, faction):
        found[int(source_id)].add((int(depth), int(map_id), float(x), float(y), int(faction)))

    lua = lua51.LuaRuntime(register_eval=False, register_builtins=False, encoding="latin-1")
    load = lua.execute(LUA_LOADER)
    for path in files:
        if pathlib.PurePosixPath(path).stem in SKIPPED:
            continue
        error = load(raw(commit, path).decode("latin-1"), path, emit)
        if error:
            sys.exit(f"{path}: {error}")
    return found


def choose(candidates):
    """One place for both factions, else one per faction; the closest ancestor wins."""
    best = {}
    for depth, *place in sorted(candidates):
        best.setdefault(place[3], (depth, place))
    if 0 in best and all(best[0][0] <= depth for depth, _ in best.values()):
        return [best[0][1]]
    return [place for _, place in best.values()]


def number(value):
    return f"{value:.2f}".rstrip("0").rstrip(".")


def main():
    if len(sys.argv) != 2 or not re.fullmatch(r"[0-9a-f]{40}", sys.argv[1]):
        sys.exit(__doc__)
    commit = sys.argv[1]
    status = json.loads(fetch(f"https://api.github.com/repos/{REPO}/compare/{LICENSED_SINCE}...{commit}"))["status"]
    license_text = raw(commit, "LICENSE").decode("utf-8")
    if status not in ("ahead", "identical") or not license_text.startswith("MIT License"):
        sys.exit("This AllTheThings version is not MIT licensed")

    found = collect(commit)
    places = collections.defaultdict(list)
    for source_id in sorted(found):
        for map_id, x, y, faction in choose(found[source_id]):
            places[(map_id, x, y, faction)].append(source_id)

    lines = [
        "-- Generated by tools/build_att_data.py. Do not edit.",
        f"-- Data from AllTheThings, https://github.com/{REPO}, commit",
        f"-- {commit}.",
        "-- Copyright (c) 2026 AllTheThings WoW Addon, MIT License: see AllTheThings-LICENSE.txt.",
        "-- \"mapID:x:y:faction:sourceIDs\", faction 0 = both, 1 = Horde, 2 = Alliance.",
        "local _, ns = ...",
        "ns.ATT_PLACES = {",
    ]
    for (map_id, x, y, faction), sources in sorted(places.items()):
        lines.append(f'"{map_id}:{number(x)}:{number(y)}:{faction}:{",".join(map(str, sources))}",')
    lines.append("}")
    OUT_DIR.mkdir(exist_ok=True)
    (OUT_DIR / "AllTheThings.lua").write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    (OUT_DIR / "AllTheThings-LICENSE.txt").write_text(license_text, encoding="utf-8", newline="\n")
    print(f"{len(found)} appearances, {len(places)} places")


if __name__ == "__main__":
    main()
