--!strict
--[[
	WorldService.luau
	Procedurally constructs the BILLIONAIRE EMPIRE Starter District:
	central plaza, SpawnLocation, modern boulevard, streetlamps, landscaping,
	and 6 numbered player plots ready for immediate play in Roblox Studio.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local DistrictAtmosphereBuilder = require(script.Parent.Parent.Builders.DistrictAtmosphereBuilder)
local DistrictElevationBuilder = require(script.Parent.Parent.Builders.DistrictElevationBuilder)
local DistrictPlazaAndRoadsBuilder = require(script.Parent.Parent.Builders.DistrictPlazaAndRoadsBuilder)
local DistrictArchitectureBuilder = require(script.Parent.Parent.Builders.DistrictArchitectureBuilder)

export type PlotSlot = {
	Index: number,
	Origin: Vector3, -- Center of plot top surface (Y = 0)
	FacingZSign: number, -- +1 if boulevard is +Z (North plots), -1 if boulevard is -Z (South plots)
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
	Position: Vector3,
	Color: Color3,
	Material: Enum.Material?,
	CanCollide: boolean?,
	Parent: Instance,
}): Part
	local p = Instance.new("Part")
	p.Name = props.Name
	p.Size = props.Size
	p.Position = props.Position
	p.Color = props.Color
	p.Material = props.Material or Enum.Material.SmoothPlastic
	p.CanCollide = if props.CanCollide == nil then true else props.CanCollide
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = props.Parent
	return p
end

local function buildPlotPad(index: number, origin: Vector3, facingZSign: number, parent: Instance): PlotSlot
	local sizeX = GameConfig.Plots.SizeX
	local sizeZ = GameConfig.Plots.SizeZ

	local plotFolder = Instance.new("Folder")
	plotFolder.Name = "Plot_" .. tostring(index)
	plotFolder.Parent = parent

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

	-- Refined architectural travertine/concrete buildable lot (top surface cleanly at Y = 0)
	local pad = createPart({
		Name = "PlotFloor",
		Size = Vector3.new(sizeX, 1, sizeZ),
		Position = origin + Vector3.new(0, -0.5, 0),
		Color = Color3.fromRGB(214, 210, 202),
		Material = Enum.Material.Concrete,
		Parent = plotFolder,
	})
	pad:SetAttribute("IsPlotFloor", true)
	pad:SetAttribute("PlotIndex", index)

	-- Break up 80x80 lot surface with subtle 20x20 architectural paving joints (no blank grey slabs!)
	for offset = -20, 20, 20 do
		createPart({
			Name = "PlotGridJointX",
			Size = Vector3.new(sizeX - 2, 0.04, 0.22),
			Position = origin + Vector3.new(0, 0.025, offset),
			Color = Color3.fromRGB(168, 170, 176),
			Material = Enum.Material.Concrete,
			CanCollide = false,
			Parent = plotFolder,
		})
		createPart({
			Name = "PlotGridJointZ",
			Size = Vector3.new(0.22, 0.04, sizeZ - 2),
			Position = origin + Vector3.new(offset, 0.025, 0),
			Color = Color3.fromRGB(168, 170, 176),
			Material = Enum.Material.Concrete,
			CanCollide = false,
			Parent = plotFolder,
		})
	end

	-- Architectural stone perimeter curbs (replaces garish neon-cyan border strips!)
	local borderParts: { BasePart } = {}
	local defaultCurb = Color3.fromRGB(168, 174, 182)
	local thickness = 0.75

	local borders = {
		{ Size = Vector3.new(sizeX + thickness * 2, 0.4, thickness), Offset = Vector3.new(0, 0.12, -sizeZ / 2 - thickness / 2) },
		{ Size = Vector3.new(sizeX + thickness * 2, 0.4, thickness), Offset = Vector3.new(0, 0.12, sizeZ / 2 + thickness / 2) },
		{ Size = Vector3.new(thickness, 0.4, sizeZ), Offset = Vector3.new(-sizeX / 2 - thickness / 2, 0.12, 0) },
		{ Size = Vector3.new(thickness, 0.4, sizeZ), Offset = Vector3.new(sizeX / 2 + thickness / 2, 0.12, 0) },
	}
	for i, b in ipairs(borders) do
		local bp = createPart({
			Name = "Border_" .. tostring(i),
			Size = b.Size,
			Position = origin + b.Offset,
			Color = defaultCurb,
			Material = Enum.Material.Concrete,
			CanCollide = false,
			Parent = plotFolder,
		})
		table.insert(borderParts, bp)
	end

	-- Plot entrance architectural monolith sign facing the boulevard
	local signOffsetZ = facingZSign * (sizeZ / 2 + 3)
	local pylon = createPart({
		Name = "PlotSignPylon",
		Size = Vector3.new(11, 6.2, 1.1),
		Position = origin + Vector3.new(-sizeX / 2 + 8, 3.1, signOffsetZ),
		Color = Color3.fromRGB(22, 30, 44),
		Material = Enum.Material.Metal,
		Parent = plotFolder,
	})
	createPart({
		Name = "SignGoldTrim",
		Size = Vector3.new(11.2, 0.3, 1.3),
		Position = pylon.Position + Vector3.new(0, 2.95, 0),
		Color = Color3.fromRGB(225, 178, 72),
		Material = Enum.Material.Metal,
		Parent = plotFolder,
	})

	local sgui = Instance.new("SurfaceGui")
	sgui.Face = if facingZSign > 0 then Enum.NormalId.Front else Enum.NormalId.Back
	sgui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sgui.PixelsPerStud = 35
	sgui.Parent = pylon

	local signLabel = Instance.new("TextLabel")
	signLabel.Size = UDim2.fromScale(1, 1)
	signLabel.BackgroundTransparency = 1
	signLabel.Text = string.format("LOT #%d\nAVAILABLE", index)
	signLabel.TextColor3 = Color3.fromRGB(248, 250, 252)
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

function WorldService.Init(): { PlotSlot }
	if #_plots > 0 then
		return _plots
	end

	-- 1. Configure Golden-Hour Future Lighting, Atmosphere, Sky, Clouds & Dusk/Night system
	DistrictAtmosphereBuilder.Init()

	-- Remove default Baseplate if present so our Central District sits cleanly at Y = 0
	local existingBaseplate = Workspace:FindFirstChild("Baseplate")
	if existingBaseplate then
		existingBaseplate:Destroy()
	end

	local worldFolder = Instance.new("Folder")
	worldFolder.Name = "BillionaireWorld"
	worldFolder.Parent = Workspace

	-- Textured natural LeafyGrass park ground surrounding the Central District (fixes G6 flat green slab)
	createPart({
		Name = "DistrictGround",
		Size = Vector3.new(720, 4, 540),
		Position = Vector3.new(0, -2.55, 0),
		Color = Color3.fromRGB(62, 110, 56),
		Material = Enum.Material.LeafyGrass,
		Parent = worldFolder,
	})

	-- Main Starter Boulevard (runs East-West along Z = 0; dark glossy wet road that mirrors sunset sky & headlights!)
	local blvd = createPart({
		Name = "StarterBoulevard",
		Size = Vector3.new(440, 0.5, 28),
		Position = Vector3.new(0, -0.35, 0),
		Color = Color3.fromRGB(34, 38, 46),
		Material = Enum.Material.SmoothPlastic,
		Parent = worldFolder,
	})
	blvd.Reflectance = 0.42

	-- Boulevard center dashed lane lines (strictly above road & puddles so never occluded!)
	for x = -190, 190, 24 do
		if math.abs(x) > 36 then
			createPart({
				Name = "LaneDash",
				Size = Vector3.new(12, 0.06, 0.55),
				Position = Vector3.new(x, -0.045, 0),
				Color = Color3.fromRGB(246, 200, 74),
				CanCollide = false,
				Parent = worldFolder,
			})
		end
	end

	-- Wide glossy wet patterned stone sidewalks along north and south edges of the boulevard
	for _, zSide in ipairs({ -18.5, 18.5 }) do
		local sw = createPart({
			Name = "Sidewalk",
			Size = Vector3.new(440, 0.6, 9),
			Position = Vector3.new(0, -0.25, zSide),
			Color = Color3.fromRGB(204, 198, 190),
			Material = Enum.Material.Marble,
			Parent = worldFolder,
		})
		sw.Reflectance = 0.26
	end

	-- Invisible, zero-ForceField SpawnLocation at the iconic HERO Civic Plaza Entrance
	local spawnLoc = Instance.new("SpawnLocation")
	spawnLoc.Name = "StarterDistrictSpawn"
	spawnLoc.Size = Vector3.new(8, 0.5, 8)
	spawnLoc.Position = Vector3.new(-46, 0.1, 18.5)
	spawnLoc.Anchored = true
	spawnLoc.CanCollide = false
	spawnLoc.Transparency = 1
	spawnLoc.Duration = 0
	spawnLoc.Neutral = true
	spawnLoc.Parent = worldFolder

	-- 2. Build Central District Visual Transformation (Elevation, Plaza & Roads, Skyline)
	DistrictElevationBuilder.Build(worldFolder)
	DistrictPlazaAndRoadsBuilder.Build(worldFolder)
	DistrictArchitectureBuilder.Build(worldFolder)
	-- Refresh lighting/wet reflectance AFTER all builders finish so every lamp, window & blue edge LED lights on Frame 1!
	DistrictAtmosphereBuilder.RefreshAll()

	-- 6 Player Plots: 3 on North side (Z = -70), 3 on South side (Z = +70)
	local plotsFolder = Instance.new("Folder")
	plotsFolder.Name = "Plots"
	plotsFolder.Parent = worldFolder

	local spacing = GameConfig.Plots.PlotSpacingX
	local rowZ = GameConfig.Plots.RowOffsetZ
	local xCoords = { -spacing, 0, spacing }

	local plotIndex = 0
	for _, zRow in ipairs({ -rowZ, rowZ }) do
		local facingZSign = if zRow < 0 then 1 else -1
		for _, xPos in ipairs(xCoords) do
			plotIndex += 1
			local slot = buildPlotPad(plotIndex, Vector3.new(xPos, 0, zRow), facingZSign, plotsFolder)
			table.insert(_plots, slot)
		end
	end

	-- Outer City District Landmarks & Transport Plazas (6 expansion districts)
	local DistrictCatalog = require(ReplicatedStorage.Shared.Config.DistrictCatalog)
	local districtsFolder = Instance.new("Folder")
	districtsFolder.Name = "CityDistricts"
	districtsFolder.Parent = worldFolder

	for _, districtId in ipairs(DistrictCatalog.Order) do
		if districtId ~= "starter_district" then
			local dDef = DistrictCatalog.Get(districtId)
			if dDef then
				local p = dDef.WorldPosition
				local center = Vector3.new(p[1], p[2], p[3])
				local accent = Color3.fromRGB(dDef.AccentColor[1], dDef.AccentColor[2], dDef.AccentColor[3])

				local dFolder = Instance.new("Folder")
				dFolder.Name = dDef.Name
				dFolder.Parent = districtsFolder

				-- Plaza foundation
				createPart({
					Name = "DistrictPlaza",
					Size = Vector3.new(64, 1, 64),
					Position = center + Vector3.new(0, -0.5, 0),
					Color = Color3.fromRGB(18, 28, 48),
					Material = Enum.Material.Marble,
					Parent = dFolder,
				})

				-- Landmark Spire
				local spire = createPart({
					Name = "LandmarkSpire",
					Size = Vector3.new(12, 42, 12),
					Position = center + Vector3.new(0, 21, -8),
					Color = Color3.fromRGB(11, 18, 33),
					Parent = dFolder,
				})
				createPart({
					Name = "SpireCrown",
					Size = Vector3.new(13, 2, 13),
					Position = center + Vector3.new(0, 42, -8),
					Color = accent,
					Material = Enum.Material.Neon,
					Parent = dFolder,
				})

				-- Architectural Spire-Mounted District Plaques (eliminates floating BillboardGui HUD overlap!)
				for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right }) do
					local sgui = Instance.new("SurfaceGui")
					sgui.Face = face
					sgui.LightInfluence = 0.12
					sgui.Brightness = 1.6
					sgui.Parent = spire

					local lbl = Instance.new("TextLabel")
					lbl.Size = UDim2.fromScale(0.92, 0.28)
					lbl.Position = UDim2.fromScale(0.04, 0.12)
					lbl.BackgroundColor3 = Color3.fromRGB(11, 18, 33)
					lbl.BackgroundTransparency = 0.18
					lbl.Text = string.upper(dDef.Name) .. "\n" .. dDef.LandmarkName
					lbl.TextColor3 = accent
					lbl.Font = Enum.Font.GothamBlack
					lbl.TextScaled = true
					lbl.Parent = sgui

					local corner = Instance.new("UICorner")
					corner.CornerRadius = UDim.new(0, 8)
					corner.Parent = lbl
				end

				-- Park greenery pads flanking the plaza
				for _, sideX in ipairs({ -22, 22 }) do
					createPart({
						Name = "ParkLawn",
						Size = Vector3.new(14, 0.8, 36),
						Position = center + Vector3.new(sideX, 0.2, 4),
						Color = Color3.fromRGB(16, 185, 129),
						Material = Enum.Material.Grass,
						Parent = dFolder,
					})
				end
			end
		end
	end

	-- AVERON Connected City Arterial Roads (links Starter Boulevard to all outer districts)
	local roadsFolder = Instance.new("Folder")
	roadsFolder.Name = "AveronConnectedAvenues"
	roadsFolder.Parent = worldFolder

	-- Extended East-West Grand Avenue connecting Industrial (-260) <-> Starter (0) <-> Commercial (+260)
	local grandAve = createPart({
		Name = "GrandAvenueExtension",
		Size = Vector3.new(600, 0.45, 24),
		Position = Vector3.new(0, -0.38, 0),
		Color = Color3.fromRGB(34, 38, 46),
		Material = Enum.Material.SmoothPlastic,
		Parent = roadsFolder,
	})
	grandAve.Reflectance = 0.42
	-- North-South Cross Avenues connecting Tech/Entertainment (-210) & International/Luxury (+210)
	for _, xAve in ipairs({ -180, 0, 180 }) do
		local nsAve = createPart({
			Name = "NorthSouthAvenue_" .. tostring(xAve),
			Size = Vector3.new(20, 0.45, 440),
			Position = Vector3.new(xAve, -0.4, 0),
			Color = Color3.fromRGB(34, 38, 46),
			Material = Enum.Material.SmoothPlastic,
			Parent = roadsFolder,
		})
		nsAve.Reflectance = 0.42
		-- Raised concrete kerbs & white edge lines along both sides of every North-South avenue
		for _, xSide in ipairs({ -1, 1 }) do
			createPart({
				Name = "NSAvenueEdgeLine",
				Size = Vector3.new(0.35, 0.05, 432),
				Position = Vector3.new(xAve + xSide * 8.6, -0.145, 0),
				Color = Color3.fromRGB(238, 242, 246),
				CanCollide = false,
				Parent = roadsFolder,
			})
			createPart({
				Name = "NSAvenueKerb",
				Size = Vector3.new(1.0, 0.48, 440),
				Position = Vector3.new(xAve + xSide * 10.2, -0.02, 0),
				Color = Color3.fromRGB(186, 190, 196),
				Material = Enum.Material.Concrete,
				Parent = roadsFolder,
			})
		end
		-- Dashed yellow centerlines along North-South avenues (skipping central plaza Z = -28..28)
		for zDash = -204, 204, 22 do
			if not (xAve == 0 and math.abs(zDash) < 32) and math.abs(zDash - 128) > 14 then
				createPart({
					Name = "NSAvenueLaneDash",
					Size = Vector3.new(0.5, 0.05, 11),
					Position = Vector3.new(xAve, -0.145, zDash),
					Color = Color3.fromRGB(246, 200, 74),
					CanCollide = false,
					Parent = roadsFolder,
				})
			end
		end
	end
	-- Zebra crossings along NorthSouthAvenue_0 (right between LOT #4 & LOT #5 and entering the Plaza!)
	for _, zCross in ipairs({ -30, 30, 114 }) do
		for xStripe = -7.2, 7.2, 2.4 do
			createPart({
				Name = "NSAvenueZebra",
				Size = Vector3.new(1.35, 0.06, 5.2),
				Position = Vector3.new(xStripe, -0.14, zCross),
				Color = Color3.fromRGB(248, 250, 252),
				CanCollide = false,
				Parent = roadsFolder,
			})
		end
	end

	-- AVERON Starter Residential Neighbourhood (Z = +148): Community Shelter, Oakview Starter Apartments, Midtown Lofts, Sovereign Villa
	local resFolder = Instance.new("Folder")
	resFolder.Name = "AveronResidentialDistrict"
	resFolder.Parent = worldFolder

	createPart({
		Name = "ResidentialBoulevard",
		Size = Vector3.new(360, 0.45, 18),
		Position = Vector3.new(0, -0.36, 128),
		Color = Color3.fromRGB(50, 56, 66),
		Material = Enum.Material.Asphalt,
		Parent = resFolder,
	})
	for _, zSide in ipairs({ -1, 1 }) do
		createPart({
			Name = "ResBlvdEdgeLine",
			Size = Vector3.new(354, 0.05, 0.32),
			Position = Vector3.new(0, -0.105, 128 + zSide * 7.8),
			Color = Color3.fromRGB(238, 242, 246),
			CanCollide = false,
			Parent = resFolder,
		})
		createPart({
			Name = "ResBlvdKerb",
			Size = Vector3.new(360, 0.48, 1.0),
			Position = Vector3.new(0, 0.02, 128 + zSide * 9.3),
			Color = Color3.fromRGB(186, 190, 196),
			Material = Enum.Material.Concrete,
			Parent = resFolder,
		})
	end
	for xDash = -168, 168, 22 do
		if math.abs(xDash) > 12 then
			createPart({
				Name = "ResBlvdCenterDash",
				Size = Vector3.new(11, 0.05, 0.45),
				Position = Vector3.new(xDash, -0.105, 128),
				Color = Color3.fromRGB(246, 200, 74),
				CanCollide = false,
				Parent = resFolder,
			})
		end
	end

	local function buildCivicBuilding(name: string, label: string, pos: Vector3, size: Vector3, accent: Color3)
		local bFolder = Instance.new("Folder")
		bFolder.Name = name
		bFolder.Parent = resFolder

		-- Floor pad
		createPart({
			Name = "Floor",
			Size = Vector3.new(size.X, 0.8, size.Z),
			Position = pos + Vector3.new(0, 0.1, 0),
			Color = Color3.fromRGB(241, 245, 249),
			Material = Enum.Material.Marble,
			Parent = bFolder,
		})
		-- Back & side walls (front open so players can walk inside!)
		createPart({
			Name = "BackWall",
			Size = Vector3.new(size.X, size.Y, 1.2),
			Position = pos + Vector3.new(0, size.Y / 2 + 0.5, size.Z / 2 - 0.6),
			Color = Color3.fromRGB(18, 28, 48),
			Parent = bFolder,
		})
		createPart({
			Name = "LeftWall",
			Size = Vector3.new(1.2, size.Y, size.Z),
			Position = pos + Vector3.new(-size.X / 2 + 0.6, size.Y / 2 + 0.5, 0),
			Color = Color3.fromRGB(248, 250, 252),
			Parent = bFolder,
		})
		createPart({
			Name = "RightWall",
			Size = Vector3.new(1.2, size.Y, size.Z),
			Position = pos + Vector3.new(size.X / 2 - 0.6, size.Y / 2 + 0.5, 0),
			Color = Color3.fromRGB(248, 250, 252),
			Parent = bFolder,
		})
		local roof = createPart({
			Name = "Roof",
			Size = Vector3.new(size.X + 1.5, 1.2, size.Z + 1.5),
			Position = pos + Vector3.new(0, size.Y + 1.1, 0),
			Color = Color3.fromRGB(11, 18, 33),
			Parent = bFolder,
		})
		createPart({
			Name = "NeonTrim",
			Size = Vector3.new(size.X + 1.7, 0.45, size.Z + 1.7),
			Position = pos + Vector3.new(0, size.Y + 0.4, 0),
			Color = accent,
			Material = Enum.Material.Neon,
			Parent = bFolder,
		})

		-- Architectural illuminated fascia signboard mounted on building front (eliminates floating BillboardGui HUD overlap!)
		local fascia = createPart({
			Name = "CivicFasciaSign",
			Size = Vector3.new(math.min(size.X - 2, 32), 4.2, 0.5),
			Position = pos + Vector3.new(0, size.Y - 1.8, (if pos.Z < 0 then size.Z / 2 + 0.4 else -size.Z / 2 - 0.4)),
			Color = Color3.fromRGB(16, 24, 42),
			Material = Enum.Material.Metal,
			CanCollide = false,
			Parent = bFolder,
		})
		local sgui = Instance.new("SurfaceGui")
		sgui.Face = if pos.Z < 0 then Enum.NormalId.Front else Enum.NormalId.Back
		sgui.LightInfluence = 0.12
		sgui.Brightness = 1.7
		sgui.Parent = fascia

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundTransparency = 1
		lbl.Text = label
		lbl.TextColor3 = accent
		lbl.Font = Enum.Font.GothamBlack
		lbl.TextScaled = true
		lbl.Parent = sgui
	end

	buildCivicBuilding("AveronCommunityShelter", "AVERON COMMUNITY SHELTER\nFree Transitional Support", Vector3.new(-120, 0, 152), Vector3.new(30, 12, 24), Color3.fromRGB(16, 185, 129))
	buildCivicBuilding("OakviewStarterApartments", "OAKVIEW STARTER APARTMENTS\nYour AVERON Residence", Vector3.new(-45, 0, 152), Vector3.new(34, 18, 24), Color3.fromRGB(56, 189, 248))
	buildCivicBuilding("MidtownExecutiveLofts", "MIDTOWN EXECUTIVE LOFTS\nModern City Living", Vector3.new(45, 0, 152), Vector3.new(34, 22, 24), Color3.fromRGB(139, 92, 246))
	buildCivicBuilding("AveronCentralBank", "AVERON CENTRAL BANK\nBanking & Financial Services", Vector3.new(120, 0, 152), Vector3.new(36, 20, 26), Color3.fromRGB(245, 185, 66))
	buildCivicBuilding("AveronStockExchange", "AVERON STOCK EXCHANGE (ASX)\nFictional Equities & Market Hall", Vector3.new(0, 0, -152), Vector3.new(44, 24, 26), Color3.fromRGB(245, 185, 66))

	-- Lightweight Social NPC Hubs (anchored CFrame avatars with ProximityPrompt -> opens Smartphone Contacts)
	local NpcCatalog = require(ReplicatedStorage.Shared.Config.NpcCatalog)
	local Remotes = require(ReplicatedStorage.Shared.Network.Remotes)
	local npcFolder = Instance.new("Folder")
	npcFolder.Name = "AveronSocialNpcs"
	npcFolder.Parent = worldFolder

	for _, npcId in ipairs(NpcCatalog.OrderedIds) do
		local npcDef = NpcCatalog.Items[npcId]
		if npcDef then
			local groundPos = Vector3.new(npcDef.HubPosition[1], 0, npcDef.HubPosition[3])
			local accent = Color3.fromRGB(npcDef.AccentColor[1], npcDef.AccentColor[2], npcDef.AccentColor[3])
			local torso = DistrictArchitectureBuilder.BuildStylizedNpc(npcFolder, "NPC_" .. npcId, groundPos, accent)
			local head = if torso.Parent then torso.Parent:FindFirstChild("Head") else nil

			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(156, 36)
			bb.StudsOffset = Vector3.new(0, 2.1, 0)
			bb.MaxDistance = 42
			bb.AlwaysOnTop = false
			bb.Parent = head or torso

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.fromScale(1, 1)
			lbl.BackgroundColor3 = Color3.fromRGB(11, 18, 33)
			lbl.BackgroundTransparency = 0.25
			lbl.Text = npcDef.Name .. "\n" .. npcDef.Role
			lbl.TextColor3 = Color3.fromRGB(248, 250, 252)
			lbl.Font = Enum.Font.GothamMedium
			lbl.TextSize = 11
			lbl.Parent = bb
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, 6)
			c.Parent = lbl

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

	-- Secret Exploration Area: Founders Sky Vault
	local secretFolder = Instance.new("Folder")
	secretFolder.Name = "SecretFoundersVault"
	secretFolder.Parent = worldFolder

	local vaultPos = Vector3.new(0, 0, -260)
	createPart({
		Name = "VaultPlatform",
		Size = Vector3.new(36, 1.5, 36),
		Position = vaultPos + Vector3.new(0, -0.5, 0),
		Color = Color3.fromRGB(11, 18, 33),
		Material = Enum.Material.Marble,
		Parent = secretFolder,
	})
	local vaultOrb = createPart({
		Name = "FoundersGoldenOrb",
		Size = Vector3.new(6, 6, 6),
		Position = vaultPos + Vector3.new(0, 5, 0),
		Color = Color3.fromRGB(245, 185, 66),
		Material = Enum.Material.Neon,
		Parent = secretFolder,
	})
	vaultOrb.Shape = Enum.PartType.Ball

	local vaultPrompt = Instance.new("ProximityPrompt")
	vaultPrompt.ActionText = "Inspect Secret Vault"
	vaultPrompt.ObjectText = "AVERON Founders Sky Vault"
	vaultPrompt.MaxActivationDistance = 14
	vaultPrompt.Parent = vaultOrb

	local EconomyService = require(script.Parent.EconomyService)
	vaultPrompt.Triggered:Connect(function(player: Player)
		EconomyService.SendToast(
			player,
			"Secret Area Discovered!",
			"You found the hidden AVERON Founders Sky Vault!",
			"warning"
		)
	end)

	return _plots
end

function WorldService.GetPlots(): { PlotSlot }
	return _plots
end

return WorldService
