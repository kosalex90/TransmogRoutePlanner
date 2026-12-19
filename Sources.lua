-- Sources: where an appearance comes from, using Blizzard's own collection data
-- plus the vendor/quest-giver locations learned in Core.lua.
local _, ns = ...

local S = {}
ns.Sources = S

local SOURCE = Enum.TransmogSource or {}
local JOURNAL = SOURCE.JournalEncounter or 1
local QUEST = SOURCE.Quest or 2
local VENDOR = SOURCE.Vendor or 3

-- Raid entrances Blizzard does not expose as journal entrance pins yet
-- (Midnight season 1). Real pins replace these once they exist.
local ENTRANCE_OVERRIDES = {
    [1307] = { mapID = 2405, x = 0.4505, y = 0.6471 }, -- The Voidspire
    [1308] = { mapID = 2424, x = 0.5261, y = 0.8575 }, -- March on Quel'Danas
    [1314] = { mapID = 2413, x = 0.6169, y = 0.6277 }, -- The Dreamrift
    [1316] = { mapID = 2413, x = 0.7348, y = 0.6635 }, -- Sporefall
}

local MAX_UI_MAP_ID = 3000

local instanceIDs -- localized instance name -> journalInstanceID
local entrances   -- journalInstanceID -> { mapID, x, y, mapType }

local function BuildInstanceIndex()
    instanceIDs = {}
    local current = EJ_GetCurrentTier()
    for tier = 1, EJ_GetNumTiers() do
        EJ_SelectTier(tier)
        for _, isRaid in ipairs({ false, true }) do
            local i = 1
            local id, name = EJ_GetInstanceByIndex(i, isRaid)
            while id do
                instanceIDs[name] = instanceIDs[name] or id
                i = i + 1
                id, name = EJ_GetInstanceByIndex(i, isRaid)
            end
        end
    end
    if current then EJ_SelectTier(current) end
end

-- Zone pins are preferred over continent pins: they are what TomTom shows best.
local function BuildEntranceIndex()
    entrances = {}
    for id, e in pairs(ENTRANCE_OVERRIDES) do
        entrances[id] = e
    end
    local ZONE, CONTINENT = Enum.UIMapType.Zone, Enum.UIMapType.Continent
    for mapID = 1, MAX_UI_MAP_ID do
        local info = C_Map.GetMapInfo(mapID)
        if info and (info.mapType == ZONE or info.mapType == CONTINENT) then
            for _, pin in ipairs(C_EncounterJournal.GetDungeonEntrancesForMap(mapID) or {}) do
                local id = pin.journalInstanceID
                local prev = id and entrances[id]
                if id and pin.position and (not prev or (prev.mapType ~= ZONE and info.mapType == ZONE)) then
                    local x, y = pin.position:GetXY()
                    entrances[id] = { mapID = mapID, x = x, y = y, mapType = info.mapType }
                end
            end
        end
    end
end

function S.InstanceTarget(instanceName)
    if not instanceIDs then BuildInstanceIndex() end
    local id = instanceIDs[instanceName]
    if not id then return nil end
    if not entrances then BuildEntranceIndex() end
    local e = entrances[id]
    return e and { mapID = e.mapID, x = e.x, y = e.y, title = instanceName } or nil
end

function S.ZoneName(mapID)
    local info = mapID and C_Map.GetMapInfo(mapID)
    return info and info.name or UNKNOWN
end

function S.SourceTypeName(sourceType)
    return _G["TRANSMOG_SOURCE_" .. tostring(sourceType)] or UNKNOWN
end

function S.SlotName(categoryID)
    local name = categoryID and C_TransmogCollection.GetCategoryInfo(categoryID)
    return name or ""
end

function S.ItemName(info)
    if info.name and info.name ~= "" then return info.name end
    C_Item.RequestLoadItemDataByID(info.itemID)
    return RETRIEVING_ITEM_INFO or "..."
end

