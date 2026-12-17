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
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local DistrictAtmosphereBuilder = require(script.Parent.DistrictAtmosphereBuilder)
local StreetFurnitureConfig = require(ReplicatedStorage.Shared.Config.StreetFurnitureConfig)
local PlazaLandscapeConfig = require(ReplicatedStorage.Shared.Config.PlazaLandscapeConfig)
local StreamingTags = require(ReplicatedStorage.Shared.Config.StreamingTags)

local DistrictPlazaAndRoadsBuilder = {}
DistrictPlazaAndRoadsBuilder.TAG_FOUNTAIN_EMITTER = "AveronFountainEmitter"
DistrictPlazaAndRoadsBuilder.TAG_FESTIVAL_STAGE = "AveronFestivalStage"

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
	Decorative: boolean?,
	CastShadow: boolean?,
	Tag: string?,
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

	local nLower = string.lower(props.Name)
	local isFlatOrFoliage = (props.Size.Y <= 0.28)
		or (p.Material == Enum.Material.Neon)
		or (string.find(nLower, "canopy", 1, true) ~= nil)
		or (string.find(nLower, "foliage", 1, true) ~= nil)
		or (string.find(nLower, "flower", 1, true) ~= nil)
		or (string.find(nLower, "stripe", 1, true) ~= nil)
		or (string.find(nLower, "puddle", 1, true) ~= nil)
		or (string.find(nLower, "joint", 1, true) ~= nil)
		or (string.find(nLower, "arrow", 1, true) ~= nil)
		or (string.find(nLower, "tactile", 1, true) ~= nil)
		or (string.find(nLower, "water", 1, true) ~= nil)
		or (string.find(nLower, "string", 1, true) ~= nil)
		or (string.find(nLower, "bulb", 1, true) ~= nil)

	if props.Decorative then
		p.CanCollide = not isFlatOrFoliage
		p.CanTouch = false
		p.CanQuery = false
	else
		p.CanCollide = if props.CanCollide == nil then true else props.CanCollide
	end
	if props.CastShadow ~= nil then
		p.CastShadow = props.CastShadow
	end
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = props.Parent
	if props.Tag then
		CollectionService:AddTag(p, props.Tag)
	end
	return p
end

