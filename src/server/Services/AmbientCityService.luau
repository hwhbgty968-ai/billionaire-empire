--!strict
--[[
	AmbientCityService.luau
	Lightweight, mobile-friendly CFrame-driven living city layer for AVERON:
	- 6 detailed multi-part ambient traffic vehicles (sedans & SUVs with tinted
	  cabins, glowing headlights, red taillights, wheels) gliding along Starter
	  Boulevard and the Elevated Waterfront Flyover.
	- 8 strolling city pedestrians walking smoothly along the concrete sidewalks.
	Automatically skips spawning if Workspace.AveronStudioMap (Hybrid Mode) is active.
]]

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local AmbientCityService = {}

type TrafficCar = {
	Model: Model,
	LaneZ: number,
	LaneY: number,
	DirX: number, -- +1 Eastbound, -1 Westbound
	MinX: number,
	MaxX: number,
	Speed: number,
	CurX: number,
}

type Stroller = {
	Model: Model,
	SidewalkZ: number,
	DirX: number,
	MinX: number,
	MaxX: number,
	Speed: number,
	CurX: number,
}

local _cars: { TrafficCar } = {}
local _strollers: { Stroller } = {}

local function createPart(parent: Instance, size: Vector3, offset: Vector3, color: Color3, material: Enum.Material?, transparency: number?): Part
	local p = Instance.new("Part")
	p.Size = size
	p.CFrame = CFrame.new(offset)
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Transparency = transparency or 0
	p.Anchored = true
	p.CanCollide = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function buildTrafficCar(parent: Instance, paintColor: Color3, isSuv: boolean): Model
	local m = Instance.new("Model")
	m.Name = "AmbientCar"
	m.Parent = parent

	local bodyH = if isSuv then 2.2 else 1.75
	local cabinH = if isSuv then 1.9 else 1.55
	local root = createPart(m, Vector3.new(10.2, bodyH, 4.6), Vector3.new(0, 1.5, 0), paintColor, Enum.Material.Metal, 0)
	root.Reflectance = 0.28
	m.PrimaryPart = root

	-- Tinted glass cabin
	local cabin = createPart(m, Vector3.new(if isSuv then 6.4 else 5.2, cabinH, 4.1), Vector3.new(-0.3, 1.5 + bodyH * 0.5 + cabinH * 0.45, 0), Color3.fromRGB(28, 36, 48), Enum.Material.Glass, 0.25)
	cabin.Reflectance = 0.45

	-- Warm headlights (+X front) and red taillights (-X rear)
	for _, sz in ipairs({ -1.65, 1.65 }) do
		createPart(m, Vector3.new(0.25, 0.55, 0.9), Vector3.new(5.15, 1.55, sz), Color3.fromRGB(255, 240, 200), Enum.Material.Neon, 0)
		createPart(m, Vector3.new(0.25, 0.5, 1.0), Vector3.new(-5.15, 1.6, sz), Color3.fromRGB(235, 52, 52), Enum.Material.Neon, 0)
	end

	-- 4 dark rubber wheels
	for _, sx in ipairs({ -3.1, 3.1 }) do
		for _, sz in ipairs({ -2.25, 2.25 }) do
			local w = createPart(m, Vector3.new(1.8, 1.8, 0.7), Vector3.new(sx, 0.9, sz), Color3.fromRGB(26, 28, 32), Enum.Material.Rubber, 0)
			w.Shape = Enum.PartType.Cylinder
			w.CFrame = CFrame.new(sx, 0.9, sz) * CFrame.Angles(0, math.rad(90), 0)
		end
	end

	return m
end

local function buildStroller(parent: Instance, jacketColor: Color3): Model
	local m = Instance.new("Model")
	m.Name = "CityPedestrian"
	m.Parent = parent

	local root = createPart(m, Vector3.new(1.5, 2.1, 0.9), Vector3.new(0, 3.1, 0), jacketColor, Enum.Material.Fabric, 0)
	m.PrimaryPart = root
	createPart(m, Vector3.new(1.3, 2.1, 0.8), Vector3.new(0, 1.05, 0), Color3.fromRGB(38, 44, 56), Enum.Material.Fabric, 0)
	local head = createPart(m, Vector3.new(1.15, 1.15, 1.15), Vector3.new(0, 4.75, 0), Color3.fromRGB(230, 196, 170), Enum.Material.SmoothPlastic, 0)
	head.Shape = Enum.PartType.Ball
	return m
end