-- Pieces of a set, ordered by slot.
function S.GetSetItems(setID)
    local items = {}
    for _, primary in ipairs(C_TransmogSets.GetSetPrimaryAppearances(setID) or {}) do
        -- "appearanceID" here is actually an item modified appearance (source) ID.
        local info = C_TransmogCollection.GetSourceInfo(primary.appearanceID)
        if info then
            items[#items + 1] = { sourceID = primary.appearanceID, collected = primary.collected, info = info }
        end
    end
    table.sort(items, function(a, b)
        return (a.info.categoryID or 99) < (b.info.categoryID or 99)
    end)
    return items
end

function S.CountSet(setID)
    local have, total = 0, 0
    for _, primary in ipairs(C_TransmogSets.GetSetPrimaryAppearances(setID) or {}) do
        total = total + 1
        if primary.collected then have = have + 1 end
    end
    return have, total
end

-- Armor type (Enum.ItemArmorSubclass: 1 cloth, 2 leather, 3 mail, 4 plate), or 0 for
-- pieces without one. Cloaks are always "cloth" in item data, so they count as 0.
local ARMOR_CLASS = Enum.ItemClass and Enum.ItemClass.Armor or 4
local armorTypes = {}

function S.ItemArmorType(itemID)
    local _, _, _, equipLoc, _, classID, subclassID = C_Item.GetItemInfoInstant(itemID)
    if classID == ARMOR_CLASS and equipLoc ~= "INVTYPE_CLOAK" and subclassID and subclassID >= 1 and subclassID <= 4 then
        return subclassID
    end
    return 0
end

-- A set's armor type is that of its first piece that has one.
function S.SetArmorType(setID)
    local cached = armorTypes[setID]
    if cached then return cached end
    local result = 0
    for _, primary in ipairs(C_TransmogSets.GetSetPrimaryAppearances(setID) or {}) do
        local info = C_TransmogCollection.GetSourceInfo(primary.appearanceID)
        result = info and S.ItemArmorType(info.itemID) or 0
        if result ~= 0 then break end
    end
    armorTypes[setID] = result
    return result
end

function S.ArmorTypeName(subclassID)
    local getName = C_Item.GetItemSubClassInfo or GetItemSubClassInfo
    return getName(ARMOR_CLASS, subclassID) or UNKNOWN
end

function S.ExpansionName(expansionID)
    return _G["EXPANSION_NAME" .. tostring(expansionID)] or ("Expansion " .. tostring(expansionID))
end

-- Expansion an item belongs to; nil until the item data is loaded.
function S.ItemExpansion(itemID)
    local expansionID = select(15, C_Item.GetItemInfo(itemID))
    if expansionID == nil then C_Item.RequestLoadItemDataByID(itemID) end
    return expansionID
end

local MAX_COLLECTION_CATEGORY = 40
local armorCategories, weaponCategories

-- Wardrobe categories split into armor slots (head, chest...) and weapon types.
function S.Categories()
    if armorCategories then return armorCategories, weaponCategories end
    local armor, weapons = {}, {}
    for id = 1, MAX_COLLECTION_CATEGORY do
        -- Past the last category the API raises an error instead of returning nil.
        local ok, name, isWeapon = pcall(C_TransmogCollection.GetCategoryInfo, id)
        if not ok then break end
        if name then
            local list = isWeapon and weapons or armor
            list[#list + 1] = { id = id, name = name }
        end
    end
    -- Only cache a real answer: the menu may first ask before collection data is ready.
    if #armor > 0 then armorCategories, weaponCategories = armor, weapons end
    return armor, weapons
end

-- One entry per appearance of a category: { visualID, sourceID, collected, usable }.
local categoryAppearances = {}

function S.GetCategoryAppearances(categoryID)
    local list = categoryAppearances[categoryID]
    if list then return list end
    list = {}
    for _, app in ipairs(C_TransmogCollection.GetCategoryAppearances(categoryID) or {}) do
        if not app.isHideVisual then
            local sources = C_TransmogCollection.GetAllAppearanceSources(app.visualID)
            local sourceID = sources and sources[1]
            if sourceID then
                list[#list + 1] = { visualID = app.visualID, sourceID = sourceID, collected = app.isCollected, usable = app.isUsable }
            end
        end
    end
    categoryAppearances[categoryID] = list
    return list
end

function S.InvalidateCollection()
    wipe(categoryAppearances)
end

local function UnknownHint(sourceType)
    if sourceType == VENDOR then
        return " - vendor location not learned yet (open the vendor once)"
    elseif sourceType == QUEST then
        return " - quest giver not learned yet (open the quest once)"
    end
    return ""
end

-- AllTheThings (optional): its database places items under the vendor, quest giver
-- or zone they come from. The first ancestor with coordinates is where to go.
-- ATT coords: { [mapID] = { { x, y }, ... } } with x/y in 0..100.
local MAX_ATT_DEPTH = 20

local function FirstCoord(coords)
    for mapID, list in pairs(coords) do
        local c = type(list) == "table" and list[1]
        if type(c) == "table" and c[1] and c[2] then
            return mapID, c[1] / 100, c[2] / 100
        end
    end
end

local function FindATTTarget(groups)
    for _, group in ipairs(groups) do
        local node, depth = group, 0
        while node and depth < MAX_ATT_DEPTH do
            if type(node.coords) == "table" then
                local mapID, x, y = FirstCoord(node.coords)
                if mapID then
                    local title = node ~= group and (node.text or node.name) or nil
                    return { mapID = mapID, x = x, y = y, title = title }
                end
            end
            node = node.sourceParent or node.parent
            depth = depth + 1
        end
    end
end

function S.ATTTarget(sourceID, itemID)
    local att = _G.AllTheThings
    if not (att and att.SearchForField) then return nil end
    for _, search in ipairs({ { "sourceID", sourceID }, { "itemID", itemID } }) do
        -- ATT's groups are lazily computed tables; any surprise there must not break this panel.
        local ok, target = pcall(function()
            local groups = att.SearchForField(search[1], search[2])
            return type(groups) == "table" and FindATTTarget(groups) or nil
        end)
        if ok and target then return target end
    end
end

-- Every way to get this appearance: the source itself first, then other items
-- with the same look (any of them completes the set slot).
-- hint (optional) = { instance = <set label>, difficulty = <set description> }: tier pieces
-- often come from tokens, so Blizzard has no drop data for them, but the set names its raid.
function S.GetOptions(sourceID, hint)
    local base = C_TransmogCollection.GetSourceInfo(sourceID)
    if not base then return {} end

    local ordered = { sourceID }
    for _, id in ipairs(C_TransmogCollection.GetAllAppearanceSources(base.visualID) or {}) do
        if id ~= sourceID then ordered[#ordered + 1] = id end
    end

    local options, unknown, seen = {}, {}, {}
    local function add(list, option)
        if not seen[option.text] then
            seen[option.text] = true
            list[#list + 1] = option
        end
    end

    for _, sid in ipairs(ordered) do
        local si = C_TransmogCollection.GetSourceInfo(sid)
        if si then
            local prefix = sid ~= sourceID and (S.ItemName(si) .. ": ") or ""
            local typeName = S.SourceTypeName(si.sourceType)
            local found = false

            if si.sourceType == JOURNAL then
                for _, drop in ipairs(C_TransmogCollection.GetAppearanceSourceDrops(sid) or {}) do
                    local diffs = ""
                    if drop.difficulties and #drop.difficulties > 0 then
                        diffs = " (" .. table.concat(drop.difficulties, ", ") .. ")"
                    end
                    add(options, {
                        text = string.format("%s%s: %s - %s%s", prefix, typeName, drop.instance or UNKNOWN, drop.encounter or UNKNOWN, diffs),
                        target = drop.instance and S.InstanceTarget(drop.instance),
                    })
                    found = true
                end
                local hintTarget = not found and sid == sourceID and hint and hint.instance and S.InstanceTarget(hint.instance)
                if hintTarget then
                    local diff = (hint.difficulty and hint.difficulty ~= "") and (" (" .. hint.difficulty .. ")") or ""
                    add(options, { text = string.format("%s: %s%s", typeName, hint.instance, diff), target = hintTarget })
                    found = true
                end
            end

            local v = TMRP_DB.vendors[si.itemID]
            if v then
                add(options, {
                    text = string.format("%sVendor: %s (%s)", prefix, v.npc, S.ZoneName(v.mapID)),
                    target = { mapID = v.mapID, x = v.x, y = v.y, title = v.npc },
                })
                found = true
            end

            local q = TMRP_DB.quests[si.itemID]
            if q then
                add(options, {
                    text = string.format("%sQuest: %s - %s (%s)", prefix, q.quest or UNKNOWN, q.npc or UNKNOWN, S.ZoneName(q.mapID)),
                    target = { mapID = q.mapID, x = q.x, y = q.y, title = q.quest or q.npc },
                })
                found = true
            end

            if not found then
                local att = S.ATTTarget(sid, si.itemID)
                if att then
                    att.title = att.title or S.ItemName(si)
                    add(options, {
                        text = string.format("%s%s: %s (%s, AllTheThings)", prefix, typeName, att.title, S.ZoneName(att.mapID)),
                        target = att,
                    })
                    found = true
                end
            end

            if not found then
                add(unknown, { text = prefix .. typeName .. UnknownHint(si.sourceType) })
            end
        end
    end

    -- Sources with no location only matter when nothing else is known.
    return #options > 0 and options or unknown
end
