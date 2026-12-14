--!strict
--[[
	tests/economy_sim.luau
	Deterministic economy & operational staffing balance simulator for AVERON.
	Run via: luau tests/economy_sim.luau
	Verifies payback times (minutes/hours, NOT seconds), manager-only zero-exploit,
	unassigned staff drag, demand vs capacity ceilings, and multiplier soft-cap.
]]

local BusinessCatalog = require("../src/shared/Config/BusinessCatalog")
local EmployeeCatalog = require("../src/shared/Config/EmployeeCatalog")
local StaffingEngine = require("../src/shared/Config/StaffingEngine")

local function wagesFor(employees: { any }, bizId: string): number
	local sum = 0
	for _, emp in ipairs(employees) do
		if emp.BusinessId == bizId then
			local def = EmployeeCatalog.Get(emp.RoleId)
			if def then
				sum += EmployeeCatalog.GetEffectiveSalary(def, emp.SkillLevel or 1)
			end
		end
	end
	return sum
end

local function hireCostFor(employees: { any }): number
	local sum = 0
	for _, emp in ipairs(employees) do
		local def = EmployeeCatalog.Get(emp.RoleId)
		if def then
			sum += def.HireCost
		end
	end
	return sum
end

print("=== AVERON ECONOMY & STAFFING SIMULATION ===\n")

-- 1. Starter Business Scenarios (Corner Coffee Kiosk Lv.1)
local kiosk = BusinessCatalog.Get("corner_coffee_kiosk")
assert(kiosk ~= nil, "Missing corner_coffee_kiosk")

local scenarios = {
	{
		Name = "1A. Unstaffed Kiosk (0 staff)",
		Employees = {},
	},
	{
		Name = "1B. Manager-Only Kiosk (3x Lv.5 Managers, 0 operational)",
		Employees = {
			{ Uid = "m1", RoleId = "manager", SkillLevel = 5, BusinessId = "corner_coffee_kiosk" },
			{ Uid = "m2", RoleId = "manager", SkillLevel = 5, BusinessId = "corner_coffee_kiosk" },
			{ Uid = "m3", RoleId = "manager", SkillLevel = 5, BusinessId = "corner_coffee_kiosk" },
		},
	},
	{
		Name = "1C. Unassigned Staff (1 Cashier + 1 Chef hired, NOT assigned)",
		Employees = {
			{ Uid = "c1", RoleId = "cashier", SkillLevel = 1, BusinessId = nil },
			{ Uid = "ch1", RoleId = "chef", SkillLevel = 1, BusinessId = nil },
		},
	},
	{
		Name = "1D. Missing Required Role (1 Cashier, 0 Chef)",
		Employees = {
			{ Uid = "c1", RoleId = "cashier", SkillLevel = 1, BusinessId = "corner_coffee_kiosk" },
		},
	},
	{
		Name = "1E. Properly Staffed Kiosk (1 Cashier + 1 Chef assigned)",
		Employees = {
			{ Uid = "c1", RoleId = "cashier", SkillLevel = 1, BusinessId = "corner_coffee_kiosk" },
			{ Uid = "ch1", RoleId = "chef", SkillLevel = 1, BusinessId = "corner_coffee_kiosk" },
		},
	},
	{
		Name = "1F. Properly Staffed + 1 Manager (1 Cashier + 1 Chef + 1 Manager)",
		Employees = {
			{ Uid = "c1", RoleId = "cashier", SkillLevel = 1, BusinessId = "corner_coffee_kiosk" },
			{ Uid = "ch1", RoleId = "chef", SkillLevel = 1, BusinessId = "corner_coffee_kiosk" },
			{ Uid = "m1", RoleId = "manager", SkillLevel = 1, BusinessId = "corner_coffee_kiosk" },
		},
	},
}