function AmbientCityService.Init()
	-- Do not spawn ambient traffic on top of a custom Studio PBR map
	if Workspace:FindFirstChild("AveronStudioMap") then
		return
	end

	local world = Workspace:FindFirstChild("BillionaireWorld")
	if not world then
		return
	end

	local ambientFolder = Instance.new("Folder")
	ambientFolder.Name = "AveronAmbientLife"
	ambientFolder.Parent = world

	local carConfigs = {
		{ Z = 6.5, Y = 0.0, Dir = 1, MinX = -245, MaxX = 245, Speed = 34, StartX = -180, Color = Color3.fromRGB(34, 42, 58), Suv = false },
		{ Z = 6.5, Y = 0.0, Dir = 1, MinX = -245, MaxX = 245, Speed = 30, StartX = 40, Color = Color3.fromRGB(218, 222, 228), Suv = true },
		{ Z = -6.5, Y = 0.0, Dir = -1, MinX = -245, MaxX = 245, Speed = 36, StartX = 190, Color = Color3.fromRGB(168, 42, 46), Suv = false },
		{ Z = -6.5, Y = 0.0, Dir = -1, MinX = -245, MaxX = 245, Speed = 32, StartX = -60, Color = Color3.fromRGB(46, 78, 108), Suv = true },
		-- Elevated Waterfront Flyover Express Traffic (Y = 19)
		{ Z = -167, Y = 19.0, Dir = 1, MinX = -195, MaxX = 195, Speed = 46, StartX = -120, Color = Color3.fromRGB(224, 188, 92), Suv = false },
		{ Z = -177, Y = 19.0, Dir = -1, MinX = -195, MaxX = 195, Speed = 44, StartX = 110, Color = Color3.fromRGB(58, 64, 74), Suv = true },
	}

	for _, c in ipairs(carConfigs) do
		local model = buildTrafficCar(ambientFolder, c.Color, c.Suv)
		table.insert(_cars, {
			Model = model,
			LaneZ = c.Z,
			LaneY = c.Y,
			DirX = c.Dir,
			MinX = c.MinX,
			MaxX = c.MaxX,
			Speed = c.Speed,
			CurX = c.StartX,
		})
	end

	local pedColors = {
		Color3.fromRGB(48, 86, 128),
		Color3.fromRGB(142, 76, 68),
		Color3.fromRGB(58, 112, 84),
		Color3.fromRGB(96, 82, 124),
		Color3.fromRGB(184, 146, 78),
		Color3.fromRGB(64, 74, 92),
	}
	for i = 1, 8 do
		local isNorth = (i % 2 == 0)
		local zPos = if i <= 4 then (if isNorth then -17.5 else 17.5) else 138.5
		local dir = if isNorth then 1 else -1
		local model = buildStroller(ambientFolder, pedColors[(i % #pedColors) + 1])
		table.insert(_strollers, {
			Model = model,
			SidewalkZ = zPos,
			DirX = dir,
			MinX = -175,
			MaxX = 175,
			Speed = 6.5 + (i % 3) * 1.4,
			CurX = -150 + i * 38,
		})
	end

	-- Lightweight stepped heartbeat (~20 Hz CFrame updates for silky movement with minimal CPU)
	local accum = 0
	RunService.Heartbeat:Connect(function(dt: number)
		accum += dt
		if accum < 0.05 then
			return
		end
		local step = accum
		accum = 0

		for _, car in ipairs(_cars) do
			car.CurX += car.DirX * car.Speed * step
			if car.DirX > 0 and car.CurX > car.MaxX then
				car.CurX = car.MinX
			elseif car.DirX < 0 and car.CurX < car.MinX then
				car.CurX = car.MaxX
			end
			local yaw = if car.DirX > 0 then 0 else math.pi
			car.Model:PivotTo(CFrame.new(car.CurX, car.LaneY + 1.5, car.LaneZ) * CFrame.Angles(0, yaw, 0))
		end

		for _, ped in ipairs(_strollers) do
			ped.CurX += ped.DirX * ped.Speed * step
			if ped.DirX > 0 and ped.CurX > ped.MaxX then
				ped.DirX = -1
			elseif ped.DirX < 0 and ped.CurX < ped.MinX then
				ped.DirX = 1
			end
			local yaw = if ped.DirX > 0 then math.rad(90) else math.rad(-90)
			ped.Model:PivotTo(CFrame.new(ped.CurX, 3.1, ped.SidewalkZ) * CFrame.Angles(0, yaw, 0))
		end
	end)
end

return AmbientCityService
