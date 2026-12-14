--!strict
--[[
	ApartmentInteriorBuilder.luau
	High-detail architectural interior for Oakview Residences (4-zone luxury layout):
	1. Living Lounge: Multi-cushion L-sofa, marble/glass coffee table w/ art books & vase,
	   backlit architectural stone TV wall, soundbar, brass arc floor lamp, walnut credenza.
	2. Designer Kitchen: Marble waterfall island, 3 padded barstools, recessed sink & faucet,
	   induction cooktop, brushed-steel fridge, walnut cabinets w/ brass pulls, under-cabinet LED.
	3. Bedroom Suite: Upholstered platform bed, duvet + folded throw + 4 pillows, fluted walnut
	   headboard wall w/ cove lighting, nightstands, matte-black pendant lamps, framed art, rug.
	4. En-Suite Bathroom Alcove: Marble tile floor, frameless glass walk-in shower w/ rain head,
	   floating marble vanity w/ backlit round LED mirror.
	5. Architectural Shell: Floor-to-ceiling black aluminum mullion windows, roller blinds,
	   pleated side curtains, recessed ceiling downlights + linear LED strip, executive desk.
]]

local ApartmentInteriorBuilder = {}

local function part(props: {
	Name: string?,
	Size: Vector3,
	Position: Vector3,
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
	p.Name = props.Name or "IntPart"
	p.Size = props.Size
	if props.CFrame then
		p.CFrame = props.CFrame
	else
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

local function addWarmSpot(parent: BasePart, brightness: number, range: number, angle: number?)
	local sl = Instance.new("SpotLight")
	sl.Face = Enum.NormalId.Bottom
	sl.Color = Color3.fromRGB(255, 224, 182)
	sl.Brightness = brightness
	sl.Range = range
	sl.Angle = angle or 78
	sl.Shadows = true
	sl.Parent = parent
end

function ApartmentInteriorBuilder.BuildOakviewApartment(parent: Instance, origin: Vector3, InteractionService: any)
	local folder = Instance.new("Folder")
	folder.Name = "OakviewApartmentInterior"
	folder.Parent = parent

	local warmWood = Color3.fromRGB(134, 86, 48)
	local darkWalnut = Color3.fromRGB(72, 46, 28)
	local plasterWall = Color3.fromRGB(236, 232, 224)
	local darkCharcoal = Color3.fromRGB(30, 32, 36)
	local sofaTaupe = Color3.fromRGB(92, 80, 68)
	local cushionLight = Color3.fromRGB(122, 108, 94)
	local linenWhite = Color3.fromRGB(244, 242, 238)
	local marbleWhite = Color3.fromRGB(242, 240, 236)
	local chromeSilver = Color3.fromRGB(196, 202, 210)
	local brassGold = Color3.fromRGB(212, 178, 104)
	local warmLed = Color3.fromRGB(255, 226, 178)

	-- 1. Warm Hardwood Floor + Plaster Wall Linings + Baseboards + Crown Trim
	part({ Name = "HardwoodFloor", Size = Vector3.new(31.6, 0.25, 21.6), Position = origin + Vector3.new(0, 0.12, 0), Color = warmWood, Material = Enum.Material.WoodPlanks, Parent = folder })
	part({ Name = "InnerWallBack", Size = Vector3.new(31.4, 16.5, 0.35), Position = origin + Vector3.new(0, 8.5, 10.6), Color = plasterWall, Material = Enum.Material.SmoothPlastic, Parent = folder })
	part({ Name = "InnerWallLeft", Size = Vector3.new(0.35, 16.5, 21.4), Position = origin + Vector3.new(-15.5, 8.5, 0), Color = plasterWall, Material = Enum.Material.SmoothPlastic, Parent = folder })
	part({ Name = "InnerWallRight", Size = Vector3.new(0.35, 16.5, 21.4), Position = origin + Vector3.new(15.5, 8.5, 0), Color = plasterWall, Material = Enum.Material.SmoothPlastic, Parent = folder })
	part({ Name = "BaseboardBack", Size = Vector3.new(31.2, 0.55, 0.18), Position = origin + Vector3.new(0, 0.5, 10.38), Color = darkWalnut, Material = Enum.Material.Wood, CanCollide = false, Parent = folder })
	part({ Name = "BaseboardLeft", Size = Vector3.new(0.18, 0.55, 21.0), Position = origin + Vector3.new(-15.25, 0.5, 0), Color = darkWalnut, Material = Enum.Material.Wood, CanCollide = false, Parent = folder })
	part({ Name = "BaseboardRight", Size = Vector3.new(0.18, 0.55, 21.0), Position = origin + Vector3.new(15.25, 0.5, 0), Color = darkWalnut, Material = Enum.Material.Wood, CanCollide = false, Parent = folder })

	-- 2. Floor-to-Ceiling Black Aluminum Mullion Panoramic Window Wall + Roller Blinds + Curtains
	local winZ = -11.5
	part({ Name = "WindowHeader", Size = Vector3.new(31.6, 2.2, 1.0), Position = origin + Vector3.new(0, 15.6, winZ), Color = plasterWall, Parent = folder })
	part({ Name = "RollerBlindLeft", Size = Vector3.new(11.8, 1.5, 0.32), Position = origin + Vector3.new(-9.5, 13.75, winZ + 0.35), Color = Color3.fromRGB(48, 40, 36), Material = Enum.Material.Fabric, CanCollide = false, Parent = folder })
	part({ Name = "RollerBlindRight", Size = Vector3.new(11.8, 1.5, 0.32), Position = origin + Vector3.new(9.5, 13.75, winZ + 0.35), Color = Color3.fromRGB(48, 40, 36), Material = Enum.Material.Fabric, CanCollide = false, Parent = folder })
	part({ Name = "GlassLeft", Size = Vector3.new(11.6, 13.6, 0.16), Position = origin + Vector3.new(-9.6, 7.1, winZ), Color = Color3.fromRGB(168, 206, 232), Material = Enum.Material.Glass, Transparency = 0.74, Reflectance = 0.25, Parent = folder })
	part({ Name = "GlassRight", Size = Vector3.new(11.6, 13.6, 0.16), Position = origin + Vector3.new(9.6, 7.1, winZ), Color = Color3.fromRGB(168, 206, 232), Material = Enum.Material.Glass, Transparency = 0.74, Reflectance = 0.25, Parent = folder })
	for _, mx in ipairs({ -15.3, -11.4, -7.6, -3.7, 3.7, 7.6, 11.4, 15.3 }) do
		part({ Name = "MullionV", Size = Vector3.new(0.26, 14.4, 0.42), Position = origin + Vector3.new(mx, 7.3, winZ), Color = darkCharcoal, Material = Enum.Material.Metal, Parent = folder })
	end
	for _, my in ipairs({ 0.45, 5.2, 10.4, 14.4 }) do
		part({ Name = "MullionHLeft", Size = Vector3.new(11.8, 0.22, 0.38), Position = origin + Vector3.new(-9.5, my, winZ), Color = darkCharcoal, Material = Enum.Material.Metal, CanCollide = false, Parent = folder })
		part({ Name = "MullionHRight", Size = Vector3.new(11.8, 0.22, 0.38), Position = origin + Vector3.new(9.5, my, winZ), Color = darkCharcoal, Material = Enum.Material.Metal, CanCollide = false, Parent = folder })
	end
	for _, cx in ipairs({ -14.8, 14.8 }) do
		part({ Name = "DraperyCurtain", Size = Vector3.new(1.1, 14.0, 0.65), Position = origin + Vector3.new(cx, 7.25, winZ + 0.55), Color = Color3.fromRGB(218, 212, 202), Material = Enum.Material.Fabric, CanCollide = false, Parent = folder })
	end
	local aptDoor = part({ Name = "ApartmentDoor", Size = Vector3.new(7.0, 9.8, 0.26), Position = origin + Vector3.new(0, 5.15, winZ), Color = Color3.fromRGB(185, 214, 234), Material = Enum.Material.Glass, Transparency = 0.55, Reflectance = 0.2, Parent = folder })
	part({ Name = "DoorTransom", Size = Vector3.new(7.2, 4.2, 0.18), Position = origin + Vector3.new(0, 12.2, winZ), Color = Color3.fromRGB(168, 206, 232), Material = Enum.Material.Glass, Transparency = 0.74, Parent = folder })
	part({ Name = "DoorHeaderBar", Size = Vector3.new(7.4, 0.3, 0.44), Position = origin + Vector3.new(0, 10.1, winZ), Color = darkCharcoal, Material = Enum.Material.Metal, Parent = folder })
	InteractionService.AttachDoor(aptDoor, "Oakview Apartment Door")

	-- 3. Designer Living Lounge (Left Zone)
	part({ Name = "LoungeRug", Size = Vector3.new(10.8, 0.08, 8.6), Position = origin + Vector3.new(-8.6, 0.28, 3.0), Color = Color3.fromRGB(214, 208, 198), Material = Enum.Material.Fabric, CanCollide = false, Parent = folder })
	local sofaBase = part({ Name = "SofaFrameMain", Size = Vector3.new(9.4, 0.55, 3.4), Position = origin + Vector3.new(-8.6, 0.9, 1.4), Color = darkWalnut, Material = Enum.Material.Wood, Parent = folder })
	part({ Name = "SofaFrameChaise", Size = Vector3.new(3.2, 0.55, 5.8), Position = origin + Vector3.new(-11.7, 0.9, -1.4), Color = darkWalnut, Material = Enum.Material.Wood, Parent = folder })
	for i = 0, 2 do
		part({ Name = "SeatCushion", Size = Vector3.new(2.95, 0.65, 3.1), Position = origin + Vector3.new(-11.6 + i * 3.05, 1.5, 1.35), Color = sofaTaupe, Material = Enum.Material.Fabric, Parent = folder })
	end
	part({ Name = "ChaiseCushion", Size = Vector3.new(2.95, 0.65, 5.4), Position = origin + Vector3.new(-11.7, 1.5, -1.45), Color = sofaTaupe, Material = Enum.Material.Fabric, Parent = folder })
	part({ Name = "SofaBackrest", Size = Vector3.new(9.4, 1.95, 0.72), Position = origin + Vector3.new(-8.6, 2.4, -0.15), Color = sofaTaupe, Material = Enum.Material.Fabric, Parent = folder })
	part({ Name = "SofaArmLeft", Size = Vector3.new(0.68, 1.75, 3.4), Position = origin + Vector3.new(-13.0, 2.05, 1.4), Color = sofaTaupe, Material = Enum.Material.Fabric, Parent = folder })
	part({ Name = "SofaArmRight", Size = Vector3.new(0.68, 1.75, 3.4), Position = origin + Vector3.new(-4.2, 2.05, 1.4), Color = sofaTaupe, Material = Enum.Material.Fabric, Parent = folder })
	for _, px in ipairs({ -11.8, -8.6, -5.4 }) do
		part({ Name = "ThrowPillow", Size = Vector3.new(1.3, 1.15, 0.42), Position = origin + Vector3.new(px, 2.42, 0.45), Color = cushionLight, Material = Enum.Material.Fabric, CanCollide = false, Parent = folder })
	end
	InteractionService.AttachSeatFurniture(sofaBase, "Skyline Lounge Sofa", 20)

	-- Coffee Table with Art Books & Ceramic Vase + Standing Brass Arc Floor Lamp
	part({ Name = "CoffeeTableTop", Size = Vector3.new(4.8, 0.16, 2.8), Position = origin + Vector3.new(-8.0, 1.42, 4.7), Color = Color3.fromRGB(205, 224, 236), Material = Enum.Material.Glass, Transparency = 0.42, Reflectance = 0.28, Parent = folder })
	part({ Name = "CoffeeBook1", Size = Vector3.new(1.1, 0.18, 0.85), Position = origin + Vector3.new(-8.8, 1.59, 4.6), Color = Color3.fromRGB(36, 48, 68), Material = Enum.Material.SmoothPlastic, CanCollide = false, Parent = folder })
	part({ Name = "CoffeeVase", Size = Vector3.new(0.55, 0.85, 0.55), Position = origin + Vector3.new(-7.1, 1.92, 4.7), Color = linenWhite, Material = Enum.Material.Marble, Shape = Enum.PartType.Ball, CanCollide = false, Parent = folder })
	for _, lx in ipairs({ -10.0, -6.0 }) do
		for _, lz in ipairs({ 3.6, 5.8 }) do
			part({ Name = "TableLeg", Size = Vector3.new(0.16, 1.18, 0.16), Position = origin + Vector3.new(lx, 0.82, lz), Color = darkCharcoal, Material = Enum.Material.Metal, CanCollide = false, Parent = folder })
		end
	end
	-- Standing Brass Arc Lamp beside Sofa
	part({ Name = "LampBase", Size = Vector3.new(1.2, 0.18, 1.2), Position = origin + Vector3.new(-14.1, 0.34, 2.4), Color = marbleWhite, Material = Enum.Material.Marble, Shape = Enum.PartType.Cylinder, CFrame = CFrame.new(origin + Vector3.new(-14.1, 0.34, 2.4)) * CFrame.Angles(0, 0, math.rad(90)), CanCollide = false, Parent = folder })
	part({ Name = "LampStem", Size = Vector3.new(0.14, 7.6, 0.14), Position = origin + Vector3.new(-14.1, 4.15, 2.4), Color = brassGold, Material = Enum.Material.Metal, CanCollide = false, Parent = folder })
	local arcShade = part({ Name = "LampShade", Size = Vector3.new(1.35, 1.0, 1.35), Position = origin + Vector3.new(-13.4, 7.7, 2.4), Color = linenWhite, Material = Enum.Material.Fabric, Shape = Enum.PartType.Ball, CanCollide = false, Parent = folder })
	addWarmSpot(arcShade, 1.2, 16, 75)

	-- Architectural Backlit Stone TV Feature Wall + Soundbar + Floating Console + Plant
	part({ Name = "StoneTvPanel", Size = Vector3.new(9.2, 5.6, 0.32), Position = origin + Vector3.new(-8.6, 5.5, 10.22), Color = Color3.fromRGB(92, 88, 84), Material = Enum.Material.Concrete, Parent = folder })
	part({ Name = "TvBacklightTop", Size = Vector3.new(9.0, 0.12, 0.12), Position = origin + Vector3.new(-8.6, 8.38, 10.35), Color = warmLed, Material = Enum.Material.Neon, CanCollide = false, Parent = folder })
	part({ Name = "TvBacklightBot", Size = Vector3.new(9.0, 0.12, 0.12), Position = origin + Vector3.new(-8.6, 2.62, 10.35), Color = warmLed, Material = Enum.Material.Neon, CanCollide = false, Parent = folder })
	part({ Name = "SmartTvBezel", Size = Vector3.new(6.8, 3.8, 0.16), Position = origin + Vector3.new(-8.6, 5.6, 9.95), Color = darkCharcoal, Material = Enum.Material.Metal, Parent = folder })
	part({ Name = "SmartTvDisplay", Size = Vector3.new(6.5, 3.5, 0.06), Position = origin + Vector3.new(-8.6, 5.6, 9.83), Color = Color3.fromRGB(20, 26, 36), Material = Enum.Material.Glass, Reflectance = 0.35, CanCollide = false, Parent = folder })
	part({ Name = "Soundbar", Size = Vector3.new(3.6, 0.24, 0.32), Position = origin + Vector3.new(-8.6, 2.34, 9.5), Color = darkCharcoal, Material = Enum.Material.Metal, CanCollide = false, Parent = folder })
	part({ Name = "FloatingConsole", Size = Vector3.new(9.8, 1.0, 1.5), Position = origin + Vector3.new(-8.6, 1.65, 9.6), Color = linenWhite, Parent = folder })
	-- Potted indoor greenery next to console
	part({ Name = "PlantPot", Size = Vector3.new(1.3, 1.6, 1.3), Position = origin + Vector3.new(-14.2, 1.05, 9.2), Color = Color3.fromRGB(64, 60, 56), Material = Enum.Material.Concrete, Parent = folder })
	part({ Name = "IndoorFoliage", Size = Vector3.new(2.2, 2.6, 2.2), Position = origin + Vector3.new(-14.2, 2.8, 9.2), Color = Color3.fromRGB(56, 108, 58), Material = Enum.Material.LeafyGrass, Shape = Enum.PartType.Ball, CanCollide = false, Parent = folder })

	-- 4. Designer Kitchenette (Center Zone — Marble Waterfall Island + Full Cabinetry + Stainless Fridge)
	-- Back kitchen wall cabinetry + marble backsplash + under-cabinet LED + stainless steel refrigerator
	part({ Name = "KitchenLowerCab", Size = Vector3.new(6.2, 3.0, 2.1), Position = origin + Vector3.new(-0.2, 1.75, 9.3), Color = darkWalnut, Material = Enum.Material.Wood, Parent = folder })
	part({ Name = "KitchenCounter", Size = Vector3.new(6.4, 0.22, 2.3), Position = origin + Vector3.new(-0.2, 3.36, 9.25), Color = marbleWhite, Material = Enum.Material.Marble, Parent = folder })
	part({ Name = "KitchenBacksplash", Size = Vector3.new(6.2, 2.6, 0.14), Position = origin + Vector3.new(-0.2, 4.75, 10.3), Color = marbleWhite, Material = Enum.Material.Marble, CanCollide = false, Parent = folder })
	part({ Name = "KitchenUpperCab", Size = Vector3.new(6.2, 2.8, 1.35), Position = origin + Vector3.new(-0.2, 7.45, 9.7), Color = darkWalnut, Material = Enum.Material.Wood, Parent = folder })
	part({ Name = "UnderCabinetLed", Size = Vector3.new(5.8, 0.08, 0.12), Position = origin + Vector3.new(-0.2, 6.02, 9.6), Color = warmLed, Material = Enum.Material.Neon, CanCollide = false, Parent = folder })
	-- Induction cooktop & recessed sink + chrome faucet
	part({ Name = "InductionCooktop", Size = Vector3.new(2.2, 0.06, 1.5), Position = origin + Vector3.new(-1.5, 3.5, 9.2), Color = darkCharcoal, Material = Enum.Material.Glass, CanCollide = false, Parent = folder })
	part({ Name = "SinkBasin", Size = Vector3.new(1.8, 0.1, 1.3), Position = origin + Vector3.new(1.2, 3.48, 9.2), Color = chromeSilver, Material = Enum.Material.Metal, CanCollide = false, Parent = folder })
	part({ Name = "SinkFaucet", Size = Vector3.new(0.14, 0.9, 0.14), Position = origin + Vector3.new(1.2, 3.9, 9.8), Color = chromeSilver, Material = Enum.Material.Metal, CanCollide = false, Parent = folder })
	-- Brushed Stainless Steel Double-Door Fridge (also serves as Personal Home Storage!)
	local fridge = part({ Name = "StainlessFridge", Size = Vector3.new(2.8, 7.2, 2.2), Position = origin + Vector3.new(-4.8, 3.85, 9.25), Color = chromeSilver, Material = Enum.Material.Metal, Reflectance = 0.25, Parent = folder })
	part({ Name = "FridgeHandleL", Size = Vector3.new(0.08, 2.4, 0.14), Position = origin + Vector3.new(-5.05, 4.4, 8.1), Color = darkCharcoal, Material = Enum.Material.Metal, CanCollide = false, Parent = folder })
	part({ Name = "FridgeHandleR", Size = Vector3.new(0.08, 2.4, 0.14), Position = origin + Vector3.new(-4.55, 4.4, 8.1), Color = darkCharcoal, Material = Enum.Material.Metal, CanCollide = false, Parent = folder })
	InteractionService.AttachStorage(fridge, "Kitchen Pantry & Home Storage")

	-- Marble Waterfall Island + 3 Padded Barstools + Modern Linear Pendant Chandelier
	part({ Name = "MarbleIslandBase", Size = Vector3.new(5.6, 2.9, 2.3), Position = origin + Vector3.new(-0.2, 1.65, 3.6), Color = darkWalnut, Material = Enum.Material.Wood, Parent = folder })
	part({ Name = "MarbleIslandTop", Size = Vector3.new(6.0, 0.26, 2.7), Position = origin + Vector3.new(-0.2, 3.22, 3.6), Color = marbleWhite, Material = Enum.Material.Marble, Parent = folder })
	for i = 0, 2 do
		local sx = -1.8 + i * 1.6
		part({ Name = "BarstoolSeat", Size = Vector3.new(1.15, 0.24, 1.15), Position = origin + Vector3.new(sx, 2.28, 1.75), Color = sofaTaupe, Material = Enum.Material.Fabric, Parent = folder })
		part({ Name = "BarstoolBack", Size = Vector3.new(1.1, 0.65, 0.18), Position = origin + Vector3.new(sx, 2.65, 1.22), Color = sofaTaupe, Material = Enum.Material.Fabric, CanCollide = false, Parent = folder })
		part({ Name = "BarstoolLeg", Size = Vector3.new(0.16, 2.0, 0.16), Position = origin + Vector3.new(sx, 1.2, 1.75), Color = darkCharcoal, Material = Enum.Material.Metal, CanCollide = false, Parent = folder })
	end
	local chandelier = part({ Name = "IslandLinearChandelier", Size = Vector3.new(4.4, 0.16, 0.22), Position = origin + Vector3.new(-0.2, 10.6, 3.6), Color = warmLed, Material = Enum.Material.Neon, CanCollide = false, Parent = folder })
	addWarmSpot(chandelier, 1.5, 20, 82)

	-- 5. Designer Bedroom Suite (Right Zone)
	part({ Name = "SuiteRug", Size = Vector3.new(10.0, 0.08, 9.2), Position = origin + Vector3.new(9.2, 0.28, 4.4), Color = Color3.fromRGB(228, 224, 216), Material = Enum.Material.Fabric, CanCollide = false, Parent = folder })
	part({ Name = "BedroomAccentWall", Size = Vector3.new(10.6, 15.0, 0.28), Position = origin + Vector3.new(9.2, 7.8, 10.28), Color = Color3.fromRGB(58, 52, 46), Material = Enum.Material.Wood, Parent = folder })
	part({ Name = "ArtFrame", Size = Vector3.new(3.4, 4.4, 0.16), Position = origin + Vector3.new(9.2, 8.4, 10.05), Color = Color3.fromRGB(218, 198, 166), Material = Enum.Material.Fabric, CanCollide = false, Parent = folder })
	local bedFrame = part({ Name = "BedPlatform", Size = Vector3.new(7.2, 0.9, 8.0), Position = origin + Vector3.new(9.2, 0.7, 5.5), Color = darkCharcoal, Material = Enum.Material.Fabric, Parent = folder })
	part({ Name = "BedMattress", Size = Vector3.new(6.7, 0.85, 7.5), Position = origin + Vector3.new(9.2, 1.52, 5.5), Color = linenWhite, Material = Enum.Material.Fabric, Parent = folder })
	part({ Name = "BedThrowBlanket", Size = Vector3.new(6.85, 0.22, 2.7), Position = origin + Vector3.new(9.2, 2.0, 3.0), Color = Color3.fromRGB(68, 66, 64), Material = Enum.Material.Fabric, CanCollide = false, Parent = folder })
	part({ Name = "BedHeadboard", Size = Vector3.new(7.6, 3.2, 0.52), Position = origin + Vector3.new(9.2, 2.6, 9.75), Color = Color3.fromRGB(48, 44, 42), Material = Enum.Material.Fabric, Parent = folder })
	for _, px in ipairs({ 7.5, 10.9 }) do
		part({ Name = "BedPillow", Size = Vector3.new(2.6, 0.62, 1.32), Position = origin + Vector3.new(px, 2.22, 8.6), Color = linenWhite, Material = Enum.Material.Fabric, CanCollide = false, Parent = folder })
		local nx = if px < 9.2 then 4.5 else 13.9
		part({ Name = "Nightstand", Size = Vector3.new(1.9, 1.05, 1.75), Position = origin + Vector3.new(nx, 1.32, 9.1), Color = darkWalnut, Material = Enum.Material.Wood, Parent = folder })
		part({ Name = "PendantCord", Size = Vector3.new(0.07, 10.2, 0.07), Position = origin + Vector3.new(nx, 11.2, 9.1), Color = darkCharcoal, Material = Enum.Material.Metal, CanCollide = false, Parent = folder })
		local shade = part({ Name = "PendantShade", Size = Vector3.new(1.1, 1.15, 1.1), Position = origin + Vector3.new(nx, 5.7, 9.1), Color = darkCharcoal, Material = Enum.Material.Metal, Shape = Enum.PartType.Ball, CanCollide = false, Parent = folder })
		addWarmSpot(shade, 1.7, 16, 65)
	end
	InteractionService.AttachSeatFurniture(bedFrame, "Herringbone Suite Bed", 45)

	-- 6. En-Suite Modern Bathroom Alcove (Front-Right Corner — Marble Tile, Glass Walk-In Shower, Backlit Vanity)
	part({ Name = "BathPartitionWall", Size = Vector3.new(0.28, 10.5, 5.2), Position = origin + Vector3.new(10.8, 5.5, -8.2), Color = plasterWall, Parent = folder })
	part({ Name = "BathMarbleFloor", Size = Vector3.new(4.4, 0.14, 5.4), Position = origin + Vector3.new(13.1, 0.3, -8.2), Color = marbleWhite, Material = Enum.Material.Marble, CanCollide = false, Parent = folder })
	part({ Name = "ShowerGlassPanel", Size = Vector3.new(2.8, 7.6, 0.14), Position = origin + Vector3.new(13.8, 4.1, -6.4), Color = Color3.fromRGB(190, 222, 240), Material = Enum.Material.Glass, Transparency = 0.65, Reflectance = 0.25, Parent = folder })
	part({ Name = "RainShowerHead", Size = Vector3.new(1.1, 0.14, 1.1), Position = origin + Vector3.new(14.2, 7.8, -8.4), Color = chromeSilver, Material = Enum.Material.Metal, CanCollide = false, Parent = folder })
	part({ Name = "BathVanity", Size = Vector3.new(1.4, 2.6, 3.0), Position = origin + Vector3.new(11.6, 1.6, -8.2), Color = darkWalnut, Material = Enum.Material.Wood, Parent = folder })
	part({ Name = "BathVanityTop", Size = Vector3.new(1.5, 0.18, 3.1), Position = origin + Vector3.new(11.6, 2.98, -8.2), Color = marbleWhite, Material = Enum.Material.Marble, Parent = folder })
	part({ Name = "BacklitMirror", Size = Vector3.new(0.12, 2.8, 2.4), Position = origin + Vector3.new(11.02, 5.2, -8.2), Color = Color3.fromRGB(215, 232, 245), Material = Enum.Material.Glass, Reflectance = 0.75, CanCollide = false, Parent = folder })
	part({ Name = "MirrorHalo", Size = Vector3.new(0.08, 3.0, 2.6), Position = origin + Vector3.new(10.97, 5.2, -8.2), Color = warmLed, Material = Enum.Material.Neon, CanCollide = false, Parent = folder })

	-- 7. Sleek Minimalist Executive Workstation Desk (Front-Right Lounge Transition)
	local deskTop = part({ Name = "ExecutiveDeskTop", Size = Vector3.new(5.2, 0.22, 2.4), Position = origin + Vector3.new(6.8, 2.55, -5.0), Color = darkWalnut, Material = Enum.Material.Wood, Parent = folder })
	for _, lx in ipairs({ 4.4, 9.2 }) do
		for _, lz in ipairs({ -6.0, -4.0 }) do
			part({ Name = "DeskLeg", Size = Vector3.new(0.16, 2.35, 0.16), Position = origin + Vector3.new(lx, 1.35, lz), Color = darkCharcoal, Material = Enum.Material.Metal, Parent = folder })
		end
	end
	part({ Name = "MonitorStand", Size = Vector3.new(0.8, 0.6, 0.4), Position = origin + Vector3.new(6.8, 2.98, -5.6), Color = darkCharcoal, Material = Enum.Material.Metal, CanCollide = false, Parent = folder })
	part({ Name = "MonitorFrame", Size = Vector3.new(3.2, 1.55, 0.12), Position = origin + Vector3.new(6.8, 3.9, -5.6), Color = darkCharcoal, Material = Enum.Material.Metal, CanCollide = false, Parent = folder })
	part({ Name = "MonitorScreen", Size = Vector3.new(3.0, 1.4, 0.05), Position = origin + Vector3.new(6.8, 3.9, -5.52), Color = Color3.fromRGB(26, 44, 68), Material = Enum.Material.Glass, Reflectance = 0.22, CanCollide = false, Parent = folder })
	part({ Name = "Keyboard", Size = Vector3.new(1.45, 0.08, 0.5), Position = origin + Vector3.new(6.8, 2.7, -4.6), Color = darkCharcoal, Material = Enum.Material.Metal, CanCollide = false, Parent = folder })
	part({ Name = "ChairSeat", Size = Vector3.new(1.85, 0.24, 1.75), Position = origin + Vector3.new(6.8, 1.65, -2.9), Color = sofaTaupe, Material = Enum.Material.Fabric, Parent = folder })
	part({ Name = "ChairBack", Size = Vector3.new(1.8, 1.75, 0.22), Position = origin + Vector3.new(6.8, 2.6, -2.1), Color = sofaTaupe, Material = Enum.Material.Fabric, Parent = folder })
	part({ Name = "ChairPedestal", Size = Vector3.new(0.26, 1.4, 0.26), Position = origin + Vector3.new(6.8, 0.9, -2.9), Color = darkCharcoal, Material = Enum.Material.Metal, CanCollide = false, Parent = folder })
	InteractionService.AttachComputer(deskTop, "AVERON Home Workstation")

	-- 8. Recessed Ceiling Linear LED Strip + Architectural Downlights
	part({ Name = "LinearCeilingLed", Size = Vector3.new(0.26, 0.12, 16.5), Position = origin + Vector3.new(-4.8, 16.92, 0), Color = warmLed, Material = Enum.Material.Neon, CanCollide = false, Parent = folder })
	for _, lx in ipairs({ -8.6, 0, 9.2 }) do
		for _, lz in ipairs({ -4.5, 4.5 }) do
			local fixture = part({ Name = "CeilingDownlight", Size = Vector3.new(0.8, 0.14, 0.8), Position = origin + Vector3.new(lx, 16.9, lz), Color = warmLed, Material = Enum.Material.Neon, CanCollide = false, Parent = folder })
			addWarmSpot(fixture, 1.35, 24, 82)
		end
	end
end

return ApartmentInteriorBuilder
