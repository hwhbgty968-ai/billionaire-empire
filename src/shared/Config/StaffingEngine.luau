--!strict
--[[
	StaffingEngine.luau
	Pure, deterministic, unit-testable AVERON economy & operational staffing engine.

	KEY RULES:
	1. Employees are assigned to at most ONE business (emp.BusinessId == def.Id).
	   Unassigned employees produce ZERO capacity and still cost wages.
	2. Managers NEVER fill an operational RoleSlot. Max 1 active manager per business,
	   providing a capped +12% efficiency bonus ONLY when at least 2 operational staff
	   are assigned to that business. A manager-only business earns almost nothing.
	3. sales = min(customerDemand, operatingCapacity).
	4. Supply is CONSUMED by actual sales (COGS per sale); 0% supply = 0 sales.
	5. Combined revenue multipliers are combined additively and soft-capped (x^0.8,
	   hard ceiling 2.5x) so bonuses never snowball uncontrollably.
]]

local StaffingEngine = {}

StaffingEngine.CorporateTaxRate = 0.16 -- 16% fictional corporate tax on positive operating profit
StaffingEngine.MaxCombinedMultiplier = 2.50 -- Hard ceiling on combined global revenue multiplier
StaffingEngine.ManagerEfficiencyBonus = 0.12 -- +12% max efficiency bonus (max 1 active manager per business)
StaffingEngine.MinOperationalForManager = 2 -- Minimum assigned operational staff required for manager bonus
StaffingEngine.MaxUnpaidCyclesBeforeQuit = 3 -- Staff quit after 3 consecutive unpaid wage cycles

export type RoleSlotDef = {
	RoleId: string,
	Required: boolean,
	MinCount: number,
	MaxCount: number,
	CapacityProvided: number, -- Sales/min capacity contributed per filled worker at Lv.1
}

export type EvalContext = {
	ClockTime: number?, -- 0..24 (defaults to 12)
	DistrictCompetition: number?, -- e.g. 0.85..1.15 (defaults to 1.0)
	MarketIndex: number?, -- e.g. 0.72..1.18 (defaults to 1.0)
	CappedGlobalMult: number?, -- Output of ComputeCappedMultiplier (defaults to 1.0)
	PlayerSatisfaction: number?, -- 0..100 (defaults to 60)
	AssignedWagesPerSec: number?, -- Total wages/sec of employees assigned to THIS business
}

export type BusinessEvalResult = {
	AssignedTotal: number,
	OperationalCount: number,
	ActiveManagers: number,
	ManagerBonusActive: boolean,
	ManagerMult: number,
	MissingRequiredRoles: { string },
	CleanerMissing: boolean,
	StockRoleMissing: boolean,
	DemandPerMin: number,
	OperatingCapacityPerMin: number,
	SalesPerMin: number,
	SupplyBurnPerMin: number,
	GrossRevenuePerSec: number,
	CogsPerSec: number,
	RentPerSec: number,
	UtilitiesPerSec: number,
	MaintenancePerSec: number,
	WagesPerSec: number,
	TaxPerSec: number,
	TotalExpensesPerSec: number,
	NetProfitPerSec: number,
	ProfitMarginPct: number,
	Overworked: boolean,
}

