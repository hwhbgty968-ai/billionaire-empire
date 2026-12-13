--!strict
--[[
	CityArchitectureBuilder.luau
	Procedural architectural builder for AVERON's realistic coastal metropolis:
	- Multi-storey glazed skyscrapers with floor spandrels, stone podiums, spires & helipads
	- Twin sculptural curved/tapered flagship towers (inspired by owner moodboard)
	- Suspension bay bridge & elevated concrete flyover viaducts
	- Detailed residential & civic buildings with realistic proportions
	- Trees, warm streetlamps, crosswalks, and proportioned NPC avatars
]]

local CityArchitectureBuilder = {}

local function part(props: {
	Name: string?,
	Size: Vector3,
	CFrame: CFrame?,
	Position: Vector3?,
	Color: Color3,
	Material: Enum.Material?,
	Transparency: number?,
	Reflectance: number?,
	CanCollide: boolean?,
	Shape: Enum.PartType?,
	Parent: Instance,
}): Part
	local p = Instance.new("Part")
	p.Name = props.Name or "ArchPart"
	p.Size = props.Size
	if props.CFrame then
		p.CFrame = props.CFrame
	elseif props.Position then
		p.Position = props.Position
	end
	p.Color = props.Color
	p.Material = props.Material or Enum.Material.Concrete
	p.Transparency = props.Transparency or 0
	p.Reflectance = props.Reflectance or 0
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = if props.CanCollide ~= nil then props.CanCollide else true
	if props.Shape then
		p.Shape = props.Shape
	end
	p.Parent = props.Parent
	return p
end

function CityArchitectureBuilder.BuildTree(parent: Instance, pos: Vector3, scale: number?)
	local s = scale or 1.0
	local m = Instance.new("Model")
	m.Name = "CityTree"
	m.Parent = parent

	local trunkH = 9 * s
	part({
		Name = "Trunk",
		Size = Vector3.new(1.4 * s, trunkH, 1.4 * s),
		Position = pos + Vector3.new(0, trunkH * 0.5, 0),
		Color = Color3.fromRGB(92, 68, 48),
		Material = Enum.Material.Wood,
		Parent = m,
	})
	local foliageOffsets = {
		{ Vector3.new(0, trunkH + 2.5 * s, 0), 7.2 * s, Color3.fromRGB(52, 104, 58) },
		{ Vector3.new(2.2 * s, trunkH + 1.2 * s, 1.5 * s), 5.4 * s, Color3.fromRGB(62, 118, 64) },
		{ Vector3.new(-2.1 * s, trunkH + 1.5 * s, -1.4 * s), 5.2 * s, Color3.fromRGB(46, 94, 52) },
	}
	for _, f in ipairs(foliageOffsets) do
		part({
			Name = "Canopy",
			Size = Vector3.new(f[2], f[2] * 0.85, f[2]),
			Position = pos + f[1],
			Color = f[3],
			Material = Enum.Material.Grass,
			Shape = Enum.PartType.Ball,
			CanCollide = false,
			Parent = m,
		})
	end
end

function CityArchitectureBuilder.BuildStreetLamp(parent: Instance, pos: Vector3, armDirX: number)
	local m = Instance.new("Model")
	m.Name = "StreetLamp"
	m.Parent = parent

	part({
		Name = "Pole",
		Size = Vector3.new(0.45, 14, 0.45),
		Position = pos + Vector3.new(0, 7, 0),
		Color = Color3.fromRGB(48, 54, 64),
		Material = Enum.Material.Metal,
		Parent = m,
	})
	part({
		Name = "Arm",
		Size = Vector3.new(3.2, 0.35, 0.35),
		Position = pos + Vector3.new(armDirX * 1.4, 13.8, 0),
		Color = Color3.fromRGB(48, 54, 64),
		Material = Enum.Material.Metal,
		CanCollide = false,
		Parent = m,
	})
	local lamp = part({
		Name = "WarmBulb",
		Size = Vector3.new(1.2, 0.35, 0.7),
		Position = pos + Vector3.new(armDirX * 2.6, 13.5, 0),
		Color = Color3.fromRGB(255, 224, 168),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = m,
	})
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 214, 152)
	light.Brightness = 0.85
	light.Range = 28
	light.Parent = lamp
