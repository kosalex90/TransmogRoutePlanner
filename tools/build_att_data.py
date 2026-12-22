"""Build Data/AllTheThings.lua: where appearances come from, taken from AllTheThings.

AllTheThings (https://github.com/ATTWoWAddon/AllTheThings) is MIT licensed since
commit 0f35cf3 (2026-02-16). Its license text is copied next to the data.

Usage:  pip install lupa
        python tools/build_att_data.py <commit sha>
        python tools/build_att_data.py --local <path to an installed AllTheThings>
        python tools/build_att_data.py --local <path> --merge-existing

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


def collect_database(documents):
    """documents: iterable of (name, Lua source text); returns the location index."""
    found = collections.defaultdict(set)

    def emit(source_id, depth, map_id, x, y, faction):
        found[int(source_id)].add((int(depth), int(map_id), float(x), float(y), int(faction)))

    lua = lua51.LuaRuntime(register_eval=False, register_builtins=False, encoding="latin-1")
    load = lua.execute(LUA_LOADER)
    for path, source in documents:
        error = load(source, path, emit)
        if error:
            sys.exit(f"{path}: {error}")
    return found


def collect(commit):
    """sourceID -> set of (depth, mapID, x, y, faction), from a GitHub commit."""
    tree = json.loads(fetch(f"https://api.github.com/repos/{REPO}/git/trees/{commit}?recursive=1"))
    if tree.get("truncated"):
        sys.exit("GitHub returned a truncated file list")
    files = [e["path"] for e in tree["tree"] if e["path"].startswith(DB_DIR) and e["path"].endswith(".lua")]
    if not files:
        sys.exit(f"No files in {DB_DIR}: the AllTheThings layout has changed")
    documents = [
        (path, raw(commit, path).decode("latin-1"))
        for path in files
        if pathlib.PurePosixPath(path).stem not in SKIPPED
    ]
    return collect_database(documents)


def collect_local(addon_dir):
    """Like collect(), but reads db/Standard/Categories from an installed addon folder."""
    root = pathlib.Path(addon_dir).resolve()
    categories = root / DB_DIR
    if not (root / "AllTheThings.toc").is_file() or not categories.is_dir():
        sys.exit(f"{root} is not an installed AllTheThings addon (missing AllTheThings.toc or {DB_DIR})")
    license_text = (root / "LICENSE").read_text(encoding="utf-8")
    if not license_text.startswith("MIT License"):
        sys.exit("This AllTheThings installation is not MIT licensed")
    toc = (root / "AllTheThings.toc").read_text(encoding="utf-8")
    version_match = re.search(r"^## Version:\s*(\S+)", toc, re.MULTILINE)
    version = version_match.group(1) if version_match else "unknown version"
    files = sorted(categories.glob("*.lua"))
    documents = [
        (f"{DB_DIR}{path.name}", path.read_text(encoding="latin-1"))
        for path in files
        if path.stem not in SKIPPED
    ]
    if not documents:
        sys.exit(f"No Lua database files in {categories}")
    return collect_database(documents), version, license_text


def load_existing_places():
    """Return the placements already bundled, so a local snapshot never drops an older location."""
    path = OUT_DIR / "AllTheThings.lua"
    if not path.is_file():
        return {}
    existing = collections.defaultdict(set)
    pattern = re.compile(r'^"(\d+):([\d.]+):([\d.]+):([012]):([\d,]+)",$')
    for line in path.read_text(encoding="utf-8").splitlines():
        match = pattern.match(line)
        if not match:
            continue
        map_id, x, y, faction, sources = match.groups()
        key = (int(map_id), float(x), float(y), int(faction))
        existing[key].update(int(source_id) for source_id in sources.split(","))
    return existing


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


def write_data(found, source_lines, license_text, existing=None):
    places = collections.defaultdict(set)
    for source_id in sorted(found):
        for map_id, x, y, faction in choose(found[source_id]):
            places[(map_id, x, y, faction)].add(source_id)
    kept = 0
    for key, sources in (existing or {}).items():
        before = len(places[key])
        places[key].update(sources)
        kept += len(places[key]) - before
    if existing:
        source_lines.append(
            f"-- Merged with the previous bundle ({kept} older source placements kept for broader coverage)."
        )

    lines = [
        "-- Generated by tools/build_att_data.py. Do not edit.",
        *source_lines,
        "-- Copyright (c) 2026 AllTheThings WoW Addon, MIT License: see AllTheThings-LICENSE.txt.",
        "-- \"mapID:x:y:faction:sourceIDs\", faction 0 = both, 1 = Horde, 2 = Alliance.",
        "local _, ns = ...",
        "ns.ATT_PLACES = {",
    ]
    for (map_id, x, y, faction), sources in sorted(places.items()):
        lines.append(f'"{map_id}:{number(x)}:{number(y)}:{faction}:{",".join(map(str, sorted(sources)))}",')
    lines.append("}")
    OUT_DIR.mkdir(exist_ok=True)
    (OUT_DIR / "AllTheThings.lua").write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    (OUT_DIR / "AllTheThings-LICENSE.txt").write_text(license_text, encoding="utf-8", newline="\n")
    total_sources = len(set().union(*places.values())) if places else 0
    print(f"{len(found)} appearances from snapshot, {total_sources} sources and {len(places)} places in bundle")


def main():
    args = sys.argv[1:]
    existing = None
    if len(args) in (2, 3) and args[0] == "--local" and (len(args) == 2 or args[2] == "--merge-existing"):
        found, version, license_text = collect_local(args[1])
        source_lines = [
            f"-- Data from the locally installed AllTheThings {version}, {DB_DIR}.",
        ]
        if len(args) == 3:
            existing = load_existing_places()
    elif len(args) == 1 and re.fullmatch(r"[0-9a-f]{40}", args[0]):
        commit = args[0]
        status = json.loads(fetch(f"https://api.github.com/repos/{REPO}/compare/{LICENSED_SINCE}...{commit}"))["status"]
        license_text = raw(commit, "LICENSE").decode("utf-8")
        if status not in ("ahead", "identical") or not license_text.startswith("MIT License"):
            sys.exit("This AllTheThings version is not MIT licensed")
        found = collect(commit)
        source_lines = [
            f"-- Data from AllTheThings, https://github.com/{REPO}, commit",
            f"-- {commit}.",
        ]
    else:
        sys.exit(__doc__)
    write_data(found, source_lines, license_text, existing)


if __name__ == "__main__":
    main()