--[[
	Combines all global bonuses additively, applies soft diminishing returns (bonus^0.8),
	and enforces a strict hard ceiling (MaxCombinedMultiplier = 2.50x).
	VIP and Boost stay modest and bounded; paid items are never required to progress.
]]
function StaffingEngine.ComputeCappedMultiplier(bonuses: {
	UpgradeBonus: number?, -- e.g. 0.40 for +40%
	DistrictBonus: number?,
	CollectionBonus: number?,
	PrestigeBonus: number?,
	VipBonus: number?, -- capped at +0.10
	BoostBonus: number?, -- capped at +0.40
	EventBonus: number?, -- can be negative during downturn events!
}): number
	local rawAdditive = (bonuses.UpgradeBonus or 0)
		+ (bonuses.DistrictBonus or 0)
		+ (bonuses.CollectionBonus or 0)
		+ (bonuses.PrestigeBonus or 0)
		+ math.min(0.10, math.max(0, bonuses.VipBonus or 0))
		+ math.min(0.40, math.max(0, bonuses.BoostBonus or 0))
		+ (bonuses.EventBonus or 0)

	if rawAdditive <= 0 then
		return math.clamp(1 + rawAdditive, 0.50, 1.0)
	end

	-- Soft diminishing returns: bonus^0.8, capped strictly at MaxCombinedMultiplier
	local softBonus = rawAdditive ^ 0.8
	local result = math.min(StaffingEngine.MaxCombinedMultiplier, 1 + softBonus)
	return math.floor(result * 1000 + 0.5) / 1000
end

--[[
	Deterministic time-of-day customer traffic factor (0.68 late night -> 1.15 peak midday/evening).
]]
function StaffingEngine.ComputeTimeOfDayFactor(clockTime: number?): number
	local t = (clockTime or 12) % 24
	if t >= 11 and t <= 14 then
		return 1.15 -- Lunch rush
	elseif t >= 17 and t <= 21 then
		return 1.12 -- Evening peak
	elseif t >= 7 and t < 11 then
		return 0.96 -- Morning ramp
	elseif t > 14 and t < 17 then
		return 0.94 -- Afternoon steady
	else
		return 0.68 -- Late night quiet period
	end
end

