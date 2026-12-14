--!strict
--[[
	DistrictElevationBuilder.luau
	Constructs real multi-level terrain & elevation in the AVERON Central District:
	- Natural sculpted Roblox Terrain hillside backdrop & coastal bay water
	- Raised Upper Civic Promenade (Y = 14) with ribbed retaining walls, smooth
	  walkable/drivable concrete ramp (~13 deg), and architectural grand staircase
	- Elevated Road Flyover (Y = 18) with grounded piers and seamless sloped
	  approach ramps touching Y = 0 (zero floating roads)
	- Glazed Pedestrian Skybridge (Y = 16) spanning Starter Boulevard with
	  walkable stair/ramp access towers on both sides
]]

local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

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
	return w
end

local function sculptBackdropTerrain()
	local terrain = Workspace.Terrain
	if not terrain then
		return
	end
	-- Keep terrain clear of the playable central district (-235..235, -185..185)
	-- Sculpt rolling coastal hills along the North-West & North-East skyline
	local hills = {
		{ pos = Vector3.new(-290, 26, -245), rad = 95, mat = Enum.Material.Grass },
		{ pos = Vector3.new(-170, 34, -270), rad = 105, mat = Enum.Material.Grass },
		{ pos = Vector3.new(-40, 28, -285), rad = 98, mat = Enum.Material.Grass },
		{ pos = Vector3.new(110, 38, -275), rad = 112, mat = Enum.Material.Grass },
		{ pos = Vector3.new(255, 42, -235), rad = 110, mat = Enum.Material.Grass },
		{ pos = Vector3.new(310, 32, -110), rad = 92, mat = Enum.Material.Grass },
		{ pos = Vector3.new(305, 22, 40), rad = 85, mat = Enum.Material.Grass },
		-- Rocky ridge peaks behind the hills for scenic depth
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

local function buildUpperPromenade(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "UpperHillsidePromenade"
	folder.Parent = parent

	-- Level 2 Plateau (Y = 14) on the East side of the district (X = 166..234, Z = -112..-24)
	local deckY = 14
	makePart({
		Name = "PromenadeFoundation",
		Size = Vector3.new(68, deckY, 88),
		Position = Vector3.new(200, deckY / 2, -68),
		Color = Color3.fromRGB(142, 148, 158),
		Material = Enum.Material.Concrete,
		Parent = folder,
	})
	-- Warm travertine top paving on the upper terrace
	makePart({
		Name = "PromenadePaving",
		Size = Vector3.new(66, 0.5, 86),
		Position = Vector3.new(200, deckY + 0.25, -68),
		Color = Color3.fromRGB(214, 206, 194),
		Material = Enum.Material.Cobblestone,
		Parent = folder,
	})

	-- Ribbed architectural retaining wall pilasters facing West toward the central district
	for z = -108, -28, 16 do
		makePart({
			Name = "RetainingPilaster",
			Size = Vector3.new(2.2, deckY + 1, 2.6),
			Position = Vector3.new(165.5, deckY / 2 + 0.5, z),
			Color = Color3.fromRGB(115, 122, 134),
			Material = Enum.Material.Concrete,
			Parent = folder,
		})
	end

	-- Glass & steel safety balustrade along the overlook edge (leaving gaps for stairs & ramp)
	for _, seg in ipairs({ { z = -98, len = 24 }, { z = -42, len = 28 } }) do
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

	-- Smooth sloped concrete Ramp connecting Y = 0 (Z = -24 -> Z = +30) up to Y = 14 (South approach)
	-- Length 54 studs, rise 14 studs => ~14.5 degrees (smooth for both characters and vehicles!)
	makeWedge({
		Name = "PromenadeSouthRamp",
		Size = Vector3.new(14, deckY + 0.5, 54),
		CFrame = CFrame.new(178, (deckY + 0.5) / 2, 3),
		Color = Color3.fromRGB(186, 182, 174),
		Material = Enum.Material.Concrete,
		Parent = folder,
	})
	-- Side curbs along the ramp
	for _, xOff in ipairs({ -7.4, 7.4 }) do
		makeWedge({
			Name = "RampCurb",
			Size = Vector3.new(0.8, deckY + 2.2, 54),
			CFrame = CFrame.new(178 + xOff, (deckY + 2.2) / 2, 3),
			Color = Color3.fromRGB(108, 114, 126),
			Material = Enum.Material.Concrete,
			Parent = folder,
		})
	end

	-- Architectural Grand Staircase on the West face (Z = -70, climbing from X = 138 to X = 166)
	local steps = 20
	local totalRun = 28
	local stepRun = totalRun / steps
	local stepRise = (deckY + 0.5) / steps
	for i = 1, steps do
		local h = i * stepRise
		local xPos = 138 + (i - 0.5) * stepRun
		makePart({
			Name = "GrandStep_" .. tostring(i),
			Size = Vector3.new(stepRun + 0.2, h, 14),
			Position = Vector3.new(xPos, h / 2, -70),
			Color = if i % 2 == 0 then Color3.fromRGB(210, 204, 195) else Color3.fromRGB(198, 192, 184),
			Material = Enum.Material.Concrete,
			Parent = folder,
		})
	end

	-- Upper Overlook Pavilion & Seating (gives players a scenic viewpoint for screenshots!)
	makePart({
		Name = "OverlookBenchSeat",
		Size = Vector3.new(2.2, 0.5, 16),
		Position = Vector3.new(175, deckY + 1.8, -94),
		Color = Color3.fromRGB(146, 98, 60),
		Material = Enum.Material.WoodPlanks,
		Parent = folder,
	})
	makePart({
		Name = "OverlookCanopyRoof",
		Size = Vector3.new(14, 0.6, 22),
		Position = Vector3.new(186, deckY + 12, -94),
		Color = Color3.fromRGB(42, 48, 58),
		Material = Enum.Material.Metal,
		Parent = folder,
	})
	for _, off in ipairs({ Vector3.new(-6, 6, -10), Vector3.new(6, 6, -10), Vector3.new(-6, 6, 10), Vector3.new(6, 6, 10) }) do
		makePart({
			Name = "CanopyPillar",
			Size = Vector3.new(0.9, 12, 0.9),
			Position = Vector3.new(186, deckY, -94) + off,
			Color = Color3.fromRGB(58, 66, 78),
			Material = Enum.Material.Metal,
			Parent = folder,
		})
	end

	-- Hillside Terrace Mid-Rise Building anchored onto the Upper Promenade (Y = 14)
	local hillTower = makePart({
		Name = "HillsideTerraceTower",
		Size = Vector3.new(28, 52, 34),
		Position = Vector3.new(214, deckY + 26, -68),
		Color = Color3.fromRGB(224, 220, 212),
		Material = Enum.Material.Concrete,
		Parent = folder,
	})
	makePart({
		Name = "HillsideTowerGlassCore",
		Size = Vector3.new(28.6, 44, 26),
		Position = hillTower.Position + Vector3.new(0, 2, 0),
		Color = Color3.fromRGB(92, 138, 174),
		Material = Enum.Material.Glass,
		Transparency = 0.25,
		Reflectance = 0.42,
		Parent = folder,
	})
	makePart({
		Name = "HillsideTowerCrown",
		Size = Vector3.new(30, 2.2, 36),
		Position = Vector3.new(214, deckY + 53, -68),
		Color = Color3.fromRGB(38, 46, 58),
		Material = Enum.Material.Metal,
		Parent = folder,
	})
end

local function buildElevatedFlyover(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "WestElevatedFlyover"
	folder.Parent = parent

	-- Elevated 2-lane arterial overpass along X = -156, spanning Z = -100..+100 at Y = 18
	local deckY = 18
	makePart({
		Name = "FlyoverMainDeck",
		Size = Vector3.new(20, 1.8, 200),
		Position = Vector3.new(-156, deckY, 0),
		Color = Color3.fromRGB(48, 54, 64),
		Material = Enum.Material.Asphalt,
		Parent = folder,
	})
	-- Center double yellow line on flyover
	makePart({
		Name = "FlyoverCenterLine",
		Size = Vector3.new(0.45, 0.08, 196),
		Position = Vector3.new(-156, deckY + 0.94, 0),
		Color = Color3.fromRGB(235, 185, 58),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = folder,
	})
	-- Concrete jersey barriers along both edges
	for _, xOff in ipairs({ -9.6, 9.6 }) do
		makePart({
			Name = "FlyoverBarrier",
			Size = Vector3.new(0.9, 2.8, 200),
			Position = Vector3.new(-156 + xOff, deckY + 2.1, 0),
			Color = Color3.fromRGB(168, 174, 182),
			Material = Enum.Material.Concrete,
			Parent = folder,
		})
	end

	-- Grounded concrete support piers (no floating bridge!)
	for z = -90, 90, 45 do
		if math.abs(z) > 18 then -- Keep Starter Boulevard (Z = 0) completely clear underneath!
			makePart({
				Name = "FlyoverPierCap",
				Size = Vector3.new(18, 2.4, 3.6),
				Position = Vector3.new(-156, deckY - 1.8, z),
				Color = Color3.fromRGB(132, 138, 148),
				Material = Enum.Material.Concrete,
				Parent = folder,
			})
			makePart({
				Name = "FlyoverPierColumn",
				Size = Vector3.new(5.5, deckY - 2, 3.2),
				Position = Vector3.new(-156, (deckY - 2) / 2, z),
				Color = Color3.fromRGB(124, 130, 140),
				Material = Enum.Material.Concrete,
				Parent = folder,
			})
		end
	end

	-- Smooth sloped North & South approach ramps touching Y = 0 cleanly (length 76 studs => ~13.5 deg grade)
	makeWedge({
		Name = "FlyoverSouthRamp",
		Size = Vector3.new(20, deckY + 0.9, 76),
		CFrame = CFrame.new(-156, (deckY + 0.9) / 2, 138),
		Color = Color3.fromRGB(52, 58, 68),
		Material = Enum.Material.Asphalt,
		Parent = folder,
	})
	makeWedge({
		Name = "FlyoverNorthRamp",
		Size = Vector3.new(20, deckY + 0.9, 76),
		CFrame = CFrame.new(-156, (deckY + 0.9) / 2, -138) * CFrame.Angles(0, math.pi, 0),
		Color = Color3.fromRGB(52, 58, 68),
		Material = Enum.Material.Asphalt,
		Parent = folder,
	})
end

local function buildPedestrianSkybridge(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "BoulevardPedestrianSkybridge"
	folder.Parent = parent

	-- Spans Starter Boulevard at X = 56, Y = 15, from Z = -24 to Z = +24
	local bridgeY = 15
	makePart({
		Name = "SkybridgeDeck",
		Size = Vector3.new(8, 1.0, 52),
		Position = Vector3.new(56, bridgeY, 0),
		Color = Color3.fromRGB(208, 204, 198),
		Material = Enum.Material.Concrete,
		Parent = folder,
	})
	-- Glazed side railings + steel overhead ribs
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

	-- Warm night LED strip under skybridge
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

	-- Grounded access ramp towers on North (Z = -26) and South (Z = +26)
	for _, side in ipairs({ { z = -26, dir = 1 }, { z = 26, dir = -1 } }) do
		makePart({
			Name = "SkybridgeLanding",
			Size = Vector3.new(10, bridgeY, 8),
			Position = Vector3.new(56, bridgeY / 2, side.z),
			Color = Color3.fromRGB(135, 142, 152),
			Material = Enum.Material.Concrete,
			Parent = folder,
		})
		-- Smooth walkable ramp descending Eastward from X = 61 to X = 101 (40 studs run, 15 rise => ~20 deg, easy walk!)
		makeWedge({
			Name = "SkybridgeWalkRamp",
			Size = Vector3.new(6, bridgeY + 0.5, 40),
			CFrame = CFrame.new(81, (bridgeY + 0.5) / 2, side.z) * CFrame.Angles(0, -math.pi / 2, 0),
			Color = Color3.fromRGB(196, 192, 186),
			Material = Enum.Material.Concrete,
			Parent = folder,
		})
	end
end

function DistrictElevationBuilder.Build(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "AveronDistrictElevation"
	folder.Parent = parent

	sculptBackdropTerrain()
	buildUpperPromenade(folder)
	buildElevatedFlyover(folder)
	buildPedestrianSkybridge(folder)
end

return DistrictElevationBuilder
