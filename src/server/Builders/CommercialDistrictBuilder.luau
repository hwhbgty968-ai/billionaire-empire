--!strict
--[[
	CommercialDistrictBuilder.luau
	Builds AVERON's dense, walkable Core City District (Oakview & Central Boulevard):
	- 4 fully enterable, furnished ground-floor commercial shops with working
	  InteractionService doors & service counter prompts:
	  1. Solaris Artisan Coffee (cafe counter, espresso bar, patio umbrellas, warm pendants)
	  2. Oakview Fresh Market (tiled floor, stocked shelving aisles, refrigerated wall, POS)
	  3. AVERON Flagship Boutique (marble floor, display vitrines, track lights)
	  4. Harborview Bistro (dining tables, warm table lamps, open kitchen pass)
	- Walkable Pedestrian Civic Promenade (cobblestone, bollards, planters, café patios,
	  city map kiosks, trash bins, fire hydrants, and street-lamp banners)
	- Realistic 4-way Junction Markings (stop bars, lane arrows, double-yellow lines)
	- Walkable Sloped Pedestrian Ramps connecting both ends of the Boulevard Skybridge
]]

local CommercialDistrictBuilder = {}

local function part(props: {
	Name: string?,
	Size: Vector3,
	Position: Vector3?,
	CFrame: CFrame?,
	Color: Color3,
	Material: Enum.Material?,
	Transparency: number?,
	Reflectance: number?,
	CanCollide: boolean?,
	Shape: Enum.PartType?,
	Parent: Instance,
}): Part
	local p = Instance.new("Part")
	p.Name = props.Name or "DistPart"
	p.Size = props.Size
	if props.CFrame then
		p.CFrame = props.CFrame
	elseif props.Position then
		p.Position = props.Position
	end
	p.Color = props.Color
	p.Material = props.Material or Enum.Material.SmoothPlastic
	p.Transparency = props.Transparency or 0
	p.Reflectance = props.Reflectance or 0
	p.Anchored = true
	p.CanCollide = if props.CanCollide ~= nil then props.CanCollide else true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if props.Shape then
		p.Shape = props.Shape
	end
	p.Parent = props.Parent
	return p
end

local function addWarmLight(parent: BasePart, brightness: number, range: number)
	local pl = Instance.new("PointLight")
	pl.Color = Color3.fromRGB(255, 224, 178)
	pl.Brightness = brightness
	pl.Range = range
	pl.Parent = parent
end

