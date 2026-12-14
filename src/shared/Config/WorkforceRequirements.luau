--!strict
--[[
	WorkforceRequirements.luau
	Pure, deterministic, unit-testable AVERON business staffing, role-dependency,
	shift coverage, business size tiers, and realistic P&L expense engine.

	CORE RULE:
	Managers coordinate and optimize REAL operational staff — they CANNOT replace
	missing operational roles (e.g., a Restaurant Manager with 0 Chefs cannot cook
	meals; a Store Manager with 0 Cashiers cannot run checkouts).
]]

export type RoleRequirement = {
	RoleId: string,
	MinCount: number,
	RecommendedCount: number,
}

export type ShiftModeDef = {
	Id: string, -- "standard_8h" | "extended_16h" | "ops_24h"
	Name: string,
	StaffMultiplier: number, -- 1.0x | 1.5x | 2.0x required staff
	DemandBonusMult: number, -- 1.0x | 1.28x | 1.52x customer demand
	UtilityCostMult: number, -- 1.0x | 1.35x | 1.80x utility overhead
}

export type BusinessSizeTier = {
	Id: string,
	Name: string,
	MinLevel: number,
	MinBranches: number,
	StaffScale: number,
	CapacityCapMult: number,
	OverheadMult: number,
}

export type StaffingEvaluation = {
	SizeTierName: string,
	OperationalCoverage: number, -- 0.15 .. 1.0 (fraction of required non-manager roles met)
	ManagerBonusMult: number, -- 1.0 .. 1.35 (strictly gated by OperationalCoverage!)
	ShiftCoverageMult: number, -- 0.65 .. 1.52
	OverstaffedCount: number,
	MissingRoles: { string },
	EffectiveWorkforceMult: number,
	RecommendedTotalStaff: number,
	ActiveOperationalStaff: number,
	ActiveManagers: number,
}

export type BusinessPnL = {
	GrossRevenuePerSec: number,
	WagesPerSec: number,
	RentAndUtilitiesPerSec: number,
	MaintenanceAndInsurancePerSec: number,
	TaxPerSec: number,
	TotalExpensesPerSec: number,
	NetProfitPerSec: number,
	ProfitMarginPct: number,
}

local WorkforceRequirements = {}

WorkforceRequirements.CorporateTaxRate = 0.16 -- 16% fictional corporate tax on positive operating profit
WorkforceRequirements.InsuranceRateOfValuation = 0.00018 -- Ongoing commercial insurance per sec
WorkforceRequirements.UtilityBasePerLevel = 0.65 -- Utilities & maintenance base per business level

WorkforceRequirements.ShiftModes = {
	standard_8h = {
		Id = "standard_8h",
		Name = "8h Standard",
		StaffMultiplier = 1.0,
		DemandBonusMult = 1.0,
		UtilityCostMult = 1.0,
	},
	extended_16h = {
		Id = "extended_16h",
		Name = "16h Extended",
		StaffMultiplier = 1.5,
		DemandBonusMult = 1.28,
		UtilityCostMult = 1.35,
	},
	ops_24h = {
		Id = "ops_24h",
		Name = "24h Operations",
		StaffMultiplier = 2.0,
		DemandBonusMult = 1.52,
		UtilityCostMult = 1.80,
	},
} :: { [string]: ShiftModeDef }

WorkforceRequirements.SizeTiers = {
	{ Id = "small", Name = "Small Independent", MinLevel = 1, MinBranches = 0, StaffScale = 1.0, CapacityCapMult = 1.0, OverheadMult = 1.0 },
	{ Id = "medium", Name = "Medium Business", MinLevel = 3, MinBranches = 0, StaffScale = 1.4, CapacityCapMult = 1.35, OverheadMult = 1.35 },
	{ Id = "large", Name = "Large Commercial", MinLevel = 5, MinBranches = 1, StaffScale = 1.9, CapacityCapMult = 1.80, OverheadMult = 1.85 },
	{ Id = "major", Name = "Major Company", MinLevel = 7, MinBranches = 2, StaffScale = 2.5, CapacityCapMult = 2.40, OverheadMult = 2.50 },
	{ Id = "national", Name = "National Chain", MinLevel = 9, MinBranches = 3, StaffScale = 3.2, CapacityCapMult = 3.10, OverheadMult = 3.30 },
} :: { BusinessSizeTier }

