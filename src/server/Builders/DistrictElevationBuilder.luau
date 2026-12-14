--!strict
--[[
	DistrictElevationBuilder.luau
	Prompt 3 of 10 — Real Multi-Level Terrain, Elevation, Hero Left Flyover,
	Raised Promenade (Y = 5), Sloped Avenue, Smooth Ramps, Retaining Walls,
	Pedestrian Skybridge, Hillside Buildings & Tunnel Portal.

	All grades strictly obey ElevationConfig (<= 9% roads, <= 8% pedestrian ramps).
	All static parts are Anchored, simple collision, and CollectionService-tagged
	for StreamingEnabled. Zero overlap with existing 6 player plots or 8 Social NPCs.
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local ElevationConfig = require(ReplicatedStorage.Shared.Config.ElevationConfig)
local StreamingTags = require(ReplicatedStorage.Shared.Config.StreamingTags)
local DistrictAtmosphereBuilder = require(script.Parent.DistrictAtmosphereBuilder)

local DistrictElevationBuilder = {}

local function makePart(props: {
	Name: string,
	Size: Vector3,
	CFrame: CFrame?,
	Position: Vector3?,
	Color: Color3,
	Material: Enum.Material?,
	Transparency: number?,
	Reflectance: number?,
	CanCollide: boolean?,
	Tag: string?,
	Parent: Instance,
}): Part
	local p = Instance.new("Part")
	p.Name = props.Name
	p.Size = props.Size
	if props.CFrame then
		p.CFrame = props.CFrame
	elseif props.Position then
		p.Position = props.Position
	end
	p.Color = props.Color
	p.Material = props.Material or Enum.Material.Concrete
	p.Transparency = props.Transparency or 0
	p.Reflectance = props.Reflectance or 0
	p.CanCollide = if props.CanCollide == nil then true else props.CanCollide
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = props.Parent
	CollectionService:AddTag(p, props.Tag or StreamingTags.HeroLandmark)
	return p
end

local function makeWedge(props: {
	Name: string,
	Size: Vector3,
	CFrame: CFrame,
	Color: Color3,
	Material: Enum.Material?,
	Parent: Instance,
}): WedgePart
	local w = Instance.new("WedgePart")
	w.Name = props.Name
	w.Size = props.Size
	w.CFrame = props.CFrame
	w.Color = props.Color
	w.Material = props.Material or Enum.Material.Concrete
	w.Anchored = true
	w.CanCollide = true
	w.TopSurface = Enum.SurfaceType.Smooth
	w.BottomSurface = Enum.SurfaceType.Smooth
	w.Parent = props.Parent
	CollectionService:AddTag(w, StreamingTags.HeroLandmark)
	return w
end

local function sculptBackdropTerrain()
	local terrain = Workspace.Terrain
	if not terrain then
		return
	end
	-- Rolling green coastal hills & rocky ridges framing the North & East skyline
	local hills = {
		{ pos = Vector3.new(-290, 26, -245), rad = 95, mat = Enum.Material.Grass },
		{ pos = Vector3.new(-170, 34, -270), rad = 105, mat = Enum.Material.Grass },
		{ pos = Vector3.new(-40, 28, -285), rad = 98, mat = Enum.Material.Grass },
		{ pos = Vector3.new(110, 38, -275), rad = 112, mat = Enum.Material.Grass },
		{ pos = Vector3.new(255, 42, -235), rad = 110, mat = Enum.Material.Grass },
		{ pos = Vector3.new(310, 32, -110), rad = 92, mat = Enum.Material.Grass },
		{ pos = Vector3.new(305, 22, 40), rad = 85, mat = Enum.Material.Grass },
		{ pos = Vector3.new(-110, 56, -340), rad = 82, mat = Enum.Material.Rock },
		{ pos = Vector3.new(175, 62, -330), rad = 88, mat = Enum.Material.Rock },
	}
	for _, h in ipairs(hills) do
		terrain:FillBall(h.pos, h.rad, h.mat)
	end

	-- Coastal Bay Water along the far South-West edge for golden-hour reflections
	terrain:FillBlock(CFrame.new(-350, -6, 265), Vector3.new(420, 8, 220), Enum.Material.Water)
	terrain.WaterColor = Color3.fromRGB(28, 96, 132)
	terrain.WaterReflectance = 0.75
	terrain.WaterTransparency = 0.25
	terrain.WaterWaveSize = 0.14
	terrain.WaterWaveSpeed = 8
end

-- 1. RAISED PROMENADE (Y = 5.0) + WIDE STEPS + ACCESSIBLE RAMPS (7.58%) + SLOPED AVENUE (8.33%)
local function buildRaisedPromenadeLevel(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "RaisedCivicPromenade_Y5"
	folder.Parent = parent

	local promY = ElevationConfig.Levels.RaisedPromenadeY -- 5.0 studs above street level

	-- Raised stone promenade terrace on the South-East civic block (X = 166..218, Z = 34..90)
	-- Completely clear of Starter Boulevard (Z = -23..+23) and Plot #6 (X = 70..150, Z = 30..110)!
	makePart({
		Name = "PromenadeBaseDeck",
		Size = Vector3.new(52, promY, 56),
		Position = Vector3.new(192, promY / 2, 62),
		Color = Color3.fromRGB(148, 152, 160),
		Material = Enum.Material.Concrete,
		Parent = folder,
	})
	makePart({
		Name = "PromenadeStoneTop",
		Size = Vector3.new(50, 0.35, 54),
		Position = Vector3.new(192, promY + 0.175, 62),
		Color = Color3.fromRGB(216, 210, 200),
		Material = Enum.Material.Cobblestone,
		Parent = folder,
	})

	-- Ribbed stone retaining wall & brushed-metal handrail along North edge facing Starter Boulevard (Z = 34)
	for _, xSeg in ipairs({ 174, 210 }) do
		makePart({
			Name = "PromenadeRetainingTrim",
			Size = Vector3.new(14, promY + 0.6, 1.2),
			Position = Vector3.new(xSeg, promY / 2 + 0.3, 33.6),
			Color = Color3.fromRGB(118, 124, 134),
			Material = Enum.Material.Concrete,
			Parent = folder,
		})
		makePart({
			Name = "PromenadeHandrail",
			Size = Vector3.new(14, 0.28, 0.35),
			Position = Vector3.new(xSeg, promY + 3.4, 34.2),
			Color = Color3.fromRGB(58, 66, 78),
			Material = Enum.Material.Metal,
			Parent = folder,
		})
	end

	-- Wide Architectural Steps (8 steps, 0.625 stud rise each, climbing South from sidewalk Z = 24 -> Z = 34)
	local stepCount = 8
	local stepRun = 10 / stepCount
	local stepRise = promY / stepCount
	for i = 1, stepCount do
		local h = i * stepRise
		makePart({
			Name = "PromenadeWideStep_" .. tostring(i),
			Size = Vector3.new(22, h, stepRun + 0.15),
			Position = Vector3.new(192, h / 2, 24 + (i - 0.5) * stepRun),
			Color = if i % 2 == 0 then Color3.fromRGB(214, 208, 198) else Color3.fromRGB(200, 194, 186),
			Material = Enum.Material.Concrete,
			Parent = folder,
		})
	end

	-- Accessible Pedestrian Ramp #1 (West flank X = 162, Run = 66 studs, Rise = 5.0 -> 7.58% <= 8%)
	-- Slopes smoothly UP from South sidewalk (Z = 24, Y = 0) to promenade South-West edge (Z = 90, Y = 5)
	local rampRun = ElevationConfig.Slopes.PromenadeWestRamp.Run
	makeWedge({
		Name = "PromenadeAccessibleRamp_West",
		Size = Vector3.new(8, promY, rampRun),
		CFrame = CFrame.new(162, promY / 2, 24 + rampRun / 2),
		Color = Color3.fromRGB(204, 200, 192),
		Material = Enum.Material.Concrete,
		Parent = folder,
	})
	-- Accessible Pedestrian Ramp #2 (East flank X = 222, Run = 66 studs, Rise = 5.0 -> 7.58% <= 8%)
	makeWedge({
		Name = "PromenadeAccessibleRamp_East",
		Size = Vector3.new(8, promY, rampRun),
		CFrame = CFrame.new(222, promY / 2, 24 + rampRun / 2),
		Color = Color3.fromRGB(204, 200, 192),
		Material = Enum.Material.Concrete,
		Parent = folder,
	})

	-- Sloped Connector Avenue (drivable asphalt road climbing smoothly Y = 0 at Z = 24 -> Y = 5 at Z = 84, 8.33% <= 9%)
	local aveRun = ElevationConfig.Slopes.SlopedConnectorAvenue.Run
	makeWedge({
		Name = "SlopedConnectorAvenue",
		Size = Vector3.new(18, promY, aveRun),
		CFrame = CFrame.new(235, promY / 2, 24 + aveRun / 2),
		Color = Color3.fromRGB(36, 42, 52),
		Material = Enum.Material.Asphalt,
		Parent = folder,
	})
	-- Flush Y = 5.0 turning apron connecting the top of SlopedConnectorAvenue onto the Raised Promenade
	makePart({
		Name = "SlopedAvenueTopApron",
		Size = Vector3.new(28, promY, 16),
		Position = Vector3.new(230, promY / 2, 92),
		Color = Color3.fromRGB(46, 52, 62),
		Material = Enum.Material.Asphalt,
		Parent = folder,
	})
	-- Retaining curbs along both sides of the sloped avenue
	for _, xOff in ipairs({ -9.5, 9.5 }) do
		makeWedge({
			Name = "SlopedAvenueCurb",
			Size = Vector3.new(1.0, promY + 1.2, aveRun),
			CFrame = CFrame.new(235 + xOff, (promY + 1.2) / 2, 24 + aveRun / 2),
			Color = Color3.fromRGB(168, 174, 182),
			Material = Enum.Material.Concrete,
			Parent = folder,
		})
	end
end

-- 2. UPPER HILLSIDE TERRACE (Y = 12) + RETAINING WALLS + HILLSIDE BUILDINGS + TUNNEL PORTAL
local function buildUpperHillsideTerrace(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "UpperHillsidePromenade"
	folder.Parent = parent

	local deckY = ElevationConfig.Levels.UpperHillsideTerraceY -- 12.0
	-- Spans X = 166..234, Z = -104..-24 (clear of North sidewalk Z = -23 and Hero Flyover Z = -108..-128!)
	makePart({
		Name = "PromenadeFoundation",
		Size = Vector3.new(68, deckY, 80),
		Position = Vector3.new(200, deckY / 2, -64),
		Color = Color3.fromRGB(142, 148, 158),
		Material = Enum.Material.Concrete,
		Parent = folder,
	})
	makePart({
		Name = "PromenadePaving",
		Size = Vector3.new(66, 0.5, 78),
		Position = Vector3.new(200, deckY + 0.25, -64),
		Color = Color3.fromRGB(214, 206, 194),
		Material = Enum.Material.Cobblestone,
		Parent = folder,
	})

	-- Ribbed retaining pilasters facing West
	for z = -100, -28, 18 do
		makePart({
			Name = "RetainingPilaster",
			Size = Vector3.new(2.2, deckY + 1, 2.6),
			Position = Vector3.new(165.5, deckY / 2 + 0.5, z),
			Color = Color3.fromRGB(115, 122, 134),
			Material = Enum.Material.Concrete,
			Parent = folder,
		})
	end

	-- Glass & steel safety balustrade along overlook edge
	for _, seg in ipairs({ { z = -88, len = 24 }, { z = -44, len = 24 } }) do
		makePart({
			Name = "OverlookGlassRail",
			Size = Vector3.new(0.35, 3.6, seg.len),
			Position = Vector3.new(167.2, deckY + 2.3, seg.z),
			Color = Color3.fromRGB(190, 224, 245),
			Material = Enum.Material.Glass,
			Transparency = 0.45,
			Reflectance = 0.25,
			Parent = folder,
		})
		makePart({
			Name = "OverlookTopRail",
			Size = Vector3.new(0.55, 0.35, seg.len),
			Position = Vector3.new(167.2, deckY + 4.15, seg.z),
			Color = Color3.fromRGB(58, 66, 78),
			Material = Enum.Material.Metal,
			Parent = folder,
		})
	end

	-- 2-Stage Switchback Accessible Ramp (Y = 0 -> Y = 6 -> Y = 12, 7.69% <= 8% max ramp grade!)
	-- Completely clear of Plot #3 (X = 70..150), Starter Boulevard (Z = -23), and Hero Flyover (Z = -108)!
	local s1Run = ElevationConfig.Slopes.UpperTerraceRampStage1.Run -- 78 studs
	local s1Rise = ElevationConfig.Slopes.UpperTerraceRampStage1.Rise -- 6.0 studs
	makeWedge({
		Name = "UpperTerraceRamp_Stage1",
		Size = Vector3.new(6, s1Rise, s1Run),
		CFrame = CFrame.new(156, s1Rise / 2, -24 - s1Run / 2) * CFrame.Angles(0, math.pi, 0),
		Color = Color3.fromRGB(194, 190, 182),
		Material = Enum.Material.Concrete,
		Parent = folder,
	})
	-- Mid-landing at Y = 6.0 connecting Stage 1 to Stage 2
	makePart({
		Name = "UpperTerraceRamp_MidLanding",
		Size = Vector3.new(13, s1Rise, 6),
		Position = Vector3.new(159.25, s1Rise / 2, -105),
		Color = Color3.fromRGB(168, 172, 180),
		Material = Enum.Material.Concrete,
		Parent = folder,
	})
	-- Stage 2 climbing South from Z = -102 (Y = 6) to Z = -24 (Y = 12) flush with UpperHillsidePromenade
	makeWedge({
		Name = "UpperTerraceRamp_Stage2",
		Size = Vector3.new(6, s1Rise, s1Run),
		CFrame = CFrame.new(162.5, s1Rise + s1Rise / 2, -24 - s1Run / 2),
		Color = Color3.fromRGB(194, 190, 182),
		Material = Enum.Material.Concrete,
		Parent = folder,
	})
	makePart({
		Name = "UpperTerraceRamp_Stage2Support",
		Size = Vector3.new(6, s1Rise, s1Run),
		Position = Vector3.new(162.5, s1Rise / 2, -24 - s1Run / 2),
		Color = Color3.fromRGB(134, 140, 150),
		Material = Enum.Material.Concrete,
		Parent = folder,
	})

	-- Architectural Grand Staircase (20 smooth steps, 0.60 stud rise each, climbing East from X = 234 -> 256)
	local steps = 20
	local totalRun = 26
	local stepRun = totalRun / steps
	local stepRise = deckY / steps
	for i = 1, steps do
		local h = deckY - (i - 1) * stepRise
		makePart({
			Name = "GrandStep_" .. tostring(i),
			Size = Vector3.new(stepRun + 0.18, h, 14),
			Position = Vector3.new(234 + (i - 0.5) * stepRun, h / 2, -64),
			Color = if i % 2 == 0 then Color3.fromRGB(210, 204, 195) else Color3.fromRGB(198, 192, 184),
			Material = Enum.Material.Concrete,
			Parent = folder,
		})
	end

	-- Hillside Building #1: Hillside Terrace Tower (anchored at Y = 12)
	local hillTower = makePart({
		Name = "HillsideTerraceTower",
		Size = Vector3.new(28, 52, 32),
		Position = Vector3.new(212, deckY + 26, -54),
		Color = Color3.fromRGB(224, 220, 212),
		Material = Enum.Material.Concrete,
		Parent = folder,
	})
	makePart({
		Name = "HillsideTowerGlassCore",
		Size = Vector3.new(28.6, 44, 24),
		Position = hillTower.Position + Vector3.new(0, 2, 0),
		Color = Color3.fromRGB(92, 138, 174),
		Material = Enum.Material.Glass,
		Transparency = 0.25,
		Reflectance = 0.45,
		Parent = folder,
	})

	-- Hillside Building #2: Ridgeview Overlook Pavilion (anchored at Y = 12, North end)
	makePart({
		Name = "RidgeviewPavilionCore",
		Size = Vector3.new(24, 28, 22),
		Position = Vector3.new(210, deckY + 14, -88),
		Color = Color3.fromRGB(178, 168, 154),
		Material = Enum.Material.Concrete,
		Parent = folder,
	})
	makePart({
		Name = "RidgeviewGlassBand",
		Size = Vector3.new(24.5, 18, 18),
		Position = Vector3.new(210, deckY + 15, -88),
		Color = Color3.fromRGB(108, 152, 184),
		Material = Enum.Material.Glass,
		Transparency = 0.28,
		Reflectance = 0.48,
		Parent = folder,
	})

	-- Hillside Road Tunnel Portal (North-East avenue entering the hillside at X = 180, Z = -172)
	local portalPos = Vector3.new(180, 0, -172)
	makePart({
		Name = "TunnelPortalHeadwall",
		Size = Vector3.new(32, 22, 6),
		Position = portalPos + Vector3.new(0, 11, 0),
		Color = Color3.fromRGB(128, 134, 144),
		Material = Enum.Material.Concrete,
		Parent = folder,
	})
	makePart({
		Name = "TunnelDarkRecess",
		Size = Vector3.new(20, 14, 18),
		Position = portalPos + Vector3.new(0, 7, -8),
		Color = Color3.fromRGB(14, 18, 26),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = folder,
	})
	local tunnelStrip = makePart({
		Name = "TunnelWarmGlow",
		Size = Vector3.new(16, 0.4, 1.2),
		Position = portalPos + Vector3.new(0, 13.6, 2.8),
		Color = Color3.fromRGB(255, 206, 136),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = folder,
	})
	CollectionService:AddTag(tunnelStrip, DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT)
end

-- 3. HERO LEFT FLYOVER (Z = -118, Y = 16.0 — directly visible on left skyline of HERO shot!)
local function buildHeroFlyover(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "HeroSkylineFlyover"
	folder.Parent = parent

	local deckY = ElevationConfig.Levels.FlyoverDeckY -- 16.0 (14.4+ studs clear headroom!)
	local flyZ = -118 -- Clear of Plots 1/2/3 (which end at Z=-110) and Skyline Towers (Z=-148)!

	-- Main Elevated Deck spanning X = -180..+120 (300 studs across the left & central skyline)
	makePart({
		Name = "HeroFlyoverDeck",
		Size = Vector3.new(300, 1.8, 20),
		Position = Vector3.new(-30, deckY, flyZ),
		Color = Color3.fromRGB(38, 44, 54),
		Material = Enum.Material.Asphalt,
		Parent = folder,
	})
	-- Center double-yellow lane marking
	makePart({
		Name = "HeroFlyoverCenterLine",
		Size = Vector3.new(294, 0.08, 0.55),
		Position = Vector3.new(-30, deckY + 0.94, flyZ),
		Color = Color3.fromRGB(238, 192, 68),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = folder,
	})
	-- Concrete kerbs & steel guard rails along both deck edges
	for _, zOff in ipairs({ -9.6, 9.6 }) do
		makePart({
			Name = "HeroFlyoverKerb",
			Size = Vector3.new(300, 1.4, 0.9),
			Position = Vector3.new(-30, deckY + 1.5, flyZ + zOff),
			Color = Color3.fromRGB(168, 174, 182),
			Material = Enum.Material.Concrete,
			Parent = folder,
		})
		makePart({
			Name = "HeroFlyoverGuardRail",
			Size = Vector3.new(300, 0.35, 0.35),
			Position = Vector3.new(-30, deckY + 3.2, flyZ + zOff),
			Color = Color3.fromRGB(64, 72, 84),
			Material = Enum.Material.Metal,
			Parent = folder,
		})
	end

	-- Warm lit underside architectural LED strip (visible from HERO street level!)
	local underGlow = makePart({
		Name = "HeroFlyoverUndersideGlow",
		Size = Vector3.new(292, 0.25, 1.2),
		Position = Vector3.new(-30, deckY - 0.95, flyZ + 7.5),
		Color = Color3.fromRGB(255, 204, 138),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = folder,
	})
	CollectionService:AddTag(underGlow, DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT)

	-- Grounded concrete support piers + overhead flyover lamp posts
	for x = -165, 105, 45 do
		if math.abs(x) > 14 then -- Keep central North-South avenue (X = 0) completely clear!
			makePart({
				Name = "FlyoverPierCap",
				Size = Vector3.new(4.2, 2.2, 18),
				Position = Vector3.new(x, deckY - 1.8, flyZ),
				Color = Color3.fromRGB(132, 138, 148),
				Material = Enum.Material.Concrete,
				Parent = folder,
			})
			makePart({
				Name = "FlyoverPierColumn",
				Size = Vector3.new(3.6, deckY - 2, 5.2),
				Position = Vector3.new(x, (deckY - 2) / 2, flyZ),
				Color = Color3.fromRGB(122, 128, 138),
				Material = Enum.Material.Concrete,
				Parent = folder,
			})
		end
		-- Flyover overhead lamp post (emissive bulb, zero extra dynamic light cost)
		makePart({
			Name = "FlyoverLampPole",
			Size = Vector3.new(0.4, 12, 0.4),
			Position = Vector3.new(x, deckY + 6.8, flyZ + 9.4),
			Color = Color3.fromRGB(48, 56, 68),
			Material = Enum.Material.Metal,
			CanCollide = false,
			Parent = folder,
		})
		local bulb = makePart({
			Name = "FlyoverLampHead",
			Size = Vector3.new(1.4, 0.35, 0.8),
			Position = Vector3.new(x, deckY + 12.7, flyZ + 8.6),
			Color = Color3.fromRGB(255, 224, 172),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = folder,
		})
		CollectionService:AddTag(bulb, DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT)
	end

	-- Smooth 8.79% Grade Approach Ramps touching Y = 0 cleanly (Run = 182 studs, Rise = 16 -> 8.79% <= 9%!)
	local appRun = ElevationConfig.Slopes.HeroFlyoverWestApproach.Run
	makeWedge({
		Name = "HeroFlyoverWestApproach",
		Size = Vector3.new(20, deckY + 0.9, appRun),
		CFrame = CFrame.new(-180 - appRun / 2, (deckY + 0.9) / 2, flyZ) * CFrame.Angles(0, math.pi / 2, 0),
		Color = Color3.fromRGB(42, 48, 58),
		Material = Enum.Material.Asphalt,
		Parent = folder,
	})
	makeWedge({
		Name = "HeroFlyoverEastApproach",
		Size = Vector3.new(20, deckY + 0.9, appRun),
		CFrame = CFrame.new(120 + appRun / 2, (deckY + 0.9) / 2, flyZ) * CFrame.Angles(0, -math.pi / 2, 0),
		Color = Color3.fromRGB(42, 48, 58),
		Material = Enum.Material.Asphalt,
		Parent = folder,
	})
end

-- 4. GLAZED PEDESTRIAN SKYBRIDGE (Y = 15.0, spanning Starter Boulevard at X = 56)
local function buildPedestrianSkybridge(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "BoulevardPedestrianSkybridge"
	folder.Parent = parent

	local bridgeY = ElevationConfig.Levels.SkybridgeDeckY -- 15.0
	makePart({
		Name = "SkybridgeDeck",
		Size = Vector3.new(8, 1.0, 52),
		Position = Vector3.new(56, bridgeY, 0),
		Color = Color3.fromRGB(208, 204, 198),
		Material = Enum.Material.Concrete,
		Parent = folder,
	})
	for _, xOff in ipairs({ -3.8, 3.8 }) do
		makePart({
			Name = "SkybridgeGlass",
			Size = Vector3.new(0.25, 4.2, 50),
			Position = Vector3.new(56 + xOff, bridgeY + 2.6, 0),
			Color = Color3.fromRGB(185, 222, 245),
			Material = Enum.Material.Glass,
			Transparency = 0.45,
			Reflectance = 0.3,
			Parent = folder,
		})
	end
	for z = -20, 20, 10 do
		makePart({
			Name = "SkybridgeArchRib",
			Size = Vector3.new(8.6, 0.55, 0.7),
			Position = Vector3.new(56, bridgeY + 7.5, z),
			Color = Color3.fromRGB(48, 56, 68),
			Material = Enum.Material.Metal,
			Parent = folder,
		})
		for _, xOff in ipairs({ -4.0, 4.0 }) do
			makePart({
				Name = "SkybridgeArchPost",
				Size = Vector3.new(0.55, 7.6, 0.7),
				Position = Vector3.new(56 + xOff, bridgeY + 3.8, z),
				Color = Color3.fromRGB(48, 56, 68),
				Material = Enum.Material.Metal,
				Parent = folder,
			})
		end
	end

	local strip = makePart({
		Name = "SkybridgeNightStrip",
		Size = Vector3.new(0.6, 0.25, 46),
		Position = Vector3.new(56, bridgeY - 0.55, 0),
		Color = Color3.fromRGB(255, 214, 150),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = folder,
	})
	CollectionService:AddTag(strip, DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT)

	-- Grounded access landings & smooth 8% accessible ramps (Rise = 15 -> 2-stage landing or wide stairs)
	for _, sideZ in ipairs({ -26, 26 }) do
		makePart({
			Name = "SkybridgeLanding",
			Size = Vector3.new(10, bridgeY, 8),
			Position = Vector3.new(56, bridgeY / 2, sideZ),
			Color = Color3.fromRGB(135, 142, 152),
			Material = Enum.Material.Concrete,
			Parent = folder,
		})
		-- Smooth stepped staircase descending Eastward (24 steps, 0.625 stud rise each — zero snagging!)
		local steps = 24
		local runTotal = 36
		local sRun = runTotal / steps
		local sRise = bridgeY / steps
		for i = 1, steps do
			local h = bridgeY - (i - 1) * sRise
			makePart({
				Name = "SkybridgeStep_" .. tostring(i),
				Size = Vector3.new(sRun + 0.15, h, 6.5),
				Position = Vector3.new(61 + (i - 0.5) * sRun, h / 2, sideZ),
				Color = if i % 2 == 0 then Color3.fromRGB(204, 200, 194) else Color3.fromRGB(192, 188, 182),
				Material = Enum.Material.Concrete,
				Parent = folder,
			})
		end
	end
end

function DistrictElevationBuilder.Build(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "AveronDistrictElevation"
	folder.Parent = parent

	sculptBackdropTerrain()
	buildRaisedPromenadeLevel(folder)
	buildUpperHillsideTerrace(folder)
	buildHeroFlyover(folder)
	buildPedestrianSkybridge(folder)
end

return DistrictElevationBuilder
