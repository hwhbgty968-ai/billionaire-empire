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
local HousingService = require(Services.HousingService)
local CareerService = require(Services.CareerService)
local NewsService = require(Services.NewsService)
local StockExchangeService = require(Services.StockExchangeService)
local BusinessOpsService = require(Services.BusinessOpsService)
local RelationshipService = require(Services.RelationshipService)
local InventoryService = require(Services.InventoryService)
local ProfileService = require(Services.ProfileService)
local WorldManagementService = require(Services.WorldManagementService)
local AmbientCityService = require(Services.AmbientCityService)

-- 1. Initialize networking first so clients can bind immediately
Remotes.InitServer()

-- 2. Initialize world & core services
NewsService.Init()
PlotService.Init()
AmbientCityService.Init()
PlayerDataService.Init()
EconomyService.SetPlotMetaProvider(PlotService.GetPlotMeta)
EventService.Init()
StockExchangeService.Init()
BusinessOpsService.Init()
BusinessService.Init()
BuildingService.Init()
CustomerService.Init()
LeaderboardService.Init()
PurchaseService.Init()
HousingService.Init()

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

Remotes.GetFunction(Remotes.Functions.PromoteEmployee).OnServerInvoke = function(player: Player, uid: any)
	return EmployeeService.PromoteEmployee(player, uid)
end

Remotes.GetFunction(Remotes.Functions.SetEmployeeShift).OnServerInvoke = function(player: Player, uid: any, shiftId: any)
	return EmployeeService.SetEmployeeShift(player, uid, shiftId)
end

Remotes.GetFunction(Remotes.Functions.SetBusinessShiftMode).OnServerInvoke = function(player: Player, businessId: any, shiftModeId: any)
	return BusinessOpsService.SetShiftMode(player, businessId, shiftModeId)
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

-- AVERON Prompt 2: Banking, Housing, Careers & Side Hustles
Remotes.GetFunction(Remotes.Functions.DepositToBank).OnServerInvoke = function(player: Player, amount: any)
	return EconomyService.DepositToBank(player, amount)
end

Remotes.GetFunction(Remotes.Functions.WithdrawFromBank).OnServerInvoke = function(player: Player, amount: any)
	return EconomyService.WithdrawFromBank(player, amount)
end

Remotes.GetFunction(Remotes.Functions.TransferBankFunds).OnServerInvoke = function(player: Player, targetUserId: any, amount: any)
	return EconomyService.TransferBankFunds(player, targetUserId, amount)
end

Remotes.GetFunction(Remotes.Functions.PayRent).OnServerInvoke = function(player: Player)
	return HousingService.PayRent(player)
end

Remotes.GetFunction(Remotes.Functions.RentHousing).OnServerInvoke = function(player: Player, housingId: any)
	return HousingService.RentHousing(player, housingId)
end

Remotes.GetFunction(Remotes.Functions.BuyHousing).OnServerInvoke = function(player: Player, housingId: any)
	return HousingService.BuyHousing(player, housingId)
end

Remotes.GetFunction(Remotes.Functions.ClaimHardshipGrant).OnServerInvoke = function(player: Player)
	return HousingService.ClaimHardshipGrant(player)
end

Remotes.GetFunction(Remotes.Functions.ApplyCareer).OnServerInvoke = function(player: Player, careerId: any)
	return CareerService.ApplyCareer(player, careerId)
end

Remotes.GetFunction(Remotes.Functions.WorkCareerShift).OnServerInvoke = function(player: Player)
	return CareerService.WorkCareerShift(player)
end

Remotes.GetFunction(Remotes.Functions.CompleteSideHustle).OnServerInvoke = function(player: Player, hustleId: any)
	return CareerService.CompleteSideHustle(player, hustleId)
end

-- AVERON Prompt 3: Stock Exchange (ASX), Business Ops, Relationships & Family, News
Remotes.GetFunction(Remotes.Functions.GetMarketOverview).OnServerInvoke = function(player: Player)
	return StockExchangeService.GetMarketOverview(player)
end

Remotes.GetFunction(Remotes.Functions.BuyStock).OnServerInvoke = function(player: Player, ticker: any, shares: any)
	return StockExchangeService.BuyStock(player, ticker, shares)
end

Remotes.GetFunction(Remotes.Functions.SellStock).OnServerInvoke = function(player: Player, ticker: any, shares: any)
	return StockExchangeService.SellStock(player, ticker, shares)
