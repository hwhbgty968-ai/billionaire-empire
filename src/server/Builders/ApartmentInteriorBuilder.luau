--!strict
--[[
	ApartmentInteriorBuilder.luau
	High-detail architectural interior builder for Oakview Residences, modeled
	after modern skyline penthouse/apartment aesthetics:
	- Black aluminum-framed floor-to-ceiling panoramic window wall + roller blinds + curtains
	- Recessed ceiling soffit, matte black downlights with SpotLights, baseboards
	- Multi-part L-shaped designer sofa (legs, cushions, backrests, armrests, pillows) + credenza
	- Walnut feature TV wall, floating lacquered media console, ultra-thin TV, floating shelves
	- Designer platform bed (duvet, throw blanket, pillows, fluted headboard, nightstands, pendant lamps)
	- Sleek minimalist executive desk on thin metal legs (realistic dark monitor, keyboard, chair)
	- Built-in wood wardrobe with brushed brass handles
]]

local ApartmentInteriorBuilder = {}

local function part(props: {
	Name: string?,
	Size: Vector3,
	Position: Vector3,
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
	p.Position = props.Position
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

	-- Palette matching luxury skyline apartment reference
	local warmWood = Color3.fromRGB(132, 84, 46)
	local darkWalnut = Color3.fromRGB(76, 48, 30)
	local plasterWall = Color3.fromRGB(236, 232, 224)
	local darkCharcoal = Color3.fromRGB(32, 34, 38)
	local sofaTaupe = Color3.fromRGB(92, 80, 68)
	local cushionLight = Color3.fromRGB(118, 104, 90)
	local linenWhite = Color3.fromRGB(242, 240, 236)
	local brassGold = Color3.fromRGB(212, 178, 104)

	-- 1. Warm Hardwood Floor + Architectural Baseboards & Interior Plaster Linings
	part({ Name = "HardwoodFloor", Size = Vector3.new(31.6, 0.25, 21.6), Position = origin + Vector3.new(0, 0.12, 0), Color = warmWood, Material = Enum.Material.WoodPlanks, Parent = folder })
	-- Clean interior plaster wall linings (hides rough exterior limestone)
	part({ Name = "InnerWallBack", Size = Vector3.new(31.4, 16.5, 0.35), Position = origin + Vector3.new(0, 8.5, 10.6), Color = plasterWall, Material = Enum.Material.SmoothPlastic, Parent = folder })
	part({ Name = "InnerWallLeft", Size = Vector3.new(0.35, 16.5, 21.4), Position = origin + Vector3.new(-15.5, 8.5, 0), Color = plasterWall, Material = Enum.Material.SmoothPlastic, Parent = folder })
	part({ Name = "InnerWallRight", Size = Vector3.new(0.35, 16.5, 21.4), Position = origin + Vector3.new(15.5, 8.5, 0), Color = plasterWall, Material = Enum.Material.SmoothPlastic, Parent = folder })
	-- Dark wood baseboards
	part({ Name = "BaseboardBack", Size = Vector3.new(31.2, 0.55, 0.18), Position = origin + Vector3.new(0, 0.5, 10.38), Color = darkWalnut, Material = Enum.Material.Wood, CanCollide = false, Parent = folder })
	part({ Name = "BaseboardLeft", Size = Vector3.new(0.18, 0.55, 21.0), Position = origin + Vector3.new(-15.25, 0.5, 0), Color = darkWalnut, Material = Enum.Material.Wood, CanCollide = false, Parent = folder })
	part({ Name = "BaseboardRight", Size = Vector3.new(0.18, 0.55, 21.0), Position = origin + Vector3.new(15.25, 0.5, 0), Color = darkWalnut, Material = Enum.Material.Wood, CanCollide = false, Parent = folder })

	-- 2. Floor-to-Ceiling Black Aluminum Mullion Panoramic Window Wall + Roller Blinds + Curtains
	local winZ = -11.5
	-- Top header & roller blind valances
	part({ Name = "WindowHeader", Size = Vector3.new(31.6, 2.2, 1.0), Position = origin + Vector3.new(0, 15.6, winZ), Color = plasterWall, Material = Enum.Material.SmoothPlastic, Parent = folder })
	part({ Name = "RollerBlindLeft", Size = Vector3.new(11.8, 1.6, 0.35), Position = origin + Vector3.new(-9.5, 13.7, winZ + 0.35), Color = Color3.fromRGB(48, 40, 36), Material = Enum.Material.Fabric, CanCollide = false, Parent = folder })
	part({ Name = "RollerBlindRight", Size = Vector3.new(11.8, 1.6, 0.35), Position = origin + Vector3.new(9.5, 13.7, winZ + 0.35), Color = Color3.fromRGB(48, 40, 36), Material = Enum.Material.Fabric, CanCollide = false, Parent = folder })
	-- Panoramic tinted glass panes
	part({ Name = "GlassLeft", Size = Vector3.new(11.6, 13.6, 0.18), Position = origin + Vector3.new(-9.6, 7.1, winZ), Color = Color3.fromRGB(168, 206, 232), Material = Enum.Material.Glass, Transparency = 0.72, Reflectance = 0.25, Parent = folder })
	part({ Name = "GlassRight", Size = Vector3.new(11.6, 13.6, 0.18), Position = origin + Vector3.new(9.6, 7.1, winZ), Color = Color3.fromRGB(168, 206, 232), Material = Enum.Material.Glass, Transparency = 0.72, Reflectance = 0.25, Parent = folder })
	-- Vertical & horizontal black aluminum mullions
	for _, mx in ipairs({ -15.3, -11.4, -7.6, -3.7, 3.7, 7.6, 11.4, 15.3 }) do
		part({ Name = "MullionV", Size = Vector3.new(0.28, 14.4, 0.42), Position = origin + Vector3.new(mx, 7.3, winZ), Color = darkCharcoal, Material = Enum.Material.Metal, Parent = folder })
	end
	for _, my in ipairs({ 0.45, 5.2, 10.4, 14.4 }) do
		part({ Name = "MullionHLeft", Size = Vector3.new(11.8, 0.24, 0.4), Position = origin + Vector3.new(-9.5, my, winZ), Color = darkCharcoal, Material = Enum.Material.Metal, CanCollide = false, Parent = folder })
		part({ Name = "MullionHRight", Size = Vector3.new(11.8, 0.24, 0.4), Position = origin + Vector3.new(9.5, my, winZ), Color = darkCharcoal, Material = Enum.Material.Metal, CanCollide = false, Parent = folder })
	end
	-- Floor-to-ceiling pleated side curtains
	for _, cx in ipairs({ -14.8, 14.8 }) do
		part({ Name = "DraperyCurtain", Size = Vector3.new(1.1, 14.0, 0.65), Position = origin + Vector3.new(cx, 7.25, winZ + 0.55), Color = Color3.fromRGB(218, 212, 202), Material = Enum.Material.Fabric, CanCollide = false, Parent = folder })
	end
	-- Sleek framed sliding glass door
	local aptDoor = part({ Name = "ApartmentDoor", Size = Vector3.new(7.0, 9.8, 0.28), Position = origin + Vector3.new(0, 5.15, winZ), Color = Color3.fromRGB(185, 214, 234), Material = Enum.Material.Glass, Transparency = 0.55, Reflectance = 0.2, Parent = folder })
	part({ Name = "DoorTransom", Size = Vector3.new(7.2, 4.2, 0.2), Position = origin + Vector3.new(0, 12.2, winZ), Color = Color3.fromRGB(168, 206, 232), Material = Enum.Material.Glass, Transparency = 0.72, Parent = folder })
	part({ Name = "DoorHeaderBar", Size = Vector3.new(7.4, 0.32, 0.45), Position = origin + Vector3.new(0, 10.1, winZ), Color = darkCharcoal, Material = Enum.Material.Metal, Parent = folder })
	InteractionService.AttachDoor(aptDoor, "Oakview Apartment Door")

	-- 3. Designer L-Shaped Lounge Sofa + Walnut Credenza + Glass Coffee Table (Left Zone)
	-- Base frame + thin legs
	local sofaBase = part({ Name = "SofaFrameMain", Size = Vector3.new(9.4, 0.65, 3.4), Position = origin + Vector3.new(-8.2, 0.9, 1.4), Color = darkWalnut, Material = Enum.Material.Wood, Parent = folder })
	part({ Name = "SofaFrameChaise", Size = Vector3.new(3.2, 0.65, 6.0), Position = origin + Vector3.new(-11.3, 0.9, -1.5), Color = darkWalnut, Material = Enum.Material.Wood, Parent = folder })
	-- Individual plush seat cushions
	for i = 0, 2 do
		part({ Name = "SeatCushion", Size = Vector3.new(2.95, 0.65, 3.1), Position = origin + Vector3.new(-11.2 + i * 3.05, 1.55, 1.35), Color = sofaTaupe, Material = Enum.Material.Fabric, Parent = folder })
	end
	part({ Name = "ChaiseCushion", Size = Vector3.new(2.95, 0.65, 5.6), Position = origin + Vector3.new(-11.3, 1.55, -1.55), Color = sofaTaupe, Material = Enum.Material.Fabric, Parent = folder })
	-- Backrest & armrests
	part({ Name = "SofaBackrest", Size = Vector3.new(9.4, 2.0, 0.75), Position = origin + Vector3.new(-8.2, 2.45, -0.15), Color = sofaTaupe, Material = Enum.Material.Fabric, Parent = folder })
	part({ Name = "SofaArmLeft", Size = Vector3.new(0.7, 1.8, 3.4), Position = origin + Vector3.new(-12.6, 2.1, 1.4), Color = sofaTaupe, Material = Enum.Material.Fabric, Parent = folder })
	part({ Name = "SofaArmRight", Size = Vector3.new(0.7, 1.8, 3.4), Position = origin + Vector3.new(-3.8, 2.1, 1.4), Color = sofaTaupe, Material = Enum.Material.Fabric, Parent = folder })
	-- Throw pillows
	for _, px in ipairs({ -11.4, -8.2, -5.0 }) do
		part({ Name = "ThrowPillow", Size = Vector3.new(1.3, 1.2, 0.45), Position = origin + Vector3.new(px, 2.45, 0.45), Color = cushionLight, Material = Enum.Material.Fabric, CanCollide = false, Parent = folder })
	end
	InteractionService.AttachSeatFurniture(sofaBase, "Skyline Lounge Sofa", 20)

	-- Walnut Console Credenza behind sofa + Glass Coffee Table
	part({ Name = "WalnutCredenza", Size = Vector3.new(8.2, 2.5, 1.4), Position = origin + Vector3.new(-7.8, 1.5, -1.4), Color = darkWalnut, Material = Enum.Material.Wood, Parent = folder })
	part({ Name = "CoffeeTableTop", Size = Vector3.new(4.8, 0.18, 2.8), Position = origin + Vector3.new(-7.4, 1.45, 4.6), Color = Color3.fromRGB(205, 224, 236), Material = Enum.Material.Glass, Transparency = 0.42, Reflectance = 0.25, Parent = folder })
	for _, lx in ipairs({ -9.4, -5.4 }) do
		for _, lz in ipairs({ 3.5, 5.7 }) do
			part({ Name = "TableLeg", Size = Vector3.new(0.18, 1.2, 0.18), Position = origin + Vector3.new(lx, 0.85, lz), Color = darkCharcoal, Material = Enum.Material.Metal, CanCollide = false, Parent = folder })
		end
	end
	-- Warm area rug under lounge
	part({ Name = "LoungeRug", Size = Vector3.new(10.8, 0.08, 8.6), Position = origin + Vector3.new(-8.2, 0.28, 3.0), Color = Color3.fromRGB(214, 208, 198), Material = Enum.Material.Fabric, CanCollide = false, Parent = folder })

	-- 4. Architectural Stone/Walnut Backlit TV Wall + Floating Media Console + Floating Shelves
	part({ Name = "WalnutFeaturePanel", Size = Vector3.new(9.2, 5.6, 0.35), Position = origin + Vector3.new(-8.2, 5.5, 10.22), Color = Color3.fromRGB(92, 88, 84), Material = Enum.Material.Concrete, Parent = folder })
	-- Warm indirect backlit LED strip behind TV panel (matching moodboard top-right!)
	part({ Name = "TvBacklightTop", Size = Vector3.new(9.0, 0.14, 0.14), Position = origin + Vector3.new(-8.2, 8.38, 10.35), Color = Color3.fromRGB(255, 220, 168), Material = Enum.Material.Neon, CanCollide = false, Parent = folder })
	part({ Name = "TvBacklightBot", Size = Vector3.new(9.0, 0.14, 0.14), Position = origin + Vector3.new(-8.2, 2.62, 10.35), Color = Color3.fromRGB(255, 220, 168), Material = Enum.Material.Neon, CanCollide = false, Parent = folder })
	part({ Name = "SmartTvBezel", Size = Vector3.new(6.8, 3.8, 0.18), Position = origin + Vector3.new(-8.2, 5.6, 9.95), Color = darkCharcoal, Material = Enum.Material.Metal, Parent = folder })
	part({ Name = "SmartTvDisplay", Size = Vector3.new(6.5, 3.5, 0.08), Position = origin + Vector3.new(-8.2, 5.6, 9.82), Color = Color3.fromRGB(22, 28, 38), Material = Enum.Material.Glass, Reflectance = 0.35, CanCollide = false, Parent = folder })
	part({ Name = "FloatingConsole", Size = Vector3.new(9.8, 1.1, 1.6), Position = origin + Vector3.new(-8.2, 1.65, 9.6), Color = linenWhite, Material = Enum.Material.SmoothPlastic, Parent = folder })
	-- Floating wood shelves to right of TV
	part({ Name = "WallShelf1", Size = Vector3.new(2.8, 0.22, 0.9), Position = origin + Vector3.new(-1.8, 6.8, 9.95), Color = Color3.fromRGB(164, 110, 58), Material = Enum.Material.Wood, CanCollide = false, Parent = folder })
	part({ Name = "WallShelf2", Size = Vector3.new(2.8, 0.22, 0.9), Position = origin + Vector3.new(-1.8, 4.8, 9.95), Color = Color3.fromRGB(164, 110, 58), Material = Enum.Material.Wood, CanCollide = false, Parent = folder })

	-- 4b. Modern Marble Waterfall Kitchen Island + 3 Minimalist Barstools (Center-Left Kitchenette)
	part({ Name = "MarbleIslandBase", Size = Vector3.new(5.6, 2.9, 2.4), Position = origin + Vector3.new(0.4, 1.65, 3.2), Color = darkWalnut, Material = Enum.Material.Wood, Parent = folder })
	part({ Name = "MarbleIslandTop", Size = Vector3.new(6.0, 0.28, 2.8), Position = origin + Vector3.new(0.4, 3.22, 3.2), Color = Color3.fromRGB(244, 242, 238), Material = Enum.Material.Marble, Parent = folder })
	for i = 0, 2 do
		local sx = -1.2 + i * 1.6
		part({ Name = "BarstoolSeat", Size = Vector3.new(1.1, 0.22, 1.1), Position = origin + Vector3.new(sx, 2.25, 1.35), Color = sofaTaupe, Material = Enum.Material.Fabric, Parent = folder })
		part({ Name = "BarstoolLeg", Size = Vector3.new(0.18, 2.0, 0.18), Position = origin + Vector3.new(sx, 1.2, 1.35), Color = darkCharcoal, Material = Enum.Material.Metal, CanCollide = false, Parent = folder })
	end
	-- Linear Recessed Architectural Ceiling LED Strip (matching top-right moodboard!)
	part({ Name = "LinearCeilingLed", Size = Vector3.new(0.28, 0.14, 16.5), Position = origin + Vector3.new(-4.5, 16.92, 0), Color = Color3.fromRGB(255, 228, 184), Material = Enum.Material.Neon, CanCollide = false, Parent = folder })

	-- 5. Designer Bedroom Suite (Right Zone — modeled directly after bedroom reference!)
	part({ Name = "SuiteRug", Size = Vector3.new(10.6, 0.08, 9.6), Position = origin + Vector3.new(8.6, 0.28, 4.2), Color = Color3.fromRGB(228, 224, 216), Material = Enum.Material.Fabric, CanCollide = false, Parent = folder })
	-- Fluted dark accent headboard wall + framed artwork
	part({ Name = "BedroomAccentWall", Size = Vector3.new(11.4, 15.0, 0.28), Position = origin + Vector3.new(8.6, 7.8, 10.28), Color = Color3.fromRGB(58, 52, 46), Material = Enum.Material.Wood, Parent = folder })
	part({ Name = "ArtFrame", Size = Vector3.new(3.6, 4.6, 0.16), Position = origin + Vector3.new(8.6, 8.2, 10.05), Color = Color3.fromRGB(218, 198, 166), Material = Enum.Material.Fabric, CanCollide = false, Parent = folder })
	-- Upholstered low-profile platform bed + mattress + duvet + dark throw + 4 pillows
	local bedFrame = part({ Name = "BedPlatform", Size = Vector3.new(7.4, 0.95, 8.2), Position = origin + Vector3.new(8.6, 0.72, 5.4), Color = darkCharcoal, Material = Enum.Material.Fabric, Parent = folder })
	part({ Name = "BedMattress", Size = Vector3.new(6.9, 0.85, 7.7), Position = origin + Vector3.new(8.6, 1.55, 5.4), Color = linenWhite, Material = Enum.Material.Fabric, Parent = folder })
	part({ Name = "BedThrowBlanket", Size = Vector3.new(7.05, 0.22, 2.8), Position = origin + Vector3.new(8.6, 2.02, 2.9), Color = Color3.fromRGB(68, 66, 64), Material = Enum.Material.Fabric, CanCollide = false, Parent = folder })
	part({ Name = "BedHeadboard", Size = Vector3.new(7.8, 3.2, 0.55), Position = origin + Vector3.new(8.6, 2.6, 9.75), Color = Color3.fromRGB(48, 44, 42), Material = Enum.Material.Fabric, Parent = folder })
	for _, px in ipairs({ 6.9, 10.3 }) do
		part({ Name = "BedPillow", Size = Vector3.new(2.7, 0.65, 1.35), Position = origin + Vector3.new(px, 2.25, 8.5), Color = linenWhite, Material = Enum.Material.Fabric, CanCollide = false, Parent = folder })
		-- Floating walnut nightstand + suspended black matte pendant lamp!
		local nx = if px < 8.6 then 3.8 else 13.4
		part({ Name = "Nightstand", Size = Vector3.new(2.0, 1.1, 1.8), Position = origin + Vector3.new(nx, 1.35, 9.1), Color = darkWalnut, Material = Enum.Material.Wood, Parent = folder })
		part({ Name = "PendantCord", Size = Vector3.new(0.08, 10.2, 0.08), Position = origin + Vector3.new(nx, 11.2, 9.1), Color = darkCharcoal, Material = Enum.Material.Metal, CanCollide = false, Parent = folder })
		local shade = part({ Name = "PendantShade", Size = Vector3.new(1.15, 1.2, 1.15), Position = origin + Vector3.new(nx, 5.7, 9.1), Color = darkCharcoal, Material = Enum.Material.Metal, Shape = Enum.PartType.Ball, CanCollide = false, Parent = folder })
		addWarmSpot(shade, 1.8, 16, 65)
	end
	InteractionService.AttachSeatFurniture(bedFrame, "Herringbone Suite Bed", 45)

	-- 6. Sleek Minimalist Executive Workstation Desk (replaces giant brown cube + blinding cyan neon!)
	local deskTop = part({ Name = "ExecutiveDeskTop", Size = Vector3.new(5.6, 0.24, 2.6), Position = origin + Vector3.new(10.6, 2.55, -5.2), Color = darkWalnut, Material = Enum.Material.Wood, Parent = folder })
	for _, lx in ipairs({ 8.0, 13.2 }) do
		for _, lz in ipairs({ -6.3, -4.1 }) do
			part({ Name = "DeskLeg", Size = Vector3.new(0.18, 2.35, 0.18), Position = origin + Vector3.new(lx, 1.35, lz), Color = darkCharcoal, Material = Enum.Material.Metal, Parent = folder })
		end
	end
	-- Sleek matte-black monitor stand & ultrawide screen (subtle dark UI glow, NOT neon cyan block!)
	part({ Name = "MonitorStand", Size = Vector3.new(0.9, 0.65, 0.45), Position = origin + Vector3.new(10.6, 3.0, -5.8), Color = darkCharcoal, Material = Enum.Material.Metal, CanCollide = false, Parent = folder })
	part({ Name = "MonitorFrame", Size = Vector3.new(3.4, 1.65, 0.14), Position = origin + Vector3.new(10.6, 3.95, -5.8), Color = darkCharcoal, Material = Enum.Material.Metal, CanCollide = false, Parent = folder })
	part({ Name = "MonitorScreen", Size = Vector3.new(3.2, 1.48, 0.06), Position = origin + Vector3.new(10.6, 3.95, -5.71), Color = Color3.fromRGB(30, 48, 72), Material = Enum.Material.Glass, Reflectance = 0.2, CanCollide = false, Parent = folder })
	part({ Name = "Keyboard", Size = Vector3.new(1.5, 0.08, 0.55), Position = origin + Vector3.new(10.6, 2.71, -4.8), Color = darkCharcoal, Material = Enum.Material.Metal, CanCollide = false, Parent = folder })
	-- Minimalist office chair
	part({ Name = "ChairSeat", Size = Vector3.new(1.9, 0.25, 1.8), Position = origin + Vector3.new(10.6, 1.65, -3.1), Color = sofaTaupe, Material = Enum.Material.Fabric, Parent = folder })
	part({ Name = "ChairBack", Size = Vector3.new(1.85, 1.8, 0.24), Position = origin + Vector3.new(10.6, 2.65, -2.3), Color = sofaTaupe, Material = Enum.Material.Fabric, Parent = folder })
	part({ Name = "ChairPedestal", Size = Vector3.new(0.28, 1.4, 0.28), Position = origin + Vector3.new(10.6, 0.9, -3.1), Color = darkCharcoal, Material = Enum.Material.Metal, CanCollide = false, Parent = folder })
	InteractionService.AttachComputer(deskTop, "AVERON Home Workstation")

	-- 7. Built-In Architectural Wardrobe / Storage Closet with Brass Handles
	local closet = part({ Name = "HomeStorageCloset", Size = Vector3.new(4.4, 8.4, 2.0), Position = origin + Vector3.new(0.8, 4.45, 9.4), Color = darkWalnut, Material = Enum.Material.Wood, Parent = folder })
	part({ Name = "ClosetHandleL", Size = Vector3.new(0.1, 1.2, 0.14), Position = origin + Vector3.new(0.45, 4.4, 8.35), Color = brassGold, Material = Enum.Material.Metal, CanCollide = false, Parent = folder })
	part({ Name = "ClosetHandleR", Size = Vector3.new(0.1, 1.2, 0.14), Position = origin + Vector3.new(1.15, 4.4, 8.35), Color = brassGold, Material = Enum.Material.Metal, CanCollide = false, Parent = folder })
	InteractionService.AttachStorage(closet, "Personal Home Storage")

	-- 8. Recessed Architectural Ceiling Downlights (warm SpotLights)
	for _, lx in ipairs({ -8.2, 0, 8.6 }) do
		for _, lz in ipairs({ -4.5, 4.5 }) do
			local fixture = part({ Name = "CeilingDownlight", Size = Vector3.new(0.85, 0.16, 0.85), Position = origin + Vector3.new(lx, 16.9, lz), Color = Color3.fromRGB(255, 232, 196), Material = Enum.Material.Neon, CanCollide = false, Parent = folder })
			addWarmSpot(fixture, 1.5, 24, 82)
		end
	end
end

return ApartmentInteriorBuilder
