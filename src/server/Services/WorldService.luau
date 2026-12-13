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

	-- Main buildable surface (top surface sits cleanly at Y = 0)
	local pad = createPart({
		Name = "PlotFloor",
		Size = Vector3.new(sizeX, 1, sizeZ),
		Position = origin + Vector3.new(0, -0.5, 0),
		Color = Color3.fromRGB(226, 232, 240),
		Material = Enum.Material.Concrete,
		Parent = plotFolder,
	})
	pad:SetAttribute("IsPlotFloor", true)
	pad:SetAttribute("PlotIndex", index)

	-- Glowing perimeter strips
	local borderParts: { BasePart } = {}
	local defaultGlow = Color3.fromRGB(56, 189, 248)
	local thickness = 0.8

	local borders = {
		{ Size = Vector3.new(sizeX + thickness * 2, 0.35, thickness), Offset = Vector3.new(0, 0.1, -sizeZ / 2 - thickness / 2) },
		{ Size = Vector3.new(sizeX + thickness * 2, 0.35, thickness), Offset = Vector3.new(0, 0.1, sizeZ / 2 + thickness / 2) },
		{ Size = Vector3.new(thickness, 0.35, sizeZ), Offset = Vector3.new(-sizeX / 2 - thickness / 2, 0.1, 0) },
		{ Size = Vector3.new(thickness, 0.35, sizeZ), Offset = Vector3.new(sizeX / 2 + thickness / 2, 0.1, 0) },
	}
	for i, b in ipairs(borders) do
		local bp = createPart({
			Name = "Border_" .. tostring(i),
			Size = b.Size,
			Position = origin + b.Offset,
			Color = defaultGlow,
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = plotFolder,
		})
		table.insert(borderParts, bp)
	end

	-- Plot entrance pylon sign facing the boulevard
	local signOffsetZ = facingZSign * (sizeZ / 2 + 3)
	local pylon = createPart({
		Name = "PlotSignPylon",
		Size = Vector3.new(12, 7, 1.2),
		Position = origin + Vector3.new(-sizeX / 2 + 8, 3.5, signOffsetZ),
		Color = Color3.fromRGB(11, 18, 33),
		Parent = plotFolder,
	})
	createPart({
		Name = "SignGoldTrim",
		Size = Vector3.new(12.2, 0.35, 1.4),
		Position = pylon.Position + Vector3.new(0, 3.3, 0),
		Color = Color3.fromRGB(245, 185, 66),
		Material = Enum.Material.Neon,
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
	signLabel.Text = string.format("PLOT #%d\nAVAILABLE", index)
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

	-- Remove default Baseplate if present so our Starter District sits cleanly at Y = 0
	local existingBaseplate = Workspace:FindFirstChild("Baseplate")
	if existingBaseplate then
		existingBaseplate:Destroy()
	end

	local worldFolder = Instance.new("Folder")
	worldFolder.Name = "BillionaireWorld"
	worldFolder.Parent = Workspace

	-- Expansive emerald-slate ground surrounding the Starter District
	createPart({
		Name = "DistrictGround",
		Size = Vector3.new(600, 4, 420),
		Position = Vector3.new(0, -2.55, 0),
		Color = Color3.fromRGB(28, 44, 58),
		Material = Enum.Material.Grass,
		Parent = worldFolder,
	})

	-- Main Starter Boulevard (runs East-West along Z = 0)
	createPart({
		Name = "StarterBoulevard",
		Size = Vector3.new(440, 0.5, 28),
		Position = Vector3.new(0, -0.35, 0),
		Color = Color3.fromRGB(22, 30, 46),
		Material = Enum.Material.Asphalt,
		Parent = worldFolder,
	})

	-- Boulevard center dashed lane lines
	for x = -190, 190, 24 do
		createPart({
			Name = "LaneDash",
			Size = Vector3.new(12, 0.08, 0.6),
			Position = Vector3.new(x, -0.08, 0),
			Color = Color3.fromRGB(245, 185, 66),
			CanCollide = false,
			Parent = worldFolder,
		})
	end

	-- Sidewalks along north and south edges of the boulevard
	for _, zSide in ipairs({ -18, 18 }) do
		createPart({
			Name = "Sidewalk",
			Size = Vector3.new(440, 0.6, 8),
			Position = Vector3.new(0, -0.25, zSide),
			Color = Color3.fromRGB(203, 213, 225),
			Material = Enum.Material.Concrete,
			Parent = worldFolder,
		})
	end

	-- Central Welcome Plaza & SpawnLocation
	createPart({
		Name = "WelcomePlaza",
		Size = Vector3.new(32, 0.65, 32),
		Position = Vector3.new(0, -0.22, 0),
		Color = Color3.fromRGB(18, 28, 48),
		Material = Enum.Material.Marble,
		Parent = worldFolder,
	})
	local spawnLoc = Instance.new("SpawnLocation")
	spawnLoc.Name = "StarterDistrictSpawn"
	spawnLoc.Size = Vector3.new(12, 0.5, 12)
	spawnLoc.Position = Vector3.new(0, 0.2, 0)
	spawnLoc.Anchored = true
	spawnLoc.Color = Color3.fromRGB(56, 189, 248)
	spawnLoc.Material = Enum.Material.Neon
	spawnLoc.Transparency = 0.65
	spawnLoc.Neutral = true
	spawnLoc.Parent = worldFolder

	-- Streetlamps along the boulevard
	for x = -165, 165, 55 do
		for _, zPos in ipairs({ -20, 20 }) do
			createPart({
				Name = "BoulevardLampPole",
				Size = Vector3.new(0.6, 14, 0.6),
				Position = Vector3.new(x, 7, zPos),
				Color = Color3.fromRGB(18, 28, 48),
				Material = Enum.Material.Metal,
				Parent = worldFolder,
			})
			local bulb = createPart({
				Name = "BoulevardLampGlow",
				Size = Vector3.new(1.5, 1.5, 1.5),
				Position = Vector3.new(x, 14.2, zPos),
				Color = Color3.fromRGB(56, 189, 248),
				Material = Enum.Material.Neon,
				Parent = worldFolder,
			})
			local light = Instance.new("PointLight")
			light.Color = Color3.fromRGB(186, 230, 253)
			light.Brightness = 1.2
			light.Range = 36
			light.Parent = bulb
		end
	end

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

				-- District Billboard Sign
				local bb = Instance.new("BillboardGui")
				bb.Size = UDim2.fromOffset(260, 70)
				bb.StudsOffset = Vector3.new(0, 26, 0)
				bb.MaxDistance = 350
				bb.Parent = spire

				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.fromScale(1, 1)
				lbl.BackgroundColor3 = Color3.fromRGB(11, 18, 33)
				lbl.BackgroundTransparency = 0.15
				lbl.Text = string.upper(dDef.Name) .. "\n" .. dDef.LandmarkName
				lbl.TextColor3 = accent
				lbl.Font = Enum.Font.GothamBold
				lbl.TextSize = 15
				lbl.Parent = bb

				local corner = Instance.new("UICorner")
				corner.CornerRadius = UDim.new(0, 10)
				corner.Parent = lbl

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
	createPart({
		Name = "GrandAvenueExtension",
		Size = Vector3.new(600, 0.45, 24),
		Position = Vector3.new(0, -0.38, 0),
		Color = Color3.fromRGB(22, 30, 46),
		Material = Enum.Material.Asphalt,
		Parent = roadsFolder,
	})
	-- North-South Cross Avenues connecting Tech/Entertainment (-210) & International/Luxury (+210)
	for _, xAve in ipairs({ -180, 0, 180 }) do
		createPart({
			Name = "NorthSouthAvenue_" .. tostring(xAve),
			Size = Vector3.new(20, 0.45, 440),
			Position = Vector3.new(xAve, -0.4, 0),
			Color = Color3.fromRGB(22, 30, 46),
			Material = Enum.Material.Asphalt,
			Parent = roadsFolder,
		})
	end

	-- AVERON Starter Residential Neighbourhood (Z = +148): Community Shelter, Oakview Starter Apartments, Midtown Lofts, Sovereign Villa
	local resFolder = Instance.new("Folder")
	resFolder.Name = "AveronResidentialDistrict"
	resFolder.Parent = worldFolder

	createPart({
		Name = "ResidentialBoulevard",
		Size = Vector3.new(360, 0.45, 18),
		Position = Vector3.new(0, -0.36, 128),
		Color = Color3.fromRGB(22, 30, 46),
		Material = Enum.Material.Asphalt,
		Parent = resFolder,
	})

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

		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(240, 56)
		bb.StudsOffset = Vector3.new(0, 4.5, 0)
		bb.MaxDistance = 220
		bb.Parent = roof

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundColor3 = Color3.fromRGB(11, 18, 33)
		lbl.BackgroundTransparency = 0.14
		lbl.Text = label
		lbl.TextColor3 = accent
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 14
		lbl.Parent = bb
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 8)
		c.Parent = lbl
	end

	buildCivicBuilding("AveronCommunityShelter", "AVERON COMMUNITY SHELTER\nFree Transitional Support", Vector3.new(-120, 0, 152), Vector3.new(30, 12, 24), Color3.fromRGB(16, 185, 129))
	buildCivicBuilding("OakviewStarterApartments", "OAKVIEW STARTER APARTMENTS\nYour AVERON Residence", Vector3.new(-45, 0, 152), Vector3.new(34, 18, 24), Color3.fromRGB(56, 189, 248))
	buildCivicBuilding("MidtownExecutiveLofts", "MIDTOWN EXECUTIVE LOFTS\nModern City Living", Vector3.new(45, 0, 152), Vector3.new(34, 22, 24), Color3.fromRGB(139, 92, 246))
	buildCivicBuilding("AveronCentralBank", "AVERON CENTRAL BANK\nBanking & Financial Services", Vector3.new(120, 0, 152), Vector3.new(36, 20, 26), Color3.fromRGB(245, 185, 66))
	buildCivicBuilding("AveronStockExchange", "AVERON STOCK EXCHANGE (ASX)\nFictional Equities & Market Hall", Vector3.new(0, 0, -152), Vector3.new(44, 24, 26), Color3.fromRGB(245, 185, 66))

	-- Furnished Modern Interior inside Oakview Starter Apartments (inspired by skyline apartment moodboard)
	local InteractionService = require(script.Parent.InteractionService)
	local aptFolder = Instance.new("Folder")
	aptFolder.Name = "OakviewApartmentInterior"
	aptFolder.Parent = worldFolder
	local aptOrigin = Vector3.new(-45, 0.5, 152)

	-- Warm herringbone-style hardwood flooring
	createPart({ Name = "HardwoodFloor", Size = Vector3.new(31.5, 0.2, 21.5), Position = aptOrigin + Vector3.new(0, 0.1, 0), Color = Color3.fromRGB(138, 92, 54), Material = Enum.Material.WoodPlanks, Parent = aptFolder })
	-- Panoramic floor-to-ceiling tinted glass window along front facade
	createPart({ Name = "PanoramicWindowLeft", Size = Vector3.new(10, 11, 0.4), Position = aptOrigin + Vector3.new(-10, 5.6, -11.6), Color = Color3.fromRGB(140, 195, 235), Material = Enum.Material.Glass, Transparency = 0.65, Parent = aptFolder })
	createPart({ Name = "PanoramicWindowRight", Size = Vector3.new(10, 11, 0.4), Position = aptOrigin + Vector3.new(10, 5.6, -11.6), Color = Color3.fromRGB(140, 195, 235), Material = Enum.Material.Glass, Transparency = 0.65, Parent = aptFolder })
	-- Interactive sliding glass entrance door
	local aptDoor = createPart({ Name = "ApartmentDoor", Size = Vector3.new(6, 9, 0.45), Position = aptOrigin + Vector3.new(0, 4.6, -11.6), Color = Color3.fromRGB(56, 189, 248), Material = Enum.Material.Glass, Transparency = 0.25, Parent = aptFolder })
	InteractionService.AttachDoor(aptDoor, "Oakview Apartment Door")

	-- Lounge Area: L-Shaped Sofa + Walnut Media Wall & TV
	local sofaBase = createPart({ Name = "LoungeSofa", Size = Vector3.new(9, 1.8, 3.4), Position = aptOrigin + Vector3.new(-7.5, 1.1, 1.5), Color = Color3.fromRGB(68, 56, 48), Material = Enum.Material.Fabric, Parent = aptFolder })
	createPart({ Name = "LoungeSofaSide", Size = Vector3.new(3.2, 1.8, 6.2), Position = aptOrigin + Vector3.new(-10.4, 1.1, -1.5), Color = Color3.fromRGB(68, 56, 48), Material = Enum.Material.Fabric, Parent = aptFolder })
	createPart({ Name = "CoffeeTable", Size = Vector3.new(4.8, 1.1, 2.8), Position = aptOrigin + Vector3.new(-6.2, 0.75, -2.2), Color = Color3.fromRGB(185, 210, 230), Material = Enum.Material.Glass, Transparency = 0.35, Parent = aptFolder })
	InteractionService.AttachSeatFurniture(sofaBase, "Skyline Lounge Sofa", 20)

	createPart({ Name = "WalnutTvPanel", Size = Vector3.new(8.5, 5.5, 0.5), Position = aptOrigin + Vector3.new(-7.5, 5.2, 10.6), Color = Color3.fromRGB(156, 102, 54), Material = Enum.Material.Wood, Parent = aptFolder })
	createPart({ Name = "SmartTvScreen", Size = Vector3.new(6.4, 3.6, 0.2), Position = aptOrigin + Vector3.new(-7.5, 5.4, 10.2), Color = Color3.fromRGB(18, 24, 38), Material = Enum.Material.SmoothPlastic, Parent = aptFolder })

	-- Bedroom Suite: Rug + Platform Bed + Warm Pendant Glow
	createPart({ Name = "SuiteRug", Size = Vector3.new(10, 0.12, 9.5), Position = aptOrigin + Vector3.new(8.5, 0.26, 4.5), Color = Color3.fromRGB(226, 222, 214), Material = Enum.Material.Fabric, Parent = aptFolder })
	local bedFrame = createPart({ Name = "SuiteKingBed", Size = Vector3.new(7.4, 2.0, 8.2), Position = aptOrigin + Vector3.new(8.5, 1.2, 5.2), Color = Color3.fromRGB(240, 242, 246), Material = Enum.Material.Fabric, Parent = aptFolder })
	createPart({ Name = "BedHeadboard", Size = Vector3.new(8.2, 4.4, 0.6), Position = aptOrigin + Vector3.new(8.5, 2.4, 9.5), Color = Color3.fromRGB(48, 42, 38), Material = Enum.Material.Wood, Parent = aptFolder })
	InteractionService.AttachSeatFurniture(bedFrame, "Herringbone Suite Bed", 45)

	-- Home Workstation Desk (Computer interaction) + Personal Storage Closet
	local desk = createPart({ Name = "HomeWorkstation", Size = Vector3.new(5.5, 2.6, 2.6), Position = aptOrigin + Vector3.new(10.5, 1.5, -5.5), Color = Color3.fromRGB(92, 62, 38), Material = Enum.Material.Wood, Parent = aptFolder })
	createPart({ Name = "WorkstationMonitor", Size = Vector3.new(3.2, 1.8, 0.2), Position = aptOrigin + Vector3.new(10.5, 3.8, -5.8), Color = Color3.fromRGB(56, 189, 248), Material = Enum.Material.Neon, Parent = aptFolder })
	InteractionService.AttachComputer(desk, "AVERON Home Workstation")

	local closet = createPart({ Name = "HomeStorageCloset", Size = Vector3.new(4.2, 7.5, 2.2), Position = aptOrigin + Vector3.new(0, 3.9, 10.2), Color = Color3.fromRGB(36, 44, 62), Material = Enum.Material.Wood, Parent = aptFolder })
	InteractionService.AttachStorage(closet, "Personal Home Storage")

	-- Warm Architectural Ceiling Lighting
	local ceilingLight = createPart({ Name = "WarmCeilingLight", Size = Vector3.new(4, 0.3, 4), Position = aptOrigin + Vector3.new(0, 16.5, 0), Color = Color3.fromRGB(255, 232, 196), Material = Enum.Material.Neon, Parent = aptFolder })
	local ptLight = Instance.new("PointLight")
	ptLight.Color = Color3.fromRGB(255, 228, 190)
	ptLight.Brightness = 1.6
	ptLight.Range = 36
	ptLight.Parent = ceilingLight

	-- Lightweight Social NPC Hubs (anchored CFrame avatars with ProximityPrompt -> opens Smartphone Contacts)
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
			local m = Instance.new("Model")
			m.Name = "NPC_" .. npcId
			m.Parent = npcFolder

			local torso = createPart({
				Name = "Torso",
				Size = Vector3.new(2, 2.6, 1.2),
				Position = pos + Vector3.new(0, 1.1, 0),
				Color = accent,
				Material = Enum.Material.SmoothPlastic,
				Parent = m,
			})
			createPart({
				Name = "Legs",
				Size = Vector3.new(1.8, 2.2, 1.1),
				Position = pos + Vector3.new(0, -1.3, 0),
				Color = Color3.fromRGB(26, 40, 68),
				Parent = m,
			})
			local head = createPart({
				Name = "Head",
				Size = Vector3.new(1.4, 1.4, 1.4),
				Position = pos + Vector3.new(0, 3.1, 0),
				Color = Color3.fromRGB(235, 205, 180),
				Parent = m,
			})
			head.Shape = Enum.PartType.Ball

			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(170, 42)
			bb.StudsOffset = Vector3.new(0, 2.4, 0)
			bb.MaxDistance = 70
			bb.Parent = head

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.fromScale(1, 1)
			lbl.BackgroundColor3 = Color3.fromRGB(11, 18, 33)
			lbl.BackgroundTransparency = 0.2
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
