--!strict
--[[
	AmbientDistrictService.luau
	Lightweight, pooled ambient life for the AVERON Central District:
	- 12 pooled CFrame pedestrians walking real sidewalk & plaza loops (zero heavy
	  Humanoid pathfinding overhead)
	- 6 pooled stylized vehicles driving East/West along Starter Boulevard and
	  North/South across the West Elevated Flyover with simple traffic-light pauses
	  and automatic night headlights
	- Spatial soundscape (fountain water & plaza stage ambience with distance rolloff)
]]

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local DistrictAtmosphereBuilder = require(script.Parent.Parent.Builders.DistrictAtmosphereBuilder)

local AmbientDistrictService = {}

type WalkerAgent = {
	Model: Model,
	LeftArm: Part?,
	RightArm: Part?,
	LeftLeg: Part?,
	RightLeg: Part?,
	Waypoints: { Vector3 },
	CurrentIdx: number,
	Speed: number,
	Pos: Vector3,
	Phase: number,
	IsCrosswalkRoute: boolean,
}

type CarAgent = {
	Model: Model,
	Axis: string, -- "X" | "Z"
	FixedCoord: number,
	Y: number,
	MinPos: number,
	MaxPos: number,
	Dir: number, -- +1 or -1
	Pos: number,
	Speed: number,
}

local _started = false

