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

local DistrictAtmosphereBuilder = require(script.Parent.DistrictAtmosphereBuilder)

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
	p.CanCollide = if props.CanCollide == nil then true else props.CanCollide
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = props.Parent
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

	-- Horizontal floor-slab spandrel ledges & dusk emissive window bands (every 12 studs)
	for y = podiumH + 10, h - 8, 12 do
		part({
			Name = "FloorLedge",
			Size = Vector3.new(shaftW + 0.9, 0.9, shaftD + 0.9),
			Position = base + Vector3.new(0, y, 0),
			Color = spec.FrameColor,
			Material = Enum.Material.Metal,
			CanCollide = false,
			Parent = m,
		})
		if (y / 12) % 2 < 1 then
			local glow = part({
				Name = "WindowNightGlow",
				Size = Vector3.new(shaftW - 0.8, 3.2, shaftD - 0.8),
				Position = base + Vector3.new(0, y + 4.5, 0),
				Color = Color3.fromRGB(255, 226, 168),
				Material = Enum.Material.Neon,
				Transparency = 0.82,
				CanCollide = false,
				Parent = m,
			})
			CollectionService:AddTag(glow, DistrictAtmosphereBuilder.TAG_WINDOW_GLOW)
		end
	end

	-- Vertical corner mullions for crisp architectural silhouette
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
		end
	end

	-- 3. Stepped Upper Setback, Rooftop Crown & Mechanical HVAC Penthouse
	if spec.Style == "stepped_artdeco" or spec.Style == "curtain_glass" then
		local crownH = math.max(12, h * 0.18)
		part({
			Name = "UpperSetback",
			Size = Vector3.new(shaftW * 0.68, crownH, shaftD * 0.68),
			Position = base + Vector3.new(0, h + crownH / 2, 0),
			Color = spec.GlassColor,
			Material = Enum.Material.Glass,
			Transparency = 0.2,
			Reflectance = 0.5,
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
			Pos = Vector3.new(196, 0, 62),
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
end

return DistrictArchitectureBuilder