end

--[[
	Builds a realistic multi-storey glazed skyscraper with stone podium,
	reflective curtain-wall glass, horizontal floor spandrel bands, and rooftop spire/helipad.
]]
function CityArchitectureBuilder.BuildSkyscraper(parent: Instance, cfg: {
	Name: string,
	Position: Vector3,
	Width: number,
	Depth: number,
	Height: number,
	GlassColor: Color3,
	TrimColor: Color3,
	HasHelipad: boolean?,
	HasSpire: boolean?,
	TaperTop: boolean?,
})
	local m = Instance.new("Model")
	m.Name = cfg.Name
	m.Parent = parent

	local pos = cfg.Position
	local w, d, h = cfg.Width, cfg.Depth, cfg.Height

	-- Architectural stone/concrete podium base
	local podiumH = math.min(14, h * 0.16)
	part({
		Name = "Podium",
		Size = Vector3.new(w + 5, podiumH, d + 5),
		Position = pos + Vector3.new(0, podiumH * 0.5, 0),
		Color = Color3.fromRGB(214, 208, 198),
		Material = Enum.Material.Limestone,
		Parent = m,
	})
	-- Warm illuminated ground-floor lobby glass
	part({
		Name = "LobbyGlass",
		Size = Vector3.new(w + 5.2, podiumH * 0.55, d + 5.2),
		Position = pos + Vector3.new(0, podiumH * 0.38, 0),
		Color = Color3.fromRGB(255, 226, 174),
		Material = Enum.Material.Glass,
		Transparency = 0.35,
		Reflectance = 0.25,
		CanCollide = false,
		Parent = m,
	})

	-- Main reflective glass shaft
	local shaftH = h - podiumH
	part({
		Name = "GlassShaft",
		Size = Vector3.new(w, shaftH, d),
		Position = pos + Vector3.new(0, podiumH + shaftH * 0.5, 0),
		Color = cfg.GlassColor,
		Material = Enum.Material.Glass,
		Reflectance = 0.38,
		Parent = m,
	})

	-- Horizontal architectural floor spandrel slabs (creates realistic storey rhythm)
	local floorStep = 14
	local y = podiumH + floorStep
	while y < h - 4 do
		part({
			Name = "Spandrel",
			Size = Vector3.new(w + 0.7, 1.3, d + 0.7),
			Position = pos + Vector3.new(0, y, 0),
			Color = cfg.TrimColor,
			Material = Enum.Material.Concrete,
			CanCollide = false,
			Parent = m,
		})
		y += floorStep
	end

	-- Corner structural piers
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			part({
				Name = "CornerPier",
				Size = Vector3.new(1.8, shaftH + 2, 1.8),
				Position = pos + Vector3.new(sx * (w * 0.5), podiumH + shaftH * 0.5, sz * (d * 0.5)),
				Color = cfg.TrimColor,
				Material = Enum.Material.Metal,
				CanCollide = false,
				Parent = m,
			})
		end
	end

	-- Tapered architectural crown or rooftop penthouse
	local topY = pos.Y + h
	if cfg.TaperTop then
		local crownH = math.min(28, h * 0.18)
		part({
			Name = "CrownTier",
			Size = Vector3.new(w * 0.72, crownH, d * 0.72),
			Position = Vector3.new(pos.X, topY + crownH * 0.5, pos.Z),
			Color = cfg.GlassColor,
			Material = Enum.Material.Glass,
			Reflectance = 0.45,
			Parent = m,
		})
		topY += crownH
	end

	-- Roof parapet cap
	part({
		Name = "RoofCap",
		Size = Vector3.new(w + 1.2, 1.5, d + 1.2),
		Position = Vector3.new(pos.X, pos.Y + h + 0.75, pos.Z),
		Color = cfg.TrimColor,
		Material = Enum.Material.Metal,
		Parent = m,
	})

	if cfg.HasHelipad then
		local pad = part({
			Name = "Helipad",
			Size = Vector3.new(20, 0.8, 20),
			Position = Vector3.new(pos.X, topY + 1.2, pos.Z),
			Color = Color3.fromRGB(42, 48, 58),
			Material = Enum.Material.Concrete,
			Shape = Enum.PartType.Cylinder,
			CFrame = CFrame.new(pos.X, topY + 1.2, pos.Z) * CFrame.Angles(0, 0, math.rad(90)),
			Parent = m,
		})
		part({
			Name = "HelipadRing",
			Size = Vector3.new(16, 0.25, 16),
			Position = Vector3.new(pos.X, topY + 1.65, pos.Z),
			Color = Color3.fromRGB(245, 185, 66),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = m,
		})
		local _ = pad
	end

	if cfg.HasSpire then
		part({
			Name = "Spire",
			Size = Vector3.new(1.4, 34, 1.4),
			Position = Vector3.new(pos.X, topY + 17, pos.Z),
			Color = Color3.fromRGB(220, 228, 238),
			Material = Enum.Material.Metal,
			CanCollide = false,
			Parent = m,
		})
		part({
			Name = "Beacon",
			Size = Vector3.new(1.8, 1.8, 1.8),
			Position = Vector3.new(pos.X, topY + 34.5, pos.Z),
			Color = Color3.fromRGB(255, 196, 86),
			Material = Enum.Material.Neon,
			Shape = Enum.PartType.Ball,
			CanCollide = false,
			Parent = m,
		})
	end
