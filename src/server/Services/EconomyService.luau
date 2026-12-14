--!strict
--[[
	EconomyService.luau
	Server-authoritative economy ledger: cash, lifetime earnings, revenue,
	expenses, staff payroll, net profit, customer satisfaction (0-100%),
	business & asset valuations, net worth, ranks, empire upgrades, and snapshots.
]]

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local BusinessCatalog = require(ReplicatedStorage.Shared.Config.BusinessCatalog)
local UpgradeCatalog = require(ReplicatedStorage.Shared.Config.UpgradeCatalog)
local EmployeeCatalog = require(ReplicatedStorage.Shared.Config.EmployeeCatalog)
local DistrictCatalog = require(ReplicatedStorage.Shared.Config.DistrictCatalog)
local CollectionCatalog = require(ReplicatedStorage.Shared.Config.CollectionCatalog)
local QuestCatalog = require(ReplicatedStorage.Shared.Config.QuestCatalog)
local HousingCatalog = require(ReplicatedStorage.Shared.Config.HousingCatalog)
local NpcCatalog = require(ReplicatedStorage.Shared.Config.NpcCatalog)
local StaffingEngine = require(ReplicatedStorage.Shared.Config.StaffingEngine)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)
local Remotes = require(ReplicatedStorage.Shared.Network.Remotes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local SecurityService = require(script.Parent.SecurityService)

type PlayerData = DataTypes.PlayerData
type EconomySnapshot = DataTypes.EconomySnapshot
type ActionResult = DataTypes.ActionResult

local EconomyService = {}

local _getPlotMeta: ((Player) -> (number?, { number }?))? = nil
local _getWorldModifiers: (() -> (string?, number, number))? = nil
local _getPortfolioValuation: ((PlayerData) -> number)? = nil
local _getBusinessOpsModifiers: ((PlayerData, string) -> (number, number, number))? = nil -- revMult, expMult, valMult
local _getDistrictCompetition: ((string) -> number)? = nil
local _getActiveChallenge: ((Player) -> (string?, string?, string?))? = nil -- challengeId, title, businessId

function EconomyService.SetPlotMetaProvider(fn: (Player) -> (number?, { number }?))
	_getPlotMeta = fn
end

function EconomyService.SetWorldModifierProvider(fn: () -> (string?, number, number))
	_getWorldModifiers = fn
end

function EconomyService.SetPortfolioValuationProvider(fn: (PlayerData) -> number)
	_getPortfolioValuation = fn
end

function EconomyService.SetBusinessOpsProvider(fn: (PlayerData, string) -> (number, number, number))
	_getBusinessOpsModifiers = fn
end

function EconomyService.SetDistrictCompetitionProvider(fn: (string) -> number)
	_getDistrictCompetition = fn
end

function EconomyService.SetActiveChallengeProvider(fn: (Player) -> (string?, string?, string?))
	_getActiveChallenge = fn
end

function EconomyService.ComputeMetrics(data: PlayerData): {
	RevenuePerSec: number,
	ExpensePerSec: number,
	PayrollPerSec: number,
	OperatingNetExclWagesPerSec: number,
	ProfitPerSec: number,
	BusinessValuation: number,
	AssetValuation: number,
	StockPortfolioValue: number,
	EmployeeProductivityPct: number,
	CustomerSatisfaction: number,
	EffectiveRevenueMultiplier: number,
	NetWorth: number,
	RankId: string,
	RankName: string,
	NextRankName: string?,
	NextRankMinNetWorth: number?,
	BusinessEvals: { [string]: StaffingEngine.BusinessEvalResult },
}
	local upgradeMult = UpgradeCatalog.GetTotalMultiplier(data.Upgrades)
	local upgradeValBonus = UpgradeCatalog.GetTotalValuationBonus(data.Upgrades)
	local districtMult = DistrictCatalog.GetTotalRevenueMultiplier(data.UnlockedDistricts)
	local collectionMult = CollectionCatalog.GetTotalRevenueMultiplier(data.Collectibles)
	local collectionVal = CollectionCatalog.GetTotalValuation(data.Collectibles)
	local prestigeBonus = ((data.PrestigeLevel or 0) * QuestCatalog.PrestigeBonusPerLevelPct) / 100
	local vipBonus = if data.OwnedPasses and data.OwnedPasses.vip_executive_pass then 0.10 else 0
	local boostBonus = if (data.BoostExpiresAt or 0) > os.time() then 0.40 else 0

	local eventMult = 1.0
	local marketIdx = 1.0
	if _getWorldModifiers then
		local _, em, mi = _getWorldModifiers()
		eventMult = em
		marketIdx = mi
	end

	-- Soft-capped additive global multiplier (bonus^0.8, hard cap 2.50x)
	local cappedGlobalMult = StaffingEngine.ComputeCappedMultiplier({
		UpgradeBonus = upgradeMult - 1.0,
		DistrictBonus = districtMult - 1.0,
		CollectionBonus = collectionMult - 1.0,
		PrestigeBonus = prestigeBonus,
		VipBonus = vipBonus,
		BoostBonus = boostBonus,
		EventBonus = eventMult - 1.0,
	})

	-- Partition payroll per assigned business + unassigned payroll (unassigned staff STILL cost wages!)
	local employeeSat = 0
	local payrollPerSec = 0
	local wagesByBiz: { [string]: number } = {}
	local unassignedPayrollPerSec = 0

	for _, emp in ipairs(data.Employees) do
		local rDef = EmployeeCatalog.Get(emp.RoleId)
		if rDef then
			local sal = EmployeeCatalog.GetEffectiveSalary(rDef, emp.SkillLevel)
			payrollPerSec += sal
			if emp.BusinessId and data.Businesses[emp.BusinessId] then
				wagesByBiz[emp.BusinessId] = (wagesByBiz[emp.BusinessId] or 0) + sal
				employeeSat += EmployeeCatalog.GetEffectiveSatisfaction(rDef, emp.SkillLevel)
			else
				unassignedPayrollPerSec += sal
			end
		end
	end

	-- Decor & architecture bonus to satisfaction (up to +20 pts for designing your plot)
	local decorSat = math.min(20, #data.Structures * 2)
	local totalBizLevels = 0
	for _, bSave in pairs(data.Businesses) do
		totalBizLevels += bSave.Level
	end
	local qualitySat = math.min(12, totalBizLevels * 1.5)
	local customerSatisfaction = math.clamp(math.floor(45 + math.min(28, employeeSat) + decorSat + qualitySat + 0.5), 0, 100)

	local revenuePerSec = 0
	local totalExpensePerSec = 0
	local businessValuation = 0
	local businessEvals: { [string]: StaffingEngine.BusinessEvalResult } = {}
	local totalCapacityRatio = 0
	local bizCount = 0

	local clockTime = Lighting.ClockTime
	for businessId, bSave in pairs(data.Businesses) do
		local def = BusinessCatalog.Get(businessId)
		if def then
			bizCount += 1
			local ops = if data.BusinessOps then data.BusinessOps[businessId] else nil
			local branches = if ops then (ops.Branches or 0) else 0
			local comp = if _getDistrictCompetition then _getDistrictCompetition(def.DistrictId) else 1.0

			local eval = StaffingEngine.EvaluateBusiness(def, bSave.Level, ops, data.Employees, {
				ClockTime = clockTime,
				DistrictCompetition = comp,
				MarketIndex = marketIdx,
				CappedGlobalMult = cappedGlobalMult,
				PlayerSatisfaction = customerSatisfaction,
				AssignedWagesPerSec = wagesByBiz[businessId] or 0,
			})
			businessEvals[businessId] = eval

			revenuePerSec += eval.GrossRevenuePerSec
			totalExpensePerSec += eval.TotalExpensesPerSec
			local valMult = 1 + (branches * 0.50)
			businessValuation += math.floor(BusinessCatalog.GetValuation(def, bSave.Level) * valMult + 0.5)

			if eval.DemandPerMin > 0 then
				totalCapacityRatio += math.min(1, eval.SalesPerMin / eval.DemandPerMin)
			end
		end
	end

	-- Unassigned employees still drain payroll!
	totalExpensePerSec += unassignedPayrollPerSec

	local avgUtilizationPct = if bizCount > 0 then math.floor((totalCapacityRatio / bizCount) * 1000 + 0.5) / 10 else 0

	local housingVal = 0
	if data.Housing and data.Housing.OwnedHomes then
		for homeId, owned in pairs(data.Housing.OwnedHomes) do
			if owned then
				local hDef = HousingCatalog.Get(homeId)
				if hDef then
					housingVal += hDef.Valuation
				end
			end
		end
	end

	local assetValuation = upgradeValBonus + collectionVal + housingVal
	for _, s in ipairs(data.Structures) do
		assetValuation += s.CostPaid
	end

	local stockPortfolioValue = if _getPortfolioValuation then _getPortfolioValuation(data) else 0

	local profitPerSec = revenuePerSec - totalExpensePerSec
	-- Operating net excluding wages (since wages are settled on the explicit 30s Wage Cycle)
	local operatingNetExclWages = revenuePerSec - (totalExpensePerSec - payrollPerSec)
	local bankBal = data.BankBalance or 0
	local netWorth = math.floor(data.Cash + bankBal + businessValuation + assetValuation + stockPortfolioValue + 0.5)
	local currentRank, nextRank = GameConfig.GetRankForNetWorth(netWorth)

	return {
		RevenuePerSec = math.floor(revenuePerSec * 100 + 0.5) / 100,
		ExpensePerSec = math.floor(totalExpensePerSec * 100 + 0.5) / 100,
		PayrollPerSec = math.floor(payrollPerSec * 100 + 0.5) / 100,
		OperatingNetExclWagesPerSec = math.floor(operatingNetExclWages * 100 + 0.5) / 100,
		ProfitPerSec = math.floor(profitPerSec * 100 + 0.5) / 100,
		BusinessValuation = businessValuation,
		AssetValuation = assetValuation,
		StockPortfolioValue = stockPortfolioValue,
		EmployeeProductivityPct = avgUtilizationPct,
		CustomerSatisfaction = customerSatisfaction,
		EffectiveRevenueMultiplier = cappedGlobalMult,
		NetWorth = netWorth,
		RankId = currentRank.Id,
		RankName = currentRank.Name,
		NextRankName = if nextRank then nextRank.Name else nil,
		NextRankMinNetWorth = if nextRank then nextRank.MinNetWorth else nil,
		BusinessEvals = businessEvals,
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

	local evName: string? = nil
	local evMult = 1.0
	local marketIdx = 1.0
	if _getWorldModifiers then
		evName, evMult, marketIdx = _getWorldModifiers()
	end
	local dailyReady = (os.time() - (data.LastDailyClaimAt or 0)) >= QuestCatalog.DailyRewardCooldownSeconds

	local rentDueIn = 0
	if data.Housing then
		local hDef = HousingCatalog.Get(data.Housing.CurrentHomeId)
		local isOwned = data.Housing.OwnedHomes and data.Housing.OwnedHomes[data.Housing.CurrentHomeId] == true
		if hDef and hDef.RentPerCycle > 0 and not isOwned then
			local elapsed = math.max(0, os.time() - (data.Housing.LastRentPaidAt or os.time()))
			rentDueIn = math.max(0, HousingCatalog.RentCycleSeconds - elapsed)
		end
	end

	local spouseName: string? = nil
	local familyCount = 0
	local householdHappiness = 75
	if data.Household then
		if data.Household.SpouseNpcId then
			local spDef = NpcCatalog.Get(data.Household.SpouseNpcId)
			spouseName = if spDef then spDef.Name else nil
		end
		familyCount = if data.Household.FamilyMembers then #data.Household.FamilyMembers else 0
		householdHappiness = data.Household.Happiness or 75
	end

	local challengeId: string? = nil
	local challengeTitle: string? = nil
	local challengeBizId: string? = nil
	if _getActiveChallenge then
		challengeId, challengeTitle, challengeBizId = _getActiveChallenge(player)
	end

	return {
		Cash = math.floor(data.Cash * 100 + 0.5) / 100,
		BankBalance = math.floor((data.BankBalance or 0) * 100 + 0.5) / 100,
		LifetimeEarnings = math.floor(data.LifetimeEarnings * 100 + 0.5) / 100,
		NetWorth = metrics.NetWorth,
		RevenuePerSec = metrics.RevenuePerSec,
		ExpensePerSec = metrics.ExpensePerSec,
		PayrollPerSec = metrics.PayrollPerSec,
		ProfitPerSec = metrics.ProfitPerSec,
		BusinessValuation = metrics.BusinessValuation,
		AssetValuation = metrics.AssetValuation,
		StockPortfolioValue = metrics.StockPortfolioValue,
		EmployeeProductivityPct = metrics.EmployeeProductivityPct,
		CustomerSatisfaction = metrics.CustomerSatisfaction,
		CustomersServed = data.CustomersServed,
		ShowcaseLikes = data.ShowcaseLikes,
		PrestigeLevel = data.PrestigeLevel or 0,
		DailyRewardReady = dailyReady,
		DailyClaimCount = data.DailyClaimCount or 0,
		ActiveEventName = evName,
		ActiveEventMultiplier = evMult,
		WorldMarketIndex = marketIdx,
		BoostRemainingSeconds = math.max(0, (data.BoostExpiresAt or 0) - os.time()),
		RankId = metrics.RankId,
		RankName = metrics.RankName,
		NextRankName = metrics.NextRankName,
		NextRankMinNetWorth = metrics.NextRankMinNetWorth,
		Businesses = data.Businesses,
		Employees = data.Employees,
		Upgrades = data.Upgrades,
		UnlockedDistricts = data.UnlockedDistricts,
		Collectibles = data.Collectibles,
		ClaimedQuests = data.ClaimedQuests,
		OwnedPasses = data.OwnedPasses,
		FavouriteBuildItems = data.FavouriteBuildItems,
		Housing = data.Housing,
		RentDueInSeconds = rentDueIn,
		ActiveCareerId = data.ActiveCareerId,
		CareerProgress = data.CareerProgress,
		SideHustles = data.SideHustles,
		SpouseName = spouseName,
		FamilyCount = familyCount,
		HouseholdHappiness = householdHappiness,
		ActiveChallengeTitle = challengeTitle,
		ActiveChallengeId = challengeId,
		ActiveChallengeBusinessId = challengeBizId,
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

function EconomyService.SpendFromCashOrBank(player: Player, amount: number): boolean
	if not SecurityService.IsFiniteNumber(amount) or amount < 0 then
		return false
	end
	local data = PlayerDataService.GetData(player)
	if not data then
		return false
	end
	local totalAvailable = data.Cash + (data.BankBalance or 0)
	if totalAvailable < amount then
		return false
	end
	if data.Cash >= amount then
		data.Cash = math.max(0, data.Cash - amount)
	else
		local remainder = amount - data.Cash
		data.Cash = 0
		data.BankBalance = math.max(0, (data.BankBalance or 0) - remainder)
	end
	PlayerDataService.MarkDirty(player)
	EconomyService.SyncLeaderstats(player)
	return true
end

function EconomyService.DepositToBank(player: Player, amount: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "BankOperation") then
		return { Success = false, Message = "Too many bank requests. Please wait." }
	end
	if not SecurityService.IsFiniteNumber(amount) or amount <= 0 then
		return { Success = false, Message = "Enter a valid positive amount." }
	end
	local clean = math.floor(amount + 0.5)
	local data = PlayerDataService.GetData(player)
	if not data or data.Cash < clean then
		return { Success = false, Message = "Insufficient Cash on hand." }
	end

	data.Cash -= clean
	data.BankBalance = math.min(GameConfig.Economy.MaxCashCap, (data.BankBalance or 0) + clean)
	PlayerDataService.MarkDirty(player)
	EconomyService.SyncLeaderstats(player)
	EconomyService.BroadcastState(player)
	EconomyService.SendToast(player, "AVERON Bank", string.format("Deposited $%d into your Bank Account.", clean), "success")
	return { Success = true, Message = string.format("Deposited $%d", clean) }
end

function EconomyService.WithdrawFromBank(player: Player, amount: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "BankOperation") then
		return { Success = false, Message = "Too many bank requests. Please wait." }
	end
	if not SecurityService.IsFiniteNumber(amount) or amount <= 0 then
		return { Success = false, Message = "Enter a valid positive amount." }
	end
	local clean = math.floor(amount + 0.5)
	local data = PlayerDataService.GetData(player)
	if not data or (data.BankBalance or 0) < clean then
		return { Success = false, Message = "Insufficient Bank Balance." }
	end

	data.BankBalance = math.max(0, (data.BankBalance or 0) - clean)
	data.Cash = math.min(GameConfig.Economy.MaxCashCap, data.Cash + clean)
	PlayerDataService.MarkDirty(player)
	EconomyService.SyncLeaderstats(player)
	EconomyService.BroadcastState(player)
	EconomyService.SendToast(player, "AVERON Bank", string.format("Withdrew $%d to Cash.", clean), "info")
	return { Success = true, Message = string.format("Withdrew $%d", clean) }
end

function EconomyService.TransferBankFunds(sender: Player, targetUserId: any, amount: any): ActionResult
	if not SecurityService.CheckRateLimit(sender, "BankOperation") then
		return { Success = false, Message = "Too many bank requests. Please wait." }
	end
	if not SecurityService.IsFiniteNumber(targetUserId) or not SecurityService.IsFiniteNumber(amount) or amount <= 0 then
		return { Success = false, Message = "Invalid transfer parameters." }
	end
	if sender.UserId == targetUserId then
		return { Success = false, Message = "Cannot transfer funds to yourself." }
	end
	local target = Players:GetPlayerByUserId(targetUserId)
	if not target then
		return { Success = false, Message = "Recipient is not in this server." }
	end

	local clean = math.floor(amount + 0.5)
	local senderData = PlayerDataService.GetData(sender)
	local targetData = PlayerDataService.GetData(target)
	if not senderData or not targetData then
		return { Success = false, Message = "Account data not ready." }
	end
	if (senderData.BankBalance or 0) < clean then
		return { Success = false, Message = "Insufficient Bank Balance for transfer." }
	end

	-- Atomic server-side balance transfer (conserves total funds)
	senderData.BankBalance = math.max(0, (senderData.BankBalance or 0) - clean)
	targetData.BankBalance = math.min(GameConfig.Economy.MaxCashCap, (targetData.BankBalance or 0) + clean)

	PlayerDataService.MarkDirty(sender)
	PlayerDataService.MarkDirty(target)
	EconomyService.SyncLeaderstats(sender)
	EconomyService.SyncLeaderstats(target)
	EconomyService.BroadcastState(sender)
	EconomyService.BroadcastState(target)
	EconomyService.SendToast(sender, "Transfer Sent", string.format("Sent $%d to %s.", clean, target.DisplayName), "success")
	EconomyService.SendToast(target, "Transfer Received", string.format("Received $%d from %s!", clean, sender.DisplayName), "success")
	return { Success = true, Message = string.format("Transferred $%d to %s", clean, target.DisplayName) }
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