local function makePart(name: string, size: Vector3, color: Color3, mat: Enum.Material, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = mat
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function createPedestrianModel(parent: Instance, idx: number, seated: boolean?): (Model, Part, Part, Part, Part)
	local m = Instance.new("Model")
	m.Name = (if seated then "SeatedVisitor_" else "AmbientWalker_") .. tostring(idx)
	m.Parent = parent
	CollectionService:AddTag(m, "AveronAmbientCrowd")
	m:SetAttribute("CrowdTier", if idx <= 10 then "Core" elseif idx <= 18 then "Med" else "High")

	local shirtColors = {
		Color3.fromRGB(56, 118, 168),
		Color3.fromRGB(184, 78, 72),
		Color3.fromRGB(48, 134, 98),
		Color3.fromRGB(214, 168, 72),
		Color3.fromRGB(118, 86, 168),
		Color3.fromRGB(228, 232, 238),
		Color3.fromRGB(36, 44, 58),
		Color3.fromRGB(204, 112, 86),
	}
	local skinTones = {
		Color3.fromRGB(238, 202, 174),
		Color3.fromRGB(212, 168, 134),
		Color3.fromRGB(168, 118, 86),
		Color3.fromRGB(118, 78, 54),
	}
	local shirt = shirtColors[(idx % #shirtColors) + 1]
	local skin = skinTones[(idx % #skinTones) + 1]
	local pants = Color3.fromRGB(38, 46, 62)

	local root = makePart("Root", Vector3.new(1.5, 2.05, 0.82), shirt, Enum.Material.Fabric, m)
	local head = makePart("Head", Vector3.new(1.22, 1.22, 1.22), skin, Enum.Material.SmoothPlastic, m)
	head.Shape = Enum.PartType.Ball
	local hair = makePart("Hair", Vector3.new(1.28, 0.68, 1.28), Color3.fromRGB(36, 30, 28), Enum.Material.SmoothPlastic, m)
	hair.Shape = Enum.PartType.Ball
	local leftArm = makePart("LeftArm", Vector3.new(0.42, 1.85, 0.44), shirt, Enum.Material.Fabric, m)
	local rightArm = makePart("RightArm", Vector3.new(0.42, 1.85, 0.44), shirt, Enum.Material.Fabric, m)
	local leftLeg = makePart("LeftLeg", Vector3.new(0.6, 2.1, 0.62), pants, Enum.Material.Fabric, m)
	local rightLeg = makePart("RightLeg", Vector3.new(0.6, 2.1, 0.62), pants, Enum.Material.Fabric, m)

	if seated then
		-- Natural seated posture resting cleanly on wooden benches!
		root.CFrame = CFrame.new(0, 2.75, 0)
		head.CFrame = CFrame.new(0, 4.45, 0)
		hair.CFrame = CFrame.new(0, 4.78, -0.05)
		leftArm.CFrame = CFrame.new(-0.96, 2.65, 0.25) * CFrame.Angles(math.rad(-22), 0, 0)
		rightArm.CFrame = CFrame.new(0.96, 2.65, 0.25) * CFrame.Angles(math.rad(-22), 0, 0)
		leftLeg.CFrame = CFrame.new(-0.38, 1.45, 0.72) * CFrame.Angles(math.rad(-78), 0, 0)
		rightLeg.CFrame = CFrame.new(0.38, 1.45, 0.72) * CFrame.Angles(math.rad(-78), 0, 0)
	else
		root.CFrame = CFrame.new(0, 3.15, 0)
		head.CFrame = CFrame.new(0, 4.88, 0)
		hair.CFrame = CFrame.new(0, 5.22, -0.05)
		leftArm.CFrame = CFrame.new(-0.96, 3.1, 0)
		rightArm.CFrame = CFrame.new(0.96, 3.1, 0)
		leftLeg.CFrame = CFrame.new(-0.38, 1.05, 0)
		rightLeg.CFrame = CFrame.new(0.38, 1.05, 0)
	end
	m.PrimaryPart = root
	return m, leftArm, rightArm, leftLeg, rightLeg
end

local function createHeroBlackSportsCar(parent: Instance, pos: Vector3, yawDeg: number): Model
	-- Sculpted hyper-detailed glossy black supercar coupe (matches target left-road hero car!)
	local m = Instance.new("Model")
	m.Name = "HeroBlackSportsCar"
	m.Parent = parent

	local cf = CFrame.new(pos) * CFrame.Angles(0, math.rad(yawDeg), 0)
	local bodyColor = Color3.fromRGB(16, 20, 28)
	local carbon = Color3.fromRGB(28, 32, 40)

	-- Lower aerodynamic monocoque chassis + carbon front splitter & side skirts
	local chassis = makePart("Chassis", Vector3.new(7.4, 1.25, 15.6), bodyColor, Enum.Material.Metal, m)
	chassis.Reflectance = 0.62
	chassis.CFrame = cf * CFrame.new(0, 1.32, 0)

	local splitter = makePart("CarbonFrontSplitter", Vector3.new(7.7, 0.22, 1.8), carbon, Enum.Material.Metal, m)
	splitter.CFrame = cf * CFrame.new(0, 0.72, 7.2)

	local diffuser = makePart("RearDiffuser", Vector3.new(7.2, 0.45, 1.2), carbon, Enum.Material.Metal, m)
	diffuser.CFrame = cf * CFrame.new(0, 0.85, -7.5)

	-- Dual chrome exhaust tips
	for _, ex in ipairs({ -1.8, -1.2, 1.2, 1.8 }) do
		local tip = makePart("ExhaustTip", Vector3.new(0.45, 0.42, 0.42), Color3.fromRGB(204, 210, 220), Enum.Material.Metal, m)
		tip.Shape = Enum.PartType.Cylinder
		tip.Reflectance = 0.7
		tip.CFrame = cf * CFrame.new(ex, 0.9, -7.95) * CFrame.Angles(0, math.rad(90), 0)
	end

	-- Sculpted sloped hood + front carbon mesh grille + side aero intakes
	local hood = makePart("SculptedHood", Vector3.new(6.6, 0.55, 5.6), bodyColor, Enum.Material.Metal, m)
	hood.Reflectance = 0.68
	hood.CFrame = cf * CFrame.new(0, 2.02, 4.1) * CFrame.Angles(math.rad(8), 0, 0)

	local grille = makePart("FrontGrille", Vector3.new(4.4, 0.65, 0.25), Color3.fromRGB(12, 14, 18), Enum.Material.DiamondPlate, m)
	grille.CFrame = cf * CFrame.new(0, 1.15, 7.82)

	for _, sx in ipairs({ -3.72, 3.72 }) do
		local intake = makePart("SideAeroIntake", Vector3.new(0.22, 0.85, 3.6), carbon, Enum.Material.Metal, m)
		intake.CFrame = cf * CFrame.new(sx, 1.35, -1.2)
		-- Sculpted side wing mirrors
		local mirror = makePart("WingMirror", Vector3.new(0.85, 0.35, 0.55), bodyColor, Enum.Material.Metal, m)
		mirror.Reflectance = 0.6
		mirror.CFrame = cf * CFrame.new(sx * 1.06, 2.35, 1.8)
	end

	-- Fastback glass canopy + sloped windshield & dark roof cap
	local cabin = makePart("GlassCanopy", Vector3.new(5.6, 1.38, 6.0), Color3.fromRGB(26, 40, 62), Enum.Material.Glass, m)
	cabin.Transparency = 0.16
	cabin.Reflectance = 0.72
	cabin.CFrame = cf * CFrame.new(0, 2.6, -0.8)

	local roofCap = makePart("RoofCap", Vector3.new(5.3, 0.18, 4.2), bodyColor, Enum.Material.Metal, m)
	roofCap.Reflectance = 0.65
	roofCap.CFrame = cf * CFrame.new(0, 3.3, -1.0)

	-- Carbon GT rear wing with twin stanchions
	local spoiler = makePart("RearSpoiler", Vector3.new(7.0, 0.2, 1.25), carbon, Enum.Material.Metal, m)
	spoiler.Reflectance = 0.5
	spoiler.CFrame = cf * CFrame.new(0, 2.75, -7.1)
	for _, sx in ipairs({ -2.1, 2.1 }) do
		local strut = makePart("SpoilerStrut", Vector3.new(0.22, 0.85, 0.6), carbon, Enum.Material.Metal, m)
		strut.CFrame = cf * CFrame.new(sx, 2.3, -7.0)
	end

	-- Angular twin-blade white LED DRL headlights + subtle road-facing SpotLight cone
	for idx, xOff in ipairs({ -2.45, 2.45 }) do
		local drl = makePart("SportsCarDRL", Vector3.new(1.75, 0.28, 0.28), Color3.fromRGB(242, 250, 255), Enum.Material.Neon, m)
		drl.CFrame = cf * CFrame.new(xOff, 1.48, 7.82) * CFrame.Angles(0, 0, math.rad(if xOff < 0 then -10 else 10))
		CollectionService:AddTag(drl, DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT)
		if idx == 1 then
			local beam = Instance.new("SpotLight")
			beam.Face = Enum.NormalId.Front
			beam.Angle = 55
			beam.Range = 28
			beam.Brightness = 1.8
			beam.Color = Color3.fromRGB(238, 246, 255)
			beam.Shadows = false
			beam.Parent = drl
			CollectionService:AddTag(beam, DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT)
		end
	end
	local tailBar = makePart("SportsCarTailBar", Vector3.new(6.8, 0.28, 0.25), Color3.fromRGB(245, 38, 48), Enum.Material.Neon, m)
	tailBar.CFrame = cf * CFrame.new(0, 1.65, -7.82)

	-- 4 deep-dish sport wheels with silver alloy hubs & red brake calipers
	for wi, off in ipairs({
		Vector3.new(-3.55, 0.95, -4.7),
		Vector3.new(3.55, 0.95, -4.7),
		Vector3.new(-3.55, 0.95, 4.7),
		Vector3.new(3.55, 0.95, 4.7),
	}) do
		local w = makePart("SportWheel_" .. tostring(wi), Vector3.new(1.05, 2.0, 2.0), Color3.fromRGB(20, 22, 26), Enum.Material.Rubber, m)
		w.Shape = Enum.PartType.Cylinder
		w.CFrame = cf * CFrame.new(off)
		local rim = makePart("AlloyRim_" .. tostring(wi), Vector3.new(1.1, 1.35, 1.35), Color3.fromRGB(168, 176, 190), Enum.Material.Metal, m)
		rim.Shape = Enum.PartType.Cylinder
		rim.Reflectance = 0.55
		rim.CFrame = cf * CFrame.new(off)
		local caliper = makePart("BrakeCaliper_" .. tostring(wi), Vector3.new(0.45, 0.55, 0.45), Color3.fromRGB(220, 38, 38), Enum.Material.Metal, m)
		caliper.CFrame = cf * CFrame.new(off + Vector3.new(0, 0.15, -0.35))
	end

	m.PrimaryPart = chassis
	return m
end

local function createGlidingBird(parent: Instance, idx: number): Model
	local m = Instance.new("Model")
	m.Name = "SkylineBird_" .. tostring(idx)
	m.Parent = parent
	CollectionService:AddTag(m, "AveronAmbientCrowd")
	m:SetAttribute("CrowdTier", "High")

	local body = makePart("BirdBody", Vector3.new(0.45, 0.35, 1.4), Color3.fromRGB(238, 240, 244), Enum.Material.SmoothPlastic, m)
	body.CFrame = CFrame.new(0, 0, 0)
	local wL = makePart("WingL", Vector3.new(1.9, 0.12, 0.65), Color3.fromRGB(224, 228, 234), Enum.Material.SmoothPlastic, m)
	wL.CFrame = CFrame.new(-1.05, 0.12, 0) * CFrame.Angles(0, 0, math.rad(12))
	local wR = makePart("WingR", Vector3.new(1.9, 0.12, 0.65), Color3.fromRGB(224, 228, 234), Enum.Material.SmoothPlastic, m)
	wR.CFrame = CFrame.new(1.05, 0.12, 0) * CFrame.Angles(0, 0, math.rad(-12))
	m.PrimaryPart = body
	return m
end

local function createPlazaFlagpole(parent: Instance, pos: Vector3): Part
	local pole = makePart("Flagpole", Vector3.new(0.32, 18.0, 0.32), Color3.fromRGB(196, 202, 212), Enum.Material.Metal, parent)
	pole.CFrame = CFrame.new(pos + Vector3.new(0, 9.0, 0))
	local finial = makePart("FlagFinial", Vector3.new(0.65, 0.65, 0.65), Color3.fromRGB(238, 188, 68), Enum.Material.Metal, parent)
	finial.Shape = Enum.PartType.Ball
	finial.CFrame = CFrame.new(pos + Vector3.new(0, 18.2, 0))
	local flag = makePart("AveronBannerFlag", Vector3.new(4.6, 2.6, 0.12), Color3.fromRGB(22, 48, 92), Enum.Material.Fabric, parent)
	flag.CFrame = CFrame.new(pos + Vector3.new(2.4, 16.2, 0))
	return flag
end

local function createAerialDrone(parent: Instance, idx: number): Model
	local m = Instance.new("Model")
	m.Name = "SkylineDrone_" .. tostring(idx)
	m.Parent = parent
	CollectionService:AddTag(m, "AveronAmbientCrowd")
	m:SetAttribute("CrowdTier", "Med")

	local body = makePart("DroneBody", Vector3.new(3.2, 0.85, 3.2), Color3.fromRGB(32, 38, 48), Enum.Material.Metal, m)
	body.CFrame = CFrame.new(0, 0, 0)
	for _, off in ipairs({ Vector3.new(-2.2, 0.2, -2.2), Vector3.new(2.2, 0.2, -2.2), Vector3.new(-2.2, 0.2, 2.2), Vector3.new(2.2, 0.2, 2.2) }) do
		local rotor = makePart("DroneRotor", Vector3.new(0.18, 1.8, 1.8), Color3.fromRGB(96, 108, 126), Enum.Material.Metal, m)
		rotor.Shape = Enum.PartType.Cylinder
		rotor.CFrame = CFrame.new(off) * CFrame.Angles(0, 0, math.rad(90))
	end
	local navLed = makePart("DroneNavLED", Vector3.new(0.65, 0.65, 0.65), Color3.fromRGB(56, 189, 248), Enum.Material.Neon, m)
	navLed.Shape = Enum.PartType.Ball
	navLed.CFrame = CFrame.new(0, -0.55, 0)
	m.PrimaryPart = body
	return m
end

local function createStreetSteamVent(parent: Instance, pos: Vector3, idx: number)
	local grate = makePart("StreetSteamGrate_" .. tostring(idx), Vector3.new(2.2, 0.14, 1.4), Color3.fromRGB(36, 40, 48), Enum.Material.DiamondPlate, parent)
	grate.CFrame = CFrame.new(pos + Vector3.new(0, 0.1, 0))
	local steam = Instance.new("ParticleEmitter")
	steam.Name = "StreetSteamEmitter"
	steam.Color = ColorSequence.new(Color3.fromRGB(238, 224, 214), Color3.fromRGB(255, 242, 232))
	steam.LightEmission = 0.15
	steam.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.6),
		NumberSequenceKeypoint.new(0.5, 2.1),
		NumberSequenceKeypoint.new(1, 3.6),
	})
	steam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.72),
		NumberSequenceKeypoint.new(0.5, 0.84),
		NumberSequenceKeypoint.new(1, 1.0),
	})
	steam.Lifetime = NumberRange.new(2.4, 3.8)
	steam.Rate = 5
	steam.Speed = NumberRange.new(1.4, 2.6)
	steam.SpreadAngle = Vector2.new(14, 14)
	steam.Acceleration = Vector3.new(0.6, 0.5, 0)
	steam.EmissionDirection = Enum.NormalId.Top
	steam.Parent = grate
	-- Tagged as Mist tier so GFX: Low disables steam cleanly
	steam:SetAttribute("Tier", "Mist")
	CollectionService:AddTag(steam, "AveronFountainEmitter")
