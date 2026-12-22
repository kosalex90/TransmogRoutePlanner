-- FarstriderLibData~Init.lua
-- Embedded in TransmogRoutePlanner on 2026-12-23: use a namespaced API field
-- instead of the standalone global (see THIRD_PARTY_NOTICES.md).
local _, FarstriderLibData = ...

local VERSION = 1785024000

if FarstriderLibData.EmbeddedFarstriderDataAPI and (FarstriderLibData.EmbeddedFarstriderDataAPI.VERSION or 0) >= VERSION then return end

FarstriderLibData.VERSION = VERSION
FarstriderLibData.Internal = {}
