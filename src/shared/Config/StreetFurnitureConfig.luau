--!strict
--[[
	StreetFurnitureConfig.luau
	Prompt 4 of 10 — Deterministic spline & anchor configuration for AVERON roads,
	crossings, stone paving, and street furniture.

	Shared by both the Studio-only editor placement tool
	(tools/PlaceStreetFurniture.studio.luau) and DistrictPlazaAndRoadsBuilder
	so props are spaced with purpose and can be retuned in one place.
]]

export type Vec3Tuple = { number }

export type SplineSpec = {
	Id: string,
	StartPos: Vec3Tuple,
	EndPos: Vec3Tuple,
	Spacing: number,
	ExcludeXAbsBelow: number?, -- Optional exclusion zone around central plaza
	SideSign: number, -- +1 facing South (+Z), -1 facing North (-Z)
}

export type PropPlacement = {
	Kind: string, -- "Bollard" | "Bench" | "LitterBin" | "BusShelter" | "InfoKiosk" | "BikeRack" | "FireHydrant" | "RoadSign"
	Position: Vec3Tuple,
	YawDeg: number,
	Label: string?,
	HeroLight: boolean?, -- True only on budget-approved foreground hero props
}

local StreetFurnitureConfig = {}

-- Light budget guard for Prompt 4 street furniture (real PointLights added on top of streetlamps)
StreetFurnitureConfig.MaxAddedDynamicLights = 4

-- Fictional AVERON brand ads cycled on Bus Stop lit advert panels
StreetFurnitureConfig.BusStopAds = {
	{
		Brand = "AVERON MOTORS",
		Headline = "THE NEW GT-E COUPÉ",
		Accent = { 236, 72, 153 }, -- Magenta-pink glow matching target
		Bg = { 34, 16, 48 },
	},
	{
		Brand = "APEX COFFEE CO.",
		Headline = "MORNING ROAST · CENTRAL PLAZA",
		Accent = { 245, 185, 66 },
		Bg = { 24, 22, 34 },
	},
	{
		Brand = "AURA SKYLINE",
		Headline = "PENTHOUSE RESIDENCES NOW LEASING",
		Accent = { 56, 189, 248 },
		Bg = { 12, 24, 46 },
	},
	{
		Brand = "AVERON TRANSIT",
		Headline = "LINE 01 · EXPRESS TO WATERFRONT",
		Accent = { 16, 185, 129 },
		Bg = { 14, 30, 38 },
	},
}

-- Zebra crossing X coordinates along Starter Boulevard (Z = 0)
StreetFurnitureConfig.CrossingsX = { -124, -44, 44, 124 }

-- Road surface detail coordinates (tyre wear tracks, asphalt patches, direction arrows)
StreetFurnitureConfig.RoadLanesZ = { -6.5, 6.5 }
StreetFurnitureConfig.AsphaltPatches = {
	{ X = -96, Z = 4.2, SX = 16, SZ = 6.5, Tone = 24 },
	{ X = -58, Z = -5.5, SX = 12, SZ = 5.2, Tone = 34 },
	{ X = -28, Z = 7.8, SX = 14, SZ = 5.8, Tone = 22 },
	{ X = 18, Z = -6.2, SX = 15, SZ = 6.0, Tone = 32 },
	{ X = 64, Z = 5.4, SX = 18, SZ = 6.8, Tone = 25 },
	{ X = 110, Z = -4.8, SX = 14, SZ = 5.5, Tone = 33 },
}

-- Sidewalk splines for evenly-spaced bollards & streetlamps
StreetFurnitureConfig.BollardSplines = {
	{ Id = "NorthSidewalkBollards", StartPos = { -148, 0, -15.4 }, EndPos = { 148, 0, -15.4 }, Spacing = 16, ExcludeXAbsBelow = 0, SideSign = 1 },
	{ Id = "SouthSidewalkBollards", StartPos = { -148, 0, 15.4 }, EndPos = { 148, 0, 15.4 }, Spacing = 16, ExcludeXAbsBelow = 0, SideSign = -1 },
} :: { SplineSpec }

StreetFurnitureConfig.LampSplines = {
	{ Id = "NorthBoulevardLamps", StartPos = { -152, 0, -20.5 }, EndPos = { 152, 0, -20.5 }, Spacing = 38, ExcludeXAbsBelow = 36, SideSign = 1 },
	{ Id = "SouthBoulevardLamps", StartPos = { -152, 0, 20.5 }, EndPos = { 152, 0, 20.5 }, Spacing = 38, ExcludeXAbsBelow = 36, SideSign = -1 },
} :: { SplineSpec }

