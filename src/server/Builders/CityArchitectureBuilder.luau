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

local Players = game:GetService("Players")

function CityArchitectureBuilder.BuildTree(parent: Instance, pos: Vector3, scale: number?)
	local s = scale or 1.0
	local m = Instance.new("Model")
	m.Name = "CityTree"
	m.Parent = parent

	-- Concrete sidewalk tree planter curb & dark soil bed
	part({ Name = "PlanterCurb", Size = Vector3.new(4.6 * s, 0.5, 4.6 * s), Position = pos + Vector3.new(0, 0.25, 0), Color = Color3.fromRGB(168, 170, 174), Material = Enum.Material.Concrete, Parent = m })
	part({ Name = "PlanterSoil", Size = Vector3.new(3.8 * s, 0.55, 3.8 * s), Position = pos + Vector3.new(0, 0.28, 0), Color = Color3.fromRGB(68, 54, 42), Material = Enum.Material.Ground, CanCollide = false, Parent = m })

	local trunkH = 9.5 * s
	part({ Name = "Trunk", Size = Vector3.new(1.1 * s, trunkH, 1.1 * s), Position = pos + Vector3.new(0, trunkH * 0.5 + 0.3, 0), Color = Color3.fromRGB(78, 58, 42), Material = Enum.Material.Wood, Parent = m })

	-- Layered organic multi-tone foliage crown
	local clusters = {
		{ Vector3.new(0, trunkH + 3.2 * s, 0), Vector3.new(8.2, 4.4, 7.6) * s, Color3.fromRGB(54, 92, 50) },
		{ Vector3.new(2.4 * s, trunkH + 1.8 * s, 1.6 * s), Vector3.new(5.8, 3.6, 5.4) * s, Color3.fromRGB(66, 108, 58) },
		{ Vector3.new(-2.3 * s, trunkH + 2.0 * s, -1.5 * s), Vector3.new(5.6, 3.5, 5.8) * s, Color3.fromRGB(46, 82, 44) },
		{ Vector3.new(-1.4 * s, trunkH + 4.4 * s, 1.8 * s), Vector3.new(5.0, 3.0, 4.8) * s, Color3.fromRGB(74, 114, 62) },
	}
	for _, f in ipairs(clusters) do
		part({
			Name = "Foliage",
			Size = f[2],
			Position = pos + f[1],
			Color = f[3],
			Material = Enum.Material.LeafyGrass,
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

	part({ Name = "Pole", Size = Vector3.new(0.4, 14, 0.4), Position = pos + Vector3.new(0, 7, 0), Color = Color3.fromRGB(44, 48, 56), Material = Enum.Material.Metal, Parent = m })
	part({ Name = "Arm", Size = Vector3.new(3.0, 0.3, 0.3), Position = pos + Vector3.new(armDirX * 1.4, 13.8, 0), Color = Color3.fromRGB(44, 48, 56), Material = Enum.Material.Metal, CanCollide = false, Parent = m })
	local lamp = part({ Name = "WarmBulb", Size = Vector3.new(1.1, 0.3, 0.65), Position = pos + Vector3.new(armDirX * 2.5, 13.5, 0), Color = Color3.fromRGB(255, 224, 168), Material = Enum.Material.Neon, CanCollide = false, Parent = m })
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 214, 152)
	light.Brightness = 0.85
	light.Range = 28
	light.Parent = lamp
end

--[[
	Builds a detailed multi-storey curtain-wall glass skyscraper with dark reflective glass,
	vertical aluminum mullions, slim spandrel bands, warm lit office accents, and stone podium.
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
	local darkSteel = Color3.fromRGB(42, 48, 58)

	-- Architectural stone podium base + warm illuminated ground lobby
	local podiumH = math.min(14, h * 0.15)
	part({ Name = "Podium", Size = Vector3.new(w + 5, podiumH, d + 5), Position = pos + Vector3.new(0, podiumH * 0.5, 0), Color = Color3.fromRGB(198, 194, 186), Material = Enum.Material.Limestone, Parent = m })
	part({ Name = "LobbyGlass", Size = Vector3.new(w + 5.2, podiumH * 0.6, d + 5.2), Position = pos + Vector3.new(0, podiumH * 0.36, 0), Color = Color3.fromRGB(248, 218, 164), Material = Enum.Material.Glass, Transparency = 0.3, Reflectance = 0.35, CanCollide = false, Parent = m })

	-- Main deep reflective architectural glass shaft
	local shaftH = h - podiumH
	local deeperGlass = Color3.new(cfg.GlassColor.R * 0.58, cfg.GlassColor.G * 0.62, cfg.GlassColor.B * 0.68)
	part({
		Name = "GlassShaft",
		Size = Vector3.new(w, shaftH, d),
		Position = pos + Vector3.new(0, podiumH + shaftH * 0.5, 0),
		Color = deeperGlass,
		Material = Enum.Material.Glass,
		Reflectance = 0.55,
		Parent = m,
	})

	-- Slim dark-steel horizontal floor spandrels + occasional warm lit office floors
	local floorStep = 14
	local y = podiumH + floorStep
	local floorIdx = 0
	while y < h - 4 do
		floorIdx += 1
		part({
			Name = "Spandrel",
			Size = Vector3.new(w + 0.55, 0.85, d + 0.55),
			Position = pos + Vector3.new(0, y, 0),
			Color = darkSteel,
			Material = Enum.Material.Metal,
			CanCollide = false,
			Parent = m,
		})
		if floorIdx % 3 == 0 then
			part({
				Name = "WarmOfficeBand",
				Size = Vector3.new(w + 0.12, 3.2, d + 0.12),
				Position = pos + Vector3.new(0, y - 5.5, 0),
				Color = Color3.fromRGB(255, 224, 168),
				Material = Enum.Material.Neon,
				Transparency = 0.72,
				CanCollide = false,
				Parent = m,
			})
		end
		y += floorStep
	end

	-- Vertical aluminum curtain-wall mullions on all 4 facades (breaks up flat glass walls!)
	local mullionSpacing = 7.5
	local halfW, halfD = w * 0.5, d * 0.5
	for mx = -halfW + mullionSpacing, halfW - mullionSpacing, mullionSpacing do
		for _, sz in ipairs({ -1, 1 }) do
			part({ Name = "MullionZ", Size = Vector3.new(0.45, shaftH, 0.5), Position = pos + Vector3.new(mx, podiumH + shaftH * 0.5, sz * halfD), Color = darkSteel, Material = Enum.Material.Metal, CanCollide = false, Parent = m })
		end
	end
	for mz = -halfD + mullionSpacing, halfD - mullionSpacing, mullionSpacing do
		for _, sx in ipairs({ -1, 1 }) do
			part({ Name = "MullionX", Size = Vector3.new(0.5, shaftH, 0.45), Position = pos + Vector3.new(sx * halfW, podiumH + shaftH * 0.5, mz), Color = darkSteel, Material = Enum.Material.Metal, CanCollide = false, Parent = m })
		end
	end

	-- Corner structural piers
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			part({ Name = "CornerPier", Size = Vector3.new(1.5, shaftH + 2, 1.5), Position = pos + Vector3.new(sx * halfW, podiumH + shaftH * 0.5, sz * halfD), Color = darkSteel, Material = Enum.Material.Metal, CanCollide = false, Parent = m })
		end
	end

	-- Tapered architectural crown
	local topY = pos.Y + h
	if cfg.TaperTop then
		local crownH = math.min(28, h * 0.18)
		part({ Name = "CrownTier", Size = Vector3.new(w * 0.72, crownH, d * 0.72), Position = Vector3.new(pos.X, topY + crownH * 0.5, pos.Z), Color = deeperGlass, Material = Enum.Material.Glass, Reflectance = 0.58, Parent = m })
		topY += crownH
	end

	-- Roof parapet cap
	part({ Name = "RoofCap", Size = Vector3.new(w + 1.0, 1.6, d + 1.0), Position = Vector3.new(pos.X, pos.Y + h + 0.8, pos.Z), Color = darkSteel, Material = Enum.Material.Metal, Parent = m })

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
	Builds a real Roblox R15 Humanoid NPC character using HumanoidDescription
	(proper R15 proportions, head, face, arms, legs, and tailored outfit colors).
]]
function CityArchitectureBuilder.BuildNpcAvatar(parent: Instance, name: string, role: string, pos: Vector3, jacketColor: Color3): Part
	-- Deterministic appearance variety per NPC name (skin tone + trouser palette)
	local seed = string.byte(name, 1) + string.byte(name, #name)
	local skinTones = {
		Color3.fromRGB(238, 206, 182),
		Color3.fromRGB(214, 174, 142),
		Color3.fromRGB(168, 122, 92),
		Color3.fromRGB(122, 84, 62),
		Color3.fromRGB(242, 214, 192),
	}
	local trouserTones = {
		Color3.fromRGB(34, 40, 52),
		Color3.fromRGB(62, 58, 52),
		Color3.fromRGB(46, 56, 72),
		Color3.fromRGB(82, 76, 68),
	}
	local skin = skinTones[(seed % #skinTones) + 1]
	local trousers = trouserTones[(seed % #trouserTones) + 1]

	local desc = Instance.new("HumanoidDescription")
	desc.HeadColor = skin
	desc.LeftArmColor = jacketColor
	desc.RightArmColor = jacketColor
	desc.TorsoColor = jacketColor
	desc.LeftLegColor = trousers
	desc.RightLegColor = trousers

	local ok, rig = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)

	local model: Model
	local anchorPart: Part
	local headPart: BasePart

	if ok and rig and rig:IsA("Model") then
		model = rig
		model.Name = "NPC_" .. name
		model.Parent = parent
		local hrp = model:FindFirstChild("HumanoidRootPart")
		local hum = model:FindFirstChildOfClass("Humanoid")
		local hd = model:FindFirstChild("Head")
		if hum then
			hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			hum.WalkSpeed = 0
		end
		if hrp and hrp:IsA("BasePart") then
			hrp.Anchored = true
			local baseCf = CFrame.new(pos + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, math.rad(180 + ((seed % 5) - 2) * 14), 0)
			model:PivotTo(baseCf)
			anchorPart = hrp :: Part
			-- Subtle natural idle sway so NPCs feel alive instead of frozen
			task.spawn(function()
				local t = (seed % 10) * 0.4
				while model.Parent do
					t += 0.15
					local yawSway = math.sin(t * 0.8) * math.rad(3.5)
					model:PivotTo(baseCf * CFrame.Angles(0, yawSway, 0))
					task.wait(0.15)
				end
			end)
		else
			anchorPart = part({ Name = "Torso", Size = Vector3.new(2, 2, 1), Position = pos + Vector3.new(0, 1.5, 0), Color = jacketColor, Parent = model })
		end
		headPart = if hd and hd:IsA("BasePart") then hd else anchorPart
	else
		model = Instance.new("Model")
		model.Name = "NPC_" .. name
		model.Parent = parent
		anchorPart = part({ Name = "Torso", Size = Vector3.new(1.85, 2.35, 1.05), Position = pos + Vector3.new(0, 1.45, 0), Color = jacketColor, Material = Enum.Material.Fabric, Parent = model })
		headPart = part({ Name = "Head", Size = Vector3.new(1.25, 1.25, 1.25), Position = pos + Vector3.new(0, 3.25, 0), Color = skin, Shape = Enum.PartType.Ball, Parent = model })
	end

	-- Clean, subtle nearby-only name tag (<= 36 studs)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(145, 34)
	bb.StudsOffset = Vector3.new(0, 2.2, 0)
	bb.MaxDistance = 36
	bb.Parent = headPart

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundColor3 = Color3.fromRGB(16, 22, 36)
	lbl.BackgroundTransparency = 0.25
	lbl.Text = name .. "\n" .. role
	lbl.TextColor3 = Color3.fromRGB(248, 250, 252)
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextSize = 10
	lbl.Parent = bb
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 6)
	c.Parent = lbl

	return anchorPart
end

function CityArchitectureBuilder.BuildPedestrianSkybridge(parent: Instance, pos: Vector3, spanZ: number, clearY: number)
	local m = Instance.new("Model")
	m.Name = "PedestrianSkybridge"
	m.Parent = parent

	local darkSteel = Color3.fromRGB(44, 50, 60)
	-- Enclosed glass pedestrian deck spanning across the boulevard
	part({ Name = "SkyDeck", Size = Vector3.new(9, 1.0, spanZ), Position = pos + Vector3.new(0, clearY, 0), Color = Color3.fromRGB(204, 206, 210), Material = Enum.Material.Concrete, Parent = m })
	part({ Name = "SkyRoof", Size = Vector3.new(9.6, 0.7, spanZ + 1), Position = pos + Vector3.new(0, clearY + 8.6, 0), Color = darkSteel, Material = Enum.Material.Metal, Parent = m })
	for _, sx in ipairs({ -4.3, 4.3 }) do
		part({ Name = "SkyGlass", Size = Vector3.new(0.25, 7.6, spanZ), Position = pos + Vector3.new(sx, clearY + 4.3, 0), Color = Color3.fromRGB(168, 208, 236), Material = Enum.Material.Glass, Transparency = 0.55, Reflectance = 0.3, Parent = m })
	end
	-- Support piers & accessible sloped ramps at both ends
	for _, sz in ipairs({ -1, 1 }) do
		local endZ = sz * (spanZ * 0.5 - 1.5)
		part({ Name = "SkyPier", Size = Vector3.new(3.2, clearY, 3.2), Position = pos + Vector3.new(0, clearY * 0.5, endZ), Color = Color3.fromRGB(178, 182, 188), Material = Enum.Material.Concrete, Parent = m })
	end
end

function CityArchitectureBuilder.BuildRoadTunnel(parent: Instance, pos: Vector3, lengthZ: number)
	local m = Instance.new("Model")
	m.Name = "AveronHillsideTunnel"
	m.Parent = parent

	local widthX = 24
	local heightY = 14
	-- Reinforced concrete tunnel portal & interior shell
	part({ Name = "TunnelRoof", Size = Vector3.new(widthX + 4, 2.5, lengthZ), Position = pos + Vector3.new(0, heightY, 0), Color = Color3.fromRGB(142, 144, 148), Material = Enum.Material.Concrete, Parent = m })
	for _, sx in ipairs({ -1, 1 }) do
		part({ Name = "TunnelWall", Size = Vector3.new(2.2, heightY, lengthZ), Position = pos + Vector3.new(sx * (widthX * 0.5 + 1), heightY * 0.5, 0), Color = Color3.fromRGB(124, 128, 134), Material = Enum.Material.Concrete, Parent = m })
	end
	-- Warm amber overhead tunnel lighting strips
	for dz = -lengthZ * 0.35, lengthZ * 0.35, 18 do
		local tl = part({ Name = "TunnelLight", Size = Vector3.new(6, 0.35, 1.4), Position = pos + Vector3.new(0, heightY - 1.4, dz), Color = Color3.fromRGB(255, 208, 138), Material = Enum.Material.Neon, CanCollide = false, Parent = m })
		local pl = Instance.new("PointLight")
		pl.Color = Color3.fromRGB(255, 200, 128)
		pl.Brightness = 1.1
		pl.Range = 28
		pl.Parent = tl
	end
end

function CityArchitectureBuilder.BuildStreetFurniture(parent: Instance, pos: Vector3)
	local m = Instance.new("Model")
	m.Name = "StreetFurnitureCluster"
	m.Parent = parent

	local darkSteel = Color3.fromRGB(44, 48, 56)
	-- Modern glass-canopy transit shelter + wood bench
	part({ Name = "ShelterRoof", Size = Vector3.new(10, 0.35, 4.2), Position = pos + Vector3.new(0, 7.8, 0), Color = darkSteel, Material = Enum.Material.Metal, Parent = m })
	part({ Name = "ShelterBackGlass", Size = Vector3.new(9.6, 7.2, 0.2), Position = pos + Vector3.new(0, 3.9, 1.8), Color = Color3.fromRGB(178, 212, 234), Material = Enum.Material.Glass, Transparency = 0.52, Parent = m })
	for _, sx in ipairs({ -4.6, 4.6 }) do
		part({ Name = "ShelterPost", Size = Vector3.new(0.35, 7.8, 0.35), Position = pos + Vector3.new(sx, 3.9, 1.7), Color = darkSteel, Material = Enum.Material.Metal, Parent = m })
	end
	part({ Name = "BenchSeat", Size = Vector3.new(6.2, 0.35, 1.4), Position = pos + Vector3.new(0, 1.6, 0.7), Color = Color3.fromRGB(128, 84, 48), Material = Enum.Material.Wood, Parent = m })
end

function CityArchitectureBuilder.BuildTrafficLight(parent: Instance, pos: Vector3)
	local m = Instance.new("Model")
	m.Name = "TrafficSignal"
	m.Parent = parent

	local darkSteel = Color3.fromRGB(40, 44, 52)
	part({ Name = "SignalPole", Size = Vector3.new(0.55, 15, 0.55), Position = pos + Vector3.new(0, 7.5, 0), Color = darkSteel, Material = Enum.Material.Metal, Parent = m })
	part({ Name = "SignalArm", Size = Vector3.new(9.5, 0.45, 0.45), Position = pos + Vector3.new(4.5, 14.5, 0), Color = darkSteel, Material = Enum.Material.Metal, CanCollide = false, Parent = m })
	part({ Name = "SignalHousing", Size = Vector3.new(1.1, 3.0, 0.8), Position = pos + Vector3.new(7.5, 13.6, 0), Color = Color3.fromRGB(24, 26, 30), Material = Enum.Material.Metal, CanCollide = false, Parent = m })
	part({ Name = "GreenLens", Size = Vector3.new(0.6, 0.6, 0.2), Position = pos + Vector3.new(7.5, 12.8, -0.42), Color = Color3.fromRGB(46, 214, 128), Material = Enum.Material.Neon, Shape = Enum.PartType.Ball, CanCollide = false, Parent = m })
end

function CityArchitectureBuilder.BuildCrosswalk(parent: Instance, pos: Vector3, spanZ: number)
	for dz = -spanZ * 0.4, spanZ * 0.4, 3.6 do
		part({ Name = "CrosswalkStripe", Size = Vector3.new(6.5, 0.08, 1.7), Position = pos + Vector3.new(0, -0.06, dz), Color = Color3.fromRGB(238, 240, 244), Material = Enum.Material.SmoothPlastic, CanCollide = false, Parent = parent })
	end
end

--[[
	Builds a detailed 3-to-5 storey urban mid-rise building with accessible ground-floor
	glazed retail storefront, awning, upper residential/office windows, and rooftop parapet.
]]
function CityArchitectureBuilder.BuildMidRiseStorefront(parent: Instance, cfg: {
	Name: string,
	ShopLabel: string,
	Position: Vector3,
	Width: number,
	Depth: number,
	Stories: number,
	WallColor: Color3,
	AwningColor: Color3,
	FacingZ: number, -- +1 or -1
})
	local m = Instance.new("Model")
	m.Name = cfg.Name
	m.Parent = parent

	local pos = cfg.Position
	local w, d = cfg.Width, cfg.Depth
	local groundH = 11
	local upperH = math.max(1, cfg.Stories - 1) * 10
	local totalH = groundH + upperH
	local frontZ = cfg.FacingZ * (d * 0.5)
	local darkSteel = Color3.fromRGB(38, 42, 50)

	-- Ground-floor stone retail base + warm illuminated shopfront glass
	part({ Name = "RetailBase", Size = Vector3.new(w, groundH, d), Position = pos + Vector3.new(0, groundH * 0.5, 0), Color = Color3.fromRGB(214, 210, 202), Material = Enum.Material.Limestone, Parent = m })
	part({ Name = "ShopWindowGlass", Size = Vector3.new(w - 3.5, 6.8, 0.35), Position = pos + Vector3.new(0, 4.4, frontZ + cfg.FacingZ * 0.05), Color = Color3.fromRGB(255, 228, 178), Material = Enum.Material.Glass, Transparency = 0.25, Reflectance = 0.28, CanCollide = false, Parent = m })
	-- Recessed storefront entrance door frame
	part({ Name = "ShopDoorFrame", Size = Vector3.new(4.2, 7.6, 0.5), Position = pos + Vector3.new(0, 3.8, frontZ + cfg.FacingZ * 0.12), Color = darkSteel, Material = Enum.Material.Metal, CanCollide = false, Parent = m })
	-- Architectural fabric/metal shop awning
	part({ Name = "ShopAwning", Size = Vector3.new(w - 1.5, 0.65, 3.4), Position = pos + Vector3.new(0, 8.6, frontZ + cfg.FacingZ * 1.6), Color = cfg.AwningColor, Material = Enum.Material.Fabric, CanCollide = false, Parent = m })

	-- Tasteful storefront sign fascia
	local sign = part({ Name = "ShopFascia", Size = Vector3.new(w * 0.68, 1.8, 0.4), Position = pos + Vector3.new(0, 9.9, frontZ + cfg.FacingZ * 0.35), Color = darkSteel, Material = Enum.Material.Metal, CanCollide = false, Parent = m })
	local sgui = Instance.new("SurfaceGui")
	sgui.Face = if cfg.FacingZ > 0 then Enum.NormalId.Back else Enum.NormalId.Front
	sgui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sgui.PixelsPerStud = 30
	sgui.Parent = sign
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Text = cfg.ShopLabel
	lbl.TextColor3 = Color3.fromRGB(248, 250, 252)
	lbl.Font = Enum.Font.GothamBold
	lbl.TextScaled = true
	lbl.Parent = sgui

	-- Upper brick/plaster storeys with recessed dark-framed windows
	part({ Name = "UpperBody", Size = Vector3.new(w - 0.6, upperH, d - 0.6), Position = pos + Vector3.new(0, groundH + upperH * 0.5, 0), Color = cfg.WallColor, Material = Enum.Material.Brick, Parent = m })
	for st = 1, cfg.Stories - 1 do
		local wy = groundH + (st - 0.5) * 10
		local winCount = math.max(2, math.floor(w / 7))
		local stepX = (w - 5) / winCount
		for wi = 1, winCount do
			local wx = -((w - 5) * 0.5) + (wi - 0.5) * stepX
			part({ Name = "UpperWin", Size = Vector3.new(3.2, 4.6, 0.3), Position = pos + Vector3.new(wx, wy, frontZ - cfg.FacingZ * 0.2), Color = Color3.fromRGB(58, 78, 102), Material = Enum.Material.Glass, Reflectance = 0.45, CanCollide = false, Parent = m })
		end
	end

	-- Roof cornice & rooftop HVAC unit
	part({ Name = "RoofCornice", Size = Vector3.new(w + 0.8, 1.2, d + 0.8), Position = pos + Vector3.new(0, totalH + 0.6, 0), Color = Color3.fromRGB(192, 188, 180), Material = Enum.Material.Concrete, Parent = m })
	part({ Name = "RooftopHvac", Size = Vector3.new(4.5, 2.4, 3.8), Position = pos + Vector3.new(w * 0.18, totalH + 2.2, 0), Color = Color3.fromRGB(146, 152, 160), Material = Enum.Material.Metal, CanCollide = false, Parent = m })
end

--[[
	Builds a stepped Art-Deco limestone & bronze skyscraper for architectural skyline variety.
]]
function CityArchitectureBuilder.BuildArtDecoTower(parent: Instance, cfg: {
	Name: string,
	Position: Vector3,
	Width: number,
	Depth: number,
	Height: number,
})
	local m = Instance.new("Model")
	m.Name = cfg.Name
	m.Parent = parent

	local pos = cfg.Position
	local stone = Color3.fromRGB(206, 198, 184)
	local bronze = Color3.fromRGB(132, 106, 72)
	local glass = Color3.fromRGB(52, 72, 92)

	-- Tier 1 (Base 55%), Tier 2 (Setback 30%), Tier 3 (Crown 15%)
	local h1 = cfg.Height * 0.55
	local h2 = cfg.Height * 0.30
	local h3 = cfg.Height * 0.15

	part({ Name = "DecoTier1", Size = Vector3.new(cfg.Width, h1, cfg.Depth), Position = pos + Vector3.new(0, h1 * 0.5, 0), Color = stone, Material = Enum.Material.Limestone, Parent = m })
	part({ Name = "DecoGlass1", Size = Vector3.new(cfg.Width + 0.25, h1 - 12, cfg.Depth - 6), Position = pos + Vector3.new(0, h1 * 0.5 + 3, 0), Color = glass, Material = Enum.Material.Glass, Reflectance = 0.45, CanCollide = false, Parent = m })
	part({ Name = "DecoTier2", Size = Vector3.new(cfg.Width * 0.78, h2, cfg.Depth * 0.78), Position = pos + Vector3.new(0, h1 + h2 * 0.5, 0), Color = stone, Material = Enum.Material.Limestone, Parent = m })
	part({ Name = "DecoGlass2", Size = Vector3.new(cfg.Width * 0.78 + 0.25, h2 - 6, cfg.Depth * 0.55), Position = pos + Vector3.new(0, h1 + h2 * 0.5, 0), Color = glass, Material = Enum.Material.Glass, Reflectance = 0.48, CanCollide = false, Parent = m })
	part({ Name = "DecoCrown", Size = Vector3.new(cfg.Width * 0.52, h3, cfg.Depth * 0.52), Position = pos + Vector3.new(0, h1 + h2 + h3 * 0.5, 0), Color = bronze, Material = Enum.Material.Metal, Parent = m })
	part({ Name = "DecoSpire", Size = Vector3.new(1.5, 28, 1.5), Position = pos + Vector3.new(0, cfg.Height + 14, 0), Color = Color3.fromRGB(232, 206, 134), Material = Enum.Material.Metal, CanCollide = false, Parent = m })
end

--[[
	Builds an intentionally designed Public Park with stone paths, central water fountain,
	raised flowerbeds, wooden benches, garden bollards, and shaded trees.
]]
function CityArchitectureBuilder.BuildPublicPark(parent: Instance, name: string, center: Vector3, sizeX: number, sizeZ: number)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent

	-- Manicured lawn terrace with concrete perimeter kerb
	part({ Name = "ParkLawn", Size = Vector3.new(sizeX, 0.45, sizeZ), Position = center + Vector3.new(0, -0.1, 0), Color = Color3.fromRGB(68, 118, 62), Material = Enum.Material.LeafyGrass, Parent = m })
	-- Intersecting stone walkways
	part({ Name = "PathEW", Size = Vector3.new(sizeX, 0.52, 7.5), Position = center + Vector3.new(0, -0.05, 0), Color = Color3.fromRGB(208, 204, 196), Material = Enum.Material.Cobblestone, Parent = m })
	part({ Name = "PathNS", Size = Vector3.new(7.5, 0.52, sizeZ), Position = center + Vector3.new(0, -0.05, 0), Color = Color3.fromRGB(208, 204, 196), Material = Enum.Material.Cobblestone, Parent = m })

	-- Central Stone Fountain with glowing water basin
	part({ Name = "FountainBasin", Size = Vector3.new(12, 1.8, 12), Position = center + Vector3.new(0, 1.0, 0), Color = Color3.fromRGB(196, 194, 188), Material = Enum.Material.Marble, Shape = Enum.PartType.Cylinder, CFrame = CFrame.new(center + Vector3.new(0, 1.0, 0)) * CFrame.Angles(0, 0, math.rad(90)), Parent = m })
	part({ Name = "FountainWater", Size = Vector3.new(10.2, 0.4, 10.2), Position = center + Vector3.new(0, 1.75, 0), Color = Color3.fromRGB(82, 178, 218), Material = Enum.Material.Glass, Transparency = 0.25, Reflectance = 0.4, Shape = Enum.PartType.Cylinder, CFrame = CFrame.new(center + Vector3.new(0, 1.75, 0)) * CFrame.Angles(0, 0, math.rad(90)), CanCollide = false, Parent = m })
	part({ Name = "FountainPedestal", Size = Vector3.new(2.6, 4.6, 2.6), Position = center + Vector3.new(0, 3.0, 0), Color = Color3.fromRGB(208, 204, 196), Material = Enum.Material.Marble, Parent = m })

	-- 4 Corner Flowerbeds + Benches + Shade Trees
	local flowerColors = { Color3.fromRGB(224, 92, 114), Color3.fromRGB(242, 192, 68), Color3.fromRGB(168, 112, 224), Color3.fromRGB(238, 134, 72) }
	local corners = {
		{ -sizeX * 0.3, -sizeZ * 0.28 },
		{ sizeX * 0.3, -sizeZ * 0.28 },
		{ -sizeX * 0.3, sizeZ * 0.28 },
		{ sizeX * 0.3, sizeZ * 0.28 },
	}
	for i, c in ipairs(corners) do
		local fp = center + Vector3.new(c[1], 0, c[2])
		part({ Name = "FlowerbedCurb", Size = Vector3.new(9.5, 1.0, 5.5), Position = fp + Vector3.new(0, 0.5, 0), Color = Color3.fromRGB(184, 180, 174), Material = Enum.Material.Concrete, Parent = m })
		part({ Name = "Flowers", Size = Vector3.new(8.5, 0.7, 4.5), Position = fp + Vector3.new(0, 1.05, 0), Color = flowerColors[i], Material = Enum.Material.Grass, CanCollide = false, Parent = m })
		CityArchitectureBuilder.BuildTree(m, fp + Vector3.new(0, 0, if c[2] > 0 then 5.5 else -5.5), 0.9)
		-- Park bench facing the fountain
		part({ Name = "ParkBench", Size = Vector3.new(5.4, 0.35, 1.5), Position = center + Vector3.new(c[1] * 0.55, 1.45, c[2] * 0.45), Color = Color3.fromRGB(124, 82, 46), Material = Enum.Material.Wood, Parent = m })
	end
end

--[[
	Builds a realistic asphalt Parking Area with painted white stall lines & concrete wheel stops.
]]
function CityArchitectureBuilder.BuildParkingLot(parent: Instance, name: string, center: Vector3, stalls: number)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent

	local stallW = 10
	local totalW = stalls * stallW + 8
	local totalD = 24
	part({ Name = "ParkingAsphalt", Size = Vector3.new(totalW, 0.45, totalD), Position = center + Vector3.new(0, -0.32, 0), Color = Color3.fromRGB(48, 52, 60), Material = Enum.Material.Asphalt, Parent = m })
	for i = 0, stalls do
		local lx = -totalW * 0.5 + 4 + i * stallW
		part({ Name = "StallLine", Size = Vector3.new(0.35, 0.08, 16), Position = center + Vector3.new(lx, -0.06, 2), Color = Color3.fromRGB(238, 240, 244), CanCollide = false, Parent = m })
		if i < stalls then
			part({ Name = "WheelStop", Size = Vector3.new(6.2, 0.45, 0.7), Position = center + Vector3.new(lx + stallW * 0.5, 0.12, 8.2), Color = Color3.fromRGB(196, 200, 206), Material = Enum.Material.Concrete, Parent = m })
		end
	end
end

function CityArchitectureBuilder.BuildRoadSign(parent: Instance, pos: Vector3, text: string)
	local m = Instance.new("Model")
	m.Name = "RoadSign"
	m.Parent = parent

	part({ Name = "SignPost", Size = Vector3.new(0.28, 9.5, 0.28), Position = pos + Vector3.new(0, 4.75, 0), Color = Color3.fromRGB(64, 70, 80), Material = Enum.Material.Metal, Parent = m })
	local plate = part({ Name = "SignPlate", Size = Vector3.new(7.2, 2.0, 0.18), Position = pos + Vector3.new(0, 8.8, 0), Color = Color3.fromRGB(22, 92, 64), Material = Enum.Material.Metal, CanCollide = false, Parent = m })
	local sgui = Instance.new("SurfaceGui")
	sgui.Face = Enum.NormalId.Front
	sgui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sgui.PixelsPerStud = 30
	sgui.Parent = plate
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.TextColor3 = Color3.fromRGB(248, 250, 252)
	lbl.Font = Enum.Font.GothamBold
	lbl.TextScaled = true
	lbl.Parent = sgui
end

return CityArchitectureBuilder
