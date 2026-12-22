-- FarstriderLib~Finalizer.lua
-- Embedded build: expose the API on the host namespace only; do not set globals.
local _, FarstriderLib = ...

if not FarstriderLib.Internal then return end

FarstriderLib.Internal = nil

---@type FarstriderLibAPI
FarstriderLib.EmbeddedFarstriderAPI = {
    VERSION = FarstriderLib.VERSION,
    DATA = FarstriderLib.Data,
    Rebuild = FarstriderLib.Pathfinding.Rebuild,
    FindTrail = FarstriderLib.FindTrail,
    FindTrailTo = FarstriderLib.FindTrailTo,
}