-- 4 lush, multi-branch, layered uplit tree species (zero blocky trees; foliage Decorative + tagged Vegetation)
function DistrictPlazaAndRoadsBuilder.BuildTree(parent: Instance, pos: Vector3, species: string, scale: number?)
	local sc = scale or 1.0
	local m = Instance.new("Model")
	m.Name = "Tree_" .. species
	m.Parent = parent

	-- Cast-iron sidewalk tree grate & warm architectural ground uplight ring
	part({
		Name = "CastIronTreeGrate",
		Size = Vector3.new(3.4 * sc, 0.08, 3.4 * sc),
		Position = pos + Vector3.new(0, 0.04, 0),
		Color = Color3.fromRGB(44, 50, 60),
		Material = Enum.Material.DiamondPlate,
		Decorative = true,
		CastShadow = false,
		Tag = StreamingTags.Vegetation,
		Parent = m,
	})
	local uplight = part({
		Name = "TreeGroundUplight",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.14, 2.8 * sc, 2.8 * sc),
		CFrame = CFrame.new(pos + Vector3.new(0, 0.09, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(255, 204, 128),
		Material = Enum.Material.Neon,
		Decorative = true,
		CastShadow = false,
		Tag = StreamingTags.Vegetation,
		Parent = m,
	})
	CollectionService:AddTag(uplight, DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT)

	-- Helper for organically flattened, rotated foliage boughs (uses SpecialMesh Sphere so it's NEVER a bowling ball!)
	local function addLeafPad(name: string, offset: Vector3, size: Vector3, rotDeg: Vector3, col: Color3)
		local p = part({
			Name = name,
			Size = size * sc,
			CFrame = CFrame.new(pos + offset * sc) * CFrame.Angles(math.rad(rotDeg.X), math.rad(rotDeg.Y), math.rad(rotDeg.Z)),
			Color = col,
			Material = Enum.Material.LeafyGrass,
			Decorative = true,
			Tag = StreamingTags.Vegetation,
			Parent = m,
		})
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
		return p
	end

	-- Helper for angled organic bark branches
	local function addBranch(name: string, offset: Vector3, length: number, radius: number, rotDeg: Vector3, barkCol: Color3)
		return part({
			Name = name,
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(length * sc, radius * sc, radius * sc),
			CFrame = CFrame.new(pos + offset * sc) * CFrame.Angles(math.rad(rotDeg.X), math.rad(rotDeg.Y), math.rad(90 + rotDeg.Z)),
			Color = barkCol,
			Material = Enum.Material.Wood,
			Decorative = true,
			Tag = StreamingTags.Vegetation,
			Parent = m,
		})
	end

	-- Flared root collar & textured lower trunk
	part({
		Name = "RootFlare",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.3 * sc, 1.9 * sc, 1.9 * sc),
		CFrame = CFrame.new(pos + Vector3.new(0, 0.65 * sc, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(74, 52, 36),
		Material = Enum.Material.Wood,
		Tag = StreamingTags.Vegetation,
		Parent = m,
	})

	if species == "oak" then
		local bark = Color3.fromRGB(84, 58, 38)
		part({
			Name = "Trunk",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(7.4 * sc, 1.32 * sc, 1.32 * sc),
			CFrame = CFrame.new(pos + Vector3.new(0, 3.7 * sc, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = bark,
			Material = Enum.Material.Wood,
			Tag = StreamingTags.Vegetation,
			Parent = m,
		})
		-- 4 forked organic limbs radiating out into the crown
		addBranch("Limb_NE", Vector3.new(1.6, 7.6, -1.2), 5.0, 0.62, Vector3.new(-22, 0, -32), bark)
		addBranch("Limb_NW", Vector3.new(-1.7, 7.8, -1.0), 4.8, 0.58, Vector3.new(-18, 0, 34), bark)
		addBranch("Limb_SE", Vector3.new(1.4, 7.4, 1.5), 4.6, 0.56, Vector3.new(24, 0, -28), bark)
		addBranch("Limb_SW", Vector3.new(-1.5, 7.5, 1.3), 4.8, 0.58, Vector3.new(22, 0, 30), bark)

		-- 10 layered, wide, flattened natural foliage boughs (rich dark-to-sunlit forest greens)
		local oakPads = {
			{ off = Vector3.new(0, 10.6, 0), sz = Vector3.new(8.8, 3.6, 8.2), rot = Vector3.new(4, 12, -3), col = Color3.fromRGB(36, 82, 44) },
			{ off = Vector3.new(3.6, 9.6, -2.0), sz = Vector3.new(6.8, 3.2, 6.2), rot = Vector3.new(-8, 25, -10), col = Color3.fromRGB(48, 104, 54) },
			{ off = Vector3.new(-3.8, 9.8, -1.8), sz = Vector3.new(6.6, 3.1, 6.0), rot = Vector3.new(-6, -20, 12), col = Color3.fromRGB(42, 94, 48) },
			{ off = Vector3.new(3.2, 9.4, 2.8), sz = Vector3.new(6.4, 3.0, 5.8), rot = Vector3.new(10, 18, -8), col = Color3.fromRGB(54, 114, 58) },
			{ off = Vector3.new(-3.2, 9.5, 2.6), sz = Vector3.new(6.2, 3.0, 5.8), rot = Vector3.new(8, -28, 10), col = Color3.fromRGB(46, 100, 52) },
			{ off = Vector3.new(0.4, 12.2, -1.4), sz = Vector3.new(7.4, 3.2, 6.8), rot = Vector3.new(-5, 8, 4), col = Color3.fromRGB(62, 126, 64) },
			{ off = Vector3.new(-1.2, 12.0, 1.6), sz = Vector3.new(7.0, 3.0, 6.4), rot = Vector3.new(6, -15, -5), col = Color3.fromRGB(58, 120, 62) },
			{ off = Vector3.new(2.2, 11.4, 0.8), sz = Vector3.new(5.8, 2.8, 5.4), rot = Vector3.new(4, 32, -9), col = Color3.fromRGB(72, 138, 68) },
			{ off = Vector3.new(-2.4, 11.6, -0.6), sz = Vector3.new(5.6, 2.8, 5.2), rot = Vector3.new(-4, -36, 8), col = Color3.fromRGB(68, 132, 66) },
			{ off = Vector3.new(0, 13.4, 0.2), sz = Vector3.new(5.4, 2.4, 5.0), rot = Vector3.new(2, 20, -2), col = Color3.fromRGB(82, 148, 74) },
		}
		for i, cl in ipairs(oakPads) do
			addLeafPad("OakCanopy_" .. tostring(i), cl.off, cl.sz, cl.rot, cl.col)
		end
	elseif species == "cypress" then
		-- Tapered Mediterranean Evergreen / Pine (overlapping organic tiered boughs — ZERO snowman balls!)
		local bark = Color3.fromRGB(76, 54, 36)
		part({
			Name = "Trunk",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(11.5 * sc, 0.92 * sc, 0.92 * sc),
			CFrame = CFrame.new(pos + Vector3.new(0, 5.75 * sc, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = bark,
			Material = Enum.Material.Wood,
			Tag = StreamingTags.Vegetation,
			Parent = m,
		})
		local tiers = 6
		for t = 1, tiers do
			local frac = (t - 1) / (tiers - 1)
			local y = 4.2 + t * 1.75
			local rad = 4.6 * (1 - frac * 0.68)
			local col = Color3.fromRGB(28 + t * 5, 76 + t * 8, 44 + t * 5)
			for k = 0, 2 do
				local ang = t * 38 + k * 120
				local dx = math.cos(math.rad(ang)) * (rad * 0.22)
				local dz = math.sin(math.rad(ang)) * (rad * 0.22)
				addLeafPad(
					"EvergreenBough_" .. tostring(t) .. "_" .. tostring(k),
					Vector3.new(dx, y, dz),
					Vector3.new(rad * 1.45, 1.95 - frac * 0.45, rad * 1.15),
					Vector3.new(6, ang, -8),
					col
				)
			end
		end
		addLeafPad("EvergreenTip", Vector3.new(0, 15.8, 0), Vector3.new(1.6, 2.8, 1.6), Vector3.new(0, 0, 0), Color3.fromRGB(58, 122, 68))
	elseif species == "maple" then
		local bark = Color3.fromRGB(82, 58, 42)
		part({
			Name = "Trunk",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(6.8 * sc, 1.12 * sc, 1.12 * sc),
			CFrame = CFrame.new(pos + Vector3.new(0, 3.4 * sc, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = bark,
			Material = Enum.Material.Wood,
			Tag = StreamingTags.Vegetation,
			Parent = m,
		})
		addBranch("MapleLimb_1", Vector3.new(1.5, 6.8, 0.8), 4.4, 0.52, Vector3.new(16, 0, -30), bark)
		addBranch("MapleLimb_2", Vector3.new(-1.5, 7.0, -0.9), 4.4, 0.52, Vector3.new(-18, 0, 32), bark)
		addBranch("MapleLimb_3", Vector3.new(0.2, 7.2, -1.4), 4.0, 0.48, Vector3.new(-28, 0, -6), bark)

		local autumn = {
			{ off = Vector3.new(0, 9.6, 0), sz = Vector3.new(7.8, 3.2, 7.2), rot = Vector3.new(3, 10, -4), col = Color3.fromRGB(184, 88, 38) },
			{ off = Vector3.new(3.1, 8.8, 1.6), sz = Vector3.new(6.0, 2.8, 5.4), rot = Vector3.new(8, 22, -10), col = Color3.fromRGB(214, 128, 48) },
			{ off = Vector3.new(-3.0, 9.0, -1.6), sz = Vector3.new(5.8, 2.8, 5.4), rot = Vector3.new(-8, -24, 10), col = Color3.fromRGB(172, 76, 36) },
			{ off = Vector3.new(1.4, 11.2, -1.4), sz = Vector3.new(6.2, 2.6, 5.6), rot = Vector3.new(-5, 16, 6), col = Color3.fromRGB(232, 156, 62) },
			{ off = Vector3.new(-1.8, 8.8, 2.4), sz = Vector3.new(5.4, 2.6, 5.0), rot = Vector3.new(10, -18, 8), col = Color3.fromRGB(204, 114, 46) },
			{ off = Vector3.new(2.2, 10.6, -2.0), sz = Vector3.new(5.2, 2.4, 4.8), rot = Vector3.new(-6, 30, -8), col = Color3.fromRGB(224, 142, 54) },
			{ off = Vector3.new(-0.4, 12.2, 0.4), sz = Vector3.new(4.8, 2.2, 4.6), rot = Vector3.new(2, -12, -3), col = Color3.fromRGB(242, 174, 74) },
		}
		for i, cl in ipairs(autumn) do
			addLeafPad("MapleCanopy_" .. tostring(i), cl.off, cl.sz, cl.rot, cl.col)
		end
	else
		local bark = Color3.fromRGB(92, 66, 50)
		part({
			Name = "Trunk",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(6.4 * sc, 1.0 * sc, 1.0 * sc),
			CFrame = CFrame.new(pos + Vector3.new(0, 3.2 * sc, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = bark,
			Material = Enum.Material.Wood,
			Tag = StreamingTags.Vegetation,
			Parent = m,
		})
		addBranch("BloomLimb_1", Vector3.new(1.4, 6.4, 1.0), 4.0, 0.46, Vector3.new(18, 0, -28), bark)
		addBranch("BloomLimb_2", Vector3.new(-1.4, 6.5, -1.0), 4.0, 0.46, Vector3.new(-18, 0, 30), bark)

		local blooms = {
			{ off = Vector3.new(0, 8.8, 0), sz = Vector3.new(7.2, 3.0, 6.8), rot = Vector3.new(4, 14, -3), col = Color3.fromRGB(224, 152, 172) },
			{ off = Vector3.new(2.8, 8.1, 1.5), sz = Vector3.new(5.6, 2.6, 5.2), rot = Vector3.new(8, 24, -9), col = Color3.fromRGB(242, 184, 198) },
			{ off = Vector3.new(-2.8, 8.3, -1.5), sz = Vector3.new(5.4, 2.6, 5.0), rot = Vector3.new(-7, -22, 9), col = Color3.fromRGB(214, 142, 164) },
			{ off = Vector3.new(0.8, 10.4, -1.0), sz = Vector3.new(5.6, 2.4, 5.2), rot = Vector3.new(-4, 12, 5), col = Color3.fromRGB(250, 206, 216) },
			{ off = Vector3.new(-1.5, 8.0, 2.2), sz = Vector3.new(5.0, 2.4, 4.8), rot = Vector3.new(9, -16, 7), col = Color3.fromRGB(234, 168, 186) },
			{ off = Vector3.new(0, 11.2, 0.4), sz = Vector3.new(4.4, 2.0, 4.2), rot = Vector3.new(2, -10, -2), col = Color3.fromRGB(254, 220, 228) },
		}
		for i, bl in ipairs(blooms) do
			addLeafPad("BlossomCanopy_" .. tostring(i), bl.off, bl.sz, bl.rot, bl.col)
		end
	end
end

local function buildPlanterBox(parent: Instance, pos: Vector3, sizeX: number, sizeZ: number, treeSpecies: string?, withFlowers: boolean?)
	-- Raised architectural stone planter with stepped coping, clipped layered hedge & optional tree/flowers
	part({
		Name = "PlanterRim",
		Size = Vector3.new(sizeX, 1.5, sizeZ),
		Position = pos + Vector3.new(0, 0.75, 0),
		Color = Color3.fromRGB(186, 180, 172),
		Material = Enum.Material.Concrete,
		Tag = StreamingTags.Vegetation,
		Parent = parent,
	})
	part({
		Name = "PlanterCoping",
		Size = Vector3.new(sizeX + 0.35, 0.28, sizeZ + 0.35),
		Position = pos + Vector3.new(0, 1.56, 0),
		Color = Color3.fromRGB(214, 208, 198),
		Material = Enum.Material.Marble,
		Decorative = true,
		Tag = StreamingTags.Vegetation,
		Parent = parent,
	})
	part({
		Name = "PlanterSoil",
		Size = Vector3.new(sizeX - 1.0, 0.3, sizeZ - 1.0),
		Position = pos + Vector3.new(0, 1.58, 0),
		Color = Color3.fromRGB(62, 50, 40),
		Material = Enum.Material.Ground,
		Decorative = true,
		Tag = StreamingTags.Vegetation,
		Parent = parent,
	})
	-- Clipped two-tone manicured hedge mass (richer LeafyGrass texture)
	part({
		Name = "PlanterHedgeBase",
		Size = Vector3.new(sizeX - 1.2, 1.35, sizeZ - 1.2),
		Position = pos + Vector3.new(0, 2.3, 0),
		Color = Color3.fromRGB(42, 98, 52),
		Material = Enum.Material.LeafyGrass,
		Decorative = true,
		Tag = StreamingTags.Vegetation,
		Parent = parent,
	})
	part({
		Name = "PlanterHedgeCrown",
		Size = Vector3.new(sizeX - 1.6, 0.55, sizeZ - 1.6),
		Position = pos + Vector3.new(0, 3.05, 0),
		Color = Color3.fromRGB(62, 128, 68),
		Material = Enum.Material.LeafyGrass,
		Decorative = true,
		CastShadow = false,
		Tag = StreamingTags.Vegetation,
		Parent = parent,
	})
	if withFlowers then
		local flowerColors = {
			Color3.fromRGB(246, 196, 72),
			Color3.fromRGB(238, 118, 138),
			Color3.fromRGB(168, 132, 238),
			Color3.fromRGB(248, 244, 232),
		}
		local count = math.max(2, math.floor(sizeX / 2.6))
		for i = 1, count do
			local frac = (i / (count + 1)) - 0.5
			part({
				Name = "FlowerCluster_" .. tostring(i),
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(1.15, 0.65, 1.15),
				Position = pos + Vector3.new(frac * (sizeX - 2.2), 3.32, (if i % 2 == 0 then 0.55 else -0.55)),
				Color = flowerColors[(i % #flowerColors) + 1],
				Material = Enum.Material.LeafyGrass,
				Decorative = true,
				CastShadow = false,
				Tag = StreamingTags.Vegetation,
				Parent = parent,
			})
		end
	end
	if treeSpecies then
		DistrictPlazaAndRoadsBuilder.BuildTree(parent, pos + Vector3.new(0, 1.6, 0), treeSpecies, 0.95)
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

local function buildGlowingBollard(parent: Instance, pos: Vector3, heroLight: boolean?)
	local m = Instance.new("Model")
	m.Name = "GlowingBollard"
	m.Parent = parent

	part({
		Name = "BollardShaft",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2.7, 0.95, 0.95),
		CFrame = CFrame.new(pos + Vector3.new(0, 1.35, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(34, 40, 50),
		Material = Enum.Material.Metal,
		Reflectance = 0.25,
		Decorative = true,
		Tag = StreamingTags.StreetFurniture,
		Parent = m,
	})
	local band = part({
		Name = "BollardGlowBand",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.45, 0.92, 0.92),
		CFrame = CFrame.new(pos + Vector3.new(0, 2.85, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(255, 206, 128),
		Material = Enum.Material.Neon,
		Decorative = true,
		CastShadow = false,
		Tag = StreamingTags.StreetFurniture,
		Parent = m,
	})
	CollectionService:AddTag(band, DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT)
	part({
		Name = "BollardCap",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.22, 1.0, 1.0),
		CFrame = CFrame.new(pos + Vector3.new(0, 3.16, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(48, 54, 66),
		Material = Enum.Material.Metal,
		Decorative = true,
		Tag = StreamingTags.StreetFurniture,
		Parent = m,
	})

	if heroLight then
		local pl = Instance.new("PointLight")
		pl.Color = Color3.fromRGB(255, 198, 122)
		pl.Brightness = 1.35
		pl.Range = 14
		pl.Shadows = false
		pl.Enabled = true
		pl.Parent = band
		CollectionService:AddTag(pl, DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT)
	end
end

local function buildGlowingWoodenBench(parent: Instance, pos: Vector3, yawDeg: number, heroLight: boolean?)
	local m = Instance.new("Model")
	m.Name = "GlowingWoodenBench"
	m.Parent = parent

	local cf = CFrame.new(pos) * CFrame.Angles(0, math.rad(yawDeg), 0)
	local timber = Color3.fromRGB(148, 92, 52)
	local steel = Color3.fromRGB(36, 42, 52)

	-- Architectural dark steel leg frames & base plinth
	for _, xOff in ipairs({ -2.4, 2.4 }) do
		part({
			Name = "BenchLeg",
			Size = Vector3.new(0.4, 1.55, 1.9),
			CFrame = cf * CFrame.new(xOff, 0.78, 0),
			Color = steel,
			Material = Enum.Material.Metal,
			Tag = StreamingTags.StreetFurniture,
			Parent = m,
		})
	end
	-- Recessed warm-amber under-glow LED strip (matches target foreground bench!)
	local led = part({
		Name = "BenchUnderGlowLED",
		Size = Vector3.new(5.4, 0.16, 0.45),
		CFrame = cf * CFrame.new(0, 1.32, 0.55),
		Color = Color3.fromRGB(255, 196, 108),
		Material = Enum.Material.Neon,
		Decorative = true,
		CastShadow = false,
		Tag = StreamingTags.StreetFurniture,
		Parent = m,
	})
	CollectionService:AddTag(led, DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT)

	if heroLight then
		local pl = Instance.new("PointLight")
		pl.Color = Color3.fromRGB(255, 190, 104)
		pl.Brightness = 1.25
		pl.Range = 12
		pl.Shadows = false
		pl.Enabled = true
		pl.Parent = led
		CollectionService:AddTag(pl, DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT)
	end

	-- 3 slatted timber seat planks
	for _, zOff in ipairs({ -0.58, 0, 0.58 }) do
		part({
			Name = "BenchSeatSlat",
			Size = Vector3.new(6.2, 0.22, 0.48),
			CFrame = cf * CFrame.new(0, 1.65, zOff),
			Color = timber,
			Material = Enum.Material.WoodPlanks,
			Tag = StreamingTags.StreetFurniture,
			Parent = m,
		})
	end
	-- 2 angled slatted timber backrest planks
	for idx, yOff in ipairs({ 2.35, 3.05 }) do
		part({
			Name = "BenchBackSlat_" .. tostring(idx),
			Size = Vector3.new(6.2, 0.52, 0.2),
			CFrame = cf * CFrame.new(0, yOff, -0.92 - (idx - 1) * 0.14) * CFrame.Angles(math.rad(-14), 0, 0),
			Color = timber,
			Material = Enum.Material.WoodPlanks,
			Decorative = true,
			Tag = StreamingTags.StreetFurniture,
			Parent = m,
		})
	end
end

local function buildSlattedLitterBin(parent: Instance, pos: Vector3, yawDeg: number)
	local m = Instance.new("Model")
	m.Name = "SlattedLitterBin"
	m.Parent = parent

	local cf = CFrame.new(pos) * CFrame.Angles(0, math.rad(yawDeg), 0)
	local metal = Color3.fromRGB(36, 42, 50)
	-- Inner dark liner core
	part({
		Name = "BinCore",
		Size = Vector3.new(1.55, 2.7, 1.55),
		CFrame = cf * CFrame.new(0, 1.35, 0),
		Color = Color3.fromRGB(20, 24, 30),
		Material = Enum.Material.Metal,
		Tag = StreamingTags.StreetFurniture,
		Parent = m,
	})
	-- Top rim & base plinth
	part({
		Name = "BinTopRim",
		Size = Vector3.new(1.85, 0.22, 1.85),
		CFrame = cf * CFrame.new(0, 2.75, 0),
		Color = Color3.fromRGB(54, 62, 74),
		Material = Enum.Material.Metal,
		Decorative = true,
		Tag = StreamingTags.StreetFurniture,
		Parent = m,
	})
	-- Architectural vertical slats on front & back faces
	for _, xOff in ipairs({ -0.62, -0.21, 0.21, 0.62 }) do
		for _, zOff in ipairs({ -0.82, 0.82 }) do
			part({
				Name = "BinSlat",
				Size = Vector3.new(0.18, 2.45, 0.12),
				CFrame = cf * CFrame.new(xOff, 1.4, zOff),
				Color = metal,
				Material = Enum.Material.Metal,
				Decorative = true,
				CastShadow = false,
				Tag = StreamingTags.StreetFurniture,
				Parent = m,
			})
		end
	end
end

local function buildBusShelter(parent: Instance, pos: Vector3, yawDeg: number, heroLight: boolean?)
	local m = Instance.new("Model")
	m.Name = "BusStopShelter"
	m.Parent = parent

	local cf = CFrame.new(pos) * CFrame.Angles(0, math.rad(yawDeg), 0)
	part({
		Name = "ShelterRoof",
		Size = Vector3.new(12.5, 0.45, 5.2),
		CFrame = cf * CFrame.new(0, 8.6, 0),
		Color = Color3.fromRGB(30, 36, 46),
		Material = Enum.Material.Metal,
		Tag = StreamingTags.StreetFurniture,
		Parent = m,
	})
	part({
		Name = "ShelterBackGlass",
		Size = Vector3.new(11.6, 7.8, 0.25),
		CFrame = cf * CFrame.new(0, 4.4, -2.2),
		Color = Color3.fromRGB(185, 220, 240),
		Material = Enum.Material.Glass,
		Transparency = 0.42,
		Reflectance = 0.35,
		Decorative = true,
		Tag = StreamingTags.StreetFurniture,
		Parent = m,
	})
	for _, xOff in ipairs({ -5.8, 5.8 }) do
		part({
			Name = "ShelterPost",
			Size = Vector3.new(0.45, 8.5, 0.45),
			CFrame = cf * CFrame.new(xOff, 4.25, -2.2),
			Color = Color3.fromRGB(44, 52, 64),
			Material = Enum.Material.Metal,
			Tag = StreamingTags.StreetFurniture,
			Parent = m,
		})
	end
	part({
		Name = "ShelterBench",
		Size = Vector3.new(7.4, 0.4, 1.7),
		CFrame = cf * CFrame.new(-0.8, 1.85, -1.0),
		Color = Color3.fromRGB(152, 100, 58),
		Material = Enum.Material.WoodPlanks,
		Tag = StreamingTags.StreetFurniture,
		Parent = m,
	})
	-- Lit Vertical Advert Panel (cycles fictional AVERON ads; pink-magenta glow matching target!)
	local adBox = part({
		Name = "BusAdvertPanel",
		Size = Vector3.new(0.45, 6.2, 3.8),
		CFrame = cf * CFrame.new(5.8, 4.3, 0),
		Color = Color3.fromRGB(22, 28, 42),
		Material = Enum.Material.Metal,
		Tag = StreamingTags.StreetFurniture,
		Parent = m,
	})

	local labels: { { Frame: Frame, Brand: TextLabel, Headline: TextLabel } } = {}
	for _, face in ipairs({ Enum.NormalId.Left, Enum.NormalId.Right }) do
		local sgui = Instance.new("SurfaceGui")
		sgui.Face = face
		sgui.LightInfluence = 0.15
		sgui.Brightness = 1.6
		sgui.Parent = adBox

		local bg = Instance.new("Frame")
		bg.Size = UDim2.fromScale(1, 1)
		bg.BorderSizePixel = 0
		bg.BackgroundColor3 = Color3.fromRGB(34, 16, 48)
		bg.Parent = sgui

		local brandLbl = Instance.new("TextLabel")
		brandLbl.Size = UDim2.fromScale(0.9, 0.35)
		brandLbl.Position = UDim2.fromScale(0.05, 0.18)
		brandLbl.BackgroundTransparency = 1
		brandLbl.Font = Enum.Font.GothamBlack
		brandLbl.TextScaled = true
		brandLbl.TextColor3 = Color3.fromRGB(236, 72, 153)
		brandLbl.Text = "AVERON MOTORS"
		brandLbl.Parent = bg

		local headLbl = Instance.new("TextLabel")
		headLbl.Size = UDim2.fromScale(0.88, 0.32)
		headLbl.Position = UDim2.fromScale(0.06, 0.55)
		headLbl.BackgroundTransparency = 1
		headLbl.Font = Enum.Font.GothamBold
		headLbl.TextScaled = true
		headLbl.TextColor3 = Color3.fromRGB(248, 250, 252)
		headLbl.Text = "THE NEW GT-E COUPÉ"
		headLbl.Parent = bg

		table.insert(labels, { Frame = bg, Brand = brandLbl, Headline = headLbl })
	end

	if heroLight then
		local pl = Instance.new("PointLight")
		pl.Color = Color3.fromRGB(244, 132, 204)
		pl.Brightness = 1.4
		pl.Range = 16
		pl.Shadows = false
		pl.Enabled = true
		pl.Parent = adBox
		CollectionService:AddTag(pl, DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT)
	end

	-- Animate fictional brand ads only during active gameplay (zero loop in Studio Edit mode!)
	if RunService:IsRunning() then
		task.spawn(function()
			local adIdx = 1
			local ads = StreetFurnitureConfig.BusStopAds
			while adBox.Parent do
				local ad = ads[adIdx]
				for _, entry in ipairs(labels) do
					entry.Frame.BackgroundColor3 = Color3.fromRGB(ad.Bg[1], ad.Bg[2], ad.Bg[3])
					entry.Brand.TextColor3 = Color3.fromRGB(ad.Accent[1], ad.Accent[2], ad.Accent[3])
					entry.Brand.Text = ad.Brand
					entry.Headline.Text = ad.Headline
				end
				adIdx = (adIdx % #ads) + 1
				task.wait(8)
			end
		end)
	end
end

local function buildDigitalInfoKiosk(parent: Instance, pos: Vector3, yawDeg: number, labelText: string?)
	local m = Instance.new("Model")
	m.Name = "DigitalInfoKiosk"
	m.Parent = parent

	local cf = CFrame.new(pos) * CFrame.Angles(0, math.rad(yawDeg), 0)
	local body = part({
		Name = "KioskFrame",
		Size = Vector3.new(2.8, 7.2, 0.75),
		CFrame = cf * CFrame.new(0, 3.6, 0),
		Color = Color3.fromRGB(22, 30, 44),
		Material = Enum.Material.Metal,
		Tag = StreamingTags.StreetFurniture,
		Parent = m,
	})
	for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
		local sgui = Instance.new("SurfaceGui")
		sgui.Face = face
		sgui.LightInfluence = 0.15
		sgui.Brightness = 1.5
		sgui.Parent = body

		local bg = Instance.new("Frame")
		bg.Size = UDim2.fromScale(0.88, 0.76)
		bg.Position = UDim2.fromScale(0.06, 0.10)
		bg.BorderSizePixel = 0
		bg.BackgroundColor3 = Color3.fromRGB(14, 48, 86)
		bg.Parent = sgui

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(0.9, 0.85)
		lbl.Position = UDim2.fromScale(0.05, 0.08)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamBold
		lbl.TextScaled = true
		lbl.TextColor3 = Color3.fromRGB(160, 228, 255)
		lbl.Text = labelText or "AVERON CITY\nDIRECTORY"
		lbl.Parent = bg
	end
end

local function buildBikeRack(parent: Instance, pos: Vector3, yawDeg: number)
	local m = Instance.new("Model")
	m.Name = "BikeRack"
	m.Parent = parent

	local cf = CFrame.new(pos) * CFrame.Angles(0, math.rad(yawDeg), 0)
	part({
		Name = "RackBaseRail",
		Size = Vector3.new(5.6, 0.16, 1.4),
		CFrame = cf * CFrame.new(0, 0.08, 0),
		Color = Color3.fromRGB(48, 56, 68),
		Material = Enum.Material.Metal,
		Decorative = true,
		Tag = StreamingTags.StreetFurniture,
		Parent = m,
	})
	for _, xOff in ipairs({ -2.0, 0, 2.0 }) do
		part({
			Name = "BikeLoop",
			Size = Vector3.new(0.22, 2.1, 1.2),
			CFrame = cf * CFrame.new(xOff, 1.1, 0),
			Color = Color3.fromRGB(178, 186, 198),
			Material = Enum.Material.Metal,
			Decorative = true,
			Tag = StreamingTags.StreetFurniture,
			Parent = m,
		})
	end
end

local function buildFireHydrant(parent: Instance, pos: Vector3)
	local m = Instance.new("Model")
	m.Name = "FireHydrant"
	m.Parent = parent

	part({
		Name = "HydrantBody",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2.1, 0.85, 0.85),
		CFrame = CFrame.new(pos + Vector3.new(0, 1.05, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(196, 44, 48),
		Material = Enum.Material.Metal,
		Decorative = true,
		Tag = StreamingTags.StreetFurniture,
		Parent = m,
	})
	part({
		Name = "HydrantBonnet",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(0.95, 0.7, 0.95),
		Position = pos + Vector3.new(0, 2.15, 0),
		Color = Color3.fromRGB(178, 38, 42),
		Material = Enum.Material.Metal,
		Decorative = true,
		Tag = StreamingTags.StreetFurniture,
		Parent = m,
	})
end

local function buildRoadSign(parent: Instance, pos: Vector3, yawDeg: number, labelText: string?)
	local m = Instance.new("Model")
	m.Name = "RoadSign"
	m.Parent = parent

	-- Realistic slim street traffic sign (fixes G3 oversized flat plank blocking street view!)
	local cf = CFrame.new(pos) * CFrame.Angles(0, math.rad(yawDeg), 0)
	part({
		Name = "SignPole",
		Size = Vector3.new(0.16, 6.4, 0.16),
		CFrame = cf * CFrame.new(0, 3.2, 0),
		Color = Color3.fromRGB(142, 150, 162),
		Material = Enum.Material.Metal,
		Decorative = true,
		Tag = StreamingTags.StreetFurniture,
		Parent = m,
	})
	local board = part({
		Name = "SignBoard",
		Size = Vector3.new(1.45, 1.15, 0.08),
		CFrame = cf * CFrame.new(0, 6.1, 0),
		Color = Color3.fromRGB(24, 42, 72),
		Material = Enum.Material.Metal,
		Decorative = true,
		Tag = StreamingTags.StreetFurniture,
		Parent = m,
	})
	local sgui = Instance.new("SurfaceGui")
	sgui.Face = Enum.NormalId.Front
	sgui.Parent = board
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(0.92, 0.92)
	lbl.Position = UDim2.fromScale(0.04, 0.04)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBold
	lbl.TextScaled = true
	lbl.TextColor3 = Color3.fromRGB(248, 250, 252)
	lbl.Text = labelText or "AVERON"
	lbl.Parent = sgui
end

local function buildCentralCivicPlaza(parent: Instance)
	local plaza = Instance.new("Folder")
	plaza.Name = "AveronCentralCivicPlaza"
	plaza.Parent = parent

	-- Purposeful central civic square flanking SpawnLocation (X = -38..38, Z = -26..26)
	-- Large-format warm travertine stone deck with subtle wet gloss reflecting fountain & sunset lights
	part({
		Name = "CivicPlazaBase",
		Size = Vector3.new(76, 0.55, 52),
		Position = Vector3.new(0, -0.22, 0),
		Color = Color3.fromRGB(204, 198, 188),
		Material = Enum.Material.Marble,
		Reflectance = 0.26,
		Parent = plaza,
	})
	-- Large-format stone tile mortar joint grid (12x12 stud paving pattern — breaks up flat slabs!)
	for x = -30, 30, 12 do
		part({
			Name = "PlazaTileJointX",
			Size = Vector3.new(0.18, 0.04, 48),
			Position = Vector3.new(x, 0.065, 0),
			Color = Color3.fromRGB(118, 120, 126),
			Material = Enum.Material.Concrete,
			Decorative = true,
			CastShadow = false,
			Parent = plaza,
		})
	end
	for z = -18, 18, 12 do
		part({
			Name = "PlazaTileJointZ",
			Size = Vector3.new(72, 0.04, 0.18),
			Position = Vector3.new(0, 0.065, z),
			Color = Color3.fromRGB(118, 120, 126),
			Material = Enum.Material.Concrete,
			Decorative = true,
			CastShadow = false,
			Parent = plaza,
		})
	end
	-- Contrasting dark granite border strips + warm inset edge LED markers
	for _, zOff in ipairs({ -24.5, 24.5 }) do
		part({
			Name = "PlazaInlayStrip",
			Size = Vector3.new(74, 0.08, 1.8),
			Position = Vector3.new(0, 0.08, zOff),
			Color = Color3.fromRGB(68, 76, 88),
			Material = Enum.Material.Slate,
			Decorative = true,
			CastShadow = false,
			Parent = plaza,
		})
		for x = -32, 32, 16 do
			local inset = part({
				Name = "PlazaInsetEdgeLED",
				Size = Vector3.new(1.2, 0.06, 0.35),
				Position = Vector3.new(x, 0.11, zOff),
				Color = Color3.fromRGB(255, 210, 138),
				Material = Enum.Material.Neon,
				Decorative = true,
				CastShadow = false,
				Parent = plaza,
			})
			CollectionService:AddTag(inset, DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT)
		end
	end
	-- Manicured foreground clipped hedge with flowers backing the Target PLAZA/HERO foreground bench trio!
	buildPlanterBox(plaza, Vector3.new(-26.2, 0, 21.6), 12.5, 4.2, nil, true)

	-- 1. SHOWPIECE 2-TIER ELECTRIC-BLUE & WHITE FOUNTAIN + RADIAL CIRCULAR PLAZA (X = -22, Z = 0)
	local fc = PlazaLandscapeConfig.FountainCenter
	local fPos = Vector3.new(fc[1], fc[2], fc[3])
	local fountainModel = Instance.new("Model")
	fountainModel.Name = "AveronShowpieceFountain"
	fountainModel.Parent = plaza

	-- Glossy wet dark-marble circular apron reflecting the blue & white fountain lights cleanly
	part({
		Name = "FountainWetReflectiveApron",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.08, 25.5, 25.5),
		CFrame = CFrame.new(fPos + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(66, 76, 94),
		Material = Enum.Material.Marble,
		Reflectance = 0.48,
		Decorative = true,
		CastShadow = false,
		Tag = StreamingTags.HeroLandmark,
		Parent = fountainModel,
	})
	-- Circular radial paving border ring & 4 radiating stone walkways
	part({
		Name = "PlazaRadialStoneRing",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.14, 29.0, 29.0),
		CFrame = CFrame.new(fPos + Vector3.new(0, 0.04, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(168, 164, 156),
		Material = Enum.Material.Concrete,
		Decorative = true,
		CastShadow = false,
		Tag = StreamingTags.HeroLandmark,
		Parent = fountainModel,
	})
	for _, rad in ipairs({
		{ size = Vector3.new(54, 0.08, 5.2), pos = Vector3.new(4, 0.075, 0) },
		{ size = Vector3.new(5.2, 0.08, 44), pos = Vector3.new(-22, 0.075, 0) },
	}) do
		part({
			Name = "PlazaRadiatingWalkway",
			Size = rad.size,
			Position = rad.pos,
			Color = Color3.fromRGB(224, 218, 208),
			Material = Enum.Material.Concrete,
			Decorative = true,
			CastShadow = false,
			Tag = StreamingTags.HeroLandmark,
			Parent = fountainModel,
		})
	end

	-- Stepped stone seating ring (Tier 0)
	part({
		Name = "FountainSteppedRing",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.9, 21.0, 21.0),
		CFrame = CFrame.new(fPos + Vector3.new(0, 0.45, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(192, 186, 178),
		Material = Enum.Material.Marble,
		Tag = StreamingTags.HeroLandmark,
		Parent = fountainModel,
	})
	-- Lower Basin Stone Rim (Tier 1)
	part({
		Name = "FountainOuterRim",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2.0, 17.6, 17.6),
		CFrame = CFrame.new(fPos + Vector3.new(0, 1.0, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(214, 208, 200),
		Material = Enum.Material.Marble,
		Tag = StreamingTags.HeroLandmark,
		Parent = fountainModel,
	})
	local water = part({
		Name = "FountainWaterBasin",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.5, 15.6, 15.6),
		CFrame = CFrame.new(fPos + Vector3.new(0, 1.15, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(28, 168, 245),
		Material = Enum.Material.Glass,
		Transparency = 0.18,
		Reflectance = 0.65,
		Decorative = true,
		Tag = StreamingTags.HeroLandmark,
		Parent = fountainModel,
	})
	-- Electric-blue & white underwater neon uplight rings (matches target fountain glow!)
	local blueRing = part({
		Name = "FountainElectricBlueRing",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.28, 14.2, 14.2),
		CFrame = CFrame.new(fPos + Vector3.new(0, 1.78, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(36, 188, 255),
		Material = Enum.Material.Neon,
		Transparency = 0.25,
		Decorative = true,
		CastShadow = false,
		Tag = StreamingTags.HeroLandmark,
		Parent = fountainModel,
	})
	CollectionService:AddTag(blueRing, DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT)

	-- Upper Pedestal & Tier-2 Bowl
	part({
		Name = "FountainCenterColumn",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(5.8, 3.4, 3.4),
		CFrame = CFrame.new(fPos + Vector3.new(0, 2.9, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(220, 214, 206),
		Material = Enum.Material.Marble,
		Tag = StreamingTags.HeroLandmark,
		Parent = fountainModel,
	})
	part({
		Name = "FountainUpperBowl",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.1, 7.6, 7.6),
		CFrame = CFrame.new(fPos + Vector3.new(0, 4.3, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(216, 210, 202),
		Material = Enum.Material.Marble,
		Tag = StreamingTags.HeroLandmark,
		Parent = fountainModel,
	})
	part({
		Name = "FountainUpperWaterGlow",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.35, 6.4, 6.4),
		CFrame = CFrame.new(fPos + Vector3.new(0, 4.78, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(168, 232, 255),
		Material = Enum.Material.Neon,
		Transparency = 0.2,
		Decorative = true,
		CastShadow = false,
		Tag = StreamingTags.HeroLandmark,
		Parent = fountainModel,
	})
	local nozzle = part({
		Name = "FountainNozzle",
		Size = Vector3.new(1.2, 0.7, 1.2),
		Position = fPos + Vector3.new(0, 6.1, 0),
		Color = Color3.fromRGB(205, 168, 78),
		Material = Enum.Material.Metal,
		Decorative = true,
		Tag = StreamingTags.HeroLandmark,
		Parent = fountainModel,
	})

	-- Tall Central White-Blue Water Jet ("Core" tier — active on High, Med, and Low)
	local qHigh = PlazaLandscapeConfig.FountainQuality.High
	local coreJet = Instance.new("ParticleEmitter")
	coreJet.Name = "FountainCoreTallJet"
	coreJet.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(160, 234, 255)),
		ColorSequenceKeypoint.new(0.45, Color3.fromRGB(238, 250, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(56, 189, 248)),
	})
	coreJet.LightEmission = 0.75
	coreJet.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1.35) })
	coreJet.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
	coreJet.Lifetime = NumberRange.new(1.3, 1.8)
	coreJet.Rate = qHigh.CoreRate
	coreJet.Speed = NumberRange.new(18, 23)
	coreJet.SpreadAngle = Vector2.new(10, 10)
	coreJet.Acceleration = Vector3.new(0, -24, 0)
	coreJet:SetAttribute("Tier", "Core")
	coreJet.Parent = nozzle
	CollectionService:AddTag(coreJet, DistrictPlazaAndRoadsBuilder.TAG_FOUNTAIN_EMITTER)

	-- 8 Radial Arcing Water Jets around the basin (4 "Ring4" + 4 "Ring8" for High/Med/Low quality scaling!)
	for i = 1, 8 do
		local angle = (i - 1) * (math.pi / 4)
		local r = 5.8
		local jPos = fPos + Vector3.new(math.cos(angle) * r, 2.0, math.sin(angle) * r)
		local jPart = part({
			Name = "FountainRingNozzle_" .. tostring(i),
			Size = Vector3.new(0.45, 0.45, 0.45),
			CFrame = CFrame.lookAt(jPos, fPos + Vector3.new(0, 14, 0)),
			Color = Color3.fromRGB(190, 158, 76),
			Material = Enum.Material.Metal,
			Decorative = true,
			CastShadow = false,
			Tag = StreamingTags.HeroLandmark,
			Parent = fountainModel,
		})
		local tier = if i % 2 == 1 then "Ring4" else "Ring8"
		local ringJet = Instance.new("ParticleEmitter")
		ringJet.Name = "FountainRingJet_" .. tostring(i)
		ringJet.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(56, 189, 248)),
			ColorSequenceKeypoint.new(0.6, Color3.fromRGB(210, 244, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(36, 160, 245)),
		})
		ringJet.LightEmission = 0.65
		ringJet.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.28), NumberSequenceKeypoint.new(1, 0.85) })
		ringJet.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		ringJet.Lifetime = NumberRange.new(1.0, 1.45)
		ringJet.Rate = if tier == "Ring4" then qHigh.Ring4Rate else qHigh.Ring8Rate
		ringJet.Speed = NumberRange.new(13, 16)
		ringJet.SpreadAngle = Vector2.new(8, 8)
		ringJet.Acceleration = Vector3.new(0, -20, 0)
		ringJet.EmissionDirection = Enum.NormalId.Front
		ringJet:SetAttribute("Tier", tier)
		ringJet.Parent = jPart
		CollectionService:AddTag(ringJet, DistrictPlazaAndRoadsBuilder.TAG_FOUNTAIN_EMITTER)
	end

	-- Soft Glowing Base Mist ("Mist" tier — disabled on Low quality)
	local mist = Instance.new("ParticleEmitter")
	mist.Name = "FountainBaseMist"
	mist.Color = ColorSequence.new(Color3.fromRGB(168, 228, 255))
	mist.LightEmission = 0.5
	mist.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.0), NumberSequenceKeypoint.new(1, 4.6) })
	mist.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.72), NumberSequenceKeypoint.new(1, 1) })
	mist.Lifetime = NumberRange.new(1.5, 2.4)
	mist.Rate = qHigh.MistRate
	mist.Speed = NumberRange.new(1.5, 3.0)
	mist.SpreadAngle = Vector2.new(65, 65)
	mist:SetAttribute("Tier", "Mist")
	mist.Parent = water
	CollectionService:AddTag(mist, DistrictPlazaAndRoadsBuilder.TAG_FOUNTAIN_EMITTER)

	-- Underwater Blue & White PointLights (budgeted: 2 total)
	local blueLight = Instance.new("PointLight")
	blueLight.Color = Color3.fromRGB(36, 178, 255)
	blueLight.Brightness = 2.6
	blueLight.Range = 34
	blueLight.Shadows = false
	blueLight.Parent = water
	CollectionService:AddTag(blueLight, DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT)

	local whiteLight = Instance.new("PointLight")
	whiteLight.Color = Color3.fromRGB(228, 246, 255)
	whiteLight.Brightness = 1.6
	whiteLight.Range = 24
	whiteLight.Shadows = false
	whiteLight.Parent = nozzle
	CollectionService:AddTag(whiteLight, DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT)

	-- Soft spatial fountain water sound with natural distance rolloff
	local waterSfx = Instance.new("Sound")
	waterSfx.Name = "FountainWaterAmbience"
	waterSfx.SoundId = "rbxassetid://9112854440"
	waterSfx.Volume = 0.32
	waterSfx.Looped = true
	waterSfx.RollOffMinDistance = 10
	waterSfx.RollOffMaxDistance = 68
	waterSfx.Parent = water
	if RunService:IsRunning() then
		pcall(function()
			waterSfx:Play()
		end)
	end

	-- 4 Glowing Wooden Benches facing directly inward toward the fountain!
	for _, bSpec in ipairs(PlazaLandscapeConfig.FountainFacingBenches) do
		buildGlowingWoodenBench(
			plaza,
			Vector3.new(bSpec.Position[1], bSpec.Position[2], bSpec.Position[3]),
			bSpec.YawDeg,
			false
		)
	end

	-- Textured LeafyGrass pocket lawns & clipped hedge dividers (eliminates blank tile fields!)
	for _, lawn in ipairs({
		{ pos = Vector3.new(4, 0, -18), sx = 12, sz = 7 },
		{ pos = Vector3.new(4, 0, 18), sx = 12, sz = 7 },
	}) do
		part({
			Name = "PlazaPocketLawn",
			Size = Vector3.new(lawn.sx, 0.22, lawn.sz),
			Position = lawn.pos + Vector3.new(0, 0.11, 0),
			Color = Color3.fromRGB(62, 124, 68),
			Material = Enum.Material.LeafyGrass,
			Decorative = true,
			Tag = StreamingTags.Vegetation,
			Parent = plaza,
		})
		buildPlanterBox(plaza, lawn.pos + Vector3.new(0, 0, if lawn.pos.Z < 0 then -3.5 else 3.5), lawn.sx, 2.6, nil, true)
	end

	-- Low architectural stone seating walls with warm under-lip LED glow & flower planters (eliminates empty right plaza!)
	for _, sw in ipairs({
		{ pos = Vector3.new(4, 0, -8.5), len = 12 },
		{ pos = Vector3.new(4, 0, 8.5), len = 12 },
	}) do
		part({
			Name = "PlazaSeatingWall",
			Size = Vector3.new(sw.len, 1.65, 2.1),
			Position = sw.pos + Vector3.new(0, 0.825, 0),
			Color = Color3.fromRGB(204, 198, 188),
			Material = Enum.Material.Marble,
			Tag = StreamingTags.HeroLandmark,
			Parent = plaza,
		})
		local lipLed = part({
			Name = "SeatingWallGlow",
			Size = Vector3.new(sw.len - 0.6, 0.14, 2.2),
			Position = sw.pos + Vector3.new(0, 1.48, 0),
			Color = Color3.fromRGB(255, 206, 128),
			Material = Enum.Material.Neon,
			Decorative = true,
			CastShadow = false,
			Tag = StreamingTags.HeroLandmark,
			Parent = plaza,
		})
		CollectionService:AddTag(lipLed, DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT)
	end
	-- Lush uplit feature trees & flower planters framing the East & South-East plaza corridor
	buildPlanterBox(plaza, Vector3.new(10, 0, 18), 6.5, 5.5, "maple", true)
	buildPlanterBox(plaza, Vector3.new(-8, 0, -18), 6.5, 5.5, "oak", true)
	buildPlanterBox(plaza, Vector3.new(14, 0, -2.5), 5.5, 4.0, nil, true)
	buildPlanterBox(plaza, Vector3.new(14, 0, 2.5), 5.5, 4.0, nil, true)

	-- 2. CITY MUSIC FESTIVAL & CIVIC EVENT STAGE (North-East Plaza: X = 22, Z = -14)
	-- Permanent timber terrace deck + dynamic show/hide FestivalStageOverlay tied to EventService ("city_festival")!
	local sPos = Vector3.new(22, 0, -14)
	part({
		Name = "FestivalStageDeck",
		Size = Vector3.new(18, 1.4, 12),
		Position = sPos + Vector3.new(0, 0.7, 0),
		Color = Color3.fromRGB(132, 88, 56),
		Material = Enum.Material.WoodPlanks,
		Tag = StreamingTags.HeroLandmark,
		Parent = plaza,
	})
	-- Stepped seating edge along the front of the event terrace
	part({
		Name = "EventTerraceStep",
		Size = Vector3.new(18, 0.65, 2.2),
		Position = sPos + Vector3.new(0, 0.325, 7.0),
		Color = Color3.fromRGB(196, 190, 182),
		Material = Enum.Material.Concrete,
		Tag = StreamingTags.HeroLandmark,
		Parent = plaza,
	})

	local stageOverlay = Instance.new("Model")
	stageOverlay.Name = "FestivalStageOverlay"
	stageOverlay.Parent = plaza
	CollectionService:AddTag(stageOverlay, DistrictPlazaAndRoadsBuilder.TAG_FESTIVAL_STAGE)

	part({
		Name = "FestivalStageCanopy",
		Size = Vector3.new(19, 0.7, 13),
		Position = sPos + Vector3.new(0, 11.2, 0),
		Color = Color3.fromRGB(24, 34, 54),
		Material = Enum.Material.Metal,
		Tag = StreamingTags.HeroLandmark,
		Parent = stageOverlay,
	})
	local stageBanner = part({
		Name = "FestivalStageBackdrop",
		Size = Vector3.new(16, 6.5, 0.5),
		Position = sPos + Vector3.new(0, 5.8, -5.6),
		Color = Color3.fromRGB(18, 28, 48),
		Material = Enum.Material.SmoothPlastic,
		Tag = StreamingTags.HeroLandmark,
		Parent = stageOverlay,
	})
	local sgui = Instance.new("SurfaceGui")
	sgui.Face = Enum.NormalId.Front
	sgui.LightInfluence = 0.2
	sgui.Parent = stageBanner
	local slbl = Instance.new("TextLabel")
	slbl.Size = UDim2.fromScale(1, 1)
	slbl.BackgroundTransparency = 1
	slbl.Text = "AVERON CIVIC STAGE\nCITY MUSIC FESTIVAL"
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
				Tag = StreamingTags.HeroLandmark,
				Parent = stageOverlay,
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
			Decorative = true,
			Parent = plaza,
		})
		-- 2 Bistro chairs flanking each cafe table
		for _, cOff in ipairs({ Vector3.new(-2.1, 0, 0), Vector3.new(2.1, 0, 0) }) do
			part({
				Name = "CafeChairSeat",
				Size = Vector3.new(1.3, 0.2, 1.3),
				Position = tPos + cOff + Vector3.new(0, 1.6, 0),
				Color = Color3.fromRGB(54, 62, 74),
				Material = Enum.Material.Metal,
				Decorative = true,
				Parent = plaza,
			})
		end
	end
	-- Warm overhead bistro string lights spanning the cafe terrace
	for lx = -8, 8, 4 do
		local bulb = part({
			Name = "CafeStringLightBulb",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(0.45, 0.45, 0.45),
			Position = cafeCenter + Vector3.new(lx, 9.2, 0),
			Color = Color3.fromRGB(255, 214, 138),
			Material = Enum.Material.Neon,
			Decorative = true,
			CastShadow = false,
			Parent = plaza,
		})
		CollectionService:AddTag(bulb, DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT)
	end
	-- Sleek outdoor coffee counter bar beside Shopping District
	part({
		Name = "CafeCoffeeCounter",
		Size = Vector3.new(2.2, 3.4, 8.5),
		Position = cafeCenter + Vector3.new(8.2, 1.8, 0),
		Color = Color3.fromRGB(48, 38, 32),
		Material = Enum.Material.WoodPlanks,
		Tag = StreamingTags.StreetFurniture,
		Parent = plaza,
	})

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

	-- 5. CORNER RAISED PLANTERS WITH LAYERED TREES (SW planter shifted clear of Hero Foreground Trio!)
	buildPlanterBox(plaza, Vector3.new(-36, 0, 23.5), 7, 5, "flowering")
	buildPlanterBox(plaza, Vector3.new(-32, 0, -17), 9, 9, "oak")
	buildPlanterBox(plaza, Vector3.new(32, 0, -21), 8, 6, "cypress")
	buildPlanterBox(plaza, Vector3.new(32, 0, 21), 8, 6, "flowering")
end

local function buildDetailedRoadNetwork(parent: Instance)
	local roads = Instance.new("Folder")
	roads.Name = "AveronDetailedRoads"
	roads.Parent = parent

	-- 1. Subtle Asphalt Wear Variation: tyre-wear tracks & weathered patches (breaks up flat asphalt!)
	for _, laneZ in ipairs(StreetFurnitureConfig.RoadLanesZ) do
		for _, wheelOff in ipairs({ -2.1, 2.1 }) do
			part({
				Name = "TyreWearTrack",
				Size = Vector3.new(430, 0.02, 1.45),
				Position = Vector3.new(0, -0.092, laneZ + wheelOff),
				Color = Color3.fromRGB(36, 40, 48),
				Material = Enum.Material.Asphalt,
				Transparency = 0.35,
				Decorative = true,
				CastShadow = false,
				Parent = roads,
			})
		end
	end
	for i, patch in ipairs(StreetFurnitureConfig.AsphaltPatches) do
		part({
			Name = "AsphaltPatch_" .. tostring(i),
			Size = Vector3.new(patch.SX, 0.02, patch.SZ),
			Position = Vector3.new(patch.X, -0.09, patch.Z),
			Color = Color3.fromRGB(patch.Tone + 22, patch.Tone + 26, patch.Tone + 32),
			Material = Enum.Material.Asphalt,
			Transparency = 0.2,
			Decorative = true,
			CastShadow = false,
			Parent = roads,
		})
	end

	-- 2. Localized Reflective Rain Puddles (strictly BELOW white road markings so stripes are never obscured!)
	-- NOTE: Removed full-road WetAsphaltReflectiveGlaze & PlazaWetStoneSheen Glass slabs which caused P1 flat black mirror!
	local puddles = {
		{ x = -58, z = 4.5, sx = 18, sz = 7.5 },
		{ x = -34, z = -3.5, sx = 14, sz = 6.0 },
		{ x = -72, z = -6.0, sx = 20, sz = 6.5 },
		{ x = -14, z = 8.0, sx = 16, sz = 5.5 },
		{ x = 22, z = -5.0, sx = 18, sz = 6.5 },
		{ x = 58, z = 5.5, sx = 20, sz = 7.0 },
		{ x = -98, z = 3.0, sx = 22, sz = 7.5 },
		{ x = 96, z = -4.0, sx = 22, sz = 7.0 },
	}
	for i, pd in ipairs(puddles) do
		part({
			Name = "RainPuddle_" .. tostring(i),
			Size = Vector3.new(pd.sx, 0.02, pd.sz),
			Position = Vector3.new(pd.x, -0.082, pd.z),
			Color = Color3.fromRGB(64, 76, 98),
			Material = Enum.Material.Glass,
			Transparency = 0.65,
			Reflectance = 0.62,
			Decorative = true,
			CastShadow = false,
			Parent = roads,
		})
	end

	-- 3. Solid White Outer Lane Lines, Concrete Gutter Strips, Raised Kerbs & Contrasting Sidewalk Borders
	for _, zSign in ipairs({ -1, 1 }) do
		-- Solid white outer edge line (cleanly above asphalt & puddles!)
		part({
			Name = "RoadSolidEdgeLine",
			Size = Vector3.new(436, 0.05, 0.4),
			Position = Vector3.new(0, -0.048, zSign * 12.6),
			Color = Color3.fromRGB(244, 246, 250),
			Material = Enum.Material.SmoothPlastic,
			Decorative = true,
			CastShadow = false,
			Parent = roads,
		})
		-- Recessed darker concrete gutter strip
		part({
			Name = "RoadGutterStrip",
			Size = Vector3.new(440, 0.06, 1.3),
			Position = Vector3.new(0, -0.065, zSign * 13.45),
			Color = Color3.fromRGB(96, 102, 112),
			Material = Enum.Material.Concrete,
			Decorative = true,
			CastShadow = false,
			Parent = roads,
		})
		-- Raised concrete kerb
		part({
			Name = "BoulevardKerb",
			Size = Vector3.new(440, 0.55, 1.1),
			Position = Vector3.new(0, 0.05, zSign * 14.4),
			Color = Color3.fromRGB(192, 196, 202),
			Material = Enum.Material.Concrete,
			Parent = roads,
		})
		-- Contrasting dark granite sidewalk border strip along kerb
		part({
			Name = "SidewalkGraniteBorder",
			Size = Vector3.new(440, 0.06, 1.2),
			Position = Vector3.new(0, 0.075, zSign * 15.55),
			Color = Color3.fromRGB(84, 92, 104),
			Material = Enum.Material.Slate,
			Decorative = true,
			CastShadow = false,
			Parent = roads,
		})
		-- Large-format sidewalk stone tile transverse joints every 14 studs (distinct from Plaza grid!)
		for x = -196, 196, 14 do
			if math.abs(x) > 38 then
				part({
					Name = "SidewalkStoneJoint",
					Size = Vector3.new(0.18, 0.04, 8.2),
					Position = Vector3.new(x, 0.068, zSign * 19.2),
					Color = Color3.fromRGB(132, 134, 140),
					Material = Enum.Material.Concrete,
					Decorative = true,
					CastShadow = false,
					Parent = roads,
				})
			end
		end
	end

	-- 4. Crisp Zebra Crossings + Stop Lines + Direction Arrows + Yellow Tactile Paving
	for _, xCross in ipairs(StreetFurnitureConfig.CrossingsX) do
		for zStripe = -11.2, 11.2, 3.1 do
			part({
				Name = "ZebraStripe",
				Size = Vector3.new(6.2, 0.07, 1.9),
				Position = Vector3.new(xCross, -0.04, zStripe),
				Color = Color3.fromRGB(250, 252, 255),
				Material = Enum.Material.SmoothPlastic,
				Decorative = true,
				CastShadow = false,
				Parent = roads,
			})
		end
		-- White stop lines before each crossing in both travel directions
		part({
			Name = "StopLineEastbound",
			Size = Vector3.new(1.2, 0.06, 11.2),
			Position = Vector3.new(xCross - 5.2, -0.044, 6.4),
			Color = Color3.fromRGB(246, 248, 252),
			Material = Enum.Material.SmoothPlastic,
			Decorative = true,
			CastShadow = false,
			Parent = roads,
		})
		part({
			Name = "StopLineWestbound",
			Size = Vector3.new(1.2, 0.06, 11.2),
			Position = Vector3.new(xCross + 5.2, -0.044, -6.4),
			Color = Color3.fromRGB(246, 248, 252),
			Material = Enum.Material.SmoothPlastic,
			Decorative = true,
			CastShadow = false,
			Parent = roads,
		})
		-- Painted white lane direction arrows
		for _, arrowSpec in ipairs({ { x = xCross - 14, z = 6.5, dir = 1 }, { x = xCross + 14, z = -6.5, dir = -1 } }) do
			part({
				Name = "LaneArrowShaft",
				Size = Vector3.new(5.2, 0.05, 0.65),
				Position = Vector3.new(arrowSpec.x, -0.044, arrowSpec.z),
				Color = Color3.fromRGB(244, 246, 250),
				Material = Enum.Material.SmoothPlastic,
				Decorative = true,
				CastShadow = false,
				Parent = roads,
			})
			part({
				Name = "LaneArrowHeadL",
				Size = Vector3.new(2.2, 0.05, 0.55),
				CFrame = CFrame.new(arrowSpec.x + arrowSpec.dir * 2.2, -0.044, arrowSpec.z - 0.65)
					* CFrame.Angles(0, math.rad(arrowSpec.dir * -35), 0),
				Color = Color3.fromRGB(244, 246, 250),
				Material = Enum.Material.SmoothPlastic,
				Decorative = true,
				CastShadow = false,
				Parent = roads,
			})
			part({
				Name = "LaneArrowHeadR",
				Size = Vector3.new(2.2, 0.05, 0.55),
				CFrame = CFrame.new(arrowSpec.x + arrowSpec.dir * 2.2, -0.044, arrowSpec.z + 0.65)
					* CFrame.Angles(0, math.rad(arrowSpec.dir * 35), 0),
				Color = Color3.fromRGB(244, 246, 250),
				Material = Enum.Material.SmoothPlastic,
				Decorative = true,
				CastShadow = false,
				Parent = roads,
			})
		end
		-- Yellow tactile paving bumps on both sidewalks at the crossing
		for _, zSide in ipairs({ -16.4, 16.4 }) do
			part({
				Name = "TactilePaving",
				Size = Vector3.new(6.0, 0.09, 1.5),
				Position = Vector3.new(xCross, 0.09, zSide),
				Color = Color3.fromRGB(235, 188, 44),
				Material = Enum.Material.DiamondPlate,
				Decorative = true,
				CastShadow = false,
				Parent = roads,
			})
		end
	end

	-- 5. Manholes & Storm Drain Grates along gutters
	for x = -140, 140, 48 do
		part({
			Name = "RoadManhole",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.08, 2.4, 2.4),
			CFrame = CFrame.new(x, -0.07, 7.5) * CFrame.Angles(0, 0, math.rad(90)),
			Color = Color3.fromRGB(64, 68, 76),
			Material = Enum.Material.Metal,
			Decorative = true,
			CastShadow = false,
			Parent = roads,
		})
		part({
			Name = "StormDrainGrate",
			Size = Vector3.new(2.2, 0.08, 1.2),
			Position = Vector3.new(x + 12, -0.07, -13.2),
			Color = Color3.fromRGB(54, 58, 66),
			Material = Enum.Material.DiamondPlate,
			Decorative = true,
			CastShadow = false,
			Parent = roads,
		})
	end

	-- 6. Traffic lights at key boulevard intersections
	buildTrafficLight(roads, Vector3.new(-48, 0, -16), 1)
	buildTrafficLight(roads, Vector3.new(48, 0, 16), -1)
end

-- Deterministic, config-driven street furniture placer (shared by Studio Edit tool & runtime fallback)
local function buildStreetFurnitureFolder(parent: Instance): number
	local existing = parent:FindFirstChild("AveronStreetFurniture")
	if existing then
		existing:Destroy()
	end

	local folder = Instance.new("Folder")
	folder.Name = "AveronStreetFurniture"
	folder.Parent = parent

	local placedCount = 0

	-- 1. Evenly spaced modern streetlamps & avenue tree planters along LampSplines (4 uplit tree species)
	local speciesCycle = PlazaLandscapeConfig.TreeSpecies
	for _, spline in ipairs(StreetFurnitureConfig.LampSplines) do
		local pts = StreetFurnitureConfig.SampleSpline(spline)
		for idx, pt in ipairs(pts) do
			local pos = Vector3.new(pt[1], pt[2], pt[3])
			buildModernStreetLamp(folder, pos, spline.SideSign)
			placedCount += 1

			-- Avenue tree planter offset between lamps (clear of plaza & skybridge)
			local tx = pt[1] + 16
			if math.abs(tx) > 42 and math.abs(tx - 56) > 12 and math.abs(tx + 49) > 12 then
				buildPlanterBox(
					folder,
					Vector3.new(tx, 0, pt[3] + (if pt[3] < 0 then -2.4 else 2.4)),
					5.5,
					5.5,
					speciesCycle[(idx % #speciesCycle) + 1],
					idx % 2 == 0
				)
				placedCount += 1
			end
		end
	end

	-- 2. Evenly spaced glowing cylindrical bollards along BollardSplines (emissive Neon, zero extra light cost)
	for _, spline in ipairs(StreetFurnitureConfig.BollardSplines) do
		local pts = StreetFurnitureConfig.SampleSpline(spline)
		for _, pt in ipairs(pts) do
			-- Keep clear of zebra crossings (+/-44, +/-124) & hero foreground trio (-34.. -26)
			local nearCrossing = false
			for _, cx in ipairs(StreetFurnitureConfig.CrossingsX) do
				if math.abs(pt[1] - cx) < 6 then
					nearCrossing = true
					break
				end
			end
			if not nearCrossing and not (pt[3] > 0 and pt[1] >= -36 and pt[1] <= -22) then
				buildGlowingBollard(folder, Vector3.new(pt[1], pt[2], pt[3]), false)
				placedCount += 1
			end
		end
	end

	-- 3. Curated hero foreground trio, animated bus shelters, digital kiosks, benches, bins, bike racks, hydrants & road signs
	for _, prop in ipairs(StreetFurnitureConfig.HeroAndDistrictProps) do
		local pos = Vector3.new(prop.Position[1], prop.Position[2], prop.Position[3])
		if prop.Kind == "Bollard" then
			buildGlowingBollard(folder, pos, prop.HeroLight)
		elseif prop.Kind == "Bench" then
			buildGlowingWoodenBench(folder, pos, prop.YawDeg, prop.HeroLight)
		elseif prop.Kind == "LitterBin" then
			buildSlattedLitterBin(folder, pos, prop.YawDeg)
		elseif prop.Kind == "BusShelter" then
			buildBusShelter(folder, pos, prop.YawDeg, prop.HeroLight)
		elseif prop.Kind == "InfoKiosk" then
			buildDigitalInfoKiosk(folder, pos, prop.YawDeg, prop.Label)
		elseif prop.Kind == "BikeRack" then
			buildBikeRack(folder, pos, prop.YawDeg)
		elseif prop.Kind == "FireHydrant" then
			buildFireHydrant(folder, pos)
		elseif prop.Kind == "RoadSign" then
			buildRoadSign(folder, pos, prop.YawDeg, prop.Label)
		end
		placedCount += 1
	end

	return placedCount
end

-- Show or hide the City Music Festival stage overlay cleanly without breaking EventService logic
function DistrictPlazaAndRoadsBuilder.SetFestivalStageVisible(isActive: boolean)
	for _, stageModel in ipairs(CollectionService:GetTagged(DistrictPlazaAndRoadsBuilder.TAG_FESTIVAL_STAGE)) do
		for _, desc in ipairs(stageModel:GetDescendants()) do
			if desc:IsA("BasePart") then
				desc.Transparency = if isActive then 0 else 1
				desc.CanCollide = isActive
			elseif desc:IsA("SurfaceGui") then
				desc.Enabled = isActive
			end
		end
	end
end

-- Editor-time Studio placement entry point (called by tools/PlaceStreetFurniture.studio.luau)
function DistrictPlazaAndRoadsBuilder.RebuildStreetFurnitureInStudio(worldFolder: Instance): number
	return buildStreetFurnitureFolder(worldFolder)
end

function DistrictPlazaAndRoadsBuilder.Build(parent: Instance)
	buildCentralCivicPlaza(parent)
	buildDetailedRoadNetwork(parent)
	-- Skip runtime prop placement if pre-baked in Studio Edit Mode!
	if not parent:FindFirstChild("AveronStreetFurniture") then
		buildStreetFurnitureFolder(parent)
	end
end

return DistrictPlazaAndRoadsBuilder