-- Industry-specific operational role requirements (non-manager roles required to actually function!)
WorkforceRequirements.ByIndustry = {
	["Retail"] = {
		{ RoleId = "cashier", MinCount = 1, RecommendedCount = 2 },
		{ RoleId = "assistant", MinCount = 1, RecommendedCount = 2 },
		{ RoleId = "cleaner", MinCount = 1, RecommendedCount = 1 },
	},
	["Food & Restaurants"] = {
		{ RoleId = "chef", MinCount = 1, RecommendedCount = 2 },
		{ RoleId = "cashier", MinCount = 1, RecommendedCount = 1 },
		{ RoleId = "cleaner", MinCount = 1, RecommendedCount = 1 },
	},
	["Hotels & Hospitality"] = {
		{ RoleId = "assistant", MinCount = 1, RecommendedCount = 2 },
		{ RoleId = "cleaner", MinCount = 1, RecommendedCount = 2 },
		{ RoleId = "security", MinCount = 1, RecommendedCount = 1 },
		{ RoleId = "engineer", MinCount = 1, RecommendedCount = 1 },
	},
	["Transport"] = {
		{ RoleId = "delivery_worker", MinCount = 1, RecommendedCount = 2 },
		{ RoleId = "assistant", MinCount = 1, RecommendedCount = 1 },
		{ RoleId = "engineer", MinCount = 1, RecommendedCount = 1 },
	},
	["Technology"] = {
		{ RoleId = "engineer", MinCount = 1, RecommendedCount = 2 },
		{ RoleId = "assistant", MinCount = 1, RecommendedCount = 1 },
		{ RoleId = "cleaner", MinCount = 1, RecommendedCount = 1 },
	},
	["Real Estate"] = {
		{ RoleId = "assistant", MinCount = 1, RecommendedCount = 2 },
		{ RoleId = "cleaner", MinCount = 1, RecommendedCount = 1 },
		{ RoleId = "security", MinCount = 1, RecommendedCount = 1 },
	},
	["Entertainment"] = {
		{ RoleId = "cashier", MinCount = 1, RecommendedCount = 2 },
		{ RoleId = "security", MinCount = 1, RecommendedCount = 1 },
		{ RoleId = "cleaner", MinCount = 1, RecommendedCount = 1 },
	},
	["Manufacturing"] = {
		{ RoleId = "engineer", MinCount = 1, RecommendedCount = 2 },
		{ RoleId = "delivery_worker", MinCount = 1, RecommendedCount = 2 },
		{ RoleId = "security", MinCount = 1, RecommendedCount = 1 },
	},
} :: { [string]: { RoleRequirement } }

function WorkforceRequirements.GetSizeTier(level: number, branches: number): BusinessSizeTier
	local chosen = WorkforceRequirements.SizeTiers[1]
	for _, tier in ipairs(WorkforceRequirements.SizeTiers) do
		if level >= tier.MinLevel and branches >= tier.MinBranches then
			chosen = tier
		end
	end
	return chosen
end

function WorkforceRequirements.GetShiftMode(shiftModeId: string?): ShiftModeDef
	if shiftModeId and WorkforceRequirements.ShiftModes[shiftModeId] then
		return WorkforceRequirements.ShiftModes[shiftModeId]
	end
	return WorkforceRequirements.ShiftModes.standard_8h
end