end

Remotes.GetFunction(Remotes.Functions.PlaceLimitOrder).OnServerInvoke = function(player: Player, ticker: any, side: any, shares: any, targetPrice: any)
	return StockExchangeService.PlaceLimitOrder(player, ticker, side, shares, targetPrice)
end

Remotes.GetFunction(Remotes.Functions.CancelLimitOrder).OnServerInvoke = function(player: Player, orderId: any)
	return StockExchangeService.CancelLimitOrder(player, orderId)
end

Remotes.GetFunction(Remotes.Functions.ToggleWatchlist).OnServerInvoke = function(player: Player, ticker: any)
	return StockExchangeService.ToggleWatchlist(player, ticker)
end

Remotes.GetFunction(Remotes.Functions.GetBusinessOpsOverview).OnServerInvoke = function(player: Player)
	return BusinessOpsService.GetOverview(player)
end

Remotes.GetFunction(Remotes.Functions.SetBusinessPricing).OnServerInvoke = function(player: Player, businessId: any, tierId: any)
	return BusinessOpsService.SetPricingTier(player, businessId, tierId)
end

Remotes.GetFunction(Remotes.Functions.RestockBusiness).OnServerInvoke = function(player: Player, businessId: any)
	return BusinessOpsService.RestockBusiness(player, businessId)
end

Remotes.GetFunction(Remotes.Functions.ToggleAutoRestock).OnServerInvoke = function(player: Player, businessId: any)
	return BusinessOpsService.ToggleAutoRestock(player, businessId)
end

Remotes.GetFunction(Remotes.Functions.OpenBusinessBranch).OnServerInvoke = function(player: Player, businessId: any)
	return BusinessOpsService.OpenBranch(player, businessId)
end

Remotes.GetFunction(Remotes.Functions.RunStaffAction).OnServerInvoke = function(player: Player, businessId: any, actionId: any)
	return BusinessOpsService.RunStaffAction(player, businessId, actionId)
end

Remotes.GetFunction(Remotes.Functions.ResolveBusinessChallenge).OnServerInvoke = function(player: Player, choiceId: any)
	return BusinessOpsService.ResolveChallenge(player, choiceId)
end

Remotes.GetFunction(Remotes.Functions.GetRelationshipsOverview).OnServerInvoke = function(player: Player)
	return RelationshipService.GetOverview(player)
end

Remotes.GetFunction(Remotes.Functions.TalkToNpc).OnServerInvoke = function(player: Player, npcId: any, optionId: any)
	return RelationshipService.TalkToNpc(player, npcId, optionId)
end

Remotes.GetFunction(Remotes.Functions.DoSocialActivity).OnServerInvoke = function(player: Player, npcId: any, activityId: any)
	return RelationshipService.DoSocialActivity(player, npcId, activityId)
end

Remotes.GetFunction(Remotes.Functions.RelationshipAction).OnServerInvoke = function(player: Player, npcId: any, actionId: any)
	return RelationshipService.RelationshipAction(player, npcId, actionId)
end

Remotes.GetFunction(Remotes.Functions.FamilyAction).OnServerInvoke = function(player: Player, actionId: any, arg: any)
	return RelationshipService.FamilyAction(player, actionId, arg)
end

Remotes.GetFunction(Remotes.Functions.GetNewsFeed).OnServerInvoke = function(_player: Player)
	return NewsService.GetFeed()
end

-- AVERON Core Foundations (Schema v9): Inventory, Delivery, Profile/Settings, FinancialHistory & Home Visitors
Remotes.GetFunction(Remotes.Functions.GetInventoryOverview).OnServerInvoke = function(player: Player)
	return InventoryService.GetOverview(player)
end

Remotes.GetFunction(Remotes.Functions.BuyInventoryItem).OnServerInvoke = function(player: Player, itemId: any, qty: any, txId: any)
	return InventoryService.BuyItem(player, itemId, qty, txId)
end

Remotes.GetFunction(Remotes.Functions.UseInventoryItem).OnServerInvoke = function(player: Player, itemId: any)
	return InventoryService.UseItem(player, itemId)
end

Remotes.GetFunction(Remotes.Functions.StoreItemAtHome).OnServerInvoke = function(player: Player, itemId: any, qty: any)
	return InventoryService.StoreItemAtHome(player, itemId, qty)
end

