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
local Workspace = game:GetService("Workspace")

local DistrictAtmosphereBuilder = require(script.Parent.Parent.Builders.DistrictAtmosphereBuilder)

local AmbientDistrictService = {}

type WalkerAgent = {
	Model: Model,
	Waypoints: { Vector3 },
	CurrentIdx: number,
	Speed: number,
	Pos: Vector3,
	Phase: number,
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
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function createPedestrianModel(parent: Instance, idx: number): Model
	local m = Instance.new("Model")
	m.Name = "AmbientWalker_" .. tostring(idx)
	m.Parent = parent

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

	local root = makePart("Root", Vector3.new(1.5, 2.1, 0.85), shirt, Enum.Material.Fabric, m)
	local head = makePart("Head", Vector3.new(1.25, 1.25, 1.25), skin, Enum.Material.SmoothPlastic, m)
	head.Shape = Enum.PartType.Ball
	local hair = makePart("Hair", Vector3.new(1.3, 0.7, 1.3), Color3.fromRGB(36, 30, 28), Enum.Material.SmoothPlastic, m)
	hair.Shape = Enum.PartType.Ball
	local legs = makePart("Legs", Vector3.new(1.35, 2.2, 0.8), Color3.fromRGB(38, 46, 62), Enum.Material.Fabric, m)
	local leftArm = makePart("LeftArm", Vector3.new(0.42, 1.9, 0.45), shirt, Enum.Material.Fabric, m)
	local rightArm = makePart("RightArm", Vector3.new(0.42, 1.9, 0.45), shirt, Enum.Material.Fabric, m)

	root.CFrame = CFrame.new(0, 3.2, 0)
	head.CFrame = CFrame.new(0, 4.95, 0)
	hair.CFrame = CFrame.new(0, 5.3, -0.05)
	legs.CFrame = CFrame.new(0, 1.1, 0)
	leftArm.CFrame = CFrame.new(-0.98, 3.15, 0)
	rightArm.CFrame = CFrame.new(0.98, 3.15, 0)
	m.PrimaryPart = root
	return m
end

local function createHeroBlackSportsCar(parent: Instance, pos: Vector3, yawDeg: number): Model
	-- Sleek low-slung glossy black sports coupe with crisp white LED DRLs (matches target left-road hero car!)
	local m = Instance.new("Model")
	m.Name = "HeroBlackSportsCar"
	m.Parent = parent

	local cf = CFrame.new(pos) * CFrame.Angles(0, math.rad(yawDeg), 0)
	local bodyColor = Color3.fromRGB(16, 20, 28)

	local chassis = makePart("Chassis", Vector3.new(7.4, 1.35, 15.2), bodyColor, Enum.Material.Metal, m)
	chassis.Reflectance = 0.58
	chassis.CFrame = cf * CFrame.new(0, 1.35, 0)

	local hood = makePart("SculptedHood", Vector3.new(6.8, 0.6, 5.4), bodyColor, Enum.Material.Metal, m)
	hood.Reflectance = 0.62
	hood.CFrame = cf * CFrame.new(0, 2.05, 4.2) * CFrame.Angles(math.rad(7), 0, 0)

	local cabin = makePart("GlassCanopy", Vector3.new(5.8, 1.45, 6.2), Color3.fromRGB(32, 46, 68), Enum.Material.Glass, m)
	cabin.Transparency = 0.18
	cabin.Reflectance = 0.65
	cabin.CFrame = cf * CFrame.new(0, 2.65, -0.8)

	local spoiler = makePart("RearSpoiler", Vector3.new(6.8, 0.22, 1.1), bodyColor, Enum.Material.Metal, m)
	spoiler.Reflectance = 0.5
	spoiler.CFrame = cf * CFrame.new(0, 2.65, -6.9)

	-- Bright white LED DRL headlights + red tail light bar
	for _, xOff in ipairs({ -2.4, 2.4 }) do
		local drl = makePart("SportsCarDRL", Vector3.new(1.5, 0.35, 0.28), Color3.fromRGB(238, 248, 255), Enum.Material.Neon, m)
		drl.CFrame = cf * CFrame.new(xOff, 1.45, 7.62)
		CollectionService:AddTag(drl, DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT)
	end
	local tailBar = makePart("SportsCarTailBar", Vector3.new(6.4, 0.32, 0.25), Color3.fromRGB(239, 44, 44), Enum.Material.Neon, m)
	tailBar.CFrame = cf * CFrame.new(0, 1.6, -7.62)

	-- 4 dark sport alloy wheels
	for wi, off in ipairs({
		Vector3.new(-3.5, 0.9, -4.5),
		Vector3.new(3.5, 0.9, -4.5),
		Vector3.new(-3.5, 0.9, 4.5),
		Vector3.new(3.5, 0.9, 4.5),
	}) do
		local w = makePart("SportWheel_" .. tostring(wi), Vector3.new(1.0, 1.9, 1.9), Color3.fromRGB(22, 24, 28), Enum.Material.Rubber, m)
		w.Shape = Enum.PartType.Cylinder
		w.CFrame = cf * CFrame.new(off)
	end

	m.PrimaryPart = chassis
	return m
end

local function createAerialDrone(parent: Instance, idx: number): Model
	local m = Instance.new("Model")
	m.Name = "SkylineDrone_" .. tostring(idx)
	m.Parent = parent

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

	-- 1. Pooled Pedestrians (16 walkers + 6 stationary chatting plaza/cafe visitors = 22 total!)
	local routes: { { Vector3 } } = {
		{ Vector3.new(-135, 0, -18), Vector3.new(135, 0, -18), Vector3.new(135, 0, -22), Vector3.new(-135, 0, -22) },
		{ Vector3.new(135, 0, 18), Vector3.new(-135, 0, 18), Vector3.new(-135, 0, 22), Vector3.new(135, 0, 22) },
		{ Vector3.new(-34, 0, -14), Vector3.new(18, 0, -14), Vector3.new(18, 0, 14), Vector3.new(-34, 0, 14) },
		{ Vector3.new(-44, 0, -18), Vector3.new(-44, 0, 18), Vector3.new(-28, 0, 18), Vector3.new(-28, 0, -18) },
	}

	local walkers: { WalkerAgent } = {}
	for i = 1, 16 do
		local route = routes[((i - 1) % #routes) + 1]
		local startIdx = ((i - 1) % #route) + 1
		local nextIdx = (startIdx % #route) + 1
		local t = ((i * 37) % 100) / 100
		local startPos = route[startIdx]:Lerp(route[nextIdx], t)
		local m = createPedestrianModel(ambientFolder, i)
		table.insert(walkers, {
			Model = m,
			Waypoints = route,
			CurrentIdx = nextIdx,
			Speed = 5.8 + (i % 4) * 1.1,
			Pos = startPos,
			Phase = i * 1.3,
		})
	end

	-- 6 Stationary chatting visitors around the Fountain & Outdoor Cafe Terrace
	local staticVisitors = {
		{ pos = Vector3.new(-11, 0, 5), look = Vector3.new(-22, 0, 0) },
		{ pos = Vector3.new(-9, 0, 3), look = Vector3.new(-11, 0, 5) },
		{ pos = Vector3.new(15, 0, 11), look = Vector3.new(22, 0, 13) },
		{ pos = Vector3.new(18, 0, 16), look = Vector3.new(15, 0, 11) },
		{ pos = Vector3.new(-26, 0, -12), look = Vector3.new(-22, 0, 0) },
		{ pos = Vector3.new(25, 0, 8), look = Vector3.new(22, 0, 13) },
	}
	for si, sv in ipairs(staticVisitors) do
		local m = createPedestrianModel(ambientFolder, 16 + si)
		m:PivotTo(CFrame.lookAt(sv.pos + Vector3.new(0, 3.2, 0), sv.look + Vector3.new(0, 3.2, 0)))
	end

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
				w.Pos += dir * (w.Speed * stepDt)
				local bob = math.abs(math.sin(simTime * 6 + w.Phase)) * 0.22
				local cf = CFrame.lookAt(w.Pos + Vector3.new(0, 3.2 + bob, 0), w.Pos + dir * 4 + Vector3.new(0, 3.2 + bob, 0))
				w.Model:PivotTo(cf)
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
	end)
end

return AmbientDistrictService