end

local function setupAmbientSoundscape(parent: Instance)
	local existingGroup = SoundService:FindFirstChild("AveronAmbientSoundGroup")
	local group: SoundGroup
	if existingGroup and existingGroup:IsA("SoundGroup") then
		group = existingGroup
	else
		group = Instance.new("SoundGroup")
		group.Name = "AveronAmbientSoundGroup"
		group.Volume = 0.45
		group.Parent = SoundService
	end

	local soundSpecs = {
		{
			name = "BoulevardTrafficEmitter",
			pos = Vector3.new(-42, 2.5, 0),
			soundId = "rbxassetid://9112854440",
			volume = 0.18,
			minDist = 18,
			maxDist = 115,
		},
		{
			name = "PlazaCafeMurmurEmitter",
			pos = Vector3.new(18, 2.5, 14),
			soundId = "rbxassetid://9113420772",
			volume = 0.16,
			minDist = 14,
			maxDist = 85,
		},
	}

	for _, spec in ipairs(soundSpecs) do
		local anchor = makePart(spec.name, Vector3.new(1, 1, 1), Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic, parent)
		anchor.Transparency = 1
		anchor.CastShadow = false
		anchor.CFrame = CFrame.new(spec.pos)

		local s = Instance.new("Sound")
		s.Name = spec.name .. "_Sound"
		s.SoundId = spec.soundId
		s.Volume = spec.volume
		s.Looped = true
		s.RollOffMode = Enum.RollOffMode.InverseTapered
		s.RollOffMinDistance = spec.minDist
		s.RollOffMaxDistance = spec.maxDist
		s.SoundGroup = group
		s.Parent = anchor
		s:Play()
	end