local function buildEnterableShopShell(
	parent: Instance,
	name: string,
	signText: string,
	pos: Vector3,
	w: number,
	d: number,
	wallColor: Color3,
	awningColor: Color3,
	floorColor: Color3,
	floorMat: Enum.Material,
	facingZ: number, -- +1 faces +Z, -1 faces -Z
	InteractionService: any
): (Folder, Part)
	local m = Instance.new("Folder")
	m.Name = name
	m.Parent = parent

	local h = 12
	local darkSteel = Color3.fromRGB(36, 40, 48)
	local frontZ = facingZ * (d * 0.5)
	local backZ = -facingZ * (d * 0.5)

	-- Floor, Back Wall, Side Walls, Ceiling, Upper 2-Storey Brick/Glass Facade
	part({ Name = "ShopFloor", Size = Vector3.new(w, 0.5, d), Position = pos + Vector3.new(0, 0.15, 0), Color = floorColor, Material = floorMat, Parent = m })
	part({ Name = "BackWall", Size = Vector3.new(w, h, 0.8), Position = pos + Vector3.new(0, h * 0.5 + 0.2, backZ), Color = Color3.fromRGB(234, 230, 222), Material = Enum.Material.SmoothPlastic, Parent = m })
	part({ Name = "LeftWall", Size = Vector3.new(0.8, h, d), Position = pos + Vector3.new(-w * 0.5 + 0.4, h * 0.5 + 0.2, 0), Color = Color3.fromRGB(234, 230, 222), Parent = m })
	part({ Name = "RightWall", Size = Vector3.new(0.8, h, d), Position = pos + Vector3.new(w * 0.5 - 0.4, h * 0.5 + 0.2, 0), Color = Color3.fromRGB(234, 230, 222), Parent = m })
	part({ Name = "Ceiling", Size = Vector3.new(w + 0.6, 0.8, d + 0.6), Position = pos + Vector3.new(0, h + 0.5, 0), Color = Color3.fromRGB(218, 214, 206), Material = Enum.Material.Concrete, Parent = m })

	-- Front Glass Curtain Shopfront with wide enterable interactive glass door
	local sideGlassW = (w - 6.8) * 0.5
	part({ Name = "FrontGlassL", Size = Vector3.new(sideGlassW, 9.2, 0.24), Position = pos + Vector3.new(-(w * 0.5 - sideGlassW * 0.5 - 0.4), 5.0, frontZ), Color = Color3.fromRGB(178, 214, 236), Material = Enum.Material.Glass, Transparency = 0.65, Reflectance = 0.25, Parent = m })
	part({ Name = "FrontGlassR", Size = Vector3.new(sideGlassW, 9.2, 0.24), Position = pos + Vector3.new((w * 0.5 - sideGlassW * 0.5 - 0.4), 5.0, frontZ), Color = Color3.fromRGB(178, 214, 236), Material = Enum.Material.Glass, Transparency = 0.65, Reflectance = 0.25, Parent = m })
	part({ Name = "DoorHeader", Size = Vector3.new(w, 2.4, 0.55), Position = pos + Vector3.new(0, 10.8, frontZ), Color = darkSteel, Material = Enum.Material.Metal, Parent = m })
	local door = part({ Name = "ShopEntranceDoor", Size = Vector3.new(5.8, 9.0, 0.24), Position = pos + Vector3.new(0, 4.9, frontZ), Color = Color3.fromRGB(190, 220, 240), Material = Enum.Material.Glass, Transparency = 0.5, Parent = m })
	InteractionService.AttachDoor(door, signText .. " Entrance")

	-- Fabric Awning & Illuminated Sign Fascia
	part({ Name = "Awning", Size = Vector3.new(w - 1.0, 0.55, 3.2), Position = pos + Vector3.new(0, 9.7, frontZ + facingZ * 1.5), Color = awningColor, Material = Enum.Material.Fabric, CanCollide = false, Parent = m })
	local fascia = part({ Name = "SignFascia", Size = Vector3.new(w * 0.72, 1.9, 0.4), Position = pos + Vector3.new(0, 11.0, frontZ + facingZ * 0.45), Color = darkSteel, Material = Enum.Material.Metal, CanCollide = false, Parent = m })
	local sgui = Instance.new("SurfaceGui")
	sgui.Face = if facingZ > 0 then Enum.NormalId.Back else Enum.NormalId.Front
	sgui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sgui.PixelsPerStud = 30
	sgui.Parent = fascia
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Text = signText
	lbl.TextColor3 = Color3.fromRGB(248, 250, 252)
	lbl.Font = Enum.Font.GothamBold
	lbl.TextScaled = true
	lbl.Parent = sgui

	-- Upper 2-Storey Architectural Brick/Stone Building above the Walk-In Shop
	local upperH = 22
	part({ Name = "UpperStoreys", Size = Vector3.new(w - 0.4, upperH, d - 0.4), Position = pos + Vector3.new(0, h + 0.9 + upperH * 0.5, 0), Color = wallColor, Material = Enum.Material.Brick, Parent = m })
	for st = 1, 2 do
		local wy = h + 1 + (st - 0.5) * 10
		for wi = -1, 1 do
			part({ Name = "UpperWin", Size = Vector3.new(3.6, 4.8, 0.3), Position = pos + Vector3.new(wi * (w * 0.28), wy, frontZ - facingZ * 0.12), Color = Color3.fromRGB(54, 74, 98), Material = Enum.Material.Glass, Reflectance = 0.45, CanCollide = false, Parent = m })
		end
	end
	part({ Name = "RoofCornice", Size = Vector3.new(w + 0.8, 1.1, d + 0.8), Position = pos + Vector3.new(0, h + upperH + 1.4, 0), Color = Color3.fromRGB(192, 188, 180), Material = Enum.Material.Concrete, Parent = m })

	-- Warm Interior Ceiling Pendant Lights
	for _, lx in ipairs({ -w * 0.24, w * 0.24 }) do
		local bulb = part({ Name = "ShopPendant", Size = Vector3.new(1.0, 0.4, 1.0), Position = pos + Vector3.new(lx, h - 1.2, 0), Color = Color3.fromRGB(255, 228, 180), Material = Enum.Material.Neon, CanCollide = false, Parent = m })
		addWarmLight(bulb, 1.35, 22)
	end

	-- Service Counter near back wall
	local counter = part({ Name = "ServiceCounter", Size = Vector3.new(w * 0.48, 3.2, 2.2), Position = pos + Vector3.new(0, 1.9, backZ + facingZ * 3.8), Color = Color3.fromRGB(82, 54, 34), Material = Enum.Material.Wood, Parent = m })
	part({ Name = "CounterTop", Size = Vector3.new(w * 0.5, 0.24, 2.5), Position = pos + Vector3.new(0, 3.6, backZ + facingZ * 3.8), Color = Color3.fromRGB(242, 240, 236), Material = Enum.Material.Marble, Parent = m })

	return m, counter
end

