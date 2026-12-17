--!strict
--[[
	DistrictArchitectureBuilder.luau
	Constructs 9 architecturally distinct modern towers & mid-rise buildings
	framing the AVERON Central District with:
	- Curtain-wall glass reflections, vertical metallic mullions, floor-slab ledges,
	  stepped setbacks, rooftop HVAC/mechanical crowns, and dusk emissive window bands
	- Ground-floor shopfronts with awnings, glazed entrances, warm interior lights,
	  and legible illuminated signage
	- Upgraded Oakview Starter Apartments with balconies & warm glazed lobby
	- Articulated stylized Social NPCs (replacing blocky torsos while preserving
	  all 8 ProximityPrompt interactions)
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DistrictAtmosphereBuilder = require(script.Parent.DistrictAtmosphereBuilder)
local StreamingTags = require(ReplicatedStorage.Shared.Config.StreamingTags)

local DistrictArchitectureBuilder = {}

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
	p.Material = props.Material or Enum.Material.Concrete
	p.Transparency = props.Transparency or 0
	p.Reflectance = props.Reflectance or 0
	local collide = if props.CanCollide == nil then true else props.CanCollide
	p.CanCollide = collide
	if not collide then
		p.CanTouch = false
		p.CanQuery = false
		if props.Material == Enum.Material.Neon then
			p.CastShadow = false
		end
	end
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = props.Parent
	CollectionService:AddTag(p, StreamingTags.HeroLandmark)
	return p
end

export type TowerSpec = {
	Name: string,
	Pos: Vector3,
	Width: number,
	Depth: number,
	Height: number,
	Style: string, -- "curtain_glass" | "stepped_artdeco" | "timber_midrise" | "cantilever_modern"
	GlassColor: Color3,
	FrameColor: Color3,
	ShopName: string,
	AwningColor: Color3,
	FaceZ: number, -- +1 faces South (+Z), -1 faces North (-Z)
}

local function buildTower(parent: Instance, spec: TowerSpec)
	local m = Instance.new("Model")
	m.Name = spec.Name
	m.Parent = parent

	local base = spec.Pos
	local w, d, h = spec.Width, spec.Depth, spec.Height
	local podiumH = 14

	-- 1. Ground-floor commercial podium (stone/timber/concrete base)
	part({
		Name = "PodiumCore",
		Size = Vector3.new(w, podiumH, d),
		Position = base + Vector3.new(0, podiumH / 2, 0),
		Color = if spec.Style == "timber_midrise" then Color3.fromRGB(168, 128, 88) else Color3.fromRGB(206, 202, 194),
		Material = if spec.Style == "timber_midrise" then Enum.Material.WoodPlanks else Enum.Material.Concrete,
		Parent = m,
	})

	-- Ground-floor glazed shopfront + awning + illuminated signboard facing the boulevard
	local frontZ = base.Z + spec.FaceZ * (d / 2 + 0.15)
	local shopGlass = part({
		Name = "ShopfrontWindow",
		Size = Vector3.new(w - 5, 8.5, 0.35),
		Position = Vector3.new(base.X, 4.8, frontZ),
		Color = Color3.fromRGB(255, 232, 192),
		Material = Enum.Material.Glass,
		Transparency = 0.25,
		Reflectance = 0.35,
		CanCollide = false,
		Parent = m,
	})
	local shopLight = Instance.new("PointLight")
	shopLight.Color = Color3.fromRGB(255, 224, 174)
	shopLight.Brightness = 1.4
	shopLight.Range = 22
	shopLight.Enabled = false
	shopLight.Parent = shopGlass
	CollectionService:AddTag(shopLight, DistrictAtmosphereBuilder.TAG_SHOP_SIGN)

	-- Fabric shopfront awning
	part({
		Name = "ShopAwning",
		Size = Vector3.new(w - 4, 0.65, 3.8),
		CFrame = CFrame.new(base.X, 9.6, frontZ + spec.FaceZ * 1.6) * CFrame.Angles(math.rad(spec.FaceZ * 14), 0, 0),
		Color = spec.AwningColor,
		Material = Enum.Material.Fabric,
		CanCollide = false,
		Parent = m,
	})

	-- Architectural fascia signboard
	local signBoard = part({
		Name = "ShopSignBoard",
		Size = Vector3.new(math.min(w - 4, 24), 2.8, 0.45),
		Position = Vector3.new(base.X, 11.8, frontZ + spec.FaceZ * 0.2),
		Color = Color3.fromRGB(18, 26, 42),
		Material = Enum.Material.Metal,
		CanCollide = false,
		Parent = m,
	})
	local sgui = Instance.new("SurfaceGui")
	sgui.Face = if spec.FaceZ > 0 then Enum.NormalId.Front else Enum.NormalId.Back
	sgui.Parent = signBoard
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Text = spec.ShopName
	lbl.TextColor3 = Color3.fromRGB(248, 250, 252)
	lbl.Font = Enum.Font.GothamBold
	lbl.TextScaled = true
	lbl.Parent = sgui

	-- 2. Main Tower Shaft (distinct per architectural style!)
	local shaftH = h - podiumH
	local shaftW = if spec.Style == "stepped_artdeco" then w * 0.88 else w * 0.94
	local shaftD = if spec.Style == "stepped_artdeco" then d * 0.88 else d * 0.94

	-- Structural concrete/metal inner core
	part({
		Name = "TowerInnerCore",
		Size = Vector3.new(shaftW - 1.6, shaftH, shaftD - 1.6),
		Position = base + Vector3.new(0, podiumH + shaftH / 2, 0),
		Color = Color3.fromRGB(48, 56, 70),
		Material = Enum.Material.Concrete,
		Parent = m,
	})

	-- Reflective Glass Curtain Wall skin
	part({
		Name = "TowerGlassFacade",
		Size = Vector3.new(shaftW, shaftH - 2, shaftD),
		Position = base + Vector3.new(0, podiumH + shaftH / 2, 0),
		Color = spec.GlassColor,
		Material = Enum.Material.Glass,
		Transparency = 0.22,
		Reflectance = 0.48,
		Parent = m,
	})

	-- Horizontal floor-slab spandrel ledges & staggered warm/cool occupied office suites (every 12 studs)
	local floorIdx = 0
	for y = podiumH + 10, h - 8, 12 do
		floorIdx += 1
		part({
			Name = "FloorLedge",
			Size = Vector3.new(shaftW + 0.9, 0.9, shaftD + 0.9),
			Position = base + Vector3.new(0, y, 0),
			Color = spec.FrameColor,
			Material = Enum.Material.Metal,
			CanCollide = false,
			Parent = m,
		})
		-- Staggered realistic occupied office glow suites (warm amber & cool daylight office mix!)
		local suiteCount = 2
		for si = 1, suiteCount do
			local seed = (floorIdx * 7 + si * 13 + math.floor(math.abs(base.X))) % 5
			if seed ~= 0 then
				local suiteW = shaftW * (if seed % 2 == 0 then 0.36 else 0.48)
				local xShift = (if si == 1 then -1 else 1) * (shaftW * 0.22)
				local warmOffice = (seed % 3 ~= 0)
				local glow = part({
					Name = "OfficeSuiteGlow",
					Size = Vector3.new(suiteW, 4.2, shaftD - 0.55),
					Position = base + Vector3.new(xShift, y + 4.8, 0),
					Color = if warmOffice then Color3.fromRGB(255, 222, 162) else Color3.fromRGB(186, 228, 255),
					Material = Enum.Material.Neon,
					Transparency = 0.78,
					CanCollide = false,
					Parent = m,
				})
				CollectionService:AddTag(glow, DistrictAtmosphereBuilder.TAG_WINDOW_GLOW)
			end
		end
	end

	-- Vertical architectural curtain-wall mullions across front & back facades
	local mullionStep = math.max(6, math.floor(shaftW / 4))
	for xRib = -shaftW / 2 + mullionStep, shaftW / 2 - mullionStep, mullionStep do
		for _, zFace in ipairs({ -shaftD / 2 - 0.15, shaftD / 2 + 0.15 }) do
			part({
				Name = "FacadeMullionRib",
				Size = Vector3.new(0.45, shaftH - 1, 0.45),
				Position = base + Vector3.new(xRib, podiumH + shaftH / 2, zFace),
				Color = spec.FrameColor,
				Material = Enum.Material.Metal,
				CanCollide = false,
				Parent = m,
			})
		end
	end

	-- Vertical corner mullions + electric-blue architectural LED edge lights (matches target blue-lit glass towers!)
	for _, xMul in ipairs({ -shaftW / 2, shaftW / 2 }) do
		for _, zMul in ipairs({ -shaftD / 2, shaftD / 2 }) do
			part({
				Name = "CornerMullion",
				Size = Vector3.new(1.1, shaftH + 1, 1.1),
				Position = base + Vector3.new(xMul, podiumH + shaftH / 2, zMul),
				Color = spec.FrameColor,
				Material = Enum.Material.Metal,
				CanCollide = false,
				Parent = m,
			})
			if spec.Style == "curtain_glass" or spec.Style == "stepped_artdeco" then
				local blueEdge = part({
					Name = "TowerBlueEdgeLED",
					Size = Vector3.new(0.45, shaftH - 2, 0.45),
					Position = base + Vector3.new(xMul * 1.03, podiumH + shaftH / 2, zMul * 1.03),
					Color = Color3.fromRGB(42, 186, 255),
					Material = Enum.Material.Neon,
					CanCollide = false,
					Parent = m,
				})
				CollectionService:AddTag(blueEdge, DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT)
			end
		end
	end

	-- 3. Stepped Upper Setback, Rooftop Crown, Neon Rim & Red Aircraft Warning Beacon
	if spec.Style == "stepped_artdeco" or spec.Style == "curtain_glass" then
		local crownH = math.max(12, h * 0.18)
		part({
			Name = "UpperSetback",
			Size = Vector3.new(shaftW * 0.68, crownH, shaftD * 0.68),
			Position = base + Vector3.new(0, h + crownH / 2, 0),
			Color = spec.GlassColor,
			Material = Enum.Material.Glass,
			Transparency = 0.2,
			Reflectance = 0.55,
			Parent = m,
		})
		part({
			Name = "CrownCap",
			Size = Vector3.new(shaftW * 0.72, 1.6, shaftD * 0.72),
			Position = base + Vector3.new(0, h + crownH + 0.8, 0),
			Color = spec.FrameColor,
			Material = Enum.Material.Metal,
			Parent = m,
		})
		local crownGlow = part({
			Name = "CrownBlueHalo",
			Size = Vector3.new(shaftW * 0.74, 0.55, shaftD * 0.74),
			Position = base + Vector3.new(0, h + crownH + 1.85, 0),
			Color = Color3.fromRGB(56, 198, 255),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = m,
		})
		CollectionService:AddTag(crownGlow, DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT)

		local beaconY = h + crownH + 3.2
		if spec.Style == "stepped_artdeco" then
			-- Architectural spire mast
			part({
				Name = "CrownSpire",
				Size = Vector3.new(1.2, 22, 1.2),
				Position = base + Vector3.new(0, h + crownH + 12, 0),
				Color = Color3.fromRGB(218, 198, 146),
				Material = Enum.Material.Metal,
				CanCollide = false,
				Parent = m,
			})
			beaconY = h + crownH + 23.5
		end
		if h >= 110 then
			part({
				Name = "AircraftWarningBeacon",
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(1.8, 1.8, 1.8),
				Position = base + Vector3.new(0, beaconY, 0),
				Color = Color3.fromRGB(255, 42, 42),
				Material = Enum.Material.Neon,
				CanCollide = false,
				Parent = m,
			})
		end
	else
		-- Rooftop mechanical penthouse + solar/HVAC detail
		part({
			Name = "RoofParapet",
			Size = Vector3.new(shaftW + 1.2, 2.0, shaftD + 1.2),
			Position = base + Vector3.new(0, h + 1.0, 0),
			Color = spec.FrameColor,
			Material = Enum.Material.Concrete,
			Parent = m,
		})
		part({
			Name = "RoofHVAC",
			Size = Vector3.new(shaftW * 0.42, 4.5, shaftD * 0.36),
			Position = base + Vector3.new(shaftW * 0.12, h + 3.2, -shaftD * 0.1),
			Color = Color3.fromRGB(132, 140, 152),
			Material = Enum.Material.Metal,
			Parent = m,
		})
	end
end

-- Stylized articulated NPC model (replaces blocky 2-part torsos while preserving ProximityPrompt!)
function DistrictArchitectureBuilder.BuildStylizedNpc(parent: Instance, name: string, pos: Vector3, accentColor: Color3): Part
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent

	local skinTone = Color3.fromRGB(232, 196, 168)
	local trousers = Color3.fromRGB(38, 46, 62)

	-- Legs
	for _, xOff in ipairs({ -0.45, 0.45 }) do
		part({
			Name = "Leg",
			Size = Vector3.new(0.75, 2.3, 0.8),
			Position = pos + Vector3.new(xOff, 1.15, 0),
			Color = trousers,
			Material = Enum.Material.Fabric,
			CanCollide = false,
			Parent = m,
		})
	end

	-- Tailored Jacket Torso
	local torso = part({
		Name = "Torso",
		Size = Vector3.new(1.85, 2.3, 1.0),
		Position = pos + Vector3.new(0, 3.45, 0),
		Color = accentColor,
		Material = Enum.Material.Fabric,
		CanCollide = false,
		Parent = m,
	})
	-- Shirt collar accent
	part({
		Name = "Collar",
		Size = Vector3.new(0.65, 0.9, 1.04),
		Position = pos + Vector3.new(0, 4.1, 0),
		Color = Color3.fromRGB(246, 248, 250),
		Material = Enum.Material.Fabric,
		CanCollide = false,
		Parent = m,
	})
	-- Arms
	for _, xOff in ipairs({ -1.28, 1.28 }) do
		part({
			Name = "Arm",
			Size = Vector3.new(0.62, 2.1, 0.7),
			Position = pos + Vector3.new(xOff, 3.35, 0),
			Color = accentColor,
			Material = Enum.Material.Fabric,
			CanCollide = false,
			Parent = m,
		})
	end
	-- Head & stylized hair cap
	part({
		Name = "Head",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(1.45, 1.45, 1.45),
		Position = pos + Vector3.new(0, 5.4, 0),
		Color = skinTone,
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = m,
	})
	part({
		Name = "HairCap",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(1.52, 1.0, 1.52),
		Position = pos + Vector3.new(0, 5.75, -0.05),
		Color = Color3.fromRGB(42, 34, 30),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = m,
	})

	m.PrimaryPart = torso
	return torso
end

function DistrictArchitectureBuilder.Build(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "AveronDistrictSkyline"
	folder.Parent = parent

	-- 9 Architecturally Distinct Towers & Mid-Rises framing the Central District (clear of all 6 player plots!)
	local specs: { TowerSpec } = {
		{
			Name = "AveronExchangeTower",
			Pos = Vector3.new(-74, 0, -148),
			Width = 34,
			Depth = 28,
			Height = 138,
			Style = "curtain_glass",
			GlassColor = Color3.fromRGB(84, 134, 178),
			FrameColor = Color3.fromRGB(48, 58, 74),
			ShopName = "AVERON FINANCIAL TOWER",
			AwningColor = Color3.fromRGB(24, 42, 72),
			FaceZ = 1,
		},
		{
			Name = "MeridianArtDecoTower",
			Pos = Vector3.new(74, 0, -148),
			Width = 32,
			Depth = 28,
			Height = 152,
			Style = "stepped_artdeco",
			GlassColor = Color3.fromRGB(116, 152, 176),
			FrameColor = Color3.fromRGB(214, 198, 168),
			ShopName = "MERIDIAN BISTRO & LOUNGE",
			AwningColor = Color3.fromRGB(168, 58, 52),
			FaceZ = 1,
		},
		{
			Name = "SolarisTimberMidrise",
			Pos = Vector3.new(134, 0, -142),
			Width = 30,
			Depth = 24,
			Height = 64,
			Style = "timber_midrise",
			GlassColor = Color3.fromRGB(132, 168, 186),
			FrameColor = Color3.fromRGB(138, 96, 62),
			ShopName = "SOLARIS ROASTERY & BAKERY",
			AwningColor = Color3.fromRGB(36, 114, 88),
			FaceZ = 1,
		},
		{
			Name = "NexusTechPavilion",
			Pos = Vector3.new(-134, 0, -142),
			Width = 30,
			Depth = 24,
			Height = 86,
			Style = "cantilever_modern",
			GlassColor = Color3.fromRGB(68, 116, 158),
			FrameColor = Color3.fromRGB(224, 228, 234),
			ShopName = "NEXUS DIGITAL FLAGSHIP",
			AwningColor = Color3.fromRGB(42, 96, 148),
			FaceZ = 1,
		},
		{
			Name = "HarborviewBoutiqueBlock",
			Pos = Vector3.new(-196, 0, -48),
			Width = 28,
			Depth = 32,
			Height = 72,
			Style = "timber_midrise",
			GlassColor = Color3.fromRGB(112, 156, 172),
			FrameColor = Color3.fromRGB(178, 168, 154),
			ShopName = "HARBORVIEW ATELIER",
			AwningColor = Color3.fromRGB(48, 62, 86),
			FaceZ = 1,
		},
		{
			Name = "VanguardGlassTower",
			Pos = Vector3.new(-196, 0, 56),
			Width = 30,
			Depth = 32,
			Height = 118,
			Style = "curtain_glass",
			GlassColor = Color3.fromRGB(76, 128, 164),
			FrameColor = Color3.fromRGB(52, 60, 72),
			ShopName = "VANGUARD CAPITAL",
			AwningColor = Color3.fromRGB(28, 44, 68),
			FaceZ = -1,
		},
		{
			Name = "PacificCrestTower",
			Pos = Vector3.new(256, 0, 62),
			Width = 32,
			Depth = 30,
			Height = 128,
			Style = "stepped_artdeco",
			GlassColor = Color3.fromRGB(102, 148, 182),
			FrameColor = Color3.fromRGB(218, 212, 200),
			ShopName = "PACIFIC CREST RESIDENCES",
			AwningColor = Color3.fromRGB(196, 148, 52),
			FaceZ = -1,
		},
		{
			Name = "CivicMarketHall",
			Pos = Vector3.new(196, 0, 142),
			Width = 34,
			Depth = 26,
			Height = 52,
			Style = "timber_midrise",
			GlassColor = Color3.fromRGB(140, 176, 194),
			FrameColor = Color3.fromRGB(154, 112, 74),
			ShopName = "AVERON ARTISAN MARKET",
			AwningColor = Color3.fromRGB(184, 78, 56),
			FaceZ = -1,
		},
		{
			Name = "WestgateCorporateTower",
			Pos = Vector3.new(-196, 0, 142),
			Width = 32,
			Depth = 26,
			Height = 96,
			Style = "cantilever_modern",
			GlassColor = Color3.fromRGB(88, 138, 172),
			FrameColor = Color3.fromRGB(196, 202, 210),
			ShopName = "WESTGATE FITNESS & CLUB",
			AwningColor = Color3.fromRGB(28, 126, 96),
			FaceZ = -1,
		},
	}

	for _, spec in ipairs(specs) do
		buildTower(folder, spec)
	end

	-- HERO LANDMARK #1: AVERON BILLBOARD MONOLITH TOWER (left skyline of HERO above HeroSkylineFlyover!)
	do
		local avm = Instance.new("Model")
		avm.Name = "AveronBillboardTower"
		avm.Parent = folder
		local pos = Vector3.new(-36, 0, -148)
		local w, d, h = 36, 26, 142

		part({
			Name = "AveronMonolithCore",
			Size = Vector3.new(w, h, d),
			Position = pos + Vector3.new(0, h / 2, 0),
			Color = Color3.fromRGB(24, 34, 52),
			Material = Enum.Material.Glass,
			Reflectance = 0.58,
			Parent = avm,
		})
		-- Horizontal titanium spandrel bands + staggered executive office suites
		for y = 16, h - 42, 14 do
			part({
				Name = "AveronSpandrel",
				Size = Vector3.new(w + 0.7, 0.85, d + 0.7),
				Position = pos + Vector3.new(0, y, 0),
				Color = Color3.fromRGB(58, 68, 84),
				Material = Enum.Material.Metal,
				CanCollide = false,
				Parent = avm,
			})
			local glow = part({
				Name = "AveronOfficeGlow",
				Size = Vector3.new(w * 0.62, 3.8, d - 0.5),
				Position = pos + Vector3.new((if (y / 14) % 2 < 1 then -4 else 4), y + 5.5, 0),
				Color = if (y / 14) % 3 < 1 then Color3.fromRGB(168, 224, 255) else Color3.fromRGB(255, 224, 170),
				Material = Enum.Material.Neon,
				Transparency = 0.76,
				CanCollide = false,
				Parent = avm,
			})
			CollectionService:AddTag(glow, DistrictAtmosphereBuilder.TAG_WINDOW_GLOW)
		end
		-- Vertical facade mullions across South & West faces
		for xM = -12, 12, 6 do
			part({
				Name = "AveronMullion",
				Size = Vector3.new(0.45, h - 40, 0.45),
				Position = pos + Vector3.new(xM, (h - 40) / 2, d / 2 + 0.2),
				Color = Color3.fromRGB(64, 74, 92),
				Material = Enum.Material.Metal,
				CanCollide = false,
				Parent = avm,
			})
		end
		-- Glowing electric-blue vertical corner edge strips & architectural stepped crown
		for _, sx in ipairs({ -w / 2 - 0.25, w / 2 + 0.25 }) do
			for _, sz in ipairs({ -d / 2 - 0.25, d / 2 + 0.25 }) do
				local led = part({
					Name = "AveronBlueEdge",
					Size = Vector3.new(0.65, h + 4, 0.65),
					Position = pos + Vector3.new(sx, (h + 4) / 2, sz),
					Color = Color3.fromRGB(42, 186, 255),
					Material = Enum.Material.Neon,
					CanCollide = false,
					Parent = avm,
				})
				CollectionService:AddTag(led, DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT)
			end
		end
		part({
			Name = "AveronCrownPenthouse",
			Size = Vector3.new(w * 0.72, 10, d * 0.72),
			Position = pos + Vector3.new(0, h + 5, 0),
			Color = Color3.fromRGB(36, 46, 64),
			Material = Enum.Material.Metal,
			Parent = avm,
		})
		-- Massive glowing white "A / AVERON" skyline billboard on BOTH South (+Z) and West (-X) faces!
		for _, faceSpec in ipairs({
			{ size = Vector3.new(32, 28, 0.8), off = Vector3.new(0, h - 22, d / 2 + 0.6), face = Enum.NormalId.Front },
			{ size = Vector3.new(0.8, 26, 22), off = Vector3.new(-w / 2 - 0.6, h - 22, 0), face = Enum.NormalId.Left },
		}) do
			local board = part({
				Name = "AveronLogoBillboard",
				Size = faceSpec.size,
				Position = pos + faceSpec.off,
				Color = Color3.fromRGB(14, 22, 36),
				Material = Enum.Material.Metal,
				CanCollide = false,
				Parent = avm,
			})
			local sgui = Instance.new("SurfaceGui")
			sgui.Face = faceSpec.face
			sgui.LightInfluence = 0.04
			sgui.Brightness = 2.0
			sgui.Parent = board
			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.fromScale(1, 1)
			lbl.BackgroundTransparency = 1
			lbl.Font = Enum.Font.GothamBlack
			lbl.TextScaled = true
			lbl.TextColor3 = Color3.fromRGB(252, 254, 255)
			lbl.Text = "A\nAVERON"
			lbl.Parent = sgui
		end
		part({
			Name = "AveronBeacon",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(2.0, 2.0, 2.0),
			Position = pos + Vector3.new(0, h + 12, 0),
			Color = Color3.fromRGB(255, 42, 42),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = avm,
		})
	end

	-- HERO LANDMARK #2: BUSINESS CENTRE PILLARED COLONNADE (directly behind the fountain in HERO!)
	do
		local bc = Instance.new("Model")
		bc.Name = "BusinessCentreColonnade"
		bc.Parent = folder
		local pos = Vector3.new(4, 0, -23.5)
		local w, d, h = 34, 10, 22

		-- Recessed warm-lit glazed lobby core + framed double-door entrance + visible interior reception desk
		part({
			Name = "ColonnadeGlassCore",
			Size = Vector3.new(w - 2.5, h - 3, d - 2.4),
			Position = pos + Vector3.new(0, (h - 3) / 2, -0.7),
			Color = Color3.fromRGB(255, 224, 172),
			Material = Enum.Material.Glass,
			Transparency = 0.26,
			Reflectance = 0.45,
			Parent = bc,
		})
		local warmGlow = part({
			Name = "ColonnadeInteriorGlow",
			Size = Vector3.new(w - 4.5, h - 6, d - 4.6),
			Position = pos + Vector3.new(0, (h - 6) / 2 + 1.2, -1.0),
			Color = Color3.fromRGB(255, 212, 142),
			Material = Enum.Material.Neon,
			Transparency = 0.38,
			CanCollide = false,
			Parent = bc,
		})
		CollectionService:AddTag(warmGlow, DistrictAtmosphereBuilder.TAG_WINDOW_GLOW)
		-- Framed grand glass entrance doors with brushed-gold handles
		part({
			Name = "BusinessCentreDoorFrame",
			Size = Vector3.new(7.4, 9.2, 0.6),
			Position = pos + Vector3.new(0, 4.6, d / 2 - 2.0),
			Color = Color3.fromRGB(36, 44, 56),
			Material = Enum.Material.Metal,
			CanCollide = false,
			Parent = bc,
		})
		for _, hx in ipairs({ -0.6, 0.6 }) do
			part({
				Name = "DoorGoldHandle",
				Size = Vector3.new(0.18, 2.2, 0.35),
				Position = pos + Vector3.new(hx, 4.2, d / 2 - 1.6),
				Color = Color3.fromRGB(228, 182, 72),
				Material = Enum.Material.Metal,
				CanCollide = false,
				Parent = bc,
			})
		end
		-- 7 fluted-look classical-modern marble colonnade columns with plinth bases, capitals & warm soffit downlights
		for xP = -15, 15, 5 do
			part({
				Name = "ColonnadePlinth",
				Size = Vector3.new(2.1, 1.4, 2.1),
				Position = pos + Vector3.new(xP, 0.7, d / 2 - 0.6),
				Color = Color3.fromRGB(198, 192, 182),
				Material = Enum.Material.Concrete,
				Parent = bc,
			})
			part({
				Name = "ColonnadePillar",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(h - 4.6, 1.45, 1.45),
				CFrame = CFrame.new(pos + Vector3.new(xP, (h - 2.0) / 2, d / 2 - 0.6)) * CFrame.Angles(0, 0, math.rad(90)),
				Color = Color3.fromRGB(224, 218, 208),
				Material = Enum.Material.Marble,
				Parent = bc,
			})
			part({
				Name = "ColonnadeCapital",
				Size = Vector3.new(2.1, 0.9, 2.1),
				Position = pos + Vector3.new(xP, h - 3.0, d / 2 - 0.6),
				Color = Color3.fromRGB(210, 204, 194),
				Material = Enum.Material.Marble,
				CanCollide = false,
				Parent = bc,
			})
			local downlight = part({
				Name = "ColonnadeSoffitLight",
				Size = Vector3.new(1.2, 0.16, 1.2),
				Position = pos + Vector3.new(xP, h - 3.05, d / 2 - 1.8),
				Color = Color3.fromRGB(255, 220, 158),
				Material = Enum.Material.Neon,
				CanCollide = false,
				Parent = bc,
			})
			CollectionService:AddTag(downlight, DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT)
		end
		-- Architectural stone cornice, rooftop louver fins & fascia signboard
		part({
			Name = "ColonnadeCornice",
			Size = Vector3.new(w + 1.8, 3.6, d + 1.6),
			Position = pos + Vector3.new(0, h - 1.2, 0),
			Color = Color3.fromRGB(198, 192, 182),
			Material = Enum.Material.Concrete,
			Parent = bc,
		})
		for xFin = -14, 14, 4 do
			part({
				Name = "ColonnadeRoofFin",
				Size = Vector3.new(0.45, 2.2, d + 0.6),
				Position = pos + Vector3.new(xFin, h + 1.6, 0),
				Color = Color3.fromRGB(168, 164, 158),
				Material = Enum.Material.Metal,
				CanCollide = false,
				Parent = bc,
			})
		end
		local sign = part({
			Name = "BusinessCentreSign",
			Size = Vector3.new(26, 3.4, 0.5),
			Position = pos + Vector3.new(0, h - 1.1, d / 2 + 0.95),
			Color = Color3.fromRGB(22, 28, 40),
			Material = Enum.Material.Metal,
			CanCollide = false,
			Parent = bc,
		})
		local sgui = Instance.new("SurfaceGui")
		sgui.Face = Enum.NormalId.Front
		sgui.LightInfluence = 0.06
		sgui.Brightness = 1.9
		sgui.Parent = sign
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamBlack
		lbl.TextScaled = true
		lbl.TextColor3 = Color3.fromRGB(252, 254, 255)
		lbl.Text = "BUSINESS CENTRE"
		lbl.Parent = sgui
	end

	-- HERO LANDMARK #3: SHOPPING DISTRICT PURPLE/BLUE/PINK NEON ARCADE + 3 LUXURY BOUTIQUES (right midground of HERO!)
	do
		local sd = Instance.new("Model")
		sd.Name = "ShoppingDistrictArcade"
		sd.Parent = folder
		local pos = Vector3.new(34, 0, 12)
		local w, d, h = 11, 26, 22

		part({
			Name = "ShoppingArcadeCore",
			Size = Vector3.new(w, h, d),
			Position = pos + Vector3.new(0, h / 2, 0),
			Color = Color3.fromRGB(24, 30, 46),
			Material = Enum.Material.Concrete,
			Parent = sd,
		})
		-- 3 Distinct Ground-Floor Luxury Boutique Storefronts facing West toward the plaza & cafe
		local boutiques = {
			{ zOff = -8.0, name = "LUMIÈRE ATELIER", awning = Color3.fromRGB(128, 56, 178) },
			{ zOff = 0.0, name = "AURA TECH LAB", awning = Color3.fromRGB(36, 128, 188) },
			{ zOff = 8.0, name = "APEX ESPRESSO", awning = Color3.fromRGB(178, 72, 118) },
		}
		for _, bq in ipairs(boutiques) do
			-- Warm glowing retail vitrine glass
			part({
				Name = "BoutiqueVitrine",
				Size = Vector3.new(0.45, 8.2, 6.6),
				Position = pos + Vector3.new(-w / 2 - 0.1, 4.6, bq.zOff),
				Color = Color3.fromRGB(255, 228, 180),
				Material = Enum.Material.Neon,
				Transparency = 0.24,
				CanCollide = false,
				Parent = sd,
			})
			-- Angled boutique fabric awning
			part({
				Name = "BoutiqueAwning",
				Size = Vector3.new(2.8, 0.45, 7.0),
				CFrame = CFrame.new(pos + Vector3.new(-w / 2 - 1.3, 9.2, bq.zOff)) * CFrame.Angles(0, 0, math.rad(16)),
				Color = bq.awning,
				Material = Enum.Material.Fabric,
				CanCollide = false,
				Parent = sd,
			})
			-- Illuminated boutique name header
			local bSign = part({
				Name = "BoutiqueSign",
				Size = Vector3.new(0.3, 1.3, 6.4),
				Position = pos + Vector3.new(-w / 2 - 0.35, 10.2, bq.zOff),
				Color = Color3.fromRGB(18, 22, 36),
				Material = Enum.Material.Metal,
				CanCollide = false,
				Parent = sd,
			})
			local bgui = Instance.new("SurfaceGui")
			bgui.Face = Enum.NormalId.Left
			bgui.LightInfluence = 0.1
			bgui.Brightness = 1.6
			bgui.Parent = bSign
			local blbl = Instance.new("TextLabel")
			blbl.Size = UDim2.fromScale(1, 1)
			blbl.BackgroundTransparency = 1
			blbl.Font = Enum.Font.GothamBold
			blbl.TextScaled = true
			blbl.TextColor3 = Color3.fromRGB(248, 250, 252)
			blbl.Text = bq.name
			blbl.Parent = bgui
		end
		-- Purple, electric-blue & pink neon architectural framing strips (horizontal + vertical side channels!)
		local neonStrips = {
			{ y = h - 0.5, col = Color3.fromRGB(168, 85, 247) },
			{ y = 11.4, col = Color3.fromRGB(56, 189, 248) },
			{ y = 10.9, col = Color3.fromRGB(236, 72, 153) },
		}
		for i, ns in ipairs(neonStrips) do
			local strip = part({
				Name = "ShoppingNeonBand_" .. tostring(i),
				Size = Vector3.new(0.5, 0.48, d + 0.6),
				Position = pos + Vector3.new(-w / 2 - 0.35, ns.y, 0),
				Color = ns.col,
				Material = Enum.Material.Neon,
				CanCollide = false,
				Parent = sd,
			})
			CollectionService:AddTag(strip, DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT)
		end
		for _, zEdge in ipairs({ -d / 2, d / 2 }) do
			local vStrip = part({
				Name = "ShoppingVerticalNeon",
				Size = Vector3.new(0.45, h - 11.5, 0.45),
				Position = pos + Vector3.new(-w / 2 - 0.35, 16.5, zEdge),
				Color = Color3.fromRGB(139, 92, 246),
				Material = Enum.Material.Neon,
				CanCollide = false,
				Parent = sd,
			})
			CollectionService:AddTag(vStrip, DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT)
		end
		-- Glowing "SHOPPING DISTRICT" marquee sign facing West (-X) toward HERO camera
		local marquee = part({
			Name = "ShoppingDistrictSign",
			Size = Vector3.new(0.55, 7.2, 20),
			Position = pos + Vector3.new(-w / 2 - 0.45, 16.4, 0),
			Color = Color3.fromRGB(22, 16, 44),
			Material = Enum.Material.Metal,
			CanCollide = false,
			Parent = sd,
		})
		local sgui = Instance.new("SurfaceGui")
		sgui.Face = Enum.NormalId.Left
		sgui.LightInfluence = 0.04
		sgui.Brightness = 2.0
		sgui.Parent = marquee
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamBlack
		lbl.TextScaled = true
		lbl.TextColor3 = Color3.fromRGB(222, 174, 255)
		lbl.Text = "SHOPPING\nDISTRICT"
		lbl.Parent = sgui
	end

	-- 360-DEGREE METROPOLITAN CITY SKYLINE & SURROUNDING CITY BLOCKS (solid, multi-style, glowing arcade-crisp windows!)
	local cityBlocks = {
		-- North Downtown Skyline Wall (behind plaza & ASX)
		{ x = -225, z = -215, w = 30, d = 26, h = 138, tone = "cobalt", accent = "cyan" },
		{ x = -165, z = -225, w = 28, d = 26, h = 165, tone = "silver", accent = "cyan" },
		{ x = -112, z = -238, w = 32, d = 28, h = 205, tone = "cobalt", accent = "gold" },
		{ x = -58, z = -230, w = 30, d = 26, h = 182, tone = "charcoal", accent = "cyan" },
		{ x = -4, z = -242, w = 36, d = 30, h = 228, tone = "cobalt", accent = "cyan" },
		{ x = 52, z = -232, w = 30, d = 26, h = 188, tone = "emerald", accent = "gold" },
		{ x = 108, z = -240, w = 34, d = 28, h = 172, tone = "silver", accent = "cyan" },
		{ x = 162, z = -226, w = 28, d = 26, h = 154, tone = "cobalt", accent = "pink" },
		{ x = 218, z = -218, w = 30, d = 26, h = 136, tone = "charcoal", accent = "cyan" },
		-- West Commercial & Financial District Blocks (visible down West Starter Blvd!)
		{ x = -215, z = -118, w = 34, d = 32, h = 118, tone = "silver", accent = "cyan" },
		{ x = -218, z = -56, w = 32, d = 28, h = 92, tone = "limestone", accent = "gold" },
		{ x = -222, z = 54, w = 32, d = 30, h = 104, tone = "cobalt", accent = "cyan" },
		{ x = -216, z = 118, w = 34, d = 30, h = 128, tone = "charcoal", accent = "pink" },
		{ x = -275, z = -34, w = 36, d = 34, h = 158, tone = "cobalt", accent = "cyan" },
		{ x = -275, z = 38, w = 34, d = 32, h = 142, tone = "emerald", accent = "gold" },
		-- East Shopping & Waterfront High-Rises (visible down East Starter Blvd!)
		{ x = 212, z = -115, w = 34, d = 30, h = 124, tone = "cobalt", accent = "pink" },
		{ x = 216, z = -54, w = 32, d = 28, h = 88, tone = "limestone", accent = "gold" },
		{ x = 218, z = 54, w = 34, d = 30, h = 98, tone = "silver", accent = "cyan" },
		{ x = 214, z = 116, w = 34, d = 30, h = 132, tone = "emerald", accent = "cyan" },
		{ x = 276, z = -36, w = 36, d = 34, h = 164, tone = "cobalt", accent = "cyan" },
		{ x = 276, z = 36, w = 34, d = 32, h = 146, tone = "charcoal", accent = "gold" },
		-- South Residential & Midtown Skyline Ring (behind Oakview & Central Bank)
		{ x = -182, z = 224, w = 32, d = 28, h = 112, tone = "limestone", accent = "gold" },
		{ x = -118, z = 232, w = 34, d = 28, h = 144, tone = "cobalt", accent = "cyan" },
		{ x = -52, z = 236, w = 32, d = 28, h = 126, tone = "silver", accent = "cyan" },
		{ x = 18, z = 236, w = 34, d = 28, h = 152, tone = "charcoal", accent = "gold" },
		{ x = 86, z = 232, w = 32, d = 28, h = 134, tone = "emerald", accent = "cyan" },
		{ x = 152, z = 226, w = 34, d = 28, h = 118, tone = "cobalt", accent = "pink" },
	}
	local toneColors = {
		cobalt = Color3.fromRGB(36, 62, 98),
		silver = Color3.fromRGB(132, 148, 168),
		charcoal = Color3.fromRGB(34, 40, 52),
		emerald = Color3.fromRGB(34, 78, 82),
		limestone = Color3.fromRGB(186, 174, 156),
	}
	local accentColors = {
		cyan = Color3.fromRGB(56, 198, 255),
		gold = Color3.fromRGB(255, 206, 86),
		pink = Color3.fromRGB(244, 114, 182),
	}

	local function addSkyscraperWindows(targetPart: Part, seed: number, cols: number, rows: number, litRatio: number)
		for faceIdx, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right }) do
			local sg = Instance.new("SurfaceGui")
			sg.Name = "WindowGrid_" .. tostring(faceIdx)
			sg.Face = face
			sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			sg.PixelsPerStud = 4
			sg.LightInfluence = 0.25
			sg.Brightness = 1.35
			sg.Parent = targetPart

			local bg = Instance.new("Frame")
			bg.Size = UDim2.fromScale(1, 1)
			bg.BackgroundTransparency = 1
			bg.Parent = sg

			local padX = 0.06
			local padY = 0.04
			local cellW = (1 - padX * 2) / cols
			local cellH = (1 - padY * 2) / rows

			for r = 0, rows - 1 do
				for c = 0, cols - 1 do
					-- Deterministic realistic office occupancy hash (clusters of lit/unlit floors)
					local h = ((seed * 73 + faceIdx * 31 + r * 19 + c * 47 + (r % 3) * 13) % 100) / 100
					local isLit = h < litRatio
					local pane = Instance.new("Frame")
					pane.BorderSizePixel = 0
					pane.Size = UDim2.fromScale(cellW * 0.72, cellH * 0.56)
					pane.Position = UDim2.fromScale(padX + c * cellW + cellW * 0.14, padY + r * cellH + cellH * 0.22)
					if isLit then
						-- Natural mix of warm interior office light and cool crisp daylight fluorescent
						if ((seed + r * 5 + c * 3) % 3) == 0 then
							pane.BackgroundColor3 = Color3.fromRGB(196, 228, 255)
						else
							pane.BackgroundColor3 = Color3.fromRGB(255, 224, 156)
						end
						pane.BackgroundTransparency = 0.12
					else
						pane.BackgroundColor3 = Color3.fromRGB(16, 24, 38)
						pane.BackgroundTransparency = 0.32
					end
					pane.Parent = bg
				end
			end
		end
	end

	for i, ft in ipairs(cityBlocks) do
		local bodyCol = toneColors[ft.tone] or toneColors.cobalt
		local accCol = accentColors[ft.accent] or accentColors.cyan
		local isGlass = (ft.tone ~= "limestone")

		-- 1. Solid main skyscraper shaft with real 4-sided multi-floor architectural window grid!
		local mainH = ft.h * 0.84
		local shaft = part({
			Name = "CitySkylineTower_" .. tostring(i),
			Size = Vector3.new(ft.w, mainH, ft.d),
			Position = Vector3.new(ft.x, mainH / 2, ft.z),
			Color = bodyCol,
			Material = if isGlass then Enum.Material.Glass else Enum.Material.Concrete,
			Reflectance = if isGlass then 0.36 else 0.04,
			CanCollide = true,
			Parent = folder,
		})
		local cols = math.clamp(math.floor(ft.w / 5.5), 4, 7)
		local rows = math.clamp(math.floor(mainH / 9.5), 8, 18)
		addSkyscraperWindows(shaft, i, cols, rows, 0.46)

		-- 2. Architectural stone/concrete ground-floor podium + warm-lit glass lobby entrance
		part({
			Name = "CityTowerPodium_" .. tostring(i),
			Size = Vector3.new(ft.w + 3.2, 13, ft.d + 3.2),
			Position = Vector3.new(ft.x, 6.5, ft.z),
			Color = Color3.fromRGB(54, 60, 72),
			Material = Enum.Material.Concrete,
			CanCollide = true,
			Parent = folder,
		})
		part({
			Name = "CityTowerLobbyGlass_" .. tostring(i),
			Size = Vector3.new(ft.w + 3.5, 6.2, ft.d + 3.5),
			Position = Vector3.new(ft.x, 4.2, ft.z),
			Color = Color3.fromRGB(255, 224, 168),
			Material = Enum.Material.Glass,
			Transparency = 0.35,
			Reflectance = 0.25,
			CanCollide = false,
			Parent = folder,
		})
		-- Architectural cornice ledge separating podium from tower shaft
		part({
			Name = "CityTowerCornice_" .. tostring(i),
			Size = Vector3.new(ft.w + 4.4, 1.4, ft.d + 4.4),
			Position = Vector3.new(ft.x, 13.4, ft.z),
			Color = Color3.fromRGB(162, 168, 178),
			Material = Enum.Material.Concrete,
			CanCollide = false,
			Parent = folder,
		})

		-- 3. Stepped upper architectural setback tier + rooftop mechanical penthouse
		local upperH = ft.h - mainH
		local upperW = ft.w * 0.74
		local upperD = ft.d * 0.74
		local upperShaft = part({
			Name = "CityTowerUpperTier_" .. tostring(i),
			Size = Vector3.new(upperW, upperH, upperD),
			Position = Vector3.new(ft.x, mainH + upperH / 2, ft.z),
			Color = bodyCol:Lerp(Color3.fromRGB(22, 30, 44), 0.18),
			Material = if isGlass then Enum.Material.Glass else Enum.Material.Concrete,
			Reflectance = if isGlass then 0.42 else 0.05,
			CanCollide = true,
			Parent = folder,
		})
		addSkyscraperWindows(upperShaft, i + 100, math.max(3, cols - 2), math.max(2, math.floor(upperH / 9)), 0.52)

		-- Subtle thin parapet accent (NOT a thick glowing Tron block!) + rooftop HVAC mechanical box
		part({
			Name = "CityTowerParapet_" .. tostring(i),
			Size = Vector3.new(upperW + 0.8, 0.75, upperD + 0.8),
			Position = Vector3.new(ft.x, ft.h + 0.35, ft.z),
			Color = Color3.fromRGB(42, 48, 60),
			Material = Enum.Material.Metal,
			CanCollide = false,
			Parent = folder,
		})
		part({
			Name = "CityTowerHVAC_" .. tostring(i),
			Size = Vector3.new(upperW * 0.45, 4.2, upperD * 0.45),
			Position = Vector3.new(ft.x + upperW * 0.12, ft.h + 2.4, ft.z - upperD * 0.10),
			Color = Color3.fromRGB(72, 78, 88),
			Material = Enum.Material.Metal,
			CanCollide = false,
			Parent = folder,
		})
		-- Thin subtle architectural roofline trim only on tall signature towers
		if ft.h >= 150 then
			part({
				Name = "CityTowerCrownTrim_" .. tostring(i),
				Size = Vector3.new(upperW + 0.3, 0.38, upperD + 0.3),
				Position = Vector3.new(ft.x, ft.h - 0.4, ft.z),
				Color = accCol,
				Material = Enum.Material.Neon,
				Transparency = 0.25,
				CanCollide = false,
				Parent = folder,
			})
			part({
				Name = "CityTowerSpire_" .. tostring(i),
				Size = Vector3.new(1.4, 22, 1.4),
				Position = Vector3.new(ft.x, ft.h + 11, ft.z),
				Color = Color3.fromRGB(186, 196, 210),
				Material = Enum.Material.Metal,
				CanCollide = false,
				Parent = folder,
			})
			part({
				Name = "CityTowerBeacon_" .. tostring(i),
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(1.8, 1.8, 1.8),
				Position = Vector3.new(ft.x, ft.h + 22.4, ft.z),
				Color = Color3.fromRGB(255, 42, 42),
				Material = Enum.Material.Neon,
				CanCollide = false,
				Parent = folder,
			})
		end
	end
end

return DistrictArchitectureBuilder