end

local function createCarModel(parent: Instance, idx: number): Model
	local m = Instance.new("Model")
	m.Name = "AmbientCar_" .. tostring(idx)
	m.Parent = parent

	local carColors = {
		Color3.fromRGB(232, 236, 242),
		Color3.fromRGB(28, 36, 48),
		Color3.fromRGB(178, 48, 52),
		Color3.fromRGB(46, 112, 148),
		Color3.fromRGB(198, 162, 72),
		Color3.fromRGB(42, 48, 58),
	}
	local paint = carColors[(idx % #carColors) + 1]

	local chassis = makePart("Chassis", Vector3.new(6.8, 1.7, 13.8), paint, Enum.Material.Metal, m)
	chassis.Reflectance = 0.38
	local cabin = makePart("Cabin", Vector3.new(5.8, 1.6, 6.8), Color3.fromRGB(88, 124, 152), Enum.Material.Glass, m)
	cabin.Transparency = 0.22
	cabin.Reflectance = 0.5

	-- Headlights (glow at night) & Taillights
	local hl = makePart("Headlights", Vector3.new(5.4, 0.45, 0.25), Color3.fromRGB(255, 244, 214), Enum.Material.Neon, m)
	local tl = makePart("Taillights", Vector3.new(5.4, 0.4, 0.25), Color3.fromRGB(239, 68, 68), Enum.Material.Neon, m)
	CollectionService:AddTag(hl, DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT)

	-- 4 dark wheels
	local wheelOffsets = {
		Vector3.new(-3.2, -0.7, -4.0),
		Vector3.new(3.2, -0.7, -4.0),
		Vector3.new(-3.2, -0.7, 4.0),
		Vector3.new(3.2, -0.7, 4.0),
	}
	for wi, off in ipairs(wheelOffsets) do
		local w = makePart("Wheel_" .. tostring(wi), Vector3.new(1.1, 1.8, 1.8), Color3.fromRGB(28, 30, 34), Enum.Material.Rubber, m)
		w.Shape = Enum.PartType.Cylinder
		w.CFrame = CFrame.new(off)
	end

	chassis.CFrame = CFrame.new(0, 1.5, 0)
	cabin.CFrame = CFrame.new(0, 3.05, -0.4)
	hl.CFrame = CFrame.new(0, 1.6, 6.9)
	tl.CFrame = CFrame.new(0, 1.6, -6.9)
	m.PrimaryPart = chassis
	return m
end

function AmbientDistrictService.Init()
	if _started then
		return
	end
	_started = true

	local world = Workspace:WaitForChild("BillionaireWorld", 15)
	if not world then
		return
	end

	local ambientFolder = Instance.new("Folder")
	ambientFolder.Name = "AveronAmbientLife"
	ambientFolder.Parent = world

	-- 0. Hero Sleek Black Sports Car positioned on the wet left road framed in HERO shot!
	createHeroBlackSportsCar(ambientFolder, Vector3.new(-58, 0, 5.8), 96)

	-- 1. Pooled Pedestrians (16 walkers + 4 seated bench visitors + 4 spaced chatting visitors = 24 total!)
	local routes: { { Vector3 } } = {
		{ Vector3.new(-135, 0, -18), Vector3.new(135, 0, -18), Vector3.new(135, 0, -22), Vector3.new(-135, 0, -22) },
		{ Vector3.new(135, 0, 18), Vector3.new(-135, 0, 18), Vector3.new(-135, 0, 22), Vector3.new(135, 0, 22) },
		{ Vector3.new(-34, 0, -15), Vector3.new(18, 0, -15), Vector3.new(18, 0, 15), Vector3.new(-34, 0, 15) },
		{ Vector3.new(-44, 0, -18), Vector3.new(-44, 0, 18), Vector3.new(-28, 0, 18), Vector3.new(-28, 0, -18) },
	}

	local walkers: { WalkerAgent } = {}
	for i = 1, 16 do
		local routeIdx = ((i - 1) % #routes) + 1
		local route = routes[routeIdx]
		local startIdx = ((i - 1) % #route) + 1
		local nextIdx = (startIdx % #route) + 1
		local t = ((i * 37) % 100) / 100
		local startPos = route[startIdx]:Lerp(route[nextIdx], t)
		-- Ensure crosswalk-route walkers never spawn mid-street
		if routeIdx == 4 and math.abs(startPos.Z) < 15.5 then
			startPos = route[startIdx]
		end
		local m, la, ra, ll, rl = createPedestrianModel(ambientFolder, i, false)
		table.insert(walkers, {
			Model = m,
			LeftArm = la,
			RightArm = ra,
			LeftLeg = ll,
			RightLeg = rl,
			Waypoints = route,
			CurrentIdx = nextIdx,
			Speed = 5.8 + (i % 4) * 1.1,
			Pos = startPos,
			Phase = i * 1.3,
			IsCrosswalkRoute = (routeIdx == 4),
		})
	end

	-- 4 Seated visitors resting naturally on the plaza & fountain benches
	local seatedVisitors = {
		{ pos = Vector3.new(-22, 0, 14.5), look = Vector3.new(-22, 0, 0) },
		{ pos = Vector3.new(-22, 0, -14.5), look = Vector3.new(-22, 0, 0) },
		{ pos = Vector3.new(-12, 0, 19.0), look = Vector3.new(-12, 0, 0) },
		{ pos = Vector3.new(12, 0, 19.0), look = Vector3.new(12, 0, 0) },
	}
	for si, sv in ipairs(seatedVisitors) do
		local m = createPedestrianModel(ambientFolder, 16 + si, true)
		m:PivotTo(CFrame.lookAt(sv.pos + Vector3.new(0, 2.75, 0), sv.look + Vector3.new(0, 2.75, 0)))
	end

	-- 4 Well-spaced chatting visitors (>= 3.5 studs apart, zero clumping!) around Fountain & Cafe Terrace
	local staticVisitors = {
		{ pos = Vector3.new(-10.5, 0, 6.0), look = Vector3.new(-22, 0, 0) },
		{ pos = Vector3.new(-7.0, 0, 4.0), look = Vector3.new(-10.5, 0, 6.0) },
		{ pos = Vector3.new(16.0, 0, 11.5), look = Vector3.new(20.5, 0, 14.5) },
		{ pos = Vector3.new(20.5, 0, 14.5), look = Vector3.new(16.0, 0, 11.5) },
	}
	for si, sv in ipairs(staticVisitors) do
		local m = createPedestrianModel(ambientFolder, 20 + si, false)
		m:PivotTo(CFrame.lookAt(sv.pos + Vector3.new(0, 3.15, 0), sv.look + Vector3.new(0, 3.15, 0)))
	end

	-- 2 Subtle rising street-grate steam vents + spatial ambient soundscape
	createStreetSteamVent(ambientFolder, Vector3.new(-40, 0, -13.2), 1)
	createStreetSteamVent(ambientFolder, Vector3.new(38, 0, 13.2), 2)
	setupAmbientSoundscape(ambientFolder)

	-- 2. Pooled Ambient Traffic (Boulevard East/West lanes + Hero Skyline Flyover)
	local cars: { CarAgent } = {
		{ Model = createCarModel(ambientFolder, 1), Axis = "X", FixedCoord = 6.5, Y = 0.0, MinPos = -185, MaxPos = 185, Dir = 1, Pos = -140, Speed = 26 },
		{ Model = createCarModel(ambientFolder, 2), Axis = "X", FixedCoord = 6.5, Y = 0.0, MinPos = -185, MaxPos = 185, Dir = 1, Pos = 45, Speed = 24 },
		{ Model = createCarModel(ambientFolder, 3), Axis = "X", FixedCoord = -6.5, Y = 0.0, MinPos = -185, MaxPos = 185, Dir = -1, Pos = 140, Speed = 25 },
		{ Model = createCarModel(ambientFolder, 4), Axis = "X", FixedCoord = -6.5, Y = 0.0, MinPos = -185, MaxPos = 185, Dir = -1, Pos = -55, Speed = 27 },
		-- Hero Skyline Flyover traffic (East-West along Z = -118, Y = 17.0)
		{ Model = createCarModel(ambientFolder, 5), Axis = "X", FixedCoord = -114.5, Y = 17.0, MinPos = -175, MaxPos = 115, Dir = 1, Pos = -140, Speed = 32 },
		{ Model = createCarModel(ambientFolder, 6), Axis = "X", FixedCoord = -121.5, Y = 17.0, MinPos = -175, MaxPos = 115, Dir = -1, Pos = 85, Speed = 32 },
	}

	-- 3. 3 Slow Aerial Skyline Drones patrolling above the plaza & towers (matches target skyline drones!)
	local drones = {
		{ Model = createAerialDrone(ambientFolder, 1), Center = Vector3.new(-35, 52, -98), RadiusX = 32, RadiusZ = 18, Speed = 0.22, Phase = 0 },
		{ Model = createAerialDrone(ambientFolder, 2), Center = Vector3.new(48, 66, -112), RadiusX = 38, RadiusZ = 22, Speed = 0.18, Phase = 2.1 },
		{ Model = createAerialDrone(ambientFolder, 3), Center = Vector3.new(-8, 74, -140), RadiusX = 42, RadiusZ = 16, Speed = 0.15, Phase = 4.2 },
	}

	-- 4. 4 Kerbside Parked Luxury Sedans along Starter Boulevard
	local parkedSpecs = {
		{ pos = Vector3.new(-92, 1.5, -10.8), yaw = -90, idx = 7 },
		{ pos = Vector3.new(-108, 1.5, 10.8), yaw = 90, idx = 8 },
		{ pos = Vector3.new(92, 1.5, -10.8), yaw = -90, idx = 9 },
		{ pos = Vector3.new(108, 1.5, 10.8), yaw = 90, idx = 10 },
	}
	for _, pk in ipairs(parkedSpecs) do
		local car = createCarModel(ambientFolder, pk.idx)
		car.Name = "ParkedLuxurySedan_" .. tostring(pk.idx)
		car:PivotTo(CFrame.new(pk.pos) * CFrame.Angles(0, math.rad(pk.yaw), 0))
	end

	-- 5. 5 Gliding Skyline Birds circling peacefully high above the plaza
	local birds = {}
	for bi = 1, 5 do
		table.insert(birds, {
			Model = createGlidingBird(ambientFolder, bi),
			Center = Vector3.new(-10 + bi * 12, 42 + bi * 5, -38 - bi * 8),
			Radius = 26 + bi * 6,
			Speed = 0.34 + (bi % 3) * 0.06,
			Phase = bi * 1.25,
		})
	end

	-- 6. 2 Animated Plaza Flagpoles flanking Business Centre Colonnade
	local flags = {
		{ Part = createPlazaFlagpole(ambientFolder, Vector3.new(-14, 0, -16)), BasePos = Vector3.new(-14, 16.2, -16), Phase = 0 },
		{ Part = createPlazaFlagpole(ambientFolder, Vector3.new(22, 0, -16)), BasePos = Vector3.new(22, 16.2, -16), Phase = 1.6 },
	}

	-- Lightweight stepped heartbeat (~15 Hz CFrame updates to keep CPU/network budget tiny!)
	local accum = 0
	local simTime = 0
	RunService.Heartbeat:Connect(function(dt: number)
		accum += dt
		if accum < 0.065 then
			return
		end
		local stepDt = accum
		accum = 0
		simTime += stepDt

		-- Traffic signal phase (16s green, 6s red at X = +/-48 crosswalks)
		local redLight = (simTime % 22) > 16

		for _, w in ipairs(walkers) do
			local target = w.Waypoints[w.CurrentIdx]
			local delta = target - w.Pos
			local dist = delta.Magnitude
			if dist < 1.5 then
				w.CurrentIdx = (w.CurrentIdx % #w.Waypoints) + 1
			else
				local dir = delta.Unit
				local isWaiting = false
				local speedMult = 1.0
				if w.IsCrosswalkRoute then
					local absZ = math.abs(w.Pos.Z)
					local headingIntoRoad = (math.abs(target.Z) < 14.0) or (w.Pos.Z * target.Z < 0)
					if absZ >= 14.5 and absZ <= 18.2 and headingIntoRoad and not redLight then
						-- Wait politely at the kerb while cars have the green light!
						isWaiting = true
					elseif absZ < 14.5 then
						-- Briskly finish crossing so nobody stalls in the street
						speedMult = 1.35
					end
				end

				if not isWaiting then
					w.Pos += dir * (w.Speed * speedMult * stepDt)
				end

				local bob = if isWaiting then 0 else math.abs(math.sin(simTime * 7 + w.Phase)) * 0.18
				local cf = CFrame.lookAt(w.Pos + Vector3.new(0, 3.15 + bob, 0), w.Pos + dir * 4 + Vector3.new(0, 3.15 + bob, 0))
				w.Model:PivotTo(cf)

				-- Natural shoulder/hip limb swing animation (zero detachment!)
				local swing = if isWaiting then 0 else math.sin(simTime * 7 + w.Phase) * math.rad(24)
				if w.LeftArm then
					w.LeftArm.CFrame = cf * CFrame.new(-0.96, 0.80, 0) * CFrame.Angles(swing, 0, 0) * CFrame.new(0, -0.85, 0)
				end
				if w.RightArm then
					w.RightArm.CFrame = cf * CFrame.new(0.96, 0.80, 0) * CFrame.Angles(-swing, 0, 0) * CFrame.new(0, -0.85, 0)
				end
				if w.LeftLeg then
					w.LeftLeg.CFrame = cf * CFrame.new(-0.38, -1.05, 0) * CFrame.Angles(-swing, 0, 0) * CFrame.new(0, -1.05, 0)
				end
				if w.RightLeg then
					w.RightLeg.CFrame = cf * CFrame.new(0.38, -1.05, 0) * CFrame.Angles(swing, 0, 0) * CFrame.new(0, -1.05, 0)
				end
			end
		end

		for _, car in ipairs(cars) do
			-- Obey red light right before the X = -48 / +48 crosswalks on ground level only (flyover flows freely)
			local shouldStop = false
			if car.Axis == "X" and car.Y < 1.0 and redLight then
				if car.Dir > 0 and car.Pos > -62 and car.Pos < -48 then
					shouldStop = true
				elseif car.Dir < 0 and car.Pos < 62 and car.Pos > 48 then
					shouldStop = true
				end
			end

			if not shouldStop then
				car.Pos += car.Dir * car.Speed * stepDt
				if car.Dir > 0 and car.Pos > car.MaxPos then
					car.Pos = car.MinPos
				elseif car.Dir < 0 and car.Pos < car.MinPos then
					car.Pos = car.MaxPos
				end
			end

			local worldPos: Vector3
			local lookTarget: Vector3
			if car.Axis == "X" then
				worldPos = Vector3.new(car.Pos, car.Y + 1.5, car.FixedCoord)
				lookTarget = worldPos + Vector3.new(car.Dir * 10, 0, 0)
			else
				worldPos = Vector3.new(car.FixedCoord, car.Y + 1.5, car.Pos)
				lookTarget = worldPos + Vector3.new(0, 0, car.Dir * 10)
			end
			car.Model:PivotTo(CFrame.lookAt(worldPos, lookTarget))
		end

		for _, d in ipairs(drones) do
			local ang = simTime * d.Speed + d.Phase
			local nextAng = ang + 0.08
			local curPos = d.Center + Vector3.new(math.cos(ang) * d.RadiusX, math.sin(ang * 2) * 2.2, math.sin(ang) * d.RadiusZ)
			local nxtPos = d.Center + Vector3.new(math.cos(nextAng) * d.RadiusX, math.sin(nextAng * 2) * 2.2, math.sin(nextAng) * d.RadiusZ)
			d.Model:PivotTo(CFrame.lookAt(curPos, nxtPos))
		end

		for _, b in ipairs(birds) do
			local ang = simTime * b.Speed + b.Phase
			local nextAng = ang + 0.1
			local curPos = b.Center + Vector3.new(math.cos(ang) * b.Radius, math.sin(ang * 3) * 1.4, math.sin(ang) * b.Radius)
			local nxtPos = b.Center + Vector3.new(math.cos(nextAng) * b.Radius, math.sin(nextAng * 3) * 1.4, math.sin(nextAng) * b.Radius)
			b.Model:PivotTo(CFrame.lookAt(curPos, nxtPos))
		end

		for _, f in ipairs(flags) do
			local sway = math.sin(simTime * 2.4 + f.Phase) * math.rad(14)
			f.Part.CFrame = CFrame.new(f.BasePos) * CFrame.Angles(0, sway, 0) * CFrame.new(2.3, 0, 0)
		end
	end)
end

return AmbientDistrictService
