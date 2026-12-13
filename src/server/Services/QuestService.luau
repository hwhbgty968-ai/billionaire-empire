--!strict
--[[
	QuestService.luau
	Server-authoritative Quest/Achievement evaluation & claiming, plus
	optional non-punishing Daily Rewards (never resets or penalizes missed days).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local QuestCatalog = require(ReplicatedStorage.Shared.Config.QuestCatalog)
local CollectionCatalog = require(ReplicatedStorage.Shared.Config.CollectionCatalog)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)
local SecurityService = require(script.Parent.SecurityService)

type PlayerData = DataTypes.PlayerData
type ActionResult = DataTypes.ActionResult

local QuestService = {}

function QuestService.GetMetricValue(data: PlayerData, metric: string): number
	if metric == "BusinessCount" then
		local count = 0
		for _ in pairs(data.Businesses) do
			count += 1
		end
		return count
	elseif metric == "EmployeeCount" then
		return #data.Employees
	elseif metric == "StructureCount" then
		return #data.Structures
	elseif metric == "CustomersServed" then
		return data.CustomersServed
	elseif metric == "DistrictCount" then
		local count = 0
		for _ in pairs(data.UnlockedDistricts) do
			count += 1
		end
		return count
	elseif metric == "VehicleCount" then
		local count = 0
		for itemId, owned in pairs(data.Collectibles) do
			if owned then
				local cDef = CollectionCatalog.Get(itemId)
				if cDef and cDef.Category == "Vehicle" then
					count += 1
				end
			end
		end
		return count
	elseif metric == "NetWorth" then
		return EconomyService.ComputeMetrics(data).NetWorth
	end
	return 0
end

function QuestService.ClaimQuest(player: Player, questId: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "ClaimQuest") then
		return { Success = false, Message = "Too many requests." }
	end
	if not SecurityService.IsValidString(questId, 64) then
		return { Success = false, Message = "Invalid quest ID." }
	end

	local def = QuestCatalog.Get(questId)
	if not def then
		return { Success = false, Message = "Quest not found." }
	end

	local data = PlayerDataService.GetData(player)
	if not data then
		return { Success = false, Message = "Profile not loaded." }
	end

	if data.ClaimedQuests[questId] then
		return { Success = false, Message = "Reward already claimed." }
	end

	local currentVal = QuestService.GetMetricValue(data, def.Metric)
	if currentVal < def.Target then
		return { Success = false, Message = "Quest objective not yet complete." }
	end

	data.ClaimedQuests[questId] = true
	EconomyService.AddCash(player, def.RewardCash, true)
	PlayerDataService.MarkDirty(player)
	EconomyService.BroadcastState(player)
	EconomyService.SendToast(
		player,
		"Quest Completed!",
		string.format("%s — Earned $%d!", def.Title, def.RewardCash),
		"success"
	)

	return { Success = true, Message = "Claimed " .. def.Title }
end

function QuestService.ClaimDailyReward(player: Player): ActionResult
	if not SecurityService.CheckRateLimit(player, "ClaimDailyReward") then
		return { Success = false, Message = "Please wait." }
	end

	local data = PlayerDataService.GetData(player)
	if not data then
		return { Success = false, Message = "Profile not loaded." }
	end

	local now = os.time()
	if (now - data.LastDailyClaimAt) < QuestCatalog.DailyRewardCooldownSeconds then
		return { Success = false, Message = "Daily reward already claimed. Come back later — no streaks are ever lost!" }
	end

	data.LastDailyClaimAt = now
	data.DailyClaimCount += 1
	-- Generous non-punishing scaling based on total claims & prestige
	local bonus = QuestCatalog.DailyRewardBaseCash * (1 + data.PrestigeLevel) + math.min(5000, data.DailyClaimCount * 100)
	EconomyService.AddCash(player, bonus, true)
	PlayerDataService.MarkDirty(player)
	EconomyService.BroadcastState(player)
	EconomyService.SendToast(
		player,
		"Daily Reward Claimed!",
		string.format("Received $%d welcome-back bonus!", bonus),
		"success"
	)

	return { Success = true, Message = string.format("Claimed $%d!", bonus) }
end

return QuestService