end

--[[
	Builds a realistic Suspension Bay Bridge spanning across AVERON's Coastal Bay.
]]
function CityArchitectureBuilder.BuildSuspensionBridge(parent: Instance, startPos: Vector3, lengthX: number, deckY: number)
	local m = Instance.new("Model")
	m.Name = "AveronBaySuspensionBridge"
	m.Parent = parent

	local midX = startPos.X + lengthX * 0.5
	local z = startPos.Z
	local widthZ = 28

	-- Main asphalt bridge roadway deck
	part({
		Name = "BridgeDeck",
		Size = Vector3.new(lengthX, 2.2, widthZ),
		Position = Vector3.new(midX, deckY, z),
		Color = Color3.fromRGB(48, 52, 58),
		Material = Enum.Material.Asphalt,
		Parent = m,
	})
	-- Raised concrete side barriers + pedestrian walkways
	for _, sz in ipairs({ -1, 1 }) do
		part({
			Name = "BridgeWalkway",
			Size = Vector3.new(lengthX, 1.0, 4.0),
			Position = Vector3.new(midX, deckY + 1.2, z + sz * (widthZ * 0.5 - 2)),
			Color = Color3.fromRGB(196, 200, 206),
			Material = Enum.Material.Concrete,
			Parent = m,
		})
		part({
			Name = "BridgeRail",
			Size = Vector3.new(lengthX, 2.6, 0.8),
			Position = Vector3.new(midX, deckY + 2.4, z + sz * (widthZ * 0.5)),
			Color = Color3.fromRGB(158, 168, 180),
			Material = Enum.Material.Metal,
			Parent = m,
		})
	end

	-- Twin iconic suspension pylons
	local pylonXs = { startPos.X + lengthX * 0.28, startPos.X + lengthX * 0.72 }
	local pylonTopY = deckY + 78
	for _, px in ipairs(pylonXs) do
		for _, sz in ipairs({ -1, 1 }) do
			part({
				Name = "BridgePylonLeg",
				Size = Vector3.new(5.5, 108, 5.5),
				Position = Vector3.new(px, deckY + 26, z + sz * (widthZ * 0.5 + 1.5)),
				Color = Color3.fromRGB(198, 204, 212),
				Material = Enum.Material.Concrete,
				Parent = m,
			})
		end
		-- Crossbeams connecting pylon legs
		for _, cy in ipairs({ deckY + 34, deckY + 62, pylonTopY - 4 }) do
			part({
				Name = "PylonCrossbeam",
				Size = Vector3.new(4.5, 4.2, widthZ + 4),
				Position = Vector3.new(px, cy, z),
				Color = Color3.fromRGB(182, 190, 200),
				Material = Enum.Material.Concrete,
				Parent = m,
			})
		end
	end

	-- Sweeping suspension cables & vertical hangers
	local segments = 20
	for _, sz in ipairs({ -1, 1 }) do
		local cz = z + sz * (widthZ * 0.5 + 1.5)
		local prevPt: Vector3? = nil
		for i = 0, segments do
			local t = i / segments
			local cx = startPos.X + t * lengthX
			-- Catenary approximation peaking at both pylons (0.28 and 0.72)
			local d1 = math.abs(t - 0.28)
			local d2 = math.abs(t - 0.72)
			local nearest = math.min(d1, d2)
			local cy = math.max(deckY + 6, pylonTopY - (nearest * 210))
			local curPt = Vector3.new(cx, cy, cz)
			if prevPt then
				local segVec = curPt - prevPt
				local segLen = segVec.Magnitude
				part({
					Name = "MainCable",
					Size = Vector3.new(1.1, 1.1, segLen),
					CFrame = CFrame.lookAt((prevPt + curPt) * 0.5, curPt),
					Color = Color3.fromRGB(224, 230, 238),
					Material = Enum.Material.Metal,
					CanCollide = false,
					Parent = m,
				})
			end
			if i % 2 == 0 and cy > deckY + 8 then
				local hLen = cy - (deckY + 2)
				part({
					Name = "SuspenderCable",
					Size = Vector3.new(0.35, hLen, 0.35),
					Position = Vector3.new(cx, deckY + 2 + hLen * 0.5, cz),
					Color = Color3.fromRGB(200, 208, 218),
					Material = Enum.Material.Metal,
					CanCollide = false,
					Parent = m,
				})
			end
			prevPt = curPt
		end
	end
