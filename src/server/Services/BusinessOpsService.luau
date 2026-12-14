--!strict
--[[
	BusinessOpsService.luau
	Server-authoritative Advanced Business Operations for AVERON:
	- Per-business Reputation (0..100), Supply/Inventory (0..100%), Pricing Tier
	  (value / standard / premium), Branch Expansion (0..3), Staff Morale (0..100),
	  Auto-Restock toggle, and Management Decisions
	- Simulated Rival Brands impacting District Demand
	- Fair, resolvable Random Business Opportunities & Setbacks (1 active max per player)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BusinessCatalog = require(ReplicatedStorage.Shared.Config.BusinessCatalog)
local BusinessChallengeCatalog = require(ReplicatedStorage.Shared.Config.BusinessChallengeCatalog)
local WorkforceRequirements = require(ReplicatedStorage.Shared.Config.WorkforceRequirements)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)
local Remotes = require(ReplicatedStorage.Shared.Network.Remotes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)
local SecurityService = require(script.Parent.SecurityService)
local NewsService = require(script.Parent.NewsService)

type ActionResult = DataTypes.ActionResult
type PlayerData = DataTypes.PlayerData
type BusinessOpsSave = DataTypes.BusinessOpsSave

type ActiveChallengeState = {
	ChallengeId: string,
	BusinessId: string,
	TriggeredAt: number,
}

local BusinessOpsService = {}

local _activeChallenges: { [number]: ActiveChallengeState } = {}
local _lastChallengeAt: { [number]: number } = {}
local _districtDemand: { [string]: number } = {}
local _activeRivalHeadline: string = "Market competition is balanced across AVERON districts."

local function ensureOps(data: PlayerData, businessId: string): BusinessOpsSave
	if not data.BusinessOps then
		data.BusinessOps = {}
	end
	local ops = data.BusinessOps[businessId]
	if not ops then
		ops = {
			Reputation = 65,
			SupplyPct = 100,
			PricingTier = "standard",
			Branches = 0,
			StaffMorale = 75,
			AutoRestock = false,
			ShiftMode = "standard_8h",
		}
		data.BusinessOps[businessId] = ops
	elseif not ops.ShiftMode then
		ops.ShiftMode = "standard_8h"
	end
	return ops
end

function BusinessOpsService.GetBusinessModifiers(data: PlayerData, businessId: string): (number, number, number)
	local bDef = BusinessCatalog.Get(businessId)
	if not bDef then
		return 1.0, 1.0, 1.0
	end
	local ops = if data.BusinessOps then data.BusinessOps[businessId] else nil
	local rep = if ops then ops.Reputation else 65
	local sup = if ops then ops.SupplyPct else 100
	local tier = if ops then ops.PricingTier else "standard"
	local branches = if ops then ops.Branches else 0
	local morale = if ops then ops.StaffMorale else 75
	local rivalMult = _districtDemand[bDef.DistrictId] or 1.0

	local revMult = BusinessChallengeCatalog.ComputeOpsMultiplier(rep, sup, tier, branches, morale, rivalMult)
	local expMult = 1 + (branches * BusinessChallengeCatalog.BranchExpenseBonusPerBranch)
	local valMult = 1 + (branches * BusinessChallengeCatalog.BranchValuationBonusPerBranch)
	return revMult, expMult, valMult
end

function BusinessOpsService.GetActiveChallengeSummary(player: Player): (string?, string?, string?)
	local st = _activeChallenges[player.UserId]
	if not st then
		return nil, nil, nil
	end
	local cDef = BusinessChallengeCatalog.GetChallenge(st.ChallengeId)
	if not cDef then
		return nil, nil, nil
	end
	return cDef.Id, cDef.Title, st.BusinessId
end

function BusinessOpsService.SetPricingTier(player: Player, businessId: any, tierId: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "BusinessOps") then
		return { Success = false, Message = "Please wait a moment." }
	end
	if not SecurityService.IsValidString(businessId, 64) or not SecurityService.IsValidString(tierId, 24) then
		return { Success = false, Message = "Invalid parameters." }
	end
	local tier = BusinessChallengeCatalog.GetPricingTier(tierId)
	if not tier then
		return { Success = false, Message = "Unknown pricing tier." }
	end
	local data = PlayerDataService.GetData(player)
	if not data or not data.Businesses[businessId] then
		return { Success = false, Message = "You do not own this business." }
	end

	local ops = ensureOps(data, businessId)
	ops.PricingTier = tier.Id
	PlayerDataService.MarkDirty(player)
	EconomyService.BroadcastState(player)
	return { Success = true, Message = "Switched pricing to " .. tier.Name .. "." }
end

function BusinessOpsService.RestockBusiness(player: Player, businessId: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "BusinessOps") then
		return { Success = false, Message = "Please wait a moment." }
	end
	if not SecurityService.IsValidString(businessId, 64) then
		return { Success = false, Message = "Invalid business ID." }
	end
	local data = PlayerDataService.GetData(player)
	local bSave = if data then data.Businesses[businessId] else nil
	if not data or not bSave then
		return { Success = false, Message = "You do not own this business." }
	end

	local ops = ensureOps(data, businessId)
	local missing = math.max(0, 100 - ops.SupplyPct)
	if missing <= 0 then
		return { Success = false, Message = "Inventory is already at 100%." }
	end

	local cost = math.max(15, math.floor(missing * BusinessChallengeCatalog.RestockBaseCostPerPercent * (1 + bSave.Level * 0.15) * (1 + ops.Branches * 0.4) + 0.5))
	if not EconomyService.SpendFromCashOrBank(player, cost) then
		return { Success = false, Message = string.format("Need $%d (Cash or Bank) to restock.", cost) }
	end

	ops.SupplyPct = 100
	PlayerDataService.MarkDirty(player)
	EconomyService.BroadcastState(player)
	EconomyService.SendToast(player, "Inventory Restocked", string.format("Restocked to 100%% for $%d.", cost), "success")
	return { Success = true, Message = "Restocked to 100%." }
end

function BusinessOpsService.ToggleAutoRestock(player: Player, businessId: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "BusinessOps") then
		return { Success = false, Message = "Please wait." }
	end
	if not SecurityService.IsValidString(businessId, 64) then
		return { Success = false, Message = "Invalid business ID." }
	end
	local data = PlayerDataService.GetData(player)
	if not data or not data.Businesses[businessId] then
		return { Success = false, Message = "You do not own this business." }
	end
	local ops = ensureOps(data, businessId)
	ops.AutoRestock = not ops.AutoRestock
	PlayerDataService.MarkDirty(player)
	return { Success = true, Message = if ops.AutoRestock then "Auto-Restock enabled." else "Auto-Restock disabled." }
end

function BusinessOpsService.OpenBranch(player: Player, businessId: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "BusinessOps") then
		return { Success = false, Message = "Please wait." }
	end
	if not SecurityService.IsValidString(businessId, 64) then
		return { Success = false, Message = "Invalid business ID." }
	end
	local def = BusinessCatalog.Get(businessId)
	local data = PlayerDataService.GetData(player)
	local bSave = if data then data.Businesses[businessId] else nil
	if not def or not data or not bSave then
		return { Success = false, Message = "You do not own this business." }
	end

	if bSave.Level < BusinessChallengeCatalog.MinLevelForBranch then
		return { Success = false, Message = string.format("Upgrade %s to Level %d first to open branches.", def.Name, BusinessChallengeCatalog.MinLevelForBranch) }
	end
	local ops = ensureOps(data, businessId)
	if ops.Branches >= BusinessChallengeCatalog.MaxBranchesPerBusiness then
		return { Success = false, Message = "Maximum branches (3) reached for " .. def.Name .. "." }
	end

	local cost = BusinessChallengeCatalog.GetBranchCost(def.FoundCost, ops.Branches)
	if not EconomyService.SpendFromCashOrBank(player, cost) then
		return { Success = false, Message = string.format("Need $%d (Cash or Bank) to open a new branch.", cost) }
	end

	ops.Branches += 1
	ops.Reputation = math.min(100, ops.Reputation + 5)
	PlayerDataService.MarkDirty(player)
	EconomyService.SyncLeaderstats(player)
	EconomyService.BroadcastState(player)
	EconomyService.SendToast(
		player,
		"New Branch Opened!",
		string.format("%s now operates %d location(s) (+45%% revenue & +50%% valuation)!", def.Name, ops.Branches + 1),
		"success"
	)
	return { Success = true, Message = "Opened Branch #" .. tostring(ops.Branches) }
end

function BusinessOpsService.RunStaffAction(player: Player, businessId: any, actionId: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "BusinessOps") then
		return { Success = false, Message = "Please wait." }
	end
	if not SecurityService.IsValidString(businessId, 64) or not SecurityService.IsValidString(actionId, 32) then
		return { Success = false, Message = "Invalid parameters." }
	end
	local data = PlayerDataService.GetData(player)
	if not data or not data.Businesses[businessId] then
		return { Success = false, Message = "You do not own this business." }
	end

	local ops = ensureOps(data, businessId)
	if actionId == "team_bonus" then
		local cost = 120
		if not EconomyService.SpendFromCashOrBank(player, cost) then
			return { Success = false, Message = "Need $120 for Staff Bonus." }
		end
		ops.StaffMorale = math.min(100, ops.StaffMorale + 18)
		ops.Reputation = math.min(100, ops.Reputation + 3)
		PlayerDataService.MarkDirty(player)
		EconomyService.BroadcastState(player)
		return { Success = true, Message = "Staff morale boosted (+18) and reputation rose (+3)!" }
	elseif actionId == "marketing_push" then
		local cost = 180
		if not EconomyService.SpendFromCashOrBank(player, cost) then
			return { Success = false, Message = "Need $180 for Marketing Campaign." }
		end
		ops.Reputation = math.min(100, ops.Reputation + 12)
		PlayerDataService.MarkDirty(player)
		EconomyService.BroadcastState(player)
		return { Success = true, Message = "Local ad campaign boosted reputation (+12)!" }
	end

	return { Success = false, Message = "Unknown management action." }
end

function BusinessOpsService.ResolveChallenge(player: Player, choiceId: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "ResolveChallenge") then
		return { Success = false, Message = "Please wait." }
	end
	if not SecurityService.IsValidString(choiceId, 48) then
		return { Success = false, Message = "Invalid choice." }
	end
	local st = _activeChallenges[player.UserId]
	if not st then
		return { Success = false, Message = "No active business challenge." }
	end
	local cDef = BusinessChallengeCatalog.GetChallenge(st.ChallengeId)
	if not cDef then
		_activeChallenges[player.UserId] = nil
		return { Success = false, Message = "Challenge expired." }
	end

	local chosen = nil
	for _, ch in ipairs(cDef.Choices) do
		if ch.Id == choiceId then
			chosen = ch
			break
		end
	end
	if not chosen then
		return { Success = false, Message = "Choice not found." }
	end

	local data = PlayerDataService.GetData(player)
	if not data then
		return { Success = false, Message = "Profile not loaded." }
	end

	if chosen.CostCash > 0 then
		if not EconomyService.SpendFromCashOrBank(player, chosen.CostCash) then
			return { Success = false, Message = string.format("Need $%d (Cash or Bank) for this option.", chosen.CostCash) }
		end
	end
	if chosen.RewardCash > 0 then
		EconomyService.AddCash(player, chosen.RewardCash, true)
	end

	if data.Businesses[st.BusinessId] then
		local ops = ensureOps(data, st.BusinessId)
		ops.Reputation = math.clamp(ops.Reputation + chosen.ReputationDelta, 0, 100)
		ops.SupplyPct = math.clamp(ops.SupplyPct + chosen.SupplyDelta, 0, 100)
		ops.StaffMorale = math.clamp(ops.StaffMorale + chosen.StaffMoraleDelta, 0, 100)
	end

	_activeChallenges[player.UserId] = nil
	_lastChallengeAt[player.UserId] = os.time()
	PlayerDataService.MarkDirty(player)
	EconomyService.BroadcastState(player)
	EconomyService.SendToast(player, cDef.Title, chosen.ResultText, "info")

	return { Success = true, Message = chosen.ResultText }
end

function BusinessOpsService.SetShiftMode(player: Player, businessId: any, shiftModeId: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "BusinessOps") then
		return { Success = false, Message = "Please wait a moment." }
	end
	if not SecurityService.IsValidString(businessId, 64) or not SecurityService.IsValidString(shiftModeId, 24) then
		return { Success = false, Message = "Invalid parameters." }
	end
	local shiftDef = WorkforceRequirements.ShiftModes[shiftModeId]
	if not shiftDef then
		return { Success = false, Message = "Unknown shift schedule." }
	end
	local data = PlayerDataService.GetData(player)
	if not data or not data.Businesses[businessId] then
		return { Success = false, Message = "You do not own this business." }
	end

	local ops = ensureOps(data, businessId)
	ops.ShiftMode = shiftDef.Id
	PlayerDataService.MarkDirty(player)
	EconomyService.BroadcastState(player)
	return { Success = true, Message = "Operating hours set to " .. shiftDef.Name .. "." }
end

function BusinessOpsService.GetOverview(player: Player): any
	local data = PlayerDataService.GetData(player)
	if not data then
		return nil
	end

	local metrics = EconomyService.ComputeMetrics(data)
	local ownedBizCount = 0
	for _ in pairs(data.Businesses) do
		ownedBizCount += 1
	end
	local allocWagesPerBiz = if ownedBizCount > 0 then (metrics.PayrollPerSec / ownedBizCount) else 0

	local bizList = {}
	for bId, bSave in pairs(data.Businesses) do
		local def = BusinessCatalog.Get(bId)
		if def then
			local ops = ensureOps(data, bId)
			local revMult, expMult, valMult = BusinessOpsService.GetBusinessModifiers(data, bId)
			local branchCost = BusinessChallengeCatalog.GetBranchCost(def.FoundCost, ops.Branches)
			local restockCost = math.max(15, math.floor((100 - ops.SupplyPct) * BusinessChallengeCatalog.RestockBaseCostPerPercent * (1 + bSave.Level * 0.15) * (1 + ops.Branches * 0.4) + 0.5))

			local staffEval = WorkforceRequirements.EvaluateBusinessStaffing(
				def.Industry,
				bSave.Level,
				ops.Branches,
				ops.ShiftMode,
				data.Employees
			)
			local grossRev = BusinessCatalog.GetRevenuePerSec(def, bSave.Level, metrics.EffectiveRevenueMultiplier * revMult)
			local baseExp = BusinessCatalog.GetExpensePerSec(def, bSave.Level) * expMult
			local val = math.floor(BusinessCatalog.GetValuation(def, bSave.Level) * valMult + 0.5)
			local pnl = WorkforceRequirements.ComputeBusinessPnL(
				grossRev,
				baseExp,
				allocWagesPerBiz,
				bSave.Level,
				ops.Branches,
				val,
				ops.ShiftMode
			)

			table.insert(bizList, {
				Id = bId,
				Name = def.Name,
				Industry = def.Industry,
				DistrictId = def.DistrictId,
				Level = bSave.Level,
				Reputation = ops.Reputation,
				SupplyPct = ops.SupplyPct,
				PricingTier = ops.PricingTier,
				ShiftMode = ops.ShiftMode or "standard_8h",
				Branches = ops.Branches,
				MaxBranches = BusinessChallengeCatalog.MaxBranchesPerBusiness,
				BranchCost = branchCost,
				RestockCost = restockCost,
				StaffMorale = ops.StaffMorale,
				AutoRestock = ops.AutoRestock,
				DistrictDemandMult = _districtDemand[def.DistrictId] or 1.0,
				EffectiveOpsMult = math.floor(revMult * 100 + 0.5) / 100,
				Staffing = staffEval,
				PnL = pnl,
			})
		end
	end

	local activeChallenge = nil
	local st = _activeChallenges[player.UserId]
	if st then
		local cDef = BusinessChallengeCatalog.GetChallenge(st.ChallengeId)
		local bDef = BusinessCatalog.Get(st.BusinessId)
		if cDef then
			activeChallenge = {
				Id = cDef.Id,
				Title = cDef.Title,
				Kind = cDef.Kind,
				Description = cDef.Description,
				BusinessId = st.BusinessId,
				BusinessName = if bDef then bDef.Name else st.BusinessId,
				Choices = cDef.Choices,
			}
		end
	end

	return {
		Businesses = bizList,
		ActiveChallenge = activeChallenge,
		RivalHeadline = _activeRivalHeadline,
		Rivals = BusinessChallengeCatalog.Rivals,
	}
end

function BusinessOpsService.ClearPlayer(player: Player)
	_activeChallenges[player.UserId] = nil
	_lastChallengeAt[player.UserId] = nil
end

function BusinessOpsService.Init()
	EconomyService.SetBusinessOpsProvider(BusinessOpsService.GetBusinessModifiers)
	EconomyService.SetActiveChallengeProvider(BusinessOpsService.GetActiveChallengeSummary)

	-- Background supply burn, auto-restock, pricing reputation drift, rival dynamics & random challenges (every 30s)
	task.spawn(function()
		local cycle = 0
		while true do
			task.wait(30)
			cycle += 1
			local now = os.time()

			-- Rival brand activity shifts district demand every 90s (3 cycles)
			if cycle % 3 == 1 then
				local rival = BusinessChallengeCatalog.Rivals[math.random(1, #BusinessChallengeCatalog.Rivals)]
				local pressure = math.floor((0.88 + math.random() * 0.28) * 100 + 0.5) / 100 -- 0.88x..1.16x
				_districtDemand[rival.DistrictId] = pressure
				if pressure < 0.96 then
					_activeRivalHeadline = rival.Name .. " launched a discount push in " .. rival.Sector .. "!"
					NewsService.Publish("Business", rival.Name .. " Cuts Prices", _activeRivalHeadline)
				elseif pressure > 1.08 then
					_activeRivalHeadline = "High foot traffic in " .. rival.Sector .. " lifted local demand!"
				end
			end

			for _, player in ipairs(Players:GetPlayers()) do
				local data = PlayerDataService.GetData(player)
				if data and next(data.Businesses) ~= nil then
					local ownedIds = {}
					for bId, bSave in pairs(data.Businesses) do
						table.insert(ownedIds, bId)
						local ops = ensureOps(data, bId)
						local burn = math.floor((BusinessChallengeCatalog.SupplyBurnPerMinute * 0.5) * (1 + ops.Branches * 0.25) + 0.5)
						ops.SupplyPct = math.max(0, ops.SupplyPct - burn)

						-- Auto-restock when dropping below 30%
						if ops.AutoRestock and ops.SupplyPct < 30 then
							local cost = math.max(15, math.floor((100 - ops.SupplyPct) * BusinessChallengeCatalog.RestockBaseCostPerPercent * (1 + bSave.Level * 0.15) + 0.5))
							if EconomyService.SpendFromCashOrBank(player, cost) then
								ops.SupplyPct = 100
							end
						end

						-- Gentle reputation drift from pricing tier
						local tier = BusinessChallengeCatalog.GetPricingTier(ops.PricingTier)
						if tier and tier.ReputationDeltaPerCycle ~= 0 and cycle % 2 == 0 then
							ops.Reputation = math.clamp(ops.Reputation + tier.ReputationDeltaPerCycle, 0, 100)
						end
					end

					-- Trigger a fair random business opportunity/setback if none active & cooldown elapsed
					local lastAt = _lastChallengeAt[player.UserId] or 0
					if not _activeChallenges[player.UserId] and (now - lastAt) >= BusinessChallengeCatalog.ChallengeIntervalSeconds and #ownedIds > 0 then
						local pickBiz = ownedIds[math.random(1, #ownedIds)]
						local pickId = BusinessChallengeCatalog.OrderedChallengeIds[math.random(1, #BusinessChallengeCatalog.OrderedChallengeIds)]
						local cDef = BusinessChallengeCatalog.GetChallenge(pickId)
						if cDef then
							_activeChallenges[player.UserId] = {
								ChallengeId = cDef.Id,
								BusinessId = pickBiz,
								TriggeredAt = now,
							}
							local alertEv = Remotes.GetEvent(Remotes.Events.BusinessChallengeAlert)
							alertEv:FireClient(player, {
								BusinessId = pickBiz,
								ChallengeId = cDef.Id,
								Title = cDef.Title,
							})
							EconomyService.SendToast(
								player,
								"Business Alert: " .. cDef.Title,
								"Open your Smartphone -> Ops to make a management decision!",
								"warning"
							)
						end
					end

					PlayerDataService.MarkDirty(player)
					EconomyService.BroadcastState(player)
				end
			end
		end
	end)
end

return BusinessOpsService