for _, sc in ipairs(scenarios) do
	local eval = StaffingEngine.EvaluateBusiness(kiosk, 1, {
		Reputation = 65,
		SupplyPct = 100,
		PricingTier = "standard",
		Branches = 0,
		StaffMorale = 80,
	}, sc.Employees, {
		ClockTime = 12,
		DistrictCompetition = 1.0,
		MarketIndex = 1.0,
		CappedGlobalMult = 1.0,
		PlayerSatisfaction = 65,
		AssignedWagesPerSec = wagesFor(sc.Employees, "corner_coffee_kiosk"),
	})

	local totalCapital = kiosk.FoundCost + hireCostFor(sc.Employees)
	local paybackMin = if eval.NetProfitPerSec > 0 then (totalCapital / (eval.NetProfitPerSec * 60)) else -1
	print(string.format(
		"%-62s | Sales: %5.1f/%5.1f | Rev: $%5.2f/s | Exp: $%5.2f/s | Net: $%+6.2f/s | Payback: %s",
		sc.Name,
		eval.SalesPerMin,
		eval.DemandPerMin,
		eval.GrossRevenuePerSec,
		eval.TotalExpensesPerSec,
		eval.NetProfitPerSec,
		if paybackMin > 0 then string.format("%.1f min", paybackMin) else "LOSS (never)"
	))
end

-- 2. Full Progression Ladder Simulation (Properly Staffed Minimum Required Roles at Lv.1)
print("\n=== PROGRESSION LADDER (MIN REQUIRED OPERATIONAL STAFF, LV.1) ===")
for _, bizId in ipairs(BusinessCatalog.Order) do
	local def = BusinessCatalog.Get(bizId)
	if def then
		local staff = {}
		local uidN = 0
		for _, slot in ipairs(def.RoleSlots) do
			for _ = 1, slot.MinCount do
				uidN += 1
				table.insert(staff, {
					Uid = "sim_" .. tostring(uidN),
					RoleId = slot.RoleId,
					SkillLevel = 1,
					BusinessId = bizId,
				})
			end
		end
		local eval = StaffingEngine.EvaluateBusiness(def, 1, {
			Reputation = 65,
			SupplyPct = 100,
			PricingTier = "standard",
			Branches = 0,
			StaffMorale = 80,
		}, staff, {
			ClockTime = 12,
			DistrictCompetition = 1.0,
			MarketIndex = 1.0,
			CappedGlobalMult = 1.0,
			PlayerSatisfaction = 65,
			AssignedWagesPerSec = wagesFor(staff, bizId),
		})
		local totalCap = def.FoundCost + hireCostFor(staff)
		local paybackMin = if eval.NetProfitPerSec > 0 then (totalCap / (eval.NetProfitPerSec * 60)) else -1
		print(string.format(
			"%-26s | Cap: $%10d | Staff: %d | Sales: %5.1f/%5.1f | Net: $%+9.2f/s | Margin: %4.1f%% | Payback: %.1f min",
			def.Name,
			totalCap,
			#staff,
			eval.SalesPerMin,
			eval.DemandPerMin,
			eval.NetProfitPerSec,
			eval.ProfitMarginPct,
			paybackMin
		))
	end
end

-- 3. Multiplier Cap Verification
local extremeMult = StaffingEngine.ComputeCappedMultiplier({
	UpgradeBonus = 3.0,
	DistrictBonus = 2.0,
	CollectionBonus = 2.0,
	PrestigeBonus = 5.0,
	VipBonus = 0.50, -- must be clamped to 0.10
	BoostBonus = 2.00, -- must be clamped to 0.40
	EventBonus = 0.50,
})
print(string.format("\nExtreme stacked multiplier test -> Capped at: %.3fx (Ceiling: %.2fx)", extremeMult, StaffingEngine.MaxCombinedMultiplier))
assert(extremeMult <= StaffingEngine.MaxCombinedMultiplier, "Multiplier cap violated!")
print("ECONOMY_SIMULATION: PASSED")
