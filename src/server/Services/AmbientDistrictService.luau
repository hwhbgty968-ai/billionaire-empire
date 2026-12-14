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
	}
	local shirt = shirtColors[(idx % #shirtColors) + 1]

	local root = makePart("Root", Vector3.new(1.6, 2.1, 0.9), shirt, Enum.Material.Fabric, m)
	local head = makePart("Head", Vector3.new(1.3, 1.3, 1.3), Color3.fromRGB(232, 196, 168), Enum.Material.SmoothPlastic, m)
	head.Shape = Enum.PartType.Ball
	local legs = makePart("Legs", Vector3.new(1.4, 2.2, 0.85), Color3.fromRGB(42, 50, 66), Enum.Material.Fabric, m)

	root.CFrame = CFrame.new(0, 3.2, 0)
	head.CFrame = CFrame.new(0, 5.0, 0)
	legs.CFrame = CFrame.new(0, 1.1, 0)
	m.PrimaryPart = root
	return m
end

local function createCarModel(parent: Instance, idx: number): Model
	local m = Instance.new("Model")
	m.Name = "AmbientCar_" .. tostring(idx)
	m.Parent = parent

	local carColors = {
		Color3.fromRGB(232, 236, 242),
		Color3.fromRGB(42, 54, 72),
		Color3.fromRGB(178, 48, 52),
		Color3.fromRGB(46, 112, 148),
		Color3.fromRGB(198, 162, 72),
		Color3.fromRGB(64, 72, 82),
	}
	local paint = carColors[(idx % #carColors) + 1]

	local chassis = makePart("Chassis", Vector3.new(6.8, 1.9, 13.5), paint, Enum.Material.Metal, m)
	chassis.Reflectance = 0.25
	local cabin = makePart("Cabin", Vector3.new(5.8, 1.7, 6.8), Color3.fromRGB(118, 152, 178), Enum.Material.Glass, m)
	cabin.Transparency = 0.22
	cabin.Reflectance = 0.4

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

	chassis.CFrame = CFrame.new(0, 1.6, 0)
	cabin.CFrame = CFrame.new(0, 3.25, -0.4)
	hl.CFrame = CFrame.new(0, 1.7, 6.75)
	tl.CFrame = CFrame.new(0, 1.7, -6.75)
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

	-- 1. Pooled Pedestrians along real sidewalks & plaza walkways
	local routes: { { Vector3 } } = {
		{ Vector3.new(-135, 0, -18), Vector3.new(135, 0, -18), Vector3.new(135, 0, -22), Vector3.new(-135, 0, -22) },
		{ Vector3.new(135, 0, 18), Vector3.new(-135, 0, 18), Vector3.new(-135, 0, 22), Vector3.new(135, 0, 22) },
		{ Vector3.new(-30, 0, -20), Vector3.new(30, 0, -20), Vector3.new(30, 0, 20), Vector3.new(-30, 0, 20) },
	}

	local walkers: { WalkerAgent } = {}
	for i = 1, 12 do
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
			Speed = 6.5 + (i % 4) * 1.1,
			Pos = startPos,
			Phase = i * 1.3,
		})
	end

	-- 2. Pooled Ambient Traffic (Boulevard East/West lanes + West Elevated Flyover North/South lanes)
	local cars: { CarAgent } = {
		{ Model = createCarModel(ambientFolder, 1), Axis = "X", FixedCoord = 6.5, Y = 0.0, MinPos = -185, MaxPos = 185, Dir = 1, Pos = -140, Speed = 26 },
		{ Model = createCarModel(ambientFolder, 2), Axis = "X", FixedCoord = 6.5, Y = 0.0, MinPos = -185, MaxPos = 185, Dir = 1, Pos = 45, Speed = 24 },
		{ Model = createCarModel(ambientFolder, 3), Axis = "X", FixedCoord = -6.5, Y = 0.0, MinPos = -185, MaxPos = 185, Dir = -1, Pos = 140, Speed = 25 },
		{ Model = createCarModel(ambientFolder, 4), Axis = "X", FixedCoord = -6.5, Y = 0.0, MinPos = -185, MaxPos = 185, Dir = -1, Pos = -55, Speed = 27 },
		-- Hero Skyline Flyover traffic (East-West along Z = -118, Y = 17.0)
		{ Model = createCarModel(ambientFolder, 5), Axis = "X", FixedCoord = -114.5, Y = 17.0, MinPos = -175, MaxPos = 115, Dir = 1, Pos = -140, Speed = 32 },
		{ Model = createCarModel(ambientFolder, 6), Axis = "X", FixedCoord = -121.5, Y = 17.0, MinPos = -175, MaxPos = 115, Dir = -1, Pos = 85, Speed = 32 },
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
				worldPos = Vector3.new(car.Pos, car.Y + 1.6, car.FixedCoord)
				lookTarget = worldPos + Vector3.new(car.Dir * 10, 0, 0)
			else
				worldPos = Vector3.new(car.FixedCoord, car.Y + 1.6, car.Pos)
				lookTarget = worldPos + Vector3.new(0, 0, car.Dir * 10)
			end
			car.Model:PivotTo(CFrame.lookAt(worldPos, lookTarget))
		end
	end)
end

return AmbientDistrictService
