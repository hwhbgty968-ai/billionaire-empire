--!strict
--[[
	WorldService.luau
	Constructs AVERON's realistic coastal bay metropolis while preserving 100%
	of existing PlotService coordinates, housing spawn points, and district anchors:
	- Golden-hour coastal Lighting, Atmosphere, SunRays, Bloom, ColorCorrection & Clouds
	- Non-flat Roblox Terrain: Coastal Bay Water, Rolling Hills, Mountain Backdrop & Retaining Walls
	- Multi-level Roads: Tree-lined Boulevards, Crosswalks, Sloped Hillside Ramp (<= 9 deg),
	  Elevated Waterfront Flyover Viaduct & AVERON Bay Suspension Bridge
	- Signature Coastal Skyline: 16+ multi-storey glazed skyscrapers, twin flagship towers,
	  helipad ASX Financial Tower, realistic residential & civic towers
	- Furnished modern Oakview Starter Apartment interior with InteractionService prompts
	- Proportioned AVERON Social NPC avatars
]]

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local DistrictCatalog = require(ReplicatedStorage.Shared.Config.DistrictCatalog)
local CityArchitectureBuilder = require(script.Parent.Parent.Builders.CityArchitectureBuilder)
local ApartmentInteriorBuilder = require(script.Parent.Parent.Builders.ApartmentInteriorBuilder)
local CommercialDistrictBuilder = require(script.Parent.Parent.Builders.CommercialDistrictBuilder)

export type PlotSlot = {
	Index: number,
	Origin: Vector3,
	FacingZSign: number,
	SpawnPoint: Vector3,
	Folder: Folder,
	BusinessesFolder: Folder,
	StructuresFolder: Folder,
	StaffFolder: Folder,
	CustomersFolder: Folder,
	SignLabel: TextLabel,
	BorderParts: { BasePart },
}

local WorldService = {}
local _plots: { PlotSlot } = {}

