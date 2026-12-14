--!strict
--[[
	StreamingTags.luau
	Canonical CollectionService tags for AVERON StreamingEnabled world streaming,
	LOD/quality presets, dusk/night illumination, and imported mesh asset tracking.
]]

local StreamingTags = {}

-- Streaming & LOD classification
StreamingTags.HeroLandmark = "AveronHeroLandmark" -- Major towers, Business Centre, Flyover (high-priority visibility)
StreamingTags.DistrictProp = "AveronDistrictProp" -- Benches, bins, bollards, umbrellas, signs (streamable detail)
StreamingTags.Foliage = "AveronFoliage" -- Trees, hedges, planters
StreamingTags.AmbientTraffic = "AveronAmbientTraffic" -- Pooled vehicles
StreamingTags.AmbientPedestrian = "AveronAmbientPedestrian" -- Pooled walkers
StreamingTags.ImportedMesh = "AveronImportedMesh" -- Free verified Creator Store MeshParts logged in docs/ASSET_LOG.md

-- Dusk / Night lighting automation (matches DistrictAtmosphereBuilder)
StreamingTags.NightLight = "AveronNightLight"
StreamingTags.WindowGlow = "AveronWindowGlow"
StreamingTags.ShopSign = "AveronShopSign"

return StreamingTags