--[[
	Evaluates a single business's deterministic operational capacity, customer demand,
	realized sales = min(demand, capacity), COGS, fixed overhead, wages, tax, and net profit.
]]
function StaffingEngine.EvaluateBusiness(
	def: any,
	level: number,
	ops: {
		Reputation: number?,
		SupplyPct: number?,
		PricingTier: string?,
		Branches: number?,
		StaffMorale: number?,
	}?,
	allEmployees: { any },
	ctx: EvalContext?
): BusinessEvalResult
	local c = ctx or {}
	local rep = if ops and ops.Reputation then ops.Reputation else 65
	local supplyPct = if ops and ops.SupplyPct then ops.SupplyPct else 100
	local pricingTier = if ops and ops.PricingTier then ops.PricingTier else "standard"
	local branches = if ops and ops.Branches then ops.Branches else 0
	local morale = if ops and ops.StaffMorale then ops.StaffMorale else 75

	-- 1. Filter strictly to employees assigned to THIS business (BusinessId == def.Id)
	local roleCounts: { [string]: number } = {}
	local roleSkillSum: { [string]: number } = {}
	local assignedTotal = 0
	local operationalCount = 0
	local managerCount = 0

	for _, emp in ipairs(allEmployees) do
		if emp.BusinessId == def.Id then
			assignedTotal += 1
			local rId = emp.RoleId
			local skill = math.clamp(emp.SkillLevel or 1, 1, 5)
			roleCounts[rId] = (roleCounts[rId] or 0) + 1
			roleSkillSum[rId] = (roleSkillSum[rId] or 0) + skill
			if rId == "manager" then
				managerCount += 1
			else
				operationalCount += 1
			end
		end
	end

	-- 2. Evaluate RoleSlots (Managers NEVER fill operational slots!)
	local moraleFactor = 0.65 + (math.clamp(morale, 0, 100) / 100) * 0.35
	local missingRequired: { string } = {}
	local cleanerMissing = false
	local stockRoleMissing = false
	local missingCoreCount = 0
	local rawCapacityPerMin = 0

	local slots: { RoleSlotDef } = def.RoleSlots or {}
	for _, slot in ipairs(slots) do
		local have = roleCounts[slot.RoleId] or 0
		local effectiveHave = math.min(have, slot.MaxCount)
		if effectiveHave > 0 then
			local avgSkill = (roleSkillSum[slot.RoleId] or have) / have
			local skillMult = 1 + (avgSkill - 1) * 0.15
			rawCapacityPerMin += effectiveHave * slot.CapacityProvided * skillMult * moraleFactor
		end

		if slot.Required and have < slot.MinCount then
			table.insert(missingRequired, slot.RoleId)
			if slot.RoleId == "cleaner" then
				cleanerMissing = true
			elseif slot.RoleId == "assistant" or slot.RoleId == "delivery_worker" then
				stockRoleMissing = true
				missingCoreCount += 1
			else
				missingCoreCount += 1
			end
		end
	end

	-- 3. Missing required role penalties (deterministic sharp capacity drop)
	-- Note: If 0 operational staff are assigned, operatingCapacity is strictly 0 (or tiny 0.04 solo trickle if no required slots).
	local capacityPenaltyMult = 1.0
	if operationalCount == 0 then
		rawCapacityPerMin = 0
		capacityPenaltyMult = 0
	elseif missingCoreCount > 0 then
		-- Missing a required cashier/chef/engineer/etc. sharply drops capacity
		capacityPenaltyMult = math.max(0.08, 0.22 ^ missingCoreCount)
	end
	if stockRoleMissing and operationalCount > 0 then
		capacityPenaltyMult *= 0.65
	end

	-- 4. Strict Manager Rule:
	-- Max 1 active manager per business, ONLY active if operationalCount >= MinOperationalForManager (2)
	local activeManagers = math.min(1, managerCount)
	local managerBonusActive = (activeManagers >= 1) and (operationalCount >= StaffingEngine.MinOperationalForManager)
	local coordinationLoss = if operationalCount >= 4 and not managerBonusActive then 0.90 else 1.0
	local managerMult = if managerBonusActive then (1 + StaffingEngine.ManagerEfficiencyBonus) else coordinationLoss

	-- 5. Supply availability (out of stock = cannot sell!)
	local supplyAvail = if supplyPct <= 0 then 0 elseif supplyPct < 15 then (supplyPct / 15) else 1.0

	-- Branch & level facility scaling on operating capacity
	local facilityScale = (1 + (level - 1) * 0.18) * (1 + branches * 0.35)
	local operatingCapacityPerMin = rawCapacityPerMin * capacityPenaltyMult * managerMult * facilityScale * supplyAvail

	-- 6. Customer Demand (driven by district, level, reputation, satisfaction, price tier, time of day, competition, market)
	local priceMult = 1.0
	local tierDemandMult = 1.0
	if pricingTier == "value" then
		priceMult = 0.88
		tierDemandMult = 1.18
	elseif pricingTier == "premium" then
		priceMult = 1.20
		tierDemandMult = if rep >= 65 then 0.90 else 0.65
	end

	local effectiveSat = math.clamp((c.PlayerSatisfaction or 60) - (if cleanerMissing then 22 else 0), 0, 100)
	local repFactor = 0.55 + (math.clamp(rep, 0, 100) / 100) * 0.70 -- 0.55x..1.25x
	local satFactor = 0.65 + (effectiveSat / 100) * 0.55 -- 0.65x..1.20x
	local todFactor = StaffingEngine.ComputeTimeOfDayFactor(c.ClockTime)
	local competition = math.clamp(c.DistrictCompetition or 1.0, 0.70, 1.25)
	local marketIdx = math.clamp(c.MarketIndex or 1.0, 0.65, 1.25)

	local baseDemand = def.BaseDemandPerMin or 20
	local demandScale = ((def.RevenuePerLevelMultiplier or 1.24) ^ (level - 1)) * (1 + branches * 0.38)
	local customerDemandPerMin = baseDemand * demandScale * repFactor * satFactor * tierDemandMult * todFactor * competition * marketIdx

	-- 7. Realized Sales = min(customerDemand, operatingCapacity)
	local salesPerMin = math.min(customerDemandPerMin, operatingCapacityPerMin)
	local overworked = (operatingCapacityPerMin > 0) and (customerDemandPerMin > operatingCapacityPerMin * 1.25)

	-- 8. Revenue, COGS, Overhead, Wages, Corporate Tax & Net Profit
	local unitPrice = (def.UnitPrice or 10) * priceMult
	local cogsRate = def.CogsRate or 0.35
	local cappedGlobalMult = math.clamp(c.CappedGlobalMult or 1.0, 0.50, StaffingEngine.MaxCombinedMultiplier)

	local grossRevPerMin = salesPerMin * unitPrice * cappedGlobalMult
	local cogsPerMin = salesPerMin * (def.UnitPrice or 10) * cogsRate

	-- Supply is CONSUMED by actual sales (0 sales = 0 supply burned!)
	local salesRatio = salesPerMin / math.max(1, baseDemand * demandScale)
	local stockDrainMult = if stockRoleMissing then 1.45 else 1.0
	local supplyBurnPerMin = math.clamp(salesRatio * 5.5 * stockDrainMult, 0, 18)

	local levelOverhead = 1 + (level - 1) * 0.22
	local branchOverhead = 1 + branches * 0.40
	local rentPerMin = (def.RentPerMin or 18) * levelOverhead * branchOverhead
	local utilitiesPerMin = (def.UtilitiesPerMin or 8) * levelOverhead * branchOverhead
	local maintenancePerMin = (def.MaintenancePerMin or 6) * levelOverhead * branchOverhead

	local grossRevPerSec = grossRevPerMin / 60
	local cogsPerSec = cogsPerMin / 60
	local rentPerSec = rentPerMin / 60
	local utilPerSec = utilitiesPerMin / 60
	local maintPerSec = maintenancePerMin / 60
	local wagesPerSec = c.AssignedWagesPerSec or 0

	local preTaxProfitPerSec = grossRevPerSec - (cogsPerSec + rentPerSec + utilPerSec + maintPerSec + wagesPerSec)
	local taxPerSec = if preTaxProfitPerSec > 0 then (preTaxProfitPerSec * StaffingEngine.CorporateTaxRate) else 0
	local totalExpPerSec = cogsPerSec + rentPerSec + utilPerSec + maintPerSec + wagesPerSec + taxPerSec
	local netProfitPerSec = grossRevPerSec - totalExpPerSec
	local marginPct = if grossRevPerSec > 0 then math.floor((netProfitPerSec / grossRevPerSec) * 1000 + 0.5) / 10 else 0

	local function r2(n: number): number
		return math.floor(n * 100 + 0.5) / 100
	end

	return {
		AssignedTotal = assignedTotal,
		OperationalCount = operationalCount,
		ActiveManagers = activeManagers,
		ManagerBonusActive = managerBonusActive,
		ManagerMult = r2(managerMult),
		MissingRequiredRoles = missingRequired,
		CleanerMissing = cleanerMissing,
		StockRoleMissing = stockRoleMissing,
		DemandPerMin = r2(customerDemandPerMin),
		OperatingCapacityPerMin = r2(operatingCapacityPerMin),
		SalesPerMin = r2(salesPerMin),
		SupplyBurnPerMin = r2(supplyBurnPerMin),
		GrossRevenuePerSec = r2(grossRevPerSec),
		CogsPerSec = r2(cogsPerSec),
		RentPerSec = r2(rentPerSec),
		UtilitiesPerSec = r2(utilPerSec),
		MaintenancePerSec = r2(maintPerSec),
		WagesPerSec = r2(wagesPerSec),
		TaxPerSec = r2(taxPerSec),
		TotalExpensesPerSec = r2(totalExpPerSec),
		NetProfitPerSec = r2(netProfitPerSec),
		ProfitMarginPct = marginPct,
		Overworked = overworked,
	}
end

return StaffingEngine