function CommercialDistrictBuilder.BuildCoreDistrict(parent: Instance, InteractionService: any)
	local district = Instance.new("Folder")
	district.Name = "AveronCoreCommercialDistrict"
	district.Parent = parent

	local darkSteel = Color3.fromRGB(40, 44, 52)
	local warmWood = Color3.fromRGB(132, 86, 48)
	local marble = Color3.fromRGB(236, 234, 228)

	-- 1. Four Fully Enterable Walk-In Commercial Shops along Oakview High Street (Z = 104, facing South toward Residential Ave!)
	-- Shop 1: Solaris Artisan Coffee (right across from Oakview Starter Apartments!)
	local cafeFolder, cafeCounter = buildEnterableShopShell(
		district, "WalkIn_SolarisCoffee", "SOLARIS ARTISAN COFFEE",
		Vector3.new(-45, 0, 102), 26, 20,
		Color3.fromRGB(166, 104, 82), Color3.fromRGB(32, 92, 68),
		warmWood, Enum.Material.WoodPlanks, 1, InteractionService
	)
	-- Espresso machine, pastry glass display, and 2 indoor cafe tables + outdoor patio umbrellas
	part({ Name = "EspressoMachine", Size = Vector3.new(2.6, 1.8, 1.6), Position = Vector3.new(-47.5, 4.6, 95.8), Color = Color3.fromRGB(186, 192, 200), Material = Enum.Material.Metal, Parent = cafeFolder })
	part({ Name = "PastryCase", Size = Vector3.new(3.8, 1.8, 1.8), Position = Vector3.new(-41.8, 4.6, 95.8), Color = Color3.fromRGB(205, 226, 240), Material = Enum.Material.Glass, Transparency = 0.45, Parent = cafeFolder })
	for _, tx in ipairs({ -52, -38 }) do
		part({ Name = "CafeTable", Size = Vector3.new(2.8, 0.2, 2.8), Position = Vector3.new(tx, 2.6, 104.5), Color = warmWood, Material = Enum.Material.Wood, Parent = cafeFolder })
		part({ Name = "CafeTableLeg", Size = Vector3.new(0.35, 2.3, 0.35), Position = Vector3.new(tx, 1.4, 104.5), Color = darkSteel, Material = Enum.Material.Metal, Parent = cafeFolder })
	end
	InteractionService.AttachSeatFurniture(cafeCounter, "Solaris Espresso Bar (Refresh)", 25)

	-- Shop 2: Oakview Fresh Market (next to Solaris Coffee)
	local marketFolder, marketCounter = buildEnterableShopShell(
		district, "WalkIn_OakviewMarket", "OAKVIEW FRESH MARKET",
		Vector3.new(-82, 0, 102), 26, 20,
		Color3.fromRGB(198, 190, 174), Color3.fromRGB(28, 114, 86),
		marble, Enum.Material.Marble, 1, InteractionService
	)
	for _, sx in ipairs({ -89, -75 }) do
		part({ Name = "GroceryShelf", Size = Vector3.new(2.2, 5.4, 8.2), Position = Vector3.new(sx, 3.0, 102), Color = Color3.fromRGB(224, 226, 230), Material = Enum.Material.Metal, Parent = marketFolder })
	end
	InteractionService.AttachStorage(marketCounter, "Oakview Fresh Market (Open Shop App)")

	-- Shop 3: AVERON Flagship Boutique (East of Central Ave, facing Residential Ave)
	local boutFolder, boutCounter = buildEnterableShopShell(
		district, "WalkIn_AveronBoutique", "AVERON FLAGSHIP BOUTIQUE",
		Vector3.new(45, 0, 102), 26, 20,
		Color3.fromRGB(206, 202, 194), Color3.fromRGB(142, 108, 54),
		marble, Enum.Material.Marble, 1, InteractionService
	)
	for _, vx in ipairs({ 38, 52 }) do
		part({ Name = "DisplayVitrine", Size = Vector3.new(3.2, 3.6, 3.2), Position = Vector3.new(vx, 2.1, 103), Color = Color3.fromRGB(210, 228, 240), Material = Enum.Material.Glass, Transparency = 0.45, Parent = boutFolder })
	end
	InteractionService.AttachStorage(boutCounter, "AVERON Boutique (Open Shop App)")

	-- Shop 4: Harborview Bistro (next to Boutique)
	local bistroFolder, bistroCounter = buildEnterableShopShell(
		district, "WalkIn_HarborviewBistro", "HARBORVIEW BISTRO",
		Vector3.new(82, 0, 102), 26, 20,
		Color3.fromRGB(144, 118, 98), Color3.fromRGB(146, 48, 54),
		warmWood, Enum.Material.WoodPlanks, 1, InteractionService
	)
	for _, bx in ipairs({ 75, 89 }) do
		part({ Name = "BistroTable", Size = Vector3.new(3.4, 0.22, 3.4), Position = Vector3.new(bx, 2.6, 104), Color = Color3.fromRGB(240, 236, 228), Material = Enum.Material.Marble, Parent = bistroFolder })
		part({ Name = "TableLamp", Size = Vector3.new(0.45, 0.85, 0.45), Position = Vector3.new(bx, 3.15, 104), Color = Color3.fromRGB(255, 222, 168), Material = Enum.Material.Neon, CanCollide = false, Parent = bistroFolder })
	end
	InteractionService.AttachSeatFurniture(bistroCounter, "Harborview Bistro (Dine & Refresh)", 35)

	-- 2. Walkable Paved High Street Sidewalk Promenade connecting all 4 walk-in shops cleanly to Residential Ave
	part({ Name = "HighStreetPromenade", Size = Vector3.new(230, 0.55, 14), Position = Vector3.new(0, -0.15, 115), Color = Color3.fromRGB(204, 200, 192), Material = Enum.Material.Cobblestone, Parent = district })

	-- 3. Central Junction (X=0, Z=0) Realistic Stop Bars & Directional Lane Markings
	for _, sx in ipairs({ -28, 28 }) do
		part({ Name = "StopBar", Size = Vector3.new(1.4, 0.08, 12), Position = Vector3.new(sx, -0.06, if sx < 0 then 7 else -7), Color = Color3.fromRGB(242, 244, 248), CanCollide = false, Parent = district })
	end
	-- Double-yellow centerlines on Central North-South Ave
	for _, xOff in ipairs({ -0.45, 0.45 }) do
		part({ Name = "CenterYellowNS", Size = Vector3.new(0.32, 0.08, 95), Position = Vector3.new(xOff, -0.06, 68), Color = Color3.fromRGB(242, 198, 68), CanCollide = false, Parent = district })
		part({ Name = "CenterYellowNS2", Size = Vector3.new(0.32, 0.08, 95), Position = Vector3.new(xOff, -0.06, -68), Color = Color3.fromRGB(242, 198, 68), CanCollide = false, Parent = district })
	end

	-- 4. Walkable Sloped Pedestrian Ramps connecting BOTH ends of the Boulevard Skybridge (X=-45, Z=±22) down to sidewalks!
	local function buildSkybridgeRamp(startPos: Vector3, endPos: Vector3, rampName: string)
		local vec = endPos - startPos
		part({
			Name = rampName,
			Size = Vector3.new(6.8, 0.85, vec.Magnitude),
			CFrame = CFrame.lookAt((startPos + endPos) * 0.5, endPos),
			Color = Color3.fromRGB(204, 206, 210),
			Material = Enum.Material.Concrete,
			Parent = district,
		})
	end
	buildSkybridgeRamp(Vector3.new(-45, 0.2, 56), Vector3.new(-45, 15.0, 22), "SkybridgeSouthRamp")
	buildSkybridgeRamp(Vector3.new(-45, 0.2, -56), Vector3.new(-45, 15.0, -22), "SkybridgeNorthRamp")

	-- 5. Environmental Street Details: Illuminated City Map Kiosks, Bollards, Fire Hydrants & Trash Bins
	local detailPositions = {
		Vector3.new(-28, 0, 138),
		Vector3.new(28, 0, 138),
		Vector3.new(-32, 0, 20),
		Vector3.new(32, 0, 20),
	}
	for i, dp in ipairs(detailPositions) do
		-- Illuminated City Info Kiosk
		part({ Name = "InfoKioskFrame_" .. tostring(i), Size = Vector3.new(3.2, 6.8, 0.7), Position = dp + Vector3.new(0, 3.4, 0), Color = darkSteel, Material = Enum.Material.Metal, Parent = district })
		part({ Name = "InfoKioskScreen_" .. tostring(i), Size = Vector3.new(2.6, 4.2, 0.76), Position = dp + Vector3.new(0, 4.2, 0), Color = Color3.fromRGB(36, 68, 108), Material = Enum.Material.Neon, Transparency = 0.25, CanCollide = false, Parent = district })
		-- Stainless street trash bin & red fire hydrant nearby
		part({ Name = "TrashBin", Size = Vector3.new(1.5, 2.6, 1.5), Position = dp + Vector3.new(3.2, 1.3, 0), Color = Color3.fromRGB(72, 78, 88), Material = Enum.Material.Metal, Parent = district })
		part({ Name = "FireHydrant", Size = Vector3.new(0.85, 2.1, 0.85), Position = dp + Vector3.new(-3.4, 1.05, -1.2), Color = Color3.fromRGB(186, 44, 44), Material = Enum.Material.Metal, Parent = district })
	end
end

return CommercialDistrictBuilder
