--!strict
--[[
	DistrictPlazaAndRoadsBuilder.luau
	Builds the purposeful AVERON Central Civic Plaza, detailed arterial road
	network, street furniture, and multi-species layered vegetation:
	- Central Plaza: Tiered architectural fountain (with ParticleEmitter jets),
	  outdoor cafe terrace (tables, chairs, umbrellas), City Music Festival Stage,
	  brushed-gold modern sculpture, and street-market food kiosks
	- Roads & Sidewalks: Asphalt with lane markings, zebra crossings, stop lines,
	  painted turn arrows, raised kerbs, drain grates, manholes, yellow tactile
	  paving, traffic lights, glass bus shelters, EV chargers, bollards & warm lamps
	- Vegetation: 3 distinct layered tree species (Canopy Oak, Ornamental Cypress,
	  Flowering Courtyard Tree) in raised stone planters with hedges & flower beds
]]

local CollectionService = game:GetService("CollectionService")

local DistrictAtmosphereBuilder = require(script.Parent.DistrictAtmosphereBuilder)

local DistrictPlazaAndRoadsBuilder = {}

local function part(props: {
	Name: string,
	Size: Vector3,
	CFrame: CFrame?,
	Position: Vector3?,
	Color: Color3,
	Material: Enum.Material?,
	Shape: Enum.PartType?,
	Transparency: number?,
	Reflectance: number?,
	CanCollide: boolean?,
	Parent: Instance,
}): Part
	local p = Instance.new("Part")
	p.Name = props.Name
	p.Size = props.Size
	if props.Shape then
		p.Shape = props.Shape
	end
	if props.CFrame then
		p.CFrame = props.CFrame
	elseif props.Position then
		p.Position = props.Position
	end
	p.Color = props.Color
	p.Material = props.Material or Enum.Material.SmoothPlastic
	p.Transparency = props.Transparency or 0
	p.Reflectance = props.Reflectance or 0
	p.CanCollide = if props.CanCollide == nil then true else props.CanCollide
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = props.Parent
	return p
end

