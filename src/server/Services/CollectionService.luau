--!strict
--[[
	CollectionService.luau
	Server-authoritative collectibles, luxury real estate, and spawnable drivable 3D vehicles.
	(Named EmpireCollectionService internally to avoid colliding with Roblox's CollectionService.)
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CollectionCatalog = require(ReplicatedStorage.Shared.Config.CollectionCatalog)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)
local BusinessService = require(script.Parent.BusinessService)
local PlotService = require(script.Parent.PlotService)
local SecurityService = require(script.Parent.SecurityService)

type ActionResult = DataTypes.ActionResult
type CollectibleDef = CollectionCatalog.CollectibleDef

local EmpireCollectionService = {}

local _spawnedVehicles: { [number]: Model } = {}

local function getVehiclesFolder(): Folder
	local existing = Workspace:FindFirstChild("SpawnedVehicles")
	if existing and existing:IsA("Folder") then
		return existing
	end
	local f = Instance.new("Folder")
	f.Name = "SpawnedVehicles"
	f.Parent = Workspace
	return f
end

local function buildVehicleModel(def: CollectibleDef, spawnPos: Vector3, ownerName: string): Model
	local model = Instance.new("Model")
	model.Name = ownerName .. "_" .. def.Id

	local primaryColor = Color3.fromRGB(def.PrimaryColor[1], def.PrimaryColor[2], def.PrimaryColor[3])
	local accentColor = Color3.fromRGB(def.AccentColor[1], def.AccentColor[2], def.AccentColor[3])
	local isLarge = (def.Id == "sovereign_yacht" or def.Id == "sky_private_jet")
	local bodySize = if isLarge then Vector3.new(10, 3.2, 20) else Vector3.new(6.5, 2.0, 12.5)

	local chassis = Instance.new("Part")
	chassis.Name = "Chassis"
	chassis.Size = bodySize
	chassis.CFrame = CFrame.new(spawnPos + Vector3.new(0, 2.2, 0))
	chassis.Color = primaryColor
	chassis.Material = Enum.Material.SmoothPlastic
	chassis.TopSurface = Enum.SurfaceType.Smooth
	chassis.BottomSurface = Enum.SurfaceType.Smooth
	chassis.Parent = model
	model.PrimaryPart = chassis

	local cabin = Instance.new("Part")
	cabin.Name = "Cabin"
	cabin.Size = Vector3.new(bodySize.X * 0.82, bodySize.Y * 0.85, bodySize.Z * 0.5)
	cabin.CFrame = chassis.CFrame * CFrame.new(0, bodySize.Y * 0.75, -0.5)
	cabin.Color = Color3.fromRGB(56, 189, 248)
	cabin.Material = Enum.Material.Glass
	cabin.Transparency = 0.4
	cabin.CanCollide = false
	cabin.Parent = model

	local weldCabin = Instance.new("WeldConstraint")
	weldCabin.Part0 = chassis
	weldCabin.Part1 = cabin
	weldCabin.Parent = cabin

	local neonTrim = Instance.new("Part")
	neonTrim.Name = "AccentTrim"
	neonTrim.Size = Vector3.new(bodySize.X + 0.15, 0.3, bodySize.Z * 0.9)
	neonTrim.CFrame = chassis.CFrame * CFrame.new(0, -bodySize.Y * 0.3, 0)
	neonTrim.Color = accentColor
	neonTrim.Material = Enum.Material.Neon
	neonTrim.CanCollide = false
	neonTrim.Parent = model

	local weldTrim = Instance.new("WeldConstraint")
	weldTrim.Part0 = chassis
	weldTrim.Part1 = neonTrim
	weldTrim.Parent = neonTrim

	local seat = Instance.new("VehicleSeat")
	seat.Name = "DriverSeat"
	seat.Size = Vector3.new(2, 1, 2)
	seat.CFrame = chassis.CFrame * CFrame.new(0, bodySize.Y * 0.55, 0)
	seat.MaxSpeed = def.MaxSpeed or 60
	seat.Torque = 18
	seat.TurnSpeed = 1.6
	seat.Color = Color3.fromRGB(18, 28, 48)
	seat.Parent = model

	local weldSeat = Instance.new("WeldConstraint")
	weldSeat.Part0 = chassis
	weldSeat.Part1 = seat
	weldSeat.Parent = seat

	-- Wheels with low friction so VehicleSeat drives smoothly
	local wheelOffsets = {
		Vector3.new(-bodySize.X / 2 - 0.3, -bodySize.Y / 2, -bodySize.Z * 0.32),
		Vector3.new(bodySize.X / 2 + 0.3, -bodySize.Y / 2, -bodySize.Z * 0.32),
		Vector3.new(-bodySize.X / 2 - 0.3, -bodySize.Y / 2, bodySize.Z * 0.32),
		Vector3.new(bodySize.X / 2 + 0.3, -bodySize.Y / 2, bodySize.Z * 0.32),
	}
	for i, off in ipairs(wheelOffsets) do
		local w = Instance.new("Part")
		w.Name = "Wheel_" .. tostring(i)
		w.Shape = Enum.PartType.Cylinder
		w.Size = Vector3.new(0.8, 2.2, 2.2)
		w.CFrame = chassis.CFrame * CFrame.new(off)
		w.Color = Color3.fromRGB(15, 23, 42)
		w.Material = Enum.Material.Rubber
		w.Parent = model

		local weldW = Instance.new("WeldConstraint")
		weldW.Part0 = chassis
		weldW.Part1 = w
		weldW.Parent = w
	end

	return model
end

function EmpireCollectionService.BuyCollectible(player: Player, itemId: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "BuyCollectible") then
		return { Success = false, Message = "Too many requests. Wait a moment." }
	end
	if not SecurityService.IsValidString(itemId, 64) then
		return { Success = false, Message = "Invalid collectible ID." }
	end

	local def = CollectionCatalog.Get(itemId)
	if not def then
		return { Success = false, Message = "Item not found in collection catalog." }
	end

	local data = PlayerDataService.GetData(player)
	if not data then
		return { Success = false, Message = "Profile not loaded." }
	end

	if data.Collectibles[itemId] then
		return { Success = false, Message = "You already own " .. def.Name .. "." }
	end

	if not EconomyService.SpendCash(player, def.Cost) then
		return { Success = false, Message = "Not enough cash for " .. def.Name .. "." }
	end

	data.Collectibles[itemId] = true
	PlayerDataService.MarkDirty(player)

	BusinessService.RefreshAllVisuals(player)
	EconomyService.SyncLeaderstats(player)
	EconomyService.BroadcastState(player)
	EconomyService.SendToast(
		player,
		"Luxury Acquired!",
		string.format("%s added to your empire! (+%d%% Prestige Revenue)", def.Name, def.PrestigeBonusPercent),
		"success"
	)

	return { Success = true, Message = "Acquired " .. def.Name }
end

function EmpireCollectionService.DespawnVehicle(player: Player): ActionResult
	local existing = _spawnedVehicles[player.UserId]
	if existing then
		existing:Destroy()
		_spawnedVehicles[player.UserId] = nil
		return { Success = true, Message = "Vehicle returned to garage." }
	end
	return { Success = false, Message = "No active vehicle to despawn." }
end

function EmpireCollectionService.SpawnVehicle(player: Player, vehicleId: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "SpawnVehicle") then
		return { Success = false, Message = "Please wait before spawning another vehicle." }
	end
	if not SecurityService.IsValidString(vehicleId, 64) then
		return { Success = false, Message = "Invalid vehicle ID." }
	end

	local def = CollectionCatalog.Get(vehicleId)
	if not def or def.Category ~= "Vehicle" then
		return { Success = false, Message = "Not a valid vehicle." }
	end

	local data = PlayerDataService.GetData(player)
	local slot = PlotService.GetPlayerPlot(player)
	if not data or not slot then
		return { Success = false, Message = "Plot not ready." }
	end

	if not data.Collectibles[vehicleId] then
		return { Success = false, Message = "Purchase " .. def.Name .. " before spawning it." }
	end

	EmpireCollectionService.DespawnVehicle(player)

	local spawnPos = slot.Origin + Vector3.new(0, 1, slot.FacingZSign * 48)
	local model = buildVehicleModel(def, spawnPos, player.Name)
	model.Parent = getVehiclesFolder()
	_spawnedVehicles[player.UserId] = model

	EconomyService.SendToast(player, "Vehicle Ready!", def.Name .. " spawned on Starter Boulevard!", "info")
	return { Success = true, Message = "Spawned " .. def.Name }
end

function EmpireCollectionService.ClearPlayer(player: Player)
	EmpireCollectionService.DespawnVehicle(player)
end

return EmpireCollectionService