end

--[[
	Builds a cleanly proportioned stylized AVERON NPC figure (replaces blocky stick figures).
]]
function CityArchitectureBuilder.BuildNpcAvatar(parent: Instance, name: string, role: string, pos: Vector3, jacketColor: Color3): Part
	local m = Instance.new("Model")
	m.Name = "NPC_" .. name
	m.Parent = parent

	-- Left & right legs + shoes
	for _, side in ipairs({ -0.45, 0.45 }) do
		part({
			Name = "Leg",
			Size = Vector3.new(0.75, 2.3, 0.8),
			Position = pos + Vector3.new(side, -0.85, 0),
			Color = Color3.fromRGB(36, 42, 54),
			Material = Enum.Material.Fabric,
			Parent = m,
		})
	end
	-- Tailored jacket torso
	local torso = part({
		Name = "Torso",
		Size = Vector3.new(1.85, 2.35, 1.05),
		Position = pos + Vector3.new(0, 1.45, 0),
		Color = jacketColor,
		Material = Enum.Material.Fabric,
		Parent = m,
	})
	-- Arms
	for _, side in ipairs({ -1.25, 1.25 }) do
		part({
			Name = "Arm",
			Size = Vector3.new(0.55, 2.1, 0.65),
			Position = pos + Vector3.new(side, 1.35, 0),
			Color = jacketColor,
			Material = Enum.Material.Fabric,
			CanCollide = false,
			Parent = m,
		})
	end
	-- Head & hair cap
	local head = part({
		Name = "Head",
		Size = Vector3.new(1.25, 1.25, 1.25),
		Position = pos + Vector3.new(0, 3.25, 0),
		Color = Color3.fromRGB(234, 202, 176),
		Material = Enum.Material.SmoothPlastic,
		Shape = Enum.PartType.Ball,
		Parent = m,
	})
	part({
		Name = "Hair",
		Size = Vector3.new(1.32, 0.55, 1.32),
		Position = pos + Vector3.new(0, 3.72, 0),
		Color = Color3.fromRGB(42, 34, 28),
		Material = Enum.Material.SmoothPlastic,
		Shape = Enum.PartType.Ball,
		CanCollide = false,
		Parent = m,
	})

	-- Clean, compact, subtle name tag (visible only when nearby, <= 42 studs)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(145, 34)
	bb.StudsOffset = Vector3.new(0, 2.1, 0)
	bb.MaxDistance = 42
	bb.Parent = head

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundColor3 = Color3.fromRGB(16, 22, 36)
	lbl.BackgroundTransparency = 0.28
	lbl.Text = name .. "\n" .. role
	lbl.TextColor3 = Color3.fromRGB(248, 250, 252)
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextSize = 10
	lbl.Parent = bb
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 6)
	c.Parent = lbl

	return torso
end

return CityArchitectureBuilder