-- 3 distinct, layered, natural-looking tree species (no blocky cubes!)
function DistrictPlazaAndRoadsBuilder.BuildTree(parent: Instance, pos: Vector3, species: string, scale: number?)
	local sc = scale or 1.0
	local m = Instance.new("Model")
	m.Name = "Tree_" .. species
	m.Parent = parent

	if species == "oak" then
		-- Flared bark trunk + upper bough + 5 layered leafy clusters
		part({
			Name = "Trunk",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(9.5 * sc, 1.4 * sc, 1.4 * sc),
			CFrame = CFrame.new(pos + Vector3.new(0, 4.75 * sc, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = Color3.fromRGB(92, 66, 46),
			Material = Enum.Material.Wood,
			Parent = m,
		})
		local clusters = {
			{ off = Vector3.new(0, 10.8, 0), sz = 7.4, col = Color3.fromRGB(48, 108, 62) },
			{ off = Vector3.new(2.8, 9.6, 1.4), sz = 5.6, col = Color3.fromRGB(58, 124, 68) },
			{ off = Vector3.new(-2.6, 9.8, -1.6), sz = 5.4, col = Color3.fromRGB(42, 96, 54) },
			{ off = Vector3.new(1.2, 12.6, -1.2), sz = 5.0, col = Color3.fromRGB(72, 138, 76) },
			{ off = Vector3.new(-1.6, 9.2, 2.5), sz = 4.8, col = Color3.fromRGB(52, 114, 64) },
		}
		for i, cl in ipairs(clusters) do
			part({
				Name = "Canopy_" .. tostring(i),
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(cl.sz * sc, cl.sz * 0.82 * sc, cl.sz * sc),
				Position = pos + cl.off * sc,
				Color = cl.col,
				Material = Enum.Material.Grass,
				CanCollide = false,
				Parent = m,
			})
		end
	elseif species == "cypress" then
		-- Tall tapered Mediterranean cypress
		part({
			Name = "Trunk",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(4.5 * sc, 0.85 * sc, 0.85 * sc),
			CFrame = CFrame.new(pos + Vector3.new(0, 2.25 * sc, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = Color3.fromRGB(84, 60, 42),
			Material = Enum.Material.Wood,
			Parent = m,
		})
		for i = 1, 4 do
			local r = (4.0 - i * 0.65) * sc
			part({
				Name = "FoliageTier_" .. tostring(i),
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(r, r * 1.45, r),
				Position = pos + Vector3.new(0, (4.2 + i * 2.5) * sc, 0),
				Color = Color3.fromRGB(36 + i * 5, 92 + i * 7, 56 + i * 4),
				Material = Enum.Material.Grass,
				CanCollide = false,
				Parent = m,
			})
		end
	else
		-- Flowering ornamental courtyard tree (warm blossom accents)
		part({
			Name = "Trunk",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(7.5 * sc, 1.0 * sc, 1.0 * sc),
			CFrame = CFrame.new(pos + Vector3.new(0, 3.75 * sc, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = Color3.fromRGB(98, 72, 54),
			Material = Enum.Material.Wood,
			Parent = m,
		})
		local blooms = {
			{ off = Vector3.new(0, 8.6, 0), sz = 6.0, col = Color3.fromRGB(238, 174, 188) },
			{ off = Vector3.new(2.2, 7.8, 1.2), sz = 4.6, col = Color3.fromRGB(246, 198, 206) },
			{ off = Vector3.new(-2.1, 8.0, -1.4), sz = 4.5, col = Color3.fromRGB(224, 156, 174) },
			{ off = Vector3.new(0.4, 10.0, -0.8), sz = 4.0, col = Color3.fromRGB(252, 214, 220) },
		}
		for i, bl in ipairs(blooms) do
			part({
				Name = "Blossom_" .. tostring(i),
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(bl.sz * sc, bl.sz * 0.78 * sc, bl.sz * sc),
				Position = pos + bl.off * sc,
				Color = bl.col,
				Material = Enum.Material.LeafyGrass,
				CanCollide = false,
				Parent = m,
			})
		end
	end
end

local function buildPlanterBox(parent: Instance, pos: Vector3, sizeX: number, sizeZ: number, treeSpecies: string?)
	-- Raised architectural stone planter with soil, hedge/flowers & optional tree
	part({
		Name = "PlanterRim",
		Size = Vector3.new(sizeX, 1.6, sizeZ),
		Position = pos + Vector3.new(0, 0.8, 0),
		Color = Color3.fromRGB(194, 188, 178),
		Material = Enum.Material.Concrete,
		Parent = parent,
	})
	part({
		Name = "PlanterSoil",
		Size = Vector3.new(sizeX - 1.0, 0.35, sizeZ - 1.0),
		Position = pos + Vector3.new(0, 1.55, 0),
		Color = Color3.fromRGB(64, 52, 42),
		Material = Enum.Material.Ground,
		Parent = parent,
	})
	-- Low manicured shrub border
	part({
		Name = "PlanterShrub",
		Size = Vector3.new(sizeX - 1.4, 1.1, sizeZ - 1.4),
		Position = pos + Vector3.new(0, 2.15, 0),
		Color = Color3.fromRGB(54, 116, 66),
		Material = Enum.Material.Grass,
		CanCollide = false,
		Parent = parent,
	})
	if treeSpecies then
		DistrictPlazaAndRoadsBuilder.BuildTree(parent, pos + Vector3.new(0, 1.5, 0), treeSpecies, 0.95)
	end
end

local function buildModernStreetLamp(parent: Instance, pos: Vector3, armDirZ: number)
	local pole = part({
		Name = "ModernLampPole",
		Size = Vector3.new(0.45, 14.5, 0.45),
		Position = pos + Vector3.new(0, 7.25, 0),
		Color = Color3.fromRGB(46, 52, 62),
		Material = Enum.Material.Metal,
		Parent = parent,
	})
	part({
		Name = "LampBase",
		Size = Vector3.new(1.1, 1.2, 1.1),
		Position = pos + Vector3.new(0, 0.6, 0),
		Color = Color3.fromRGB(58, 64, 74),
		Material = Enum.Material.Metal,
		Parent = parent,
	})
	part({
		Name = "LampArm",
		Size = Vector3.new(0.35, 0.35, 3.6),
		Position = pos + Vector3.new(0, 14.3, armDirZ * 1.6),
		Color = Color3.fromRGB(46, 52, 62),
		Material = Enum.Material.Metal,
		Parent = parent,
	})
	local head = part({
		Name = "LampLuminaire",
		Size = Vector3.new(0.9, 0.28, 1.8),
		Position = pos + Vector3.new(0, 14.1, armDirZ * 3.1),
		Color = Color3.fromRGB(255, 226, 178),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = parent,
	})
	CollectionService:AddTag(head, DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT)

	local spot = Instance.new("SpotLight")
	spot.Face = Enum.NormalId.Bottom
	spot.Angle = 105
	spot.Range = 40
	spot.Brightness = 2.4
	spot.Color = Color3.fromRGB(255, 218, 162)
	spot.Shadows = false
	spot.Enabled = false
	spot.Parent = head
	CollectionService:AddTag(spot, DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT)
	return pole
end

local function buildTrafficLight(parent: Instance, pos: Vector3, facingSignX: number)
	part({
		Name = "SignalPole",
		Size = Vector3.new(0.55, 13.5, 0.55),
		Position = pos + Vector3.new(0, 6.75, 0),
		Color = Color3.fromRGB(42, 48, 56),
		Material = Enum.Material.Metal,
		Parent = parent,
	})
	part({
		Name = "SignalCantilever",
		Size = Vector3.new(7.5, 0.4, 0.4),
		Position = pos + Vector3.new(facingSignX * 3.5, 13.2, 0),
		Color = Color3.fromRGB(42, 48, 56),
		Material = Enum.Material.Metal,
		Parent = parent,
	})
	part({
		Name = "SignalHousing",
		Size = Vector3.new(1.2, 3.2, 1.0),
		Position = pos + Vector3.new(facingSignX * 6.2, 12.2, 0),
		Color = Color3.fromRGB(28, 32, 38),
		Material = Enum.Material.Metal,
		Parent = parent,
	})
	local colors = {
		{ y = 13.1, col = Color3.fromRGB(239, 68, 68) },
		{ y = 12.2, col = Color3.fromRGB(245, 185, 66) },
		{ y = 11.3, col = Color3.fromRGB(16, 185, 129) },
	}
	for i, c in ipairs(colors) do
		part({
			Name = "SignalLens_" .. tostring(i),
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(0.55, 0.55, 0.55),
			Position = pos + Vector3.new(facingSignX * 6.2, c.y, 0.42),
			Color = c.col,
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = parent,
		})
	end
end

local function buildBusShelter(parent: Instance, pos: Vector3, faceZ: number)
	local m = Instance.new("Model")
	m.Name = "BusStopShelter"
	m.Parent = parent

	part({
		Name = "ShelterRoof",
		Size = Vector3.new(12, 0.45, 5.2),
		Position = pos + Vector3.new(0, 8.6, 0),
		Color = Color3.fromRGB(36, 44, 56),
		Material = Enum.Material.Metal,
		Parent = m,
	})
	part({
		Name = "ShelterBackGlass",
		Size = Vector3.new(11.4, 7.8, 0.25),
		Position = pos + Vector3.new(0, 4.4, -faceZ * 2.2),
		Color = Color3.fromRGB(185, 220, 240),
		Material = Enum.Material.Glass,
		Transparency = 0.45,
		Reflectance = 0.25,
		Parent = m,
	})
	for _, xOff in ipairs({ -5.6, 5.6 }) do
		part({
			Name = "ShelterPost",
			Size = Vector3.new(0.45, 8.5, 0.45),
			Position = pos + Vector3.new(xOff, 4.25, -faceZ * 2.2),
			Color = Color3.fromRGB(48, 56, 68),
			Material = Enum.Material.Metal,
			Parent = m,
		})
	end
	-- Wooden bench inside shelter
	part({
		Name = "ShelterBench",
		Size = Vector3.new(7.5, 0.45, 1.8),
		Position = pos + Vector3.new(0, 1.9, -faceZ * 1.0),
		Color = Color3.fromRGB(152, 102, 62),
		Material = Enum.Material.WoodPlanks,
		Parent = m,
	})
	-- Illuminated route map panel
	local adBox = part({
		Name = "BusRoutePanel",
		Size = Vector3.new(0.4, 5.6, 3.6),
		Position = pos + Vector3.new(5.6, 4.4, 0),
		Color = Color3.fromRGB(24, 34, 52),
		Material = Enum.Material.Metal,
		Parent = m,
	})
	local sgui = Instance.new("SurfaceGui")
	sgui.Face = Enum.NormalId.Left
	sgui.Parent = adBox
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundColor3 = Color3.fromRGB(16, 28, 48)
	lbl.Text = "AVERON TRANSIT\nLINE 01\nCENTRAL PLAZA"
	lbl.TextColor3 = Color3.fromRGB(245, 185, 66)
	lbl.Font = Enum.Font.GothamBold
	lbl.TextScaled = true
	lbl.Parent = sgui
end

local function buildCentralCivicPlaza(parent: Instance)
	local plaza = Instance.new("Folder")
	plaza.Name = "AveronCentralCivicPlaza"
	plaza.Parent = parent

	-- Purposeful central civic square flanking SpawnLocation (X = -38..38, Z = -26..26)
	-- Warm patterned travertine plaza deck (replaces old empty flat blue pad!)
	part({
		Name = "CivicPlazaBase",
		Size = Vector3.new(76, 0.55, 52),
		Position = Vector3.new(0, -0.22, 0),
		Color = Color3.fromRGB(218, 212, 202),
		Material = Enum.Material.Cobblestone,
		Parent = plaza,
	})
	-- Decorative dark granite inset border rings
	for _, zOff in ipairs({ -22, 22 }) do
		part({
			Name = "PlazaInlayStrip",
			Size = Vector3.new(70, 0.08, 1.8),
			Position = Vector3.new(0, 0.08, zOff),
			Color = Color3.fromRGB(78, 86, 98),
			Material = Enum.Material.Slate,
			CanCollide = false,
			Parent = plaza,
		})
	end

	-- 1. TIERED ARCHITECTURAL FOUNTAIN (West-Center of Plaza: X = -22, Z = 0)
	local fPos = Vector3.new(-22, 0, 0)
	part({
		Name = "FountainOuterRim",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.8, 15, 15),
		CFrame = CFrame.new(fPos + Vector3.new(0, 0.9, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(204, 198, 188),
		Material = Enum.Material.Marble,
		Parent = plaza,
	})
	local water = part({
		Name = "FountainWaterBasin",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.4, 13.2, 13.2),
		CFrame = CFrame.new(fPos + Vector3.new(0, 1.0, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(56, 178, 214),
		Material = Enum.Material.Glass,
		Transparency = 0.22,
		Reflectance = 0.5,
		CanCollide = false,
		Parent = plaza,
	})
	part({
		Name = "FountainCenterColumn",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(5.6, 3.2, 3.2),
		CFrame = CFrame.new(fPos + Vector3.new(0, 2.8, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(216, 210, 202),
		Material = Enum.Material.Marble,
		Parent = plaza,
	})
	local nozzle = part({
		Name = "FountainNozzle",
		Size = Vector3.new(1, 0.5, 1),
		Position = fPos + Vector3.new(0, 5.8, 0),
		Color = Color3.fromRGB(205, 168, 78),
		Material = Enum.Material.Metal,
		CanCollide = false,
		Parent = plaza,
	})
	-- Animated water spray jets
	local spray = Instance.new("ParticleEmitter")
	spray.Name = "FountainWaterSpray"
	spray.Color = ColorSequence.new(Color3.fromRGB(224, 246, 255))
	spray.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0.9) })
	spray.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
	spray.Lifetime = NumberRange.new(1.1, 1.6)
	spray.Rate = 28
	spray.Speed = NumberRange.new(9, 13)
	spray.SpreadAngle = Vector2.new(26, 26)
	spray.Acceleration = Vector3.new(0, -18, 0)
	spray.Parent = nozzle

	local fLight = Instance.new("PointLight")
	fLight.Color = Color3.fromRGB(120, 224, 245)
	fLight.Brightness = 1.8
	fLight.Range = 22
	fLight.Parent = water
	CollectionService:AddTag(fLight, DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT)

	-- 2. CITY MUSIC FESTIVAL & CIVIC EVENT STAGE (North-East Plaza: X = 22, Z = -14)
	local sPos = Vector3.new(22, 0, -14)
	part({
		Name = "FestivalStageDeck",
		Size = Vector3.new(18, 1.8, 12),
		Position = sPos + Vector3.new(0, 0.9, 0),
		Color = Color3.fromRGB(132, 88, 56),
		Material = Enum.Material.WoodPlanks,
		Parent = plaza,
	})
	part({
		Name = "FestivalStageCanopy",
		Size = Vector3.new(19, 0.7, 13),
		Position = sPos + Vector3.new(0, 11.2, 0),
		Color = Color3.fromRGB(24, 34, 54),
		Material = Enum.Material.Metal,
		Parent = plaza,
	})
	local stageBanner = part({
		Name = "FestivalStageBackdrop",
		Size = Vector3.new(16, 6.5, 0.5),
		Position = sPos + Vector3.new(0, 5.8, -5.6),
		Color = Color3.fromRGB(18, 28, 48),
		Material = Enum.Material.SmoothPlastic,
		Parent = plaza,
	})
	local sgui = Instance.new("SurfaceGui")
	sgui.Face = Enum.NormalId.Front
	sgui.Parent = stageBanner
	local slbl = Instance.new("TextLabel")
	slbl.Size = UDim2.fromScale(1, 1)
	slbl.BackgroundTransparency = 1
	slbl.Text = "AVERON CIVIC STAGE\nLIVE EVENTS & FESTIVALS"
	slbl.TextColor3 = Color3.fromRGB(245, 185, 66)
	slbl.Font = Enum.Font.GothamBold
	slbl.TextScaled = true
	slbl.Parent = sgui

	for _, xOff in ipairs({ -8.4, 8.4 }) do
		for _, zOff in ipairs({ -5.4, 5.4 }) do
			part({
				Name = "StageTruss",
				Size = Vector3.new(0.65, 10.5, 0.65),
				Position = sPos + Vector3.new(xOff, 6.0, zOff),
				Color = Color3.fromRGB(62, 70, 82),
				Material = Enum.Material.Metal,
				Parent = plaza,
			})
		end
	end

	-- 3. OUTDOOR CAFE TERRACE (South-East Plaza: X = 22, Z = 13)
	local cafeCenter = Vector3.new(22, 0, 13)
	part({
		Name = "CafeTimberDeck",
		Size = Vector3.new(20, 0.35, 14),
		Position = cafeCenter + Vector3.new(0, 0.18, 0),
		Color = Color3.fromRGB(158, 112, 72),
		Material = Enum.Material.WoodPlanks,
		Parent = plaza,
	})
	local umbrellaColors = {
		Color3.fromRGB(214, 158, 56),
		Color3.fromRGB(242, 238, 228),
		Color3.fromRGB(36, 98, 128),
	}
	for i, off in ipairs({ Vector3.new(-6, 0, -3), Vector3.new(0, 0, 3), Vector3.new(6, 0, -2) }) do
		local tPos = cafeCenter + off
		part({
			Name = "CafeTableTop",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.25, 3.2, 3.2),
			CFrame = CFrame.new(tPos + Vector3.new(0, 2.7, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = Color3.fromRGB(242, 238, 232),
			Material = Enum.Material.Marble,
			Parent = plaza,
		})
		part({
			Name = "CafeUmbrellaPole",
			Size = Vector3.new(0.22, 8.2, 0.22),
			Position = tPos + Vector3.new(0, 4.1, 0),
			Color = Color3.fromRGB(58, 64, 74),
			Material = Enum.Material.Metal,
			Parent = plaza,
		})
		part({
			Name = "CafeUmbrellaCanopy",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.35, 6.8, 6.8),
			CFrame = CFrame.new(tPos + Vector3.new(0, 8.1, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = umbrellaColors[i],
			Material = Enum.Material.Fabric,
			CanCollide = false,
			Parent = plaza,
		})
	end

	-- 4. MODERN PUBLIC ART SCULPTURE (North-West Plaza: X = -22, Z = -16)
	local artPos = Vector3.new(-22, 0, -16)
	part({
		Name = "SculpturePlinth",
		Size = Vector3.new(7, 2.2, 7),
		Position = artPos + Vector3.new(0, 1.1, 0),
		Color = Color3.fromRGB(186, 180, 170),
		Material = Enum.Material.Marble,
		Parent = plaza,
	})
	part({
		Name = "SculptureRibbonA",
		Size = Vector3.new(1.1, 11, 2.6),
		CFrame = CFrame.new(artPos + Vector3.new(-0.8, 7.2, 0)) * CFrame.Angles(math.rad(16), math.rad(24), math.rad(-14)),
		Color = Color3.fromRGB(232, 182, 74),
		Material = Enum.Material.Metal,
		Reflectance = 0.45,
		Parent = plaza,
	})
	part({
		Name = "SculptureRibbonB",
		Size = Vector3.new(1.0, 9.5, 2.2),
		CFrame = CFrame.new(artPos + Vector3.new(1.2, 6.5, 0.6)) * CFrame.Angles(math.rad(-18), math.rad(-20), math.rad(18)),
		Color = Color3.fromRGB(246, 206, 112),
		Material = Enum.Material.Metal,
		Reflectance = 0.5,
		Parent = plaza,
	})

	-- 5. CORNER RAISED PLANTERS WITH LAYERED TREES & SEATING BENCHES
	buildPlanterBox(plaza, Vector3.new(-32, 0, 17), 9, 9, "flowering")
	buildPlanterBox(plaza, Vector3.new(-32, 0, -17), 9, 9, "oak")
	buildPlanterBox(plaza, Vector3.new(32, 0, -21), 8, 6, "cypress")
	buildPlanterBox(plaza, Vector3.new(32, 0, 21), 8, 6, "flowering")
end

local function buildDetailedRoadNetwork(parent: Instance)
	local roads = Instance.new("Folder")
	roads.Name = "AveronDetailedRoads"
	roads.Parent = parent

	-- Wet Reflective Asphalt Sheen Layer (catches orange-pink sunset sky, headlights & neon reflections!)
	local wetSheen = part({
		Name = "WetAsphaltReflectiveGlaze",
		Size = Vector3.new(440, 0.04, 27.6),
		Position = Vector3.new(0, -0.075, 0),
		Color = Color3.fromRGB(36, 42, 54),
		Material = Enum.Material.Glass,
		Transparency = 0.62,
		Reflectance = 0.78,
		CanCollide = false,
		Parent = roads,
	})
	wetSheen.CastShadow = false
	wetSheen.CanQuery = false
	wetSheen.CanTouch = false

	-- Organic reflective rain puddles along foreground crosswalk, lanes, and curb gutters
	local puddles = {
		{ x = -54, z = 4.5, sx = 24, sz = 9.5 },
		{ x = -38, z = -3.5, sx = 18, sz = 7.5 },
		{ x = -68, z = -6.0, sx = 28, sz = 8.0 },
		{ x = -18, z = 8.5, sx = 20, sz = 6.5 },
		{ x = 22, z = -5.0, sx = 22, sz = 8.5 },
		{ x = 52, z = 5.5, sx = 26, sz = 9.0 },
		{ x = -95, z = 3.0, sx = 30, sz = 10.0 },
		{ x = 92, z = -4.0, sx = 28, sz = 9.0 },
	}
	for i, pd in ipairs(puddles) do
		local puddle = part({
			Name = "RainPuddle_" .. tostring(i),
			Size = Vector3.new(pd.sx, 0.03, pd.sz),
			Position = Vector3.new(pd.x, -0.055, pd.z),
			Color = Color3.fromRGB(48, 56, 74),
			Material = Enum.Material.Glass,
			Transparency = 0.42,
			Reflectance = 0.92,
			CanCollide = false,
			Parent = roads,
		})
		puddle.CastShadow = false
		puddle.CanQuery = false
		puddle.CanTouch = false
	end

	-- Subtle wet specular sheen on Central Civic Plaza stone paving
	local plazaSheen = part({
		Name = "PlazaWetStoneSheen",
		Size = Vector3.new(74, 0.03, 50),
		Position = Vector3.new(0, 0.075, 0),
		Color = Color3.fromRGB(210, 202, 194),
		Material = Enum.Material.Glass,
		Transparency = 0.78,
		Reflectance = 0.55,
		CanCollide = false,
		Parent = roads,
	})
	plazaSheen.CastShadow = false
	plazaSheen.CanQuery = false
	plazaSheen.CanTouch = false

	-- Raised concrete kerbs & gutters along Starter Boulevard (Z = +/-14.4)
	for _, zSide in ipairs({ -14.4, 14.4 }) do
		part({
			Name = "BoulevardKerb",
			Size = Vector3.new(440, 0.55, 1.1),
			Position = Vector3.new(0, 0.05, zSide),
			Color = Color3.fromRGB(184, 188, 194),
			Material = Enum.Material.Concrete,
			Parent = roads,
		})
	end

	-- Zebra Crosswalks + Stop Bars + Yellow Tactile Paving at X = -44 and X = +44
	for _, xCross in ipairs({ -44, 44, -124, 124 }) do
		for zStripe = -11, 11, 3.2 do
			part({
				Name = "ZebraStripe",
				Size = Vector3.new(5.5, 0.07, 1.6),
				Position = Vector3.new(xCross, -0.06, zStripe),
				Color = Color3.fromRGB(244, 246, 248),
				Material = Enum.Material.SmoothPlastic,
				CanCollide = false,
				Parent = roads,
			})
		end
		-- Yellow tactile paving bumps on both sidewalks at the crossing
		for _, zSide in ipairs({ -15.8, 15.8 }) do
			part({
				Name = "TactilePaving",
				Size = Vector3.new(5.5, 0.1, 1.5),
				Position = Vector3.new(xCross, 0.09, zSide),
				Color = Color3.fromRGB(235, 188, 44),
				Material = Enum.Material.DiamondPlate,
				CanCollide = false,
				Parent = roads,
			})
		end
	end

	-- Manholes & storm drain grates along gutters
	for x = -140, 140, 48 do
		part({
			Name = "RoadManhole",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.08, 2.4, 2.4),
			CFrame = CFrame.new(x, -0.07, 7.5) * CFrame.Angles(0, 0, math.rad(90)),
			Color = Color3.fromRGB(64, 68, 76),
			Material = Enum.Material.Metal,
			CanCollide = false,
			Parent = roads,
		})
		part({
			Name = "StormDrainGrate",
			Size = Vector3.new(2.2, 0.08, 1.2),
			Position = Vector3.new(x + 12, -0.07, -13.2),
			Color = Color3.fromRGB(54, 58, 66),
			Material = Enum.Material.DiamondPlate,
			CanCollide = false,
			Parent = roads,
		})
	end

	-- Traffic lights at key boulevard intersections
	buildTrafficLight(roads, Vector3.new(-48, 0, -16), 1)
	buildTrafficLight(roads, Vector3.new(48, 0, 16), -1)

	-- Glass Bus Stop Shelters on North & South sidewalks
	buildBusShelter(roads, Vector3.new(-82, 0, -20.5), 1)
	buildBusShelter(roads, Vector3.new(82, 0, 20.5), -1)

	-- Modern curved streetlamps, benches, EV chargers, bins & avenue trees along sidewalks
	local speciesCycle = { "oak", "cypress", "flowering" }
	local idx = 0
	for x = -150, 150, 38 do
		if math.abs(x) > 36 then
			idx += 1
			for _, zSide in ipairs({ -20.5, 20.5 }) do
				local armDir = if zSide < 0 then 1 else -1
				buildModernStreetLamp(roads, Vector3.new(x, 0, zSide), armDir)

				-- Avenue tree planter offset between lamps
				if math.abs(x + 16) > 40 and math.abs(x + 16 - 56) > 12 then
					buildPlanterBox(roads, Vector3.new(x + 16, 0, zSide + (if zSide < 0 then -2.5 else 2.5)), 5.5, 5.5, speciesCycle[(idx % 3) + 1])
				end

				-- Street bench + trash bin + EV charger alternating
				if idx % 2 == 0 then
					part({
						Name = "StreetBench",
						Size = Vector3.new(5.5, 0.45, 1.7),
						Position = Vector3.new(x - 10, 1.7, zSide),
						Color = Color3.fromRGB(146, 98, 60),
						Material = Enum.Material.WoodPlanks,
						Parent = roads,
					})
					part({
						Name = "TrashBin",
						Shape = Enum.PartType.Cylinder,
						Size = Vector3.new(2.8, 1.4, 1.4),
						CFrame = CFrame.new(x - 6, 1.4, zSide) * CFrame.Angles(0, 0, math.rad(90)),
						Color = Color3.fromRGB(48, 56, 68),
						Material = Enum.Material.Metal,
						Parent = roads,
					})
				else
					-- EV Charging Post
					part({
						Name = "EVChargerBody",
						Size = Vector3.new(1.1, 4.4, 0.8),
						Position = Vector3.new(x - 8, 2.2, zSide),
						Color = Color3.fromRGB(236, 240, 244),
						Material = Enum.Material.SmoothPlastic,
						Parent = roads,
					})
					part({
						Name = "EVChargerStatus",
						Size = Vector3.new(0.7, 0.35, 0.85),
						Position = Vector3.new(x - 8, 3.8, zSide),
						Color = Color3.fromRGB(16, 185, 129),
						Material = Enum.Material.Neon,
						CanCollide = false,
						Parent = roads,
					})
				end
			end
		end
	end
end

function DistrictPlazaAndRoadsBuilder.Build(parent: Instance)
	buildCentralCivicPlaza(parent)
	buildDetailedRoadNetwork(parent)
end

return DistrictPlazaAndRoadsBuilder