Remotes.GetFunction(Remotes.Functions.TakeItemFromHome).OnServerInvoke = function(player: Player, itemId: any, qty: any)
	return InventoryService.TakeItemFromHome(player, itemId, qty)
end

Remotes.GetFunction(Remotes.Functions.PlaceHomeFurniture).OnServerInvoke = function(player: Player, itemId: any, slot: any)
	return InventoryService.PlaceHomeFurniture(player, itemId, slot)
end

Remotes.GetFunction(Remotes.Functions.GetProfileOverview).OnServerInvoke = function(player: Player)
	return ProfileService.GetOverview(player)
end

Remotes.GetFunction(Remotes.Functions.UpdatePlayerSettings).OnServerInvoke = function(player: Player, patch: any)
	return ProfileService.UpdateSettings(player, patch)
end

Remotes.GetFunction(Remotes.Functions.GetFinancialHistory).OnServerInvoke = function(player: Player)
	return EconomyService.GetFinancialHistory(player)
end

Remotes.GetFunction(Remotes.Functions.InviteHomeVisitor).OnServerInvoke = function(player: Player, targetUserId: any)
	return ProfileService.InviteHomeVisitor(player, targetUserId)
end

Remotes.GetFunction(Remotes.Functions.GetWorldsOverview).OnServerInvoke = function(player: Player)
	return WorldManagementService.GetOverview(player)
end

Remotes.GetFunction(Remotes.Functions.UpdateWorldSettings).OnServerInvoke = function(player: Player, worldId: any, patch: any)
	return WorldManagementService.UpdateWorldSettings(player, worldId, patch)
end

Remotes.GetEvent(Remotes.Events.TeleportToPlot).OnServerEvent:Connect(function(player: Player)
	if PlotService.TeleportPlayerToPlot(player) then
		ProfileService.SetLocation(player, "Business Plot (Starter Blvd)")
	end
end)

Remotes.GetEvent(Remotes.Events.TeleportToDistrict).OnServerEvent:Connect(function(player: Player, districtId: any)
	CityService.TeleportToDistrict(player, districtId)
	if type(districtId) == "string" then
		ProfileService.SetLocation(player, districtId)
	end
end)

Remotes.GetEvent(Remotes.Events.TeleportToHome).OnServerEvent:Connect(function(player: Player)
	if HousingService.TeleportToHome(player) then
		ProfileService.SetLocation(player, "Personal Residence")
	end
end)

Remotes.GetEvent(Remotes.Events.ToggleFavourite).OnServerEvent:Connect(function(player: Player, itemId: any)
	BuildingService.ToggleFavourite(player, itemId)
end)

-- 4. Player join / leave lifecycle
local function onPlayerAdded(player: Player)
	local data = PlayerDataService.LoadPlayer(player)
	PurchaseService.VerifyGamePasses(player)
	local slot = PlotService.AssignPlot(player)
	EconomyService.SetupLeaderstats(player)

	if slot then
		BusinessService.RestorePlayerBusinesses(player)
		BuildingService.RestorePlayerStructures(player)
		EmployeeService.RestorePlayerEmployees(player)
	end

	-- New AVERON players with no businesses yet start at their Starter Apartment; returning business owners spawn on their plot
	local hasBusiness = next(data.Businesses) ~= nil
	local function placeOnSpawn(character: Model?)
		if not character then
			return
		end
		character:WaitForChild("HumanoidRootPart", 5)
		task.wait(0.35)
		if not player.Parent or player.Character ~= character then
			return
		end
		if hasBusiness then
			PlotService.TeleportPlayerToPlot(player, true)
			ProfileService.SetLocation(player, "Business Plot (Starter Blvd)")
		else
			HousingService.TeleportToHome(player, true)
			ProfileService.SetLocation(player, "Oakview Starter Apartments")
		end
	end

	player.CharacterAdded:Connect(function(character: Model)
		task.spawn(placeOnSpawn, character)
	end)

	if player.Character then
		task.spawn(placeOnSpawn, player.Character)
	end

	EconomyService.BroadcastState(player)
	EconomyService.SendToast(
		player,
		"Welcome to AVERON",
		"Press TAB or click Phone to open your AVERON Smartphone — Banking, Shopping, Delivery, Housing, Careers, ASX Stocks & Family!",
		"info"
	)
end

local function onPlayerRemoving(player: Player)
	InventoryService.ClearPlayer(player)
	BusinessOpsService.ClearPlayer(player)
	CareerService.ClearPlayer(player)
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