-- Curated, purposeful street furniture placements (including the Target HERO / PLAZA foreground trio!)
StreetFurnitureConfig.HeroAndDistrictProps = {
	-- TARGET FOREGROUND TRIO (visible in both PLAZA shot & HERO foreground right!)
	{ Kind = "Bollard", Position = { -34.0, 0, 17.5 }, YawDeg = 0, HeroLight = true },
	{ Kind = "LitterBin", Position = { -31.0, 0, 17.4 }, YawDeg = 180 },
	{ Kind = "Bench", Position = { -26.2, 0, 18.0 }, YawDeg = 180, HeroLight = true },
	-- Close-to-camera HERO foreground-right trio (right beside the zebra crossing!)
	{ Kind = "Bollard", Position = { -43.5, 0, 15.8 }, YawDeg = 0 },
	{ Kind = "LitterBin", Position = { -40.8, 0, 16.5 }, YawDeg = 180 },
	{ Kind = "Bench", Position = { -37.2, 0, 17.6 }, YawDeg = 180 },
	-- Foreground-left framing bollard matching target image bottom-left
	{ Kind = "Bollard", Position = { -47.0, 0, 16.5 }, YawDeg = 0, HeroLight = true },

	-- BUS STOP SHELTERS WITH ANIMATED LIT ADVERT PANELS (left foreground of HERO + East boulevard)
	{ Kind = "BusShelter", Position = { -49.0, 0, -18.8 }, YawDeg = 0, HeroLight = true },
	{ Kind = "BusShelter", Position = { 82.0, 0, 20.2 }, YawDeg = 180 },

	-- DIGITAL INFO KIOSKS (electric-blue screen glow — one framed in HERO left-midground!)
	{ Kind = "InfoKiosk", Position = { -37.5, 0, -17.0 }, YawDeg = 25, Label = "AVERON CENTRAL\nPLAZA & TRANSIT" },
	{ Kind = "InfoKiosk", Position = { 37.5, 0, 17.0 }, YawDeg = -155, Label = "SHOPPING & CIVIC\nDIRECTORY" },
	{ Kind = "InfoKiosk", Position = { 172.0, 5.0, 42.0 }, YawDeg = 90, Label = "PROMENADE\nOVERLOOK MAP" },

	-- ADDITIONAL GLOWING BENCHES & SLATTED BINS AROUND PLAZA & SIDEWALKS
	{ Kind = "Bench", Position = { -12.0, 0, 19.0 }, YawDeg = 180 },
	{ Kind = "LitterBin", Position = { -7.5, 0, 18.8 }, YawDeg = 180 },
	{ Kind = "Bench", Position = { -16.0, 0, -19.5 }, YawDeg = 0 },
	{ Kind = "LitterBin", Position = { -11.5, 0, -19.2 }, YawDeg = 0 },
	{ Kind = "Bench", Position = { 12.0, 0, 19.0 }, YawDeg = 180 },
	{ Kind = "Bench", Position = { -86.0, 0, 20.0 }, YawDeg = 180 },
	{ Kind = "LitterBin", Position = { -81.5, 0, 19.8 }, YawDeg = 180 },
	{ Kind = "Bench", Position = { 88.0, 0, -20.0 }, YawDeg = 0 },
	{ Kind = "LitterBin", Position = { 92.5, 0, -19.8 }, YawDeg = 0 },

	-- BIKE RACKS
	{ Kind = "BikeRack", Position = { -66.0, 0, -20.5 }, YawDeg = 0 },
	{ Kind = "BikeRack", Position = { 66.0, 0, 20.5 }, YawDeg = 180 },
	{ Kind = "BikeRack", Position = { 180.0, 5.0, 37.5 }, YawDeg = 0 },

	-- FIRE HYDRANTS (curbside)
	{ Kind = "FireHydrant", Position = { -56.0, 0, 15.2 }, YawDeg = 0 },
	{ Kind = "FireHydrant", Position = { 56.0, 0, -15.2 }, YawDeg = 180 },
	{ Kind = "FireHydrant", Position = { -134.0, 0, -15.2 }, YawDeg = 180 },
	{ Kind = "FireHydrant", Position = { 134.0, 0, 15.2 }, YawDeg = 0 },

	-- ROAD SIGNS MATCHING CROSSINGS & SPEED LIMITS (slim, positioned clear of HERO camera sightline!)
	{ Kind = "RoadSign", Position = { -53.5, 0, 15.2 }, YawDeg = 0, Label = "CROSSING" },
	{ Kind = "RoadSign", Position = { 53.5, 0, -15.2 }, YawDeg = 180, Label = "CROSSING" },
	{ Kind = "RoadSign", Position = { -130.0, 0, 15.6 }, YawDeg = 90, Label = "30 MPH" },
	{ Kind = "RoadSign", Position = { 130.0, 0, -15.6 }, YawDeg = -90, Label = "BUSINESS\nDISTRICT" },
} :: { PropPlacement }

-- Pure spline sampler used by both Studio placement tool and unit tests
function StreetFurnitureConfig.SampleSpline(spec: SplineSpec): { Vec3Tuple }
	local out: { Vec3Tuple } = {}
	if spec.Spacing <= 0 then
		return out
	end
	local dx = spec.EndPos[1] - spec.StartPos[1]
	local dy = spec.EndPos[2] - spec.StartPos[2]
	local dz = spec.EndPos[3] - spec.StartPos[3]
	local totalLen = math.sqrt(dx * dx + dy * dy + dz * dz)
	if totalLen <= 0.001 then
		return out
	end
	local steps = math.floor(totalLen / spec.Spacing)
	local excludeX = spec.ExcludeXAbsBelow or 0
	for i = 0, steps do
		local t = (i * spec.Spacing) / totalLen
		local x = spec.StartPos[1] + dx * t
		local y = spec.StartPos[2] + dy * t
		local z = spec.StartPos[3] + dz * t
		if excludeX <= 0 or math.abs(x) > excludeX then
			table.insert(out, {
				math.floor(x * 100 + 0.5) / 100,
				math.floor(y * 100 + 0.5) / 100,
				math.floor(z * 100 + 0.5) / 100,
			})
		end
	end
	return out
end

function StreetFurnitureConfig.CountHeroDynamicLights(): number
	local count = 0
	for _, prop in ipairs(StreetFurnitureConfig.HeroAndDistrictProps) do
		if prop.HeroLight then
			count += 1
		end
	end
	return count
end

return StreetFurnitureConfig