--[[
	Evaluates real staffing coverage for a business given the player's employee roster.
	Managers ONLY improve operations when operational roles are actually filled!
]]
function WorkforceRequirements.EvaluateBusinessStaffing(
	industry: string,
	businessLevel: number,
	branches: number,
	shiftModeId: string?,
	employees: { any }
): StaffingEvaluation
	local sizeTier = WorkforceRequirements.GetSizeTier(businessLevel, branches)
	local shiftDef = WorkforceRequirements.GetShiftMode(shiftModeId)
	local reqs = WorkforceRequirements.ByIndustry[industry] or WorkforceRequirements.ByIndustry["Retail"]

	-- Count employees by role & compute average skill/reliability
	local roleCounts: { [string]: number } = {}
	local roleSkillSum: { [string]: number } = {}
	local totalOperational = 0
	local totalManagers = 0
	local managerSkillSum = 0

	for _, emp in ipairs(employees) do
		local rId = emp.RoleId
		local skill = emp.SkillLevel or 1
		local reliability = (emp.Reliability or 85) / 100
		local satFactor = 0.75 + ((emp.JobSatisfaction or 80) / 100) * 0.25
		local effectiveScore = (1 + (skill - 1) * 0.14) * reliability * satFactor

		roleCounts[rId] = (roleCounts[rId] or 0) + 1
		roleSkillSum[rId] = (roleSkillSum[rId] or 0) + effectiveScore

		if rId == "manager" then
			totalManagers += 1
			managerSkillSum += effectiveScore
		else
			totalOperational += 1
		end
	end

	-- Evaluate required operational roles scaled by business size & shift hours
	local totalReqNeeded = 0
	local totalReqFilled = 0
	local skillBonusAccum = 0
	local missingRoles: { string } = {}

	for _, req in ipairs(reqs) do
		local needed = math.max(1, math.floor(req.MinCount * sizeTier.StaffScale * shiftDef.StaffMultiplier + 0.5))
		local have = roleCounts[req.RoleId] or 0
		totalReqNeeded += needed
		local filled = math.min(needed, have)
		totalReqFilled += filled
		if have < needed then
			table.insert(missingRoles, req.RoleId)
		end
		if have > 0 then
			local avgSkillScore = (roleSkillSum[req.RoleId] or have) / have
			skillBonusAccum += (filled / needed) * (avgSkillScore - 1)
		end
	end

	-- Operational coverage: solo owner without staff operates at 22% baseline (slow manual work)
	local rawCoverage = if totalReqNeeded > 0 then (totalReqFilled / totalReqNeeded) else 1.0
	local operationalCoverage = math.clamp(0.22 + rawCoverage * 0.78, 0.22, 1.0)

	-- CRITICAL ANTI-EXPLOIT RULE: Managers CANNOT replace missing operational workers!
	-- If totalOperational == 0, ManagerBonusMult is strictly 1.0 (0% boost)!
	local managerBonusMult = 1.0
	if totalManagers > 0 and totalOperational > 0 and rawCoverage > 0 then
		local avgMgrScore = managerSkillSum / totalManagers
		-- Diminishing returns: max +35% coordination boost, scaled strictly by rawCoverage
		local rawMgrLift = math.min(0.35, (0.14 * math.min(totalManagers, 2) + (avgMgrScore - 1) * 0.12))
		managerBonusMult = 1.0 + (rawMgrLift * rawCoverage)
	end

	-- Shift demand bonus only pays off if shift coverage is reasonably met; understaffed 24h hurts efficiency
	local shiftCoverageMult = if rawCoverage >= 0.75
		then shiftDef.DemandBonusMult
		else (0.72 + rawCoverage * (shiftDef.DemandBonusMult - 0.72))

	-- Skill quality lift (gradual, capped so a single cheap upgrade never breaks the game)
	local skillLift = 1.0 + math.clamp(skillBonusAccum * 0.18, -0.15, 0.35)

	-- Detect overstaffing (excess redundant employees above recommended capacity)
	local recommendedTotal = totalReqNeeded + math.max(1, math.floor(sizeTier.StaffScale))
	local overstaffed = math.max(0, (totalOperational + totalManagers) - recommendedTotal)

	local effectiveMult = operationalCoverage * managerBonusMult * shiftCoverageMult * skillLift

	return {
		SizeTierName = sizeTier.Name,
		OperationalCoverage = math.floor(operationalCoverage * 100 + 0.5) / 100,
		ManagerBonusMult = math.floor(managerBonusMult * 100 + 0.5) / 100,
		ShiftCoverageMult = math.floor(shiftCoverageMult * 100 + 0.5) / 100,
		OverstaffedCount = overstaffed,
		MissingRoles = missingRoles,
		EffectiveWorkforceMult = math.floor(effectiveMult * 100 + 0.5) / 100,
		RecommendedTotalStaff = recommendedTotal,
		ActiveOperationalStaff = totalOperational,
		ActiveManagers = totalManagers,
	}
end

--[[
	Computes a realistic Profit & Loss (P&L) breakdown for a business.
	Businesses CAN lose money (NetProfitPerSec < 0) if overstaffed, understocked, or poorly managed.
]]
function WorkforceRequirements.ComputeBusinessPnL(
	grossRevPerSec: number,
	baseExpensePerSec: number,
	allocatedWagesPerSec: number,
	businessLevel: number,
	branches: number,
	valuation: number,
	shiftModeId: string?
): BusinessPnL
	local sizeTier = WorkforceRequirements.GetSizeTier(businessLevel, branches)
	local shiftDef = WorkforceRequirements.GetShiftMode(shiftModeId)

	local rentAndUtilities = (baseExpensePerSec + businessLevel * WorkforceRequirements.UtilityBasePerLevel) * sizeTier.OverheadMult * shiftDef.UtilityCostMult
	local maintenanceAndIns = (valuation * WorkforceRequirements.InsuranceRateOfValuation) * (1 + branches * 0.35)
	local preTaxProfit = grossRevPerSec - (allocatedWagesPerSec + rentAndUtilities + maintenanceAndIns)
	local taxPerSec = if preTaxProfit > 0 then (preTaxProfit * WorkforceRequirements.CorporateTaxRate) else 0
	local totalExp = allocatedWagesPerSec + rentAndUtilities + maintenanceAndIns + taxPerSec
	local netProfit = grossRevPerSec - totalExp
	local marginPct = if grossRevPerSec > 0 then math.floor((netProfit / grossRevPerSec) * 1000 + 0.5) / 10 else 0

	return {
		GrossRevenuePerSec = math.floor(grossRevPerSec * 10 + 0.5) / 10,
		WagesPerSec = math.floor(allocatedWagesPerSec * 10 + 0.5) / 10,
		RentAndUtilitiesPerSec = math.floor(rentAndUtilities * 10 + 0.5) / 10,
		MaintenanceAndInsurancePerSec = math.floor(maintenanceAndIns * 10 + 0.5) / 10,
		TaxPerSec = math.floor(taxPerSec * 10 + 0.5) / 10,
		TotalExpensesPerSec = math.floor(totalExp * 10 + 0.5) / 10,
		NetProfitPerSec = math.floor(netProfit * 10 + 0.5) / 10,
		ProfitMarginPct = marginPct,
	}
end

return WorkforceRequirements
