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
local EmployeeService = require(Services.EmployeeService)
local CustomerService = require(Services.CustomerService)
local CityService = require(Services.CityService)
local EmpireCollectionService = require(Services.CollectionService)
local SocialService = require(Services.SocialService)
local EventService = require(Services.EventService)
local QuestService = require(Services.QuestService)
local PrestigeService = require(Services.PrestigeService)
local LeaderboardService = require(Services.LeaderboardService)
local PurchaseService = require(Services.PurchaseService)

-- 1. Initialize networking first so clients can bind immediately
Remotes.InitServer()

-- 2. Initialize world & core services
PlotService.Init()
PlayerDataService.Init()
EconomyService.SetPlotMetaProvider(PlotService.GetPlotMeta)
EventService.Init()
BusinessService.Init()
BuildingService.Init()
CustomerService.Init()
LeaderboardService.Init()
PurchaseService.Init()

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

Remotes.GetFunction(Remotes.Functions.ApplyTemplate).OnServerInvoke = function(player: Player, templateId: any)
	return BuildingService.ApplyTemplate(player, templateId)
end

Remotes.GetFunction(Remotes.Functions.HireEmployee).OnServerInvoke = function(player: Player, roleId: any)
	return EmployeeService.HireEmployee(player, roleId)
end

Remotes.GetFunction(Remotes.Functions.TrainEmployee).OnServerInvoke = function(player: Player, uid: any)
	return EmployeeService.TrainEmployee(player, uid)
end

Remotes.GetFunction(Remotes.Functions.FireEmployee).OnServerInvoke = function(player: Player, uid: any)
	return EmployeeService.FireEmployee(player, uid)
end

Remotes.GetFunction(Remotes.Functions.UnlockDistrict).OnServerInvoke = function(player: Player, districtId: any)
	return CityService.UnlockDistrict(player, districtId)
end

Remotes.GetFunction(Remotes.Functions.BuyCollectible).OnServerInvoke = function(player: Player, itemId: any)
	return EmpireCollectionService.BuyCollectible(player, itemId)
end

Remotes.GetFunction(Remotes.Functions.SpawnVehicle).OnServerInvoke = function(player: Player, vehicleId: any)
	return EmpireCollectionService.SpawnVehicle(player, vehicleId)
end

Remotes.GetFunction(Remotes.Functions.DespawnVehicle).OnServerInvoke = function(player: Player)
	return EmpireCollectionService.DespawnVehicle(player)
end

Remotes.GetFunction(Remotes.Functions.GetServerPlayers).OnServerInvoke = function(player: Player)
	return SocialService.GetServerPlayers(player)
end

Remotes.GetFunction(Remotes.Functions.VisitPlayerPlot).OnServerInvoke = function(player: Player, targetUserId: any)
	return SocialService.VisitPlayerPlot(player, targetUserId)
end

Remotes.GetFunction(Remotes.Functions.LikeShowcase).OnServerInvoke = function(player: Player, targetUserId: any)
	return SocialService.LikeShowcase(player, targetUserId)
end

Remotes.GetFunction(Remotes.Functions.TogglePartner).OnServerInvoke = function(player: Player, targetUserId: any)
	return SocialService.TogglePartner(player, targetUserId)
end

Remotes.GetFunction(Remotes.Functions.ClaimQuest).OnServerInvoke = function(player: Player, questId: any)
	return QuestService.ClaimQuest(player, questId)
end

Remotes.GetFunction(Remotes.Functions.ClaimDailyReward).OnServerInvoke = function(player: Player)
	return QuestService.ClaimDailyReward(player)
end

Remotes.GetFunction(Remotes.Functions.TriggerPrestige).OnServerInvoke = function(player: Player)
	return PrestigeService.TriggerPrestige(player)
end

Remotes.GetFunction(Remotes.Functions.GetGlobalLeaderboard).OnServerInvoke = function(_player: Player)
	return LeaderboardService.GetTopPlayers()
end

Remotes.GetFunction(Remotes.Functions.RequestPurchase).OnServerInvoke = function(player: Player, shopItemId: any)
	return PurchaseService.RequestPurchase(player, shopItemId)
end

Remotes.GetEvent(Remotes.Events.TeleportToPlot).OnServerEvent:Connect(function(player: Player)
	PlotService.TeleportPlayerToPlot(player)
end)

Remotes.GetEvent(Remotes.Events.TeleportToDistrict).OnServerEvent:Connect(function(player: Player, districtId: any)
	CityService.TeleportToDistrict(player, districtId)
end)

Remotes.GetEvent(Remotes.Events.ToggleFavourite).OnServerEvent:Connect(function(player: Player, itemId: any)
	BuildingService.ToggleFavourite(player, itemId)
end)

-- 4. Player join / leave lifecycle
local function onPlayerAdded(player: Player)
	PlayerDataService.LoadPlayer(player)
	PurchaseService.VerifyGamePasses(player)
	local slot = PlotService.AssignPlot(player)
	EconomyService.SetupLeaderstats(player)

	if slot then
		BusinessService.RestorePlayerBusinesses(player)
		BuildingService.RestorePlayerStructures(player)
		EmployeeService.RestorePlayerEmployees(player)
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
		"Found businesses, hire staff, expand across 7 districts, and build your luxury empire!",
		"info"
	)
end

local function onPlayerRemoving(player: Player)
	EmpireCollectionService.ClearPlayer(player)
	SocialService.ClearPlayer(player)
	CustomerService.ClearPlayer(player)
	BuildingService.ClearPlayer(player)
	PlotService.ReleasePlot(player)
	PlayerDataService.UnloadPlayer(player)
	SecurityService.ClearPlayer(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)

for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end
