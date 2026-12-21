-- Core: saved variables, events, slash commands and the vendor/quest-giver learning.
local ADDON, ns = ...

ns.name = "Transmog Route Planner"

function ns.Print(fmt, ...)
    print("|cff66ccff[TMRP]|r " .. string.format(fmt, ...))
end

-- Midnight can hand out "secret" values (GUIDs, names) in restricted contexts.
-- They must never be stored, so they are dropped here.
local function Clean(value)
    if value ~= nil and issecretvalue and issecretvalue(value) then
        return nil
    end
    return value
end

function ns.PlayerPosition()
    local mapID = C_Map.GetBestMapForUnit("player")
    if not mapID then return nil end
    local pos = C_Map.GetPlayerMapPosition(mapID, "player")
    if not pos then return nil end
    local x, y = pos:GetXY()
    return mapID, x, y
end

local function NpcInfo(unit)
    local name = Clean(UnitName(unit))
    local guid = Clean(UnitGUID(unit))
    local npcID = guid and tonumber((select(6, strsplit("-", guid))))
    return name, npcID
end

-- Only items that have a transmog appearance are worth remembering.
local function Remember(bucket, itemID, entry)
    if itemID and C_TransmogCollection.GetItemInfo(itemID) then
        TMRP_DB[bucket][itemID] = entry
    end
end

local function LearnMerchant()
    local mapID, x, y = ns.PlayerPosition()
    local npc, npcID = NpcInfo("npc")
    if not (mapID and npc) then return end
    for i = 1, GetMerchantNumItems() do
        local itemID = GetMerchantItemID(i)
        Remember("vendors", itemID, { npc = npc, npcID = npcID, mapID = mapID, x = x, y = y })
    end
end

local function LearnQuest()
    local mapID, x, y = ns.PlayerPosition()
    if not mapID then return end
    local npc = NpcInfo("questnpc") or NpcInfo("npc")
    local entry = {
        quest = Clean(GetTitleText()),
        questID = Clean(GetQuestID()),
        npc = npc, mapID = mapID, x = x, y = y,
    }
    local counts = { reward = GetNumQuestRewards(), choice = GetNumQuestChoices() }
    for kind, count in pairs(counts) do
        for i = 1, count do
            local link = GetQuestItemLink(kind, i)
            Remember("quests", link and C_Item.GetItemInfoInstant(link), entry)
        end
    end
end

local refreshPending = false
local function RequestRefresh()
    if refreshPending or not (ns.UI and ns.UI:IsShown()) then return end
    refreshPending = true
    C_Timer.After(0.3, function()
        refreshPending = false
        ns.UI:Refresh()
    end)
end
ns.RequestRefresh = RequestRefresh

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("MERCHANT_SHOW")
events:RegisterEvent("MERCHANT_UPDATE")
events:RegisterEvent("QUEST_DETAIL")
events:RegisterEvent("TRANSMOG_COLLECTION_UPDATED")
events:RegisterEvent("GET_ITEM_INFO_RECEIVED")
events:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 ~= ADDON then return end
        TMRP_DB = TMRP_DB or {}
        TMRP_DB.vendors = TMRP_DB.vendors or {}
        TMRP_DB.quests = TMRP_DB.quests or {}
        if TMRP_DB.bundledData == nil then TMRP_DB.bundledData = true end
        -- 0.2 kept armor type and weapon category in one "typeFilter" value.
        if TMRP_DB.typeFilter then
            TMRP_DB.armor = TMRP_DB.armor or tonumber(TMRP_DB.typeFilter:match("^armor(%d)$"))
            TMRP_DB.category = TMRP_DB.category or tonumber(TMRP_DB.typeFilter:match("^weapon(%d+)$"))
            TMRP_DB.typeFilter = nil
        end
        events:UnregisterEvent("ADDON_LOADED")
    elseif event == "MERCHANT_SHOW" or event == "MERCHANT_UPDATE" then
        LearnMerchant()
    elseif event == "QUEST_DETAIL" then
        LearnQuest()
    elseif event == "TRANSMOG_COLLECTION_UPDATED" then
        if ns.UI then ns.UI:InvalidateCounts() end
        RequestRefresh()
    elseif event == "GET_ITEM_INFO_RECEIVED" then
        RequestRefresh()
    end
end)

function TMRP_Toggle()
    ns.UI:Toggle()
end

SLASH_TMRP1 = "/tmrp"
SLASH_TMRP2 = "/transmogroute"
SlashCmdList.TMRP = function(msg)
    local cmd, rest = strtrim(msg or ""):match("^(%S*)%s*(.-)$")
    cmd = cmd:lower()
    if cmd == "" then
        ns.UI:Toggle()
    elseif cmd == "item" then
        local _, sourceID = C_TransmogCollection.GetItemInfo(rest)
        if sourceID then
            ns.UI:ShowSource(sourceID)
        else
            ns.Print("No transmog appearance for: %s", rest)
        end
    elseif cmd == "stop" then
        ns.Route:Stop()
    elseif cmd == "minimap" then
        ns.SetMinimapButtonShown(TMRP_DB.minimap.hide == true)
    else
        ns.Print("/tmrp - open the planner")
        ns.Print("/tmrp item <shift-click item> - where to get an item")
        ns.Print("/tmrp stop - stop the current route")
        ns.Print("/tmrp minimap - show / hide the minimap button")
    end
end
