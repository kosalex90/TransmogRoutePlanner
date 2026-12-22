-- FarstriderLibData~Finalizer.lua
-- Embedded build: expose the API on the host namespace only; do not set globals.
local _, FarstriderLibData = ...

if not FarstriderLibData.Internal then return end

FarstriderLibData.Internal = nil

---@type FarstriderLibDataAPI
FarstriderLibData.EmbeddedFarstriderDataAPI = {
    VERSION = FarstriderLibData.VERSION,
    WAYPOINTS = FarstriderLibData.Waypoints,
    CONFIG = FarstriderLibData.Config,
    GetLocalizedString = function(locaId)
        return FarstriderLibData.WaypointL[locaId] or FarstriderLibData.L["Waypoint_" .. locaId]
    end,
    IsBindLocationSupported = function()
        return FarstriderLibData.AreaL[GetBindLocation()] ~= nil
    end,
    GetHousingData = function()
        return FarstriderLibData.HousingData
    end,
    UpdateHousingExitLocation = function()
        if not FarstriderLibData_CharacterSettings then
            FarstriderLibData_CharacterSettings = {}
        end

        FarstriderLibData_CharacterSettings.housingExitLocation = FarstriderLibData.Util.GetPlayerLocation()
    end,
    GetHelpfulItems = function()
        return FarstriderLibData.Connections.helpfulItems
    end
}
