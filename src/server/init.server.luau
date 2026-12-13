--!strict
--[[
	init.server.luau
	Server bootstrap & lifecycle orchestrator for BILLIONAIRE EMPIRE.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Network.Remotes)

local Services = script.Services
local SecurityService = require(Services.SecurityService)
local PlayerDataService = require(Services.PlayerDataService)
local EconomyService = require(Services.EconomyService)
local PlotService = require(Services.PlotService)
local BusinessService = require(Services.BusinessService)
local BuildingService = require(Services.BuildingService)

-- 1. Initialize networking first so clients can bind immediately
Remotes.InitServer()

-- 2. Initialize world & core services
PlotService.Init()
PlayerDataService.Init()
EconomyService.SetPlotMetaProvider(PlotService.GetPlotMeta)
BusinessService.Init()
BuildingService.Init()

-- 3. Bind RemoteFunctions & RemoteEvents (all server-validated)
Remotes.GetFunction(Remotes.Functions.GetInitialState).OnServerInvoke = function(player: Player)
	return EconomyService.GetSnapshot(player)
end

Remotes.GetFunction(Remotes.Functions.FoundBusiness).OnServerInvoke = function(player: Player, businessId: any)
	return BusinessService.FoundBusiness(player, businessId)
end

Remotes.GetFunction(Remotes.Functions.UpgradeBusiness).OnServerInvoke = function(player: Player, businessId: any)
	return BusinessService.UpgradeBusiness(player, businessId)
end

Remotes.GetFunction(Remotes.Functions.BuyEmpireUpgrade).OnServerInvoke = function(player: Player, upgradeId: any)
	local result = EconomyService.BuyEmpireUpgrade(player, upgradeId)
	if result.Success then
		BusinessService.RefreshAllVisuals(player)
	end
	return result
end

Remotes.GetFunction(Remotes.Functions.PlaceStructure).OnServerInvoke = function(
	player: Player,
	itemId: any,
	localX: any,
	localY: any,
	localZ: any,
	rotY: any
)
	return BuildingService.PlaceStructure(player, itemId, localX, localY, localZ, rotY)
end

Remotes.GetFunction(Remotes.Functions.MoveStructure).OnServerInvoke = function(
	player: Player,
	uid: any,
	localX: any,
	localY: any,
	localZ: any,
	rotY: any
)
	return BuildingService.MoveStructure(player, uid, localX, localY, localZ, rotY)
end

Remotes.GetFunction(Remotes.Functions.DeleteStructure).OnServerInvoke = function(player: Player, uid: any)
	return BuildingService.DeleteStructure(player, uid)
end

Remotes.GetFunction(Remotes.Functions.UndoBuild).OnServerInvoke = function(player: Player)
	return BuildingService.Undo(player)
end

Remotes.GetFunction(Remotes.Functions.RedoBuild).OnServerInvoke = function(player: Player)
	return BuildingService.Redo(player)
end

Remotes.GetEvent(Remotes.Events.TeleportToPlot).OnServerEvent:Connect(function(player: Player)
	PlotService.TeleportPlayerToPlot(player)
end)

Remotes.GetEvent(Remotes.Events.ToggleFavourite).OnServerEvent:Connect(function(player: Player, itemId: any)
	BuildingService.ToggleFavourite(player, itemId)
end)

-- 4. Player join / leave lifecycle
local function onPlayerAdded(player: Player)
	PlayerDataService.LoadPlayer(player)
	local slot = PlotService.AssignPlot(player)
	EconomyService.SetupLeaderstats(player)

	if slot then
		BusinessService.RestorePlayerBusinesses(player)
		BuildingService.RestorePlayerStructures(player)
	end

	player.CharacterAdded:Connect(function()
		task.wait(0.25)
		PlotService.TeleportPlayerToPlot(player)
	end)

	if player.Character then
		task.defer(function()
			PlotService.TeleportPlayerToPlot(player)
		end)
	end

	EconomyService.BroadcastState(player)
	EconomyService.SendToast(
		player,
		"Welcome to BILLIONAIRE EMPIRE!",
		"Open Businesses to found your Corner Coffee Kiosk, or Build to design your plot.",
		"info"
	)
end

local function onPlayerRemoving(player: Player)
	BuildingService.ClearPlayer(player)
	PlotService.ReleasePlot(player)
	PlayerDataService.UnloadPlayer(player)
	SecurityService.ClearPlayer(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)

-- Handle players who joined before script finished binding (Studio fast-start)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end