local function createPart(props: {
	Name: string,
	Size: Vector3,
	Position: Vector3?,
	CFrame: CFrame?,
	Color: Color3,
	Material: Enum.Material?,
	Anchored: boolean?,
	CanCollide: boolean?,
	Transparency: number?,
	Reflectance: number?,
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
	p.Material = props.Material or Enum.Material.SmoothPlastic
	p.Anchored = if props.Anchored ~= nil then props.Anchored else true
	p.CanCollide = if props.CanCollide ~= nil then props.CanCollide else true
	p.Transparency = props.Transparency or 0
	p.Reflectance = props.Reflectance or 0
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = props.Parent
	return p
end

local function setupCinematicLighting()
	Lighting.ClockTime = 16.75 -- Warm golden-hour coastal sunlight
	Lighting.Brightness = 2.6
	Lighting.GeographicLatitude = 37.5
	Lighting.GlobalShadows = true
	Lighting.Ambient = Color3.fromRGB(58, 66, 82)
	Lighting.OutdoorAmbient = Color3.fromRGB(110, 118, 134)
	Lighting.ColorShift_Top = Color3.fromRGB(255, 224, 186)
	Lighting.ExposureCompensation = 0.15

	-- Coastal Bay Atmosphere (soft golden haze & aerial depth)
	local atm = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atm.Density = 0.28
	atm.Offset = 0.18
	atm.Color = Color3.fromRGB(214, 198, 186)
	atm.Decay = Color3.fromRGB(132, 118, 112)
	atm.Glare = 0.35
	atm.Haze = 1.8
	atm.Parent = Lighting

	-- Volumetric clouds in Terrain
	local terrain = Workspace.Terrain
	local clouds = terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	clouds.Cover = 0.42
	clouds.Density = 0.55
	clouds.Color = Color3.fromRGB(255, 238, 222)
	clouds.Parent = terrain

	-- Subtle SunRays, Bloom & ColorCorrection
	local rays = Lighting:FindFirstChildOfClass("SunRaysEffect") or Instance.new("SunRaysEffect")
	rays.Intensity = 0.14
	rays.Spread = 0.72
	rays.Parent = Lighting

	local bloom = Lighting:FindFirstChildOfClass("BloomEffect") or Instance.new("BloomEffect")
	bloom.Intensity = 0.32
	bloom.Size = 22
	bloom.Threshold = 1.4
	bloom.Parent = Lighting

	local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect") or Instance.new("ColorCorrectionEffect")
	cc.Brightness = 0.03
	cc.Contrast = 0.10
	cc.Saturation = 0.14
	cc.TintColor = Color3.fromRGB(255, 248, 240)
	cc.Parent = Lighting
end

local function sculptCoastalTerrain()
	local terrain = Workspace.Terrain
	terrain:Clear()

	-- 1. Sweeping AVERON Coastal Bay Water (North & Northwest harbor)
	terrain:FillBlock(CFrame.new(0, -14, -360), Vector3.new(1500, 22, 340), Enum.Material.Water)
	terrain:FillBlock(CFrame.new(-480, -14, -120), Vector3.new(420, 22, 680), Enum.Material.Water)

	-- 2. Sandy shoreline shelf & lush green city parkland base
	terrain:FillBlock(CFrame.new(0, -26, -210), Vector3.new(1200, 20, 60), Enum.Material.Sand)

	-- 3. Terraced Green Residential Hills (South behind Oakview / Midtown Lofts, Z = 230..390)
	local southHills = {
		{ Vector3.new(-220, 14, 295), 74, Enum.Material.Grass },
		{ Vector3.new(-90, 22, 315), 86, Enum.Material.LeafyGrass },
		{ Vector3.new(55, 26, 325), 92, Enum.Material.Grass },
		{ Vector3.new(195, 18, 305), 80, Enum.Material.LeafyGrass },
		{ Vector3.new(330, 30, 260), 96, Enum.Material.Grass },
	}
	for _, h in ipairs(southHills) do
		terrain:FillBall(h[1], h[2], h[3])
	end

	-- 4. Dramatic Coastal Mountain Silhouettes across the Bay (North horizon, Z = -560..-680)
	local farMountains = {
		{ Vector3.new(-420, 58, -580), 145, Enum.Material.Rock },
		{ Vector3.new(-190, 76, -610), 165, Enum.Material.Grass },
		{ Vector3.new(60, 88, -625), 185, Enum.Material.Rock },
		{ Vector3.new(310, 72, -595), 160, Enum.Material.Grass },
		{ Vector3.new(520, 64, -560), 150, Enum.Material.Rock },
	}
	for _, mt in ipairs(farMountains) do
		terrain:FillBall(mt[1], mt[2], mt[3])
	end
end

local function buildPlot(worldFolder: Folder, index: number, origin: Vector3, facingZSign: number): PlotSlot
	local sizeX = GameConfig.Plots.SizeX
	local sizeZ = GameConfig.Plots.SizeZ

	local plotFolder = Instance.new("Folder")
	plotFolder.Name = "Plot_" .. tostring(index)
	plotFolder.Parent = worldFolder

	local businessesFolder = Instance.new("Folder")
	businessesFolder.Name = "Businesses"
	businessesFolder.Parent = plotFolder

	local structuresFolder = Instance.new("Folder")
	structuresFolder.Name = "Structures"
	structuresFolder.Parent = plotFolder

	local staffFolder = Instance.new("Folder")
	staffFolder.Name = "Staff"
	staffFolder.Parent = plotFolder

	local customersFolder = Instance.new("Folder")
	customersFolder.Name = "Customers"
	customersFolder.Parent = plotFolder

	-- Clean architectural concrete development pad (replaces stark white/neon slab)
	createPart({
		Name = "PlotFloor",
		Size = Vector3.new(sizeX, 1, sizeZ),
		Position = origin + Vector3.new(0, -0.5, 0),
		Color = Color3.fromRGB(204, 208, 214),
		Material = Enum.Material.Concrete,
		Parent = plotFolder,
	})

	-- Tasteful architectural kerb trim (subtle brass/slate, turns emerald when claimed)
	local borderParts: { BasePart } = {}
	local borderColor = Color3.fromRGB(168, 176, 188)
	local edges = {
		{ Vector3.new(sizeX + 1.2, 0.45, 0.8), Vector3.new(0, 0.12, sizeZ / 2 + 0.4) },
		{ Vector3.new(sizeX + 1.2, 0.45, 0.8), Vector3.new(0, 0.12, -sizeZ / 2 - 0.4) },
		{ Vector3.new(0.8, 0.45, sizeZ + 1.2), Vector3.new(sizeX / 2 + 0.4, 0.12, 0) },
		{ Vector3.new(0.8, 0.45, sizeZ + 1.2), Vector3.new(-sizeX / 2 - 0.4, 0.12, 0) },
	}
	for i, e in ipairs(edges) do
		local bp = createPart({
			Name = "PlotBorder_" .. tostring(i),
			Size = e[1],
			Position = origin + e[2],
			Color = borderColor,
			Material = Enum.Material.Concrete,
			Parent = plotFolder,
		})
		table.insert(borderParts, bp)
	end

	-- Compact, realistic architectural stone monument sign at front edge
	local signZ = facingZSign * (sizeZ / 2 + 1.4)
	local signBoard = createPart({
		Name = "PlotSignBoard",
		Size = Vector3.new(10, 3.6, 0.8),
		Position = origin + Vector3.new(-sizeX / 2 + 8, 2.0, signZ),
		Color = Color3.fromRGB(28, 36, 52),
		Material = Enum.Material.Slate,
		Parent = plotFolder,
	})

	local sgui = Instance.new("SurfaceGui")
	sgui.Face = if facingZSign > 0 then Enum.NormalId.Back else Enum.NormalId.Front
	sgui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sgui.PixelsPerStud = 30
	sgui.Parent = signBoard

	local signLabel = Instance.new("TextLabel")
	signLabel.Size = UDim2.fromScale(1, 1)
	signLabel.BackgroundTransparency = 1
	signLabel.Text = string.format("LOT #%d · COMMERCIAL", index)
	signLabel.TextColor3 = Color3.fromRGB(245, 198, 92)
	signLabel.Font = Enum.Font.GothamBold
	signLabel.TextScaled = true
	signLabel.Parent = sgui

	local spawnPoint = origin + Vector3.new(0, 3, facingZSign * (sizeZ / 2 - 6))

	return {
		Index = index,
		Origin = origin,
		FacingZSign = facingZSign,
		SpawnPoint = spawnPoint,
		Folder = plotFolder,
		BusinessesFolder = businessesFolder,
		StructuresFolder = structuresFolder,
		StaffFolder = staffFolder,
		CustomersFolder = customersFolder,
		SignLabel = signLabel,
		BorderParts = borderParts,
	}
end

local function buildDetailedCivicTower(
	parent: Instance,
	name: string,
	lobbySign: string,
	pos: Vector3,
	size: Vector3,
	glassColor: Color3,
	accent: Color3,
	upperStories: number
)
	local bFolder = Instance.new("Folder")
	bFolder.Name = name
	bFolder.Parent = parent

	-- Ground-floor walk-in podium shell (preserving open front entry for interiors!)
	createPart({ Name = "Floor", Size = Vector3.new(size.X, 1, size.Z), Position = pos + Vector3.new(0, 0, 0), Color = Color3.fromRGB(218, 214, 206), Material = Enum.Material.Marble, Parent = bFolder })
	createPart({ Name = "BackWall", Size = Vector3.new(size.X, size.Y, 1.2), Position = pos + Vector3.new(0, size.Y / 2 + 0.5, size.Z / 2 - 0.6), Color = Color3.fromRGB(224, 220, 212), Material = Enum.Material.Limestone, Parent = bFolder })
	createPart({ Name = "LeftWall", Size = Vector3.new(1.2, size.Y, size.Z), Position = pos + Vector3.new(-size.X / 2 + 0.6, size.Y / 2 + 0.5, 0), Color = Color3.fromRGB(224, 220, 212), Material = Enum.Material.Limestone, Parent = bFolder })
	createPart({ Name = "RightWall", Size = Vector3.new(1.2, size.Y, size.Z), Position = pos + Vector3.new(size.X / 2 - 0.6, size.Y / 2 + 0.5, 0), Color = Color3.fromRGB(224, 220, 212), Material = Enum.Material.Limestone, Parent = bFolder })
	createPart({ Name = "PodiumCeiling", Size = Vector3.new(size.X + 2.4, 1.4, size.Z + 2.4), Position = pos + Vector3.new(0, size.Y + 1.2, 0), Color = Color3.fromRGB(186, 190, 198), Material = Enum.Material.Concrete, Parent = bFolder })

	-- Upper glazed architectural tower stories above the walk-in ground floor
	if upperStories > 0 then
		local towerH = upperStories * 12
		local towerBaseY = pos.Y + size.Y + 1.9
		createPart({
			Name = "UpperGlassShaft",
			Size = Vector3.new(size.X - 2, towerH, size.Z - 2),
			Position = Vector3.new(pos.X, towerBaseY + towerH * 0.5, pos.Z),
			Color = glassColor,
			Material = Enum.Material.Glass,
			Reflectance = 0.38,
			Parent = bFolder,
		})
		for f = 1, upperStories do
			createPart({
				Name = "FloorBand_" .. tostring(f),
				Size = Vector3.new(size.X - 1.2, 1.1, size.Z - 1.2),
				Position = Vector3.new(pos.X, towerBaseY + f * 12, pos.Z),
				Color = Color3.fromRGB(205, 208, 214),
				Material = Enum.Material.Concrete,
				CanCollide = false,
				Parent = bFolder,
			})
		end
		createPart({
			Name = "RoofCrown",
			Size = Vector3.new(size.X, 1.6, size.Z),
			Position = Vector3.new(pos.X, towerBaseY + towerH + 0.8, pos.Z),
			Color = Color3.fromRGB(54, 62, 76),
			Material = Enum.Material.Metal,
			Parent = bFolder,
		})
	end

	-- Tasteful architectural canopy fascia sign above entrance (no giant floating black billboard!)
	local fascia = createPart({
		Name = "EntranceFascia",
		Size = Vector3.new(size.X * 0.72, 2.8, 0.7),
		Position = pos + Vector3.new(0, size.Y + 0.6, -size.Z / 2 - 0.9),
		Color = Color3.fromRGB(20, 28, 44),
		Material = Enum.Material.Metal,
		Parent = bFolder,
	})
	local sgui = Instance.new("SurfaceGui")
	sgui.Face = Enum.NormalId.Front
	sgui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sgui.PixelsPerStud = 28
	sgui.Parent = fascia

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Text = lobbySign
	lbl.TextColor3 = accent
	lbl.Font = Enum.Font.GothamBold
	lbl.TextScaled = true
	lbl.Parent = sgui
end

local function initHybridStudioMap(studioMap: Instance): { PlotSlot }
	-- Preserve user's custom Studio lighting if they set Attribute CustomLighting = true
	if studioMap:GetAttribute("CustomLighting") ~= true then
		setupCinematicLighting()
	end

	local worldFolder = Instance.new("Folder")
	worldFolder.Name = "BillionaireWorld"
	worldFolder.Parent = Workspace

	-- Wire any tagged interactables inside AveronStudioMap (Door, Furniture, Computer, Storage)
	local InteractionService = require(script.Parent.InteractionService)
	for _, desc in ipairs(studioMap:GetDescendants()) do
		if desc:IsA("BasePart") then
			local kind = desc:GetAttribute("AveronKind")
			local label = tostring(desc:GetAttribute("AveronLabel") or desc.Name)
			if kind == "Door" then
				InteractionService.AttachDoor(desc, label)
			elseif kind == "Furniture" then
				InteractionService.AttachSeatFurniture(desc, label, 25)
			elseif kind == "Computer" then
				InteractionService.AttachComputer(desc, label)
			elseif kind == "Storage" then
				InteractionService.AttachStorage(desc, label)
			end
		end
	end

	-- Bind up to 6 plots from AveronStudioMap.Plots.Plot_1..Plot_6 (or invisible anchors so all services work)
	local customPlotsFolder = studioMap:FindFirstChild("Plots")
	for idx = 1, GameConfig.Plots.Count do
		local customPad = if customPlotsFolder then customPlotsFolder:FindFirstChild("Plot_" .. tostring(idx)) else nil
		local origin = if customPad and customPad:IsA("BasePart")
			then customPad.Position
			else Vector3.new((idx - 3.5) * 110, 0, 70)

		local plotFolder = Instance.new("Folder")
		plotFolder.Name = "Plot_" .. tostring(idx)
		plotFolder.Parent = worldFolder
		local businessesFolder = Instance.new("Folder")
		businessesFolder.Name = "Businesses"
		businessesFolder.Parent = plotFolder
		local structuresFolder = Instance.new("Folder")
		structuresFolder.Name = "Structures"
		structuresFolder.Parent = plotFolder
		local staffFolder = Instance.new("Folder")
		staffFolder.Name = "Staff"
		staffFolder.Parent = plotFolder
		local customersFolder = Instance.new("Folder")
		customersFolder.Name = "Customers"
		customersFolder.Parent = plotFolder

		local dummyLabel = Instance.new("TextLabel")
		dummyLabel.Name = "HiddenSignLabel"
		dummyLabel.Text = "LOT #" .. tostring(idx)

		table.insert(_plots, {
			Index = idx,
			Origin = origin,
			FacingZSign = -1,
			SpawnPoint = origin + Vector3.new(0, 3, 0),
			Folder = plotFolder,
			BusinessesFolder = businessesFolder,
			StructuresFolder = structuresFolder,
			StaffFolder = staffFolder,
			CustomersFolder = customersFolder,
			SignLabel = dummyLabel,
			BorderParts = {},
		})
	end

	print("[WorldService] Hybrid Studio Map Mode ACTIVE (using Workspace.AveronStudioMap — procedural placeholder city skipped).")
	return _plots
end

function WorldService.Init(): { PlotSlot }
	if #_plots > 0 then
		return _plots
	end

	-- Hybrid Studio Map Mode: if Workspace.AveronStudioMap exists, preserve user's realistic PBR Studio map!
	local studioMap = Workspace:FindFirstChild("AveronStudioMap")
	if studioMap then
		return initHybridStudioMap(studioMap)
	end

	local existingBaseplate = Workspace:FindFirstChild("Baseplate")
	if existingBaseplate then
		existingBaseplate:Destroy()
	end

	setupCinematicLighting()
	sculptCoastalTerrain()

	local worldFolder = Instance.new("Folder")
	worldFolder.Name = "BillionaireWorld"
	worldFolder.Parent = Workspace

	-- Lush sunlit green parkland ground plate (smoothly transitions to coastal bay & hills)
	createPart({
		Name = "DistrictGround",
		Size = Vector3.new(760, 4, 460),
		Position = Vector3.new(0, -2.55, 20),
		Color = Color3.fromRGB(64, 108, 62),
		Material = Enum.Material.Grass,
		Parent = worldFolder,
	})

	-- Waterfront Stone Seawall & Promenade along North Bay edge (Z = -195)
	createPart({
		Name = "WaterfrontPromenade",
		Size = Vector3.new(760, 1.4, 24),
		Position = Vector3.new(0, -0.1, -198),
		Color = Color3.fromRGB(206, 202, 194),
		Material = Enum.Material.Cobblestone,
		Parent = worldFolder,
	})
	createPart({
		Name = "BaySeawall",
		Size = Vector3.new(760, 14, 4),
		Position = Vector3.new(0, -7, -210),
		Color = Color3.fromRGB(154, 152, 146),
		Material = Enum.Material.Concrete,
		Parent = worldFolder,
	})

	-- Main Starter Boulevard (realistic charcoal asphalt + raised concrete sidewalks + crosswalks)
	createPart({
		Name = "StarterBoulevard",
		Size = Vector3.new(540, 0.5, 28),
		Position = Vector3.new(0, -0.35, 0),
		Color = Color3.fromRGB(52, 56, 64),
		Material = Enum.Material.Asphalt,
		Parent = worldFolder,
	})
	for x = -230, 230, 24 do
		createPart({
			Name = "LaneDash",
			Size = Vector3.new(10, 0.08, 0.5),
			Position = Vector3.new(x, -0.08, 0),
			Color = Color3.fromRGB(242, 206, 98),
			CanCollide = false,
			Parent = worldFolder,
		})
	end
	for _, zSide in ipairs({ -18, 18 }) do
		createPart({
			Name = "Sidewalk",
			Size = Vector3.new(540, 0.7, 8),
			Position = Vector3.new(0, -0.2, zSide),
			Color = Color3.fromRGB(198, 202, 208),
			Material = Enum.Material.Concrete,
			Parent = worldFolder,
		})
	end

	-- Central Circular Civic Plaza & Landscaped Fountain Park (replacing neon SpawnLocation)
	createPart({
		Name = "WelcomePlaza",
		Size = Vector3.new(34, 0.65, 34),
		Position = Vector3.new(0, -0.22, 0),
		Color = Color3.fromRGB(196, 192, 184),
		Material = Enum.Material.Marble,
		Parent = worldFolder,
	})
	local spawnLoc = Instance.new("SpawnLocation")
	spawnLoc.Name = "StarterDistrictSpawn"
	spawnLoc.Size = Vector3.new(10, 0.4, 10)
	spawnLoc.Position = Vector3.new(0, 0.15, 0)
	spawnLoc.Anchored = true
	spawnLoc.Transparency = 1
	spawnLoc.CanCollide = false
	spawnLoc.Duration = 0
	spawnLoc.Neutral = true
	spawnLoc.Parent = worldFolder

	-- Tree-lined boulevard streetlamps & lush urban trees
	for x = -200, 200, 50 do
		if math.abs(x) > 20 then
			CityArchitectureBuilder.BuildStreetLamp(worldFolder, Vector3.new(x, 0, -20), 0)
			CityArchitectureBuilder.BuildStreetLamp(worldFolder, Vector3.new(x, 0, 20), 0)
			CityArchitectureBuilder.BuildTree(worldFolder, Vector3.new(x + 22, 0, -24), 1.05)
			CityArchitectureBuilder.BuildTree(worldFolder, Vector3.new(x + 22, 0, 24), 0.95)
		end
	end

	-- Connected North-South Central Avenue & Residential Avenue
	createPart({ Name = "CentralNorthSouthAve", Size = Vector3.new(22, 0.5, 370), Position = Vector3.new(0, -0.35, -8), Color = Color3.fromRGB(52, 56, 64), Material = Enum.Material.Asphalt, Parent = worldFolder })
	createPart({ Name = "ResidentialAvenue", Size = Vector3.new(380, 0.5, 22), Position = Vector3.new(0, -0.35, 126), Color = Color3.fromRGB(52, 56, 64), Material = Enum.Material.Asphalt, Parent = worldFolder })
	createPart({ Name = "ResidentialSidewalk", Size = Vector3.new(380, 0.7, 7), Position = Vector3.new(0, -0.2, 139), Color = Color3.fromRGB(198, 202, 208), Material = Enum.Material.Concrete, Parent = worldFolder })

	-- Terraced Hillside Retaining Wall + Smooth Sloped Scenic Overlook Ramp (with solid concrete embankment — zero floating road!)
	createPart({ Name = "HillsideRetainingWall", Size = Vector3.new(440, 16, 4), Position = Vector3.new(0, 7.5, 212), Color = Color3.fromRGB(162, 158, 150), Material = Enum.Material.Concrete, Parent = worldFolder })
	local rampStart = Vector3.new(175, 0, 138)
	local rampEnd = Vector3.new(175, 16, 248)
	local rampVec = rampEnd - rampStart
	createPart({
		Name = "HillsideSlopedAvenue",
		Size = Vector3.new(18, 1.2, rampVec.Magnitude),
		CFrame = CFrame.lookAt((rampStart + rampEnd) * 0.5, rampEnd),
		Color = Color3.fromRGB(54, 58, 66),
		Material = Enum.Material.Asphalt,
		Parent = worldFolder,
	})
	-- Solid tapered concrete embankment piers underneath sloped avenue (zero floating road!)
	for i = 1, 5 do
		local t = i / 5
		local p = rampStart:Lerp(rampEnd, t)
		createPart({ Name = "RampEmbankment_" .. tostring(i), Size = Vector3.new(18.4, math.max(1, p.Y), 22), Position = Vector3.new(p.X, p.Y * 0.5 - 0.5, p.Z), Color = Color3.fromRGB(168, 166, 160), Material = Enum.Material.Concrete, Parent = worldFolder })
	end
	-- Hillside Scenic Overlook Terrace at Y = 16 overlooking the entire bay & skyline!
	createPart({ Name = "HillsideOverlookPlaza", Size = Vector3.new(120, 2, 54), Position = Vector3.new(115, 15.2, 266), Color = Color3.fromRGB(204, 200, 192), Material = Enum.Material.Cobblestone, Parent = worldFolder })
	for ox = 65, 165, 25 do
		CityArchitectureBuilder.BuildTree(worldFolder, Vector3.new(ox, 16, 288), 1.15)
	end

	-- Elevated Waterfront Expressway Flyover (Y = 18) with concrete piers & grounded ramps
	createPart({ Name = "CoastalFlyoverDeck", Size = Vector3.new(420, 2.0, 22), Position = Vector3.new(0, 18, -172), Color = Color3.fromRGB(52, 56, 64), Material = Enum.Material.Asphalt, Parent = worldFolder })
	for px = -180, 180, 60 do
		createPart({ Name = "FlyoverPier", Size = Vector3.new(4.5, 19, 4.5), Position = Vector3.new(px, 8.5, -172), Color = Color3.fromRGB(178, 182, 188), Material = Enum.Material.Concrete, Parent = worldFolder })
	end
	local westRampA, westRampB = Vector3.new(-320, 0, -172), Vector3.new(-210, 18, -172)
	createPart({ Name = "FlyoverWestRamp", Size = Vector3.new(22, 1.4, (westRampB - westRampA).Magnitude), CFrame = CFrame.lookAt((westRampA + westRampB) * 0.5, westRampB), Color = Color3.fromRGB(52, 56, 64), Material = Enum.Material.Asphalt, Parent = worldFolder })
	createPart({ Name = "WestRampAbutment", Size = Vector3.new(46, 12, 21), Position = Vector3.new(-238, 5.5, -172), Color = Color3.fromRGB(168, 170, 174), Material = Enum.Material.Concrete, Parent = worldFolder })
	local eastRampA, eastRampB = Vector3.new(210, 18, -172), Vector3.new(320, 0, -172)
	createPart({ Name = "FlyoverEastRamp", Size = Vector3.new(22, 1.4, (eastRampB - eastRampA).Magnitude), CFrame = CFrame.lookAt((eastRampA + eastRampB) * 0.5, eastRampB), Color = Color3.fromRGB(52, 56, 64), Material = Enum.Material.Asphalt, Parent = worldFolder })
	createPart({ Name = "EastRampAbutment", Size = Vector3.new(46, 12, 21), Position = Vector3.new(238, 5.5, -172), Color = Color3.fromRGB(168, 170, 174), Material = Enum.Material.Concrete, Parent = worldFolder })

	-- Iconic AVERON Bay Suspension Bridge spanning the Coastal Bay!
	CityArchitectureBuilder.BuildSuspensionBridge(worldFolder, Vector3.new(-240, 0, -310), 480, 26)

	-- Glazed Pedestrian Skybridge, Hillside Road Tunnel, Crosswalks, Traffic Signals, Street Furniture & Road Signs
	CityArchitectureBuilder.BuildPedestrianSkybridge(worldFolder, Vector3.new(-45, 0, 0), 44, 15)
	CityArchitectureBuilder.BuildRoadTunnel(worldFolder, Vector3.new(0, 0, 185), 54)
	CityArchitectureBuilder.BuildCrosswalk(worldFolder, Vector3.new(-22, 0, 0), 26)
	CityArchitectureBuilder.BuildCrosswalk(worldFolder, Vector3.new(22, 0, 0), 26)
	CityArchitectureBuilder.BuildCrosswalk(worldFolder, Vector3.new(-45, 0, 126), 20)
	CityArchitectureBuilder.BuildTrafficLight(worldFolder, Vector3.new(-20, 0, 18))
	CityArchitectureBuilder.BuildTrafficLight(worldFolder, Vector3.new(20, 0, -18))
	CityArchitectureBuilder.BuildStreetFurniture(worldFolder, Vector3.new(-82, 0, 22))
	CityArchitectureBuilder.BuildStreetFurniture(worldFolder, Vector3.new(82, 0, 22))
	CityArchitectureBuilder.BuildStreetFurniture(worldFolder, Vector3.new(-82, 0, 141))
	CityArchitectureBuilder.BuildRoadSign(worldFolder, Vector3.new(-24, 0, 22), "STARTER BLVD")
	CityArchitectureBuilder.BuildRoadSign(worldFolder, Vector3.new(24, 0, -22), "BAY BRIDGE ↑")
	CityArchitectureBuilder.BuildRoadSign(worldFolder, Vector3.new(-16, 0, 138), "OAKVIEW AVE")
	CityArchitectureBuilder.BuildRoadSign(worldFolder, Vector3.new(160, 0, 138), "OVERLOOK HILL →")

	-- Crisp Raised Concrete Road-to-Grass Kerbs along Starter Blvd & Residential Ave
	for _, zKerb in ipairs({ -22.2, 22.2 }) do
		createPart({ Name = "BlvdKerb", Size = Vector3.new(540, 0.9, 0.7), Position = Vector3.new(0, -0.05, zKerb), Color = Color3.fromRGB(174, 178, 184), Material = Enum.Material.Concrete, Parent = worldFolder })
	end
	createPart({ Name = "ResKerbNorth", Size = Vector3.new(380, 0.9, 0.7), Position = Vector3.new(0, -0.05, 114.6), Color = Color3.fromRGB(174, 178, 184), Material = Enum.Material.Concrete, Parent = worldFolder })

	-- 2 Intentional Public Parks (fountains, stone paths, flowerbeds, benches, shade trees) & 2 Asphalt Parking Lots
	CityArchitectureBuilder.BuildPublicPark(worldFolder, "AveronCentralPark", Vector3.new(-188, 0, 68), 54, 48)
	CityArchitectureBuilder.BuildPublicPark(worldFolder, "WaterfrontGardenPark", Vector3.new(188, 0, -68), 54, 48)
	CityArchitectureBuilder.BuildParkingLot(worldFolder, "OakviewParkingLot", Vector3.new(-188, 0, 152), 5)
	CityArchitectureBuilder.BuildParkingLot(worldFolder, "CommercialParkingLot", Vector3.new(188, 0, 68), 5)

	-- 6 Urban Mid-Rise Storefront Buildings (balancing tall skyscrapers & filling streetscape with ground-floor shops!)
	local midriseFolder = Instance.new("Folder")
	midriseFolder.Name = "MidRiseStorefronts"
	midriseFolder.Parent = worldFolder
	local midrises = {
		{ Name = "SolarisCafeBlock", ShopLabel = "SOLARIS COFFEE", Position = Vector3.new(-185, 0, -56), Width = 28, Depth = 22, Stories = 4, WallColor = Color3.fromRGB(162, 102, 82), AwningColor = Color3.fromRGB(36, 92, 68), FacingZ = 1 },
		{ Name = "HarborBakeryBlock", ShopLabel = "HARBOR BAKERY", Position = Vector3.new(-185, 0, -92), Width = 26, Depth = 22, Stories = 3, WallColor = Color3.fromRGB(204, 192, 172), AwningColor = Color3.fromRGB(156, 52, 56), FacingZ = 1 },
		{ Name = "OakviewMarketBlock", ShopLabel = "OAKVIEW MARKET", Position = Vector3.new(192, 0, 12), Width = 28, Depth = 22, Stories = 4, WallColor = Color3.fromRGB(148, 124, 104), AwningColor = Color3.fromRGB(38, 72, 118), FacingZ = -1 },
		{ Name = "MetroPharmacyBlock", ShopLabel = "METRO PHARMACY", Position = Vector3.new(-215, 0, 12), Width = 26, Depth = 22, Stories = 3, WallColor = Color3.fromRGB(186, 178, 166), AwningColor = Color3.fromRGB(24, 118, 92), FacingZ = -1 },
		{ Name = "ApexStudioBlock", ShopLabel = "APEX DESIGN STUDIO", Position = Vector3.new(82, 0, -148), Width = 28, Depth = 22, Stories = 5, WallColor = Color3.fromRGB(132, 138, 148), AwningColor = Color3.fromRGB(48, 56, 72), FacingZ = 1 },
		{ Name = "SovereignBoutiqueBlock", ShopLabel = "SOVEREIGN BOUTIQUE", Position = Vector3.new(-74, 0, -148), Width = 28, Depth = 22, Stories = 4, WallColor = Color3.fromRGB(196, 186, 170), AwningColor = Color3.fromRGB(142, 108, 54), FacingZ = 1 },
	}
	for _, mr in ipairs(midrises) do
		CityArchitectureBuilder.BuildMidRiseStorefront(midriseFolder, mr)
	end

	-- 2 Stepped Art-Deco Landmark Towers for Skyline Architectural Variety
	CityArchitectureBuilder.BuildArtDecoTower(worldFolder, { Name = "AveronHeritageDecoTower", Position = Vector3.new(212, 0, -148), Width = 32, Depth = 30, Height = 196 })
	CityArchitectureBuilder.BuildArtDecoTower(worldFolder, { Name = "BayviewArtDecoTower", Position = Vector3.new(-212, 0, -148), Width = 30, Depth = 30, Height = 178 })

	-- 6 Player Commercial Lots (exact original PlotService coordinates preserved!)
	local spacingX = GameConfig.Plots.PlotSpacingX
	local rowZ = GameConfig.Plots.RowOffsetZ
	local plotSpecs = {
		{ x = -spacingX, z = -rowZ, facing = 1 },
		{ x = 0, z = -rowZ, facing = 1 },
		{ x = spacingX, z = -rowZ, facing = 1 },
		{ x = -spacingX, z = rowZ, facing = -1 },
		{ x = 0, z = rowZ, facing = -1 },
		{ x = spacingX, z = rowZ, facing = -1 },
	}
	for idx, spec in ipairs(plotSpecs) do
		local slot = buildPlot(worldFolder, idx, Vector3.new(spec.x, 0, spec.z), spec.facing)
		table.insert(_plots, slot)
	end

	-- Signature Coastal Bay Skyline (14 multi-storey glazed skyscrapers inspired by owner moodboard)
	local skylineFolder = Instance.new("Folder")
	skylineFolder.Name = "AveronSkyline"
	skylineFolder.Parent = worldFolder

	local towers = {
		-- Twin Sculptural Golden-Glass Flagship Towers (East Waterfront)
		{ Name = "AveronTwinTowerNorth", Position = Vector3.new(240, 0, -120), Width = 34, Depth = 34, Height = 215, GlassColor = Color3.fromRGB(168, 138, 98), TrimColor = Color3.fromRGB(218, 206, 188), TaperTop = true, HasSpire = false },
		{ Name = "AveronTwinTowerSouth", Position = Vector3.new(286, 0, -110), Width = 34, Depth = 34, Height = 248, GlassColor = Color3.fromRGB(176, 144, 102), TrimColor = Color3.fromRGB(218, 206, 188), TaperTop = true, HasSpire = false },
		-- Helipad Financial Flagship Tower (West Bay Financial Core)
		{ Name = "AveronHelipadFinancialTower", Position = Vector3.new(-245, 0, -115), Width = 38, Depth = 38, Height = 230, GlassColor = Color3.fromRGB(68, 92, 122), TrimColor = Color3.fromRGB(194, 202, 212), HasHelipad = true },
		-- Waterfront Skyline Cluster
		{ Name = "HarborGlassTower1", Position = Vector3.new(-175, 0, -140), Width = 32, Depth = 30, Height = 165, GlassColor = Color3.fromRGB(92, 124, 152), TrimColor = Color3.fromRGB(210, 214, 220), HasSpire = true },
		{ Name = "HarborGlassTower2", Position = Vector3.new(-110, 0, -145), Width = 30, Depth = 28, Height = 190, GlassColor = Color3.fromRGB(76, 108, 136), TrimColor = Color3.fromRGB(204, 210, 218), TaperTop = true },
		{ Name = "HarborGlassTower3", Position = Vector3.new(115, 0, -145), Width = 32, Depth = 28, Height = 182, GlassColor = Color3.fromRGB(84, 118, 148), TrimColor = Color3.fromRGB(212, 216, 222), HasSpire = true },
		{ Name = "HarborGlassTower4", Position = Vector3.new(180, 0, -140), Width = 34, Depth = 30, Height = 152, GlassColor = Color3.fromRGB(112, 136, 156), TrimColor = Color3.fromRGB(218, 214, 204) },
		-- East & West Midtown High-Rises
		{ Name = "MidtownTowerEast1", Position = Vector3.new(255, 0, 15), Width = 36, Depth = 32, Height = 148, GlassColor = Color3.fromRGB(98, 122, 146), TrimColor = Color3.fromRGB(214, 210, 202) },
		{ Name = "MidtownTowerEast2", Position = Vector3.new(265, 0, 88), Width = 34, Depth = 34, Height = 128, GlassColor = Color3.fromRGB(122, 138, 154), TrimColor = Color3.fromRGB(220, 216, 208) },
		{ Name = "MidtownTowerWest1", Position = Vector3.new(-255, 0, 15), Width = 36, Depth = 32, Height = 158, GlassColor = Color3.fromRGB(82, 112, 138), TrimColor = Color3.fromRGB(206, 212, 218), TaperTop = true },
		{ Name = "MidtownTowerWest2", Position = Vector3.new(-260, 0, 92), Width = 34, Depth = 32, Height = 122, GlassColor = Color3.fromRGB(118, 132, 148), TrimColor = Color3.fromRGB(214, 212, 206) },
		-- Distant North-Shore Skyline across the Bay (completing the harbor vista!)
		{ Name = "NorthBayTower1", Position = Vector3.new(-150, 0, -455), Width = 44, Depth = 40, Height = 195, GlassColor = Color3.fromRGB(96, 122, 148), TrimColor = Color3.fromRGB(200, 206, 214) },
		{ Name = "NorthBayTower2", Position = Vector3.new(0, 0, -470), Width = 46, Depth = 42, Height = 265, GlassColor = Color3.fromRGB(84, 114, 144), TrimColor = Color3.fromRGB(210, 216, 224), HasSpire = true, TaperTop = true },
		{ Name = "NorthBayTower3", Position = Vector3.new(155, 0, -455), Width = 44, Depth = 40, Height = 210, GlassColor = Color3.fromRGB(116, 136, 156), TrimColor = Color3.fromRGB(206, 210, 218) },
	}
	for _, t in ipairs(towers) do
		CityArchitectureBuilder.BuildSkyscraper(skylineFolder, t)
	end

	-- District Landmarks (preserving exact DistrictCatalog teleport coordinates!)
	local landmarksFolder = Instance.new("Folder")
	landmarksFolder.Name = "CityDistricts"
	landmarksFolder.Parent = worldFolder

	for _, dId in ipairs(DistrictCatalog.Order) do
		if dId ~= "starter_district" then
			local dDef = DistrictCatalog.Get(dId)
			if dDef then
				local center = Vector3.new(dDef.WorldPosition[1], 0, dDef.WorldPosition[3])
				createPart({
					Name = dId .. "_Plaza",
					Size = Vector3.new(54, 1, 54),
					Position = center + Vector3.new(0, -0.5, 0),
					Color = Color3.fromRGB(206, 202, 194),
					Material = Enum.Material.Cobblestone,
					Parent = landmarksFolder,
				})
				CityArchitectureBuilder.BuildSkyscraper(landmarksFolder, {
					Name = dId .. "_LandmarkTower",
					Position = center + Vector3.new(0, 0, -14),
					Width = 26,
					Depth = 24,
					Height = 98,
					GlassColor = Color3.fromRGB(88, 122, 152),
					TrimColor = Color3.fromRGB(214, 210, 202),
					HasSpire = true,
				})
			end
		end
	end

	-- Residential & Civic Buildings (exact spawn coordinates preserved, now realistic multi-storey glazed towers!)
	local residentialFolder = Instance.new("Folder")
	residentialFolder.Name = "StarterResidentialDistrict"
	residentialFolder.Parent = worldFolder

	buildDetailedCivicTower(residentialFolder, "AveronCommunityShelter", "AVERON COMMUNITY CENTER & SHELTER", Vector3.new(-120, 0, 152), Vector3.new(30, 14, 24), Color3.fromRGB(122, 156, 142), Color3.fromRGB(16, 185, 129), 2)
	buildDetailedCivicTower(residentialFolder, "OakviewStarterApartments", "OAKVIEW RESIDENCES", Vector3.new(-45, 0, 152), Vector3.new(34, 18, 24), Color3.fromRGB(98, 134, 164), Color3.fromRGB(245, 198, 92), 6)
	buildDetailedCivicTower(residentialFolder, "MidtownExecutiveLofts", "MIDTOWN EXECUTIVE LOFTS", Vector3.new(45, 0, 152), Vector3.new(34, 18, 24), Color3.fromRGB(114, 126, 158), Color3.fromRGB(245, 198, 92), 8)
	buildDetailedCivicTower(residentialFolder, "AveronCentralBank", "AVERON CENTRAL BANK", Vector3.new(120, 0, 152), Vector3.new(36, 18, 26), Color3.fromRGB(142, 134, 114), Color3.fromRGB(245, 185, 66), 5)
	buildDetailedCivicTower(residentialFolder, "AveronStockExchange", "AVERON STOCK EXCHANGE · ASX", Vector3.new(0, 0, -152), Vector3.new(44, 20, 26), Color3.fromRGB(78, 108, 138), Color3.fromRGB(245, 185, 66), 9)

	-- High-Detail Luxury Interior inside Oakview Starter Apartments + Core Commercial High Street District
	local InteractionService = require(script.Parent.InteractionService)
	ApartmentInteriorBuilder.BuildOakviewApartment(worldFolder, Vector3.new(-45, 0.5, 152), InteractionService)
	CommercialDistrictBuilder.BuildCoreDistrict(worldFolder, InteractionService)

	-- Proportioned Social NPC Avatars with ProximityPrompts
	local NpcCatalog = require(ReplicatedStorage.Shared.Config.NpcCatalog)
	local Remotes = require(ReplicatedStorage.Shared.Network.Remotes)
	local npcFolder = Instance.new("Folder")
	npcFolder.Name = "AveronSocialNpcs"
	npcFolder.Parent = worldFolder

	for _, npcId in ipairs(NpcCatalog.OrderedIds) do
		local npcDef = NpcCatalog.Items[npcId]
		if npcDef then
			local pos = Vector3.new(npcDef.HubPosition[1], npcDef.HubPosition[2], npcDef.HubPosition[3])
			local accent = Color3.fromRGB(npcDef.AccentColor[1], npcDef.AccentColor[2], npcDef.AccentColor[3])
			local torso = CityArchitectureBuilder.BuildNpcAvatar(npcFolder, npcDef.Name, npcDef.Role, pos, accent)
			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText = "Talk to " .. npcDef.Name
			prompt.ObjectText = npcDef.Role
			prompt.MaxActivationDistance = 12
			prompt.Parent = torso
			prompt.Triggered:Connect(function(player: Player)
				local ev = Remotes.GetEvent(Remotes.Events.NpcPromptInteract)
				ev:FireClient(player, npcId)
			end)
		end
	end

	-- Secret Exploration Area: Founders Overlook Vault (on the Hillside Overlook Terrace)
	local secretFolder = Instance.new("Folder")
	secretFolder.Name = "SecretFoundersVault"
	secretFolder.Parent = worldFolder

	local vaultPos = Vector3.new(115, 16.5, 266)
	local vaultOrb = createPart({
		Name = "FoundersGoldenOrb",
		Size = Vector3.new(4.5, 4.5, 4.5),
		Position = vaultPos + Vector3.new(0, 4, 0),
		Color = Color3.fromRGB(245, 185, 66),
		Material = Enum.Material.Neon,
		Parent = secretFolder,
	})
	vaultOrb.Shape = Enum.PartType.Ball

	local vaultPrompt = Instance.new("ProximityPrompt")
	vaultPrompt.ActionText = "Inspect Founders Monument"
	vaultPrompt.ObjectText = "AVERON Hillside Overlook"
	vaultPrompt.MaxActivationDistance = 14
	vaultPrompt.Parent = vaultOrb

	local EconomyService = require(script.Parent.EconomyService)
	vaultPrompt.Triggered:Connect(function(player: Player)
		EconomyService.SendToast(
			player,
			"Scenic Overlook Discovered!",
			"You reached the AVERON Hillside Overlook overlooking the Coastal Bay & Skyline!",
			"warning"
		)
	end)

	return _plots
end

function WorldService.GetPlots(): { PlotSlot }
	return _plots
end

return WorldService
