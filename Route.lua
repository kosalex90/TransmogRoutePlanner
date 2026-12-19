-- Route: travel path to a target. FarstriderLib (if installed) gives a step-by-step
-- path through portals/flights; each step is shown as a TomTom waypoint, or as the
-- Blizzard map pin when TomTom is missing.
local _, ns = ...

local R = {}
ns.Route = R

local ARRIVE_DISTANCE = 15

local tomtomUID, userWaypoint
local target, trail, step

local tracker = CreateFrame("Frame", "TMRP_RouteTracker", UIParent, "BackdropTemplate")
tracker:SetSize(380, 54)
tracker:SetPoint("TOP", 0, -120)
tracker:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 },
})
tracker:SetBackdropColor(0.05, 0.05, 0.08, 0.9)
tracker:SetMovable(true)
tracker:EnableMouse(true)
tracker:RegisterForDrag("LeftButton")
tracker:SetScript("OnDragStart", tracker.StartMoving)
tracker:SetScript("OnDragStop", tracker.StopMovingOrSizing)
tracker:Hide()

tracker.title = tracker:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
tracker.title:SetPoint("TOPLEFT", 8, -7)
tracker.title:SetPoint("RIGHT", -110, 0)
tracker.title:SetJustifyH("LEFT")

tracker.text = tracker:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
tracker.text:SetPoint("TOPLEFT", tracker.title, "BOTTOMLEFT", 0, -4)
tracker.text:SetPoint("RIGHT", -110, 0)
tracker.text:SetJustifyH("LEFT")
tracker.text:SetWordWrap(true)

local stopButton = CreateFrame("Button", nil, tracker, "UIPanelButtonTemplate")
stopButton:SetSize(50, 20)
stopButton:SetPoint("RIGHT", -6, 0)
stopButton:SetText("Stop")
stopButton:SetScript("OnClick", function() R:Stop() end)

local skipButton = CreateFrame("Button", nil, tracker, "UIPanelButtonTemplate")
skipButton:SetSize(50, 20)
skipButton:SetPoint("RIGHT", stopButton, "LEFT", -4, 0)
skipButton:SetText("Skip")
skipButton:SetScript("OnClick", function() R:Skip() end)

local function ClearWaypoint()
    if tomtomUID and TomTom and TomTom.RemoveWaypoint then
        TomTom:RemoveWaypoint(tomtomUID)
    end
    tomtomUID = nil
    if userWaypoint then
        C_Map.ClearUserWaypoint()
        C_SuperTrack.SetSuperTrackedUserWaypoint(false)
        userWaypoint = false
    end
end

-- The Blizzard pin cannot be placed on every map (e.g. some instance maps):
-- walk up the map tree until one accepts it.
local function PinnableLocation(mapID, x, y)
    if C_Map.CanSetUserWaypointOnMap(mapID) then return mapID, x, y end
    local continentID, worldPos = C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(x, y))
    local info = C_Map.GetMapInfo(mapID)
    while worldPos and info and info.parentMapID and info.parentMapID > 0 do
        local parentID = info.parentMapID
        if C_Map.CanSetUserWaypointOnMap(parentID) then
            local _, pos = C_Map.GetMapPosFromWorldPos(continentID, worldPos, parentID)
            if pos then return parentID, pos.x, pos.y end
        end
        info = C_Map.GetMapInfo(parentID)
    end
end

local function SetWaypoint(mapID, x, y, title)
    ClearWaypoint()
    if TomTom and TomTom.AddWaypoint then
        tomtomUID = TomTom:AddWaypoint(mapID, x, y, {
            title = title, source = ns.name,
            persistent = false, minimap = true, world = true, silent = true,
        })
        if tomtomUID then return end
    end
    local pinMap, pinX, pinY = PinnableLocation(mapID, x, y)
    if pinMap then
        C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(pinMap, pinX, pinY))
        C_SuperTrack.SetSuperTrackedUserWaypoint(true)
        userWaypoint = true
    else
        ns.Print("Cannot place a waypoint on map %d", mapID)
    end
end

local function NodeLocation(node)
    local loc = node.loc
    if loc.isUI then return loc.mapId, loc.pos.x, loc.pos.y end
    local mapID, pos = C_Map.GetMapPosFromWorldPos(loc.mapId, CreateVector2D(loc.pos.x, loc.pos.y))
    if pos then return mapID, pos.x, pos.y end
end

local function ShowStep()
    local node = trail and trail[step]
    if node and step < #trail then
        local mapID, x, y = NodeLocation(node)
        local text = node.loca or target.title
        if IsInInstance() then text = "Leave your current instance" end
        tracker.title:SetText(string.format("%s  |cff999999(step %d/%d)|r", target.title, step, #trail))
        tracker.text:SetText(text)
        if mapID then SetWaypoint(mapID, x, y, text) end
    else
        tracker.title:SetText(target.title)
        tracker.text:SetText(string.format("%s (%.1f, %.1f)", ns.Sources.ZoneName(target.mapID), target.x * 100, target.y * 100))
        SetWaypoint(target.mapID, target.x, target.y, target.title)
    end
    tracker:Show()
end

local function ComputeTrail()
    trail, step = nil, 1
    local api = FarstriderLib_API
    if api and api.FindTrailTo then
        local ok, path = pcall(api.FindTrailTo, target.mapID, target.x, target.y, 0)
        if ok and type(path) == "table" and #path > 0 then trail = path end
    end
    ShowStep()
end

local function DistanceTo(mapID, x, y)
    local pMap, px, py = ns.PlayerPosition()
    if not pMap then return nil end
    local _, a = C_Map.GetWorldPosFromMapPos(pMap, CreateVector2D(px, py))
    local _, b = C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(x, y))
    if not (a and b) then return nil end
    return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2)
end

local function Tick()
    local node = trail and trail[step]
    if not node or step >= #trail or not node.checkDistance or IsInInstance() then return end
    local loc = node.completionLoc or node.loc
    local mapID, x, y = NodeLocation({ loc = loc })
    local d = mapID and DistanceTo(mapID, x, y)
    if d and d < ARRIVE_DISTANCE then
        step = step + 1
        ShowStep()
    end
end

local ticker
local zoneEvents = CreateFrame("Frame")
zoneEvents:SetScript("OnEvent", function()
    C_Timer.After(1, function()
        if target then ComputeTrail() end
    end)
end)

-- target = { mapID, x, y, title } with x/y in 0..1
function R:Start(newTarget)
    target = newTarget
    ComputeTrail()
    if not ticker then ticker = C_Timer.NewTicker(1, Tick) end
    zoneEvents:RegisterEvent("ZONE_CHANGED_NEW_AREA")
    zoneEvents:RegisterEvent("PLAYER_ENTERING_WORLD")
    if not trail and not (FarstriderLib_API and FarstriderLib_API.FindTrailTo) then
        ns.Print("FarstriderLib not found: showing a direct waypoint only.")
    end
end

function R:Skip()
    if trail and step < #trail then
        step = step + 1
        ShowStep()
    end
end

function R:Stop()
    target, trail = nil, nil
    if ticker then ticker:Cancel(); ticker = nil end
    zoneEvents:UnregisterAllEvents()
    ClearWaypoint()
    tracker:Hide()
end
