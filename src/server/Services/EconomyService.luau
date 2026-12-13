--!strict
--[[
	EconomyService.luau
	Server-authoritative economy ledger: cash, lifetime earnings, revenue,
	expenses, net profit, business & asset valuations, net worth, ranks,
	empire upgrades, and snapshot replication.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local BusinessCatalog = require(ReplicatedStorage.Shared.Config.BusinessCatalog)
local UpgradeCatalog = require(ReplicatedStorage.Shared.Config.UpgradeCatalog)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)
local Remotes = require(ReplicatedStorage.Shared.Network.Remotes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local SecurityService = require(script.Parent.SecurityService)

type PlayerData = DataTypes.PlayerData
type EconomySnapshot = DataTypes.EconomySnapshot
type ActionResult = DataTypes.ActionResult

local EconomyService = {}

-- Optional callback injected by PlotService so snapshots include plot metadata
local _getPlotMeta: ((Player) -> (number?, { number }?))? = nil

function EconomyService.SetPlotMetaProvider(fn: (Player) -> (number?, { number }?))
	_getPlotMeta = fn
end

function EconomyService.ComputeMetrics(data: PlayerData): {
	RevenuePerSec: number,
	ExpensePerSec: number,
	ProfitPerSec: number,
	BusinessValuation: number,
	AssetValuation: number,
	NetWorth: number,
	RankId: string,
	RankName: string,
	NextRankName: string?,
	NextRankMinNetWorth: number?,
}
	local upgradeMult = UpgradeCatalog.GetTotalMultiplier(data.Upgrades)
	local upgradeValBonus = UpgradeCatalog.GetTotalValuationBonus(data.Upgrades)

	local revenuePerSec = 0
	local expensePerSec = 0
	local businessValuation = 0

	for businessId, bSave in pairs(data.Businesses) do
		local def = BusinessCatalog.Get(businessId)
		if def then
			revenuePerSec += BusinessCatalog.GetRevenuePerSec(def, bSave.Level, upgradeMult)
			expensePerSec += BusinessCatalog.GetExpensePerSec(def, bSave.Level)
			businessValuation += BusinessCatalog.GetValuation(def, bSave.Level)
		end
	end

	local assetValuation = upgradeValBonus
	for _, s in ipairs(data.Structures) do
		assetValuation += s.CostPaid
	end

	local profitPerSec = math.max(0, revenuePerSec - expensePerSec)
	local netWorth = math.floor(data.Cash + businessValuation + assetValuation + 0.5)
	local currentRank, nextRank = GameConfig.GetRankForNetWorth(netWorth)

	return {
		RevenuePerSec = math.floor(revenuePerSec * 10 + 0.5) / 10,
		ExpensePerSec = math.floor(expensePerSec * 10 + 0.5) / 10,
		ProfitPerSec = math.floor(profitPerSec * 10 + 0.5) / 10,
		BusinessValuation = businessValuation,
		AssetValuation = assetValuation,
		NetWorth = netWorth,
		RankId = currentRank.Id,
		RankName = currentRank.Name,
		NextRankName = if nextRank then nextRank.Name else nil,
		NextRankMinNetWorth = if nextRank then nextRank.MinNetWorth else nil,
	}
end

function EconomyService.CanAfford(player: Player, cost: number): boolean
	if not SecurityService.IsFiniteNumber(cost) or cost < 0 then
		return false
	end
	local data = PlayerDataService.GetData(player)
	if not data then
		return false
	end
	return data.Cash >= cost
end

function EconomyService.AddCash(player: Player, amount: number, countAsEarnings: boolean?): boolean
	if not SecurityService.IsFiniteNumber(amount) or amount <= 0 then
		return false
	end
	local data = PlayerDataService.GetData(player)
	if not data then
		return false
	end
	data.Cash = math.min(GameConfig.Economy.MaxCashCap, data.Cash + amount)
	if countAsEarnings ~= false then
		data.LifetimeEarnings = math.min(GameConfig.Economy.MaxCashCap, data.LifetimeEarnings + amount)
	end
	PlayerDataService.MarkDirty(player)
	EconomyService.SyncLeaderstats(player)
	return true
end

function EconomyService.SpendCash(player: Player, amount: number): boolean
	if not SecurityService.IsFiniteNumber(amount) or amount < 0 then
		return false
	end
	local data = PlayerDataService.GetData(player)
	if not data or data.Cash < amount then
		return false
	end
	data.Cash = math.max(0, data.Cash - amount)
	PlayerDataService.MarkDirty(player)
	EconomyService.SyncLeaderstats(player)
	return true
end

function EconomyService.SetupLeaderstats(player: Player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player

	local cashVal = Instance.new("NumberValue")
	cashVal.Name = "Cash"
	cashVal.Value = 0
	cashVal.Parent = leaderstats

	local netWorthVal = Instance.new("NumberValue")
	netWorthVal.Name = "Net Worth"
	netWorthVal.Value = 0
	netWorthVal.Parent = leaderstats

	local rankVal = Instance.new("StringValue")
	rankVal.Name = "Rank"
	rankVal.Value = "Entrepreneur"
	rankVal.Parent = leaderstats

	EconomyService.SyncLeaderstats(player)
end

function EconomyService.SyncLeaderstats(player: Player)
	local data = PlayerDataService.GetData(player)
	local leaderstats = player:FindFirstChild("leaderstats")
	if not data or not leaderstats then
		return
	end
	local metrics = EconomyService.ComputeMetrics(data)
	local cashVal = leaderstats:FindFirstChild("Cash")
	if cashVal and cashVal:IsA("NumberValue") then
		cashVal.Value = math.floor(data.Cash)
	end
	local nwVal = leaderstats:FindFirstChild("Net Worth")
	if nwVal and nwVal:IsA("NumberValue") then
		nwVal.Value = metrics.NetWorth
	end
	local rankVal = leaderstats:FindFirstChild("Rank")
	if rankVal and rankVal:IsA("StringValue") then
		rankVal.Value = metrics.RankName
	end
end

function EconomyService.GetSnapshot(player: Player): EconomySnapshot?
	local data = PlayerDataService.GetData(player)
	if not data then
		return nil
	end
	local metrics = EconomyService.ComputeMetrics(data)
	local plotIndex: number? = nil
	local plotOrigin: { number }? = nil
	if _getPlotMeta then
		plotIndex, plotOrigin = _getPlotMeta(player)
	end

	return {
		Cash = math.floor(data.Cash * 100 + 0.5) / 100,
		LifetimeEarnings = math.floor(data.LifetimeEarnings * 100 + 0.5) / 100,
		NetWorth = metrics.NetWorth,
		RevenuePerSec = metrics.RevenuePerSec,
		ExpensePerSec = metrics.ExpensePerSec,
		ProfitPerSec = metrics.ProfitPerSec,
		BusinessValuation = metrics.BusinessValuation,
		AssetValuation = metrics.AssetValuation,
		RankId = metrics.RankId,
		RankName = metrics.RankName,
		NextRankName = metrics.NextRankName,
		NextRankMinNetWorth = metrics.NextRankMinNetWorth,
		Businesses = data.Businesses,
		Upgrades = data.Upgrades,
		FavouriteBuildItems = data.FavouriteBuildItems,
		StructureCount = #data.Structures,
		PlaytimeSeconds = PlayerDataService.GetCurrentPlaytime(player),
		PlotIndex = plotIndex,
		PlotOrigin = plotOrigin,
	}
end

function EconomyService.BroadcastState(player: Player)
	local snapshot = EconomyService.GetSnapshot(player)
	if not snapshot then
		return
	end
	local ev = Remotes.GetEvent(Remotes.Events.StateUpdated)
	ev:FireClient(player, snapshot)
end

function EconomyService.SendToast(player: Player, title: string, message: string, kind: string?)
	local ev = Remotes.GetEvent(Remotes.Events.ToastNotification)
	ev:FireClient(player, {
		Title = title,
		Message = message,
		Kind = kind or "info",
	})
end

function EconomyService.BuyEmpireUpgrade(player: Player, upgradeId: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "BuyEmpireUpgrade") then
		return { Success = false, Message = "Too many requests. Please wait a moment." }
	end
	if not SecurityService.IsValidString(upgradeId, 64) then
		return { Success = false, Message = "Invalid upgrade ID." }
	end

	local def = UpgradeCatalog.Get(upgradeId)
	if not def then
		return { Success = false, Message = "Upgrade not found." }
	end

	local data = PlayerDataService.GetData(player)
	if not data then
		return { Success = false, Message = "Player data not loaded." }
	end
	if data.Upgrades[upgradeId] then
		return { Success = false, Message = "You already own this upgrade." }
	end
	if not EconomyService.SpendCash(player, def.Cost) then
		return { Success = false, Message = "Not enough cash." }
	end

	data.Upgrades[upgradeId] = true
	PlayerDataService.MarkDirty(player)
	EconomyService.SyncLeaderstats(player)
	EconomyService.BroadcastState(player)
	EconomyService.SendToast(player, "Upgrade Unlocked!", def.Name .. " is now active.", "success")

	return { Success = true, Message = "Purchased " .. def.Name }
end

return EconomyService
