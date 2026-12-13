--!strict
--[[
	tests/run_tests.luau
	Standalone Luau unit test suite executed directly via the `luau` CLI.
	Tests shared configs, formatting, grid math, signal behavior, and
	economy/catalog invariants without requiring Roblox Studio.
]]

local GameConfig = require("../src/shared/Config/GameConfig")
local BusinessCatalog = require("../src/shared/Config/BusinessCatalog")
local BuildCatalog = require("../src/shared/Config/BuildCatalog")
local UpgradeCatalog = require("../src/shared/Config/UpgradeCatalog")
local EmployeeCatalog = require("../src/shared/Config/EmployeeCatalog")
local DistrictCatalog = require("../src/shared/Config/DistrictCatalog")
local BuildTemplates = require("../src/shared/Config/BuildTemplates")
local CollectionCatalog = require("../src/shared/Config/CollectionCatalog")
local QuestCatalog = require("../src/shared/Config/QuestCatalog")
local MonetisationCatalog = require("../src/shared/Config/MonetisationCatalog")
local HousingCatalog = require("../src/shared/Config/HousingCatalog")
local CareerCatalog = require("../src/shared/Config/CareerCatalog")
local PlayerDataMigration = require("../src/shared/Utils/PlayerDataMigration")
local Formatters = require("../src/shared/Utils/Formatters")
local GridMath = require("../src/shared/Utils/GridMath")
local Signal = require("../src/shared/Utils/Signal")

local passed = 0
local failed = 0

local function test(name: string, fn: () -> ())
	local ok, err = pcall(fn)
	if ok then
		passed += 1
		print("[PASS] " .. name)
	else
		failed += 1
		print("[FAIL] " .. name .. " -> " .. tostring(err))
	end
end

local function assertEq(actual: any, expected: any, msg: string?)
	if actual ~= expected then
		error(string.format("%s: expected %s, got %s", msg or "assertEq", tostring(expected), tostring(actual)))
	end
end

local function assertTrue(cond: boolean, msg: string?)
	if not cond then
		error(msg or "expected true, got false")
	end
end

-- 1. Formatters tests
test("Formatters.Currency formats small, comma, K, M, B, T values", function()
	assertEq(Formatters.Currency(0), "$0")
	assertEq(Formatters.Currency(500), "$500")
	assertEq(Formatters.Currency(9999), "$9,999")
	assertEq(Formatters.Currency(12500), "$12.50K")
	assertEq(Formatters.Currency(2500000), "$2.50M")
	assertEq(Formatters.Currency(1500000000), "$1.50B")
	assertEq(Formatters.Currency(3250000000000), "$3.25T")
	assertEq(Formatters.Currency(0 / 0), "$0", "NaN guard")
end)

test("Formatters.CurrencyPerSec formats positive and negative rates", function()
	assertEq(Formatters.CurrencyPerSec(12), "+$12/s")
	assertEq(Formatters.CurrencyPerSec(-2.5), "-$2.5/s")
	assertEq(Formatters.CurrencyPerSec(15000), "+$15.00K/s")
end)

test("Formatters.Duration formats seconds, minutes, and hours", function()
	assertEq(Formatters.Duration(45), "45s")
	assertEq(Formatters.Duration(125), "2m 5s")
	assertEq(Formatters.Duration(3661), "1h 1m")
end)

-- 2. GridMath tests
test("GridMath.Snap rounds cleanly to nearest grid step", function()
	assertEq(GridMath.Snap(0, 4), 0)
	assertEq(GridMath.Snap(2.1, 4), 4)
	assertEq(GridMath.Snap(-2.1, 4), -4)
	assertEq(GridMath.Snap(5.4, 1), 5)
end)

test("GridMath.NormalizeRotation normalizes arbitrary angles to 0/90/180/270", function()
	assertEq(GridMath.NormalizeRotation(0), 0)
	assertEq(GridMath.NormalizeRotation(90), 90)
	assertEq(GridMath.NormalizeRotation(360), 0)
	assertEq(GridMath.NormalizeRotation(-90), 270)
	assertEq(GridMath.NormalizeRotation(450), 90)
end)

test("GridMath.IsInsidePlotBounds enforces boundaries with rotation", function()
	-- 80x80 plot => half extents are [-40, 40]
	-- 8x10x1 wall at X=36, Z=0, rot=0 => X in [32, 40], valid
	assertTrue(GridMath.IsInsidePlotBounds(36, 0, 0, 8, 10, 1, 0, 80, 80, 48), "Flush inside east edge")
	-- Move 1 stud past east edge => invalid
	assertTrue(not GridMath.IsInsidePlotBounds(37, 0, 0, 8, 10, 1, 0, 80, 80, 48), "Past east edge")
	-- Rotate 90 degrees => effective X is 1, Z is 8 => X=39.5 is valid!
	assertTrue(GridMath.IsInsidePlotBounds(39.5, 0, 0, 8, 10, 1, 90, 80, 80, 48), "Rotated flush inside")
	-- Exceed height limit => invalid
	assertTrue(not GridMath.IsInsidePlotBounds(0, 40, 0, 8, 10, 1, 0, 80, 80, 48), "Exceeds max height")
	-- Below ground => invalid
	assertTrue(not GridMath.IsInsidePlotBounds(0, -1, 0, 8, 10, 1, 0, 80, 80, 48), "Below plot surface")
end)

test("GridMath.BoxesOverlap detects overlap and allows flush adjacency", function()
	assertTrue(GridMath.BoxesOverlap(0, 0, 0, 8, 10, 1, 4, 0, 0, 8, 10, 1), "Overlapping walls")
	assertTrue(not GridMath.BoxesOverlap(0, 0, 0, 8, 10, 1, 8, 0, 0, 8, 10, 1), "Flush side-by-side walls")
	assertTrue(not GridMath.BoxesOverlap(0, 0, 0, 8, 10, 8, 0, 10, 0, 8, 10, 8), "Stacked flush vertically")
end)

-- 3. Config & Catalog integrity tests
test("GameConfig ranks progress monotonically from Entrepreneur to Global Tycoon", function()
	local r1, n1 = GameConfig.GetRankForNetWorth(0)
	assertEq(r1.Name, "Entrepreneur")
	assertTrue(n1 ~= nil and n1.Name == "Business Owner")

	local r2 = GameConfig.GetRankForNetWorth(5000)
	assertEq(r2.Name, "Business Owner")

	local r3 = GameConfig.GetRankForNetWorth(1000000)
	assertEq(r3.Name, "Millionaire")

	local r4 = GameConfig.GetRankForNetWorth(1000000000)
	assertEq(r4.Name, "Billionaire")

	local r5, n5 = GameConfig.GetRankForNetWorth(100000000000)
	assertEq(r5.Name, "Global Tycoon")
	assertEq(n5, nil)
end)

test("BusinessCatalog starter businesses are affordable and scale strictly upward", function()
	local coffee = BusinessCatalog.Get("corner_coffee_kiosk")
	assertTrue(coffee ~= nil, "Corner Coffee Kiosk must exist")
	if coffee then
		assertTrue(coffee.FoundCost <= GameConfig.Economy.StartingCash, "First business must be affordable with starting cash")
		local rev1 = BusinessCatalog.GetRevenuePerSec(coffee, 1, 1)
		local rev2 = BusinessCatalog.GetRevenuePerSec(coffee, 2, 1)
		local exp1 = BusinessCatalog.GetExpensePerSec(coffee, 1)
		assertTrue(rev1 > exp1, "Level 1 business must be profitable")
		assertTrue(rev2 > rev1, "Upgrading must increase revenue")
		assertTrue(BusinessCatalog.GetUpgradeCost(coffee, 2) > BusinessCatalog.GetUpgradeCost(coffee, 1), "Upgrade costs scale")
		assertEq(BusinessCatalog.GetUpgradeCost(coffee, coffee.MaxLevel), 0, "Max level upgrade cost is 0")
	end
end)

test("BuildCatalog every ordered item exists with valid dimensions and positive cost", function()
	assertTrue(#BuildCatalog.Order >= 10, "Catalogue should have at least 10 starter items")
	for _, id in ipairs(BuildCatalog.Order) do
		local def = BuildCatalog.Get(id)
		assertTrue(def ~= nil, "Missing BuildCatalog item: " .. id)
		if def then
			assertTrue(def.Cost > 0, "Cost must be positive: " .. id)
			assertTrue(def.SizeX > 0 and def.SizeY > 0 and def.SizeZ > 0, "Dimensions must be positive: " .. id)
		end
	end
end)

test("UpgradeCatalog multiplier and valuation bonus stack accurately", function()
	assertEq(UpgradeCatalog.GetTotalMultiplier({}), 1)
	local mult = UpgradeCatalog.GetTotalMultiplier({ brand_identity = true, pos_automation = true })
	assertTrue(math.abs(mult - 1.40) < 0.0001, "15% + 25% should equal 1.40x")
	assertEq(UpgradeCatalog.GetTotalValuationBonus({ brand_identity = true }), 750)
end)

-- 4. Signal utility tests
test("Signal fires connected listeners and respects Disconnect", function()
	local sig = Signal.new()
	local total = 0
	local conn = sig:Connect(function(n: number)
		total += n
	end)
	sig:Fire(5)
	sig:Fire(7)
	assertEq(total, 12)
	conn:Disconnect()
	sig:Fire(100)
	assertEq(total, 12, "Disconnected listener must not run")
end)

-- 5. Phase 2 EmployeeCatalog tests
test("EmployeeCatalog defines all 8 required roles with valid costs and scaling", function()
	assertEq(#EmployeeCatalog.Order, 8, "Must have exactly 8 employee roles")
	local expectedRoles = { "cashier", "assistant", "chef", "cleaner", "manager", "engineer", "security", "delivery_worker" }
	for _, roleId in ipairs(expectedRoles) do
		local def = EmployeeCatalog.Get(roleId)
		assertTrue(def ~= nil, "Missing role: " .. roleId)
		if def then
			assertTrue(def.HireCost > 0 and def.SalaryPerSec > 0, "Costs/salary must be positive: " .. roleId)
			local p1 = EmployeeCatalog.GetEffectiveProductivityPct(def, 1)
			local p5 = EmployeeCatalog.GetEffectiveProductivityPct(def, 5)
			assertTrue(p5 > p1, "Productivity must scale with skill level: " .. roleId)
			local s1 = EmployeeCatalog.GetEffectiveSatisfaction(def, 1)
			local s5 = EmployeeCatalog.GetEffectiveSatisfaction(def, 5)
			assertTrue(s5 > s1, "Satisfaction must scale with skill level: " .. roleId)
			local c1 = EmployeeCatalog.GetTrainCost(def, 1)
			local c2 = EmployeeCatalog.GetTrainCost(def, 2)
			assertTrue(c2 > c1, "Training cost must scale: " .. roleId)
			assertEq(EmployeeCatalog.GetTrainCost(def, def.MaxSkillLevel), 0, "Max skill train cost is 0")
		end
	end
end)

test("UpgradeCatalog includes Phase 2 workforce and customer upgrades", function()
	assertTrue(#UpgradeCatalog.Order >= 6, "Should have at least 6 empire upgrades")
	assertTrue(UpgradeCatalog.Get("loyalty_app") ~= nil)
	assertTrue(UpgradeCatalog.Get("staff_academy") ~= nil)
	assertTrue(UpgradeCatalog.Get("express_checkout") ~= nil)
end)

-- 6. Phase 3 Industries, Districts & Templates tests
test("BusinessCatalog covers all 8 required industries and maps to valid districts", function()
	local requiredIndustries = {
		"Retail", "Food & Restaurants", "Entertainment", "Technology",
		"Real Estate", "Transport", "Hotels & Hospitality", "Manufacturing",
	}
	local found: { [string]: boolean } = {}
	for _, id in ipairs(BusinessCatalog.Order) do
		local def = BusinessCatalog.Get(id)
		assertTrue(def ~= nil, "Missing business: " .. id)
		if def then
			found[def.Industry] = true
			assertTrue(DistrictCatalog.Get(def.DistrictId) ~= nil, "Invalid DistrictId on " .. id)
		end
	end
	for _, ind in ipairs(requiredIndustries) do
		assertTrue(found[ind] == true, "Missing industry coverage: " .. ind)
	end
end)

test("DistrictCatalog defines all 7 districts with stacking revenue multipliers", function()
	assertEq(#DistrictCatalog.Order, 7, "Must have exactly 7 city districts")
	assertEq(DistrictCatalog.GetTotalRevenueMultiplier({ starter_district = true }), 1)
	local mult = DistrictCatalog.GetTotalRevenueMultiplier({
		starter_district = true,
		commercial_district = true,
		industrial_district = true,
	})
	assertTrue(math.abs(mult - 1.25) < 0.0001, "Commercial (+10%) + Industrial (+15%) = 1.25x")
end)

test("BuildCatalog has 20 items and BuildTemplates parts fit strictly inside plot bounds", function()
	assertEq(#BuildCatalog.Order, 20, "BuildCatalog should have 20 items")
	assertTrue(#BuildTemplates.Order >= 3, "Should have at least 3 building templates")
	for _, tplId in ipairs(BuildTemplates.Order) do
		local tpl = BuildTemplates.Get(tplId)
		assertTrue(tpl ~= nil, "Missing template: " .. tplId)
		if tpl then
			assertTrue(BuildTemplates.GetTotalCost(tpl) > 0, "Template cost must be positive")
			for _, part in ipairs(tpl.Parts) do
				local def = BuildCatalog.Get(part.ItemId)
				assertTrue(def ~= nil, "Template references invalid item: " .. part.ItemId)
				if def then
					assertTrue(
						GridMath.IsInsidePlotBounds(
							part.X, part.Y, part.Z,
							def.SizeX, def.SizeY, def.SizeZ,
							part.RotationY,
							GameConfig.Plots.SizeX, GameConfig.Plots.SizeZ, GameConfig.Plots.MaxBuildHeight
						),
						"Template part out of bounds: " .. tplId .. "/" .. part.ItemId
					)
				end
			end
		end
	end
end)

-- 7. Phase 4 CollectionCatalog tests
test("CollectionCatalog defines vehicles, luxury estates, trophies, and outfits with valid bonuses", function()
	assertEq(#CollectionCatalog.VehicleOrder, 5, "Must have 5 vehicles including yacht and jet")
	assertTrue(#CollectionCatalog.CollectionOrder >= 10, "Must have at least 10 luxury collectibles")
	for _, vid in ipairs(CollectionCatalog.VehicleOrder) do
		local def = CollectionCatalog.Get(vid)
		assertTrue(def ~= nil and def.Category == "Vehicle", "Invalid vehicle: " .. vid)
		if def then
			assertTrue(def.Cost > 0 and def.Valuation >= def.Cost, "Vehicle valuation check: " .. vid)
		end
	end
	local val = CollectionCatalog.GetTotalValuation({ ev_city_coupe = true, founders_trophy = true })
	assertEq(val, 4500)
	local mult = CollectionCatalog.GetTotalRevenueMultiplier({ ev_city_coupe = true, founders_trophy = true })
	assertTrue(math.abs(mult - 1.04) < 0.0001, "2% + 2% = 1.04x")
end)

-- 8. Phase 5 QuestCatalog, Daily Reward & Prestige tests
test("QuestCatalog defines valid quests, non-punishing daily cooldown, and prestige thresholds", function()
	assertTrue(#QuestCatalog.Order >= 8, "Should have at least 8 quests/achievements")
	for _, qId in ipairs(QuestCatalog.Order) do
		local def = QuestCatalog.Get(qId)
		assertTrue(def ~= nil, "Missing quest: " .. qId)
		if def then
			assertTrue(def.Target > 0 and def.RewardCash > 0, "Invalid quest target/reward: " .. qId)
		end
	end
	assertTrue(QuestCatalog.DailyRewardCooldownSeconds >= 3600, "Daily cooldown must be reasonable")
	assertEq(QuestCatalog.PrestigeMinNetWorth, 1000000, "Prestige unlocks at $1M Net Worth")
	assertEq(QuestCatalog.PrestigeBonusPerLevelPct, 50, "Each prestige level gives +50% permanent revenue")
end)

-- 9. Phase 6 MonetisationCatalog tests
test("MonetisationCatalog uses safe placeholder IDs (0) until owner approval and valid pricing", function()
	assertTrue(#MonetisationCatalog.Order >= 5, "Should define VIP, Builder Pack, Boost, and Currency Bundles")
	for _, id in ipairs(MonetisationCatalog.Order) do
		local def = MonetisationCatalog.Get(id)
		assertTrue(def ~= nil, "Missing shop product: " .. id)
		if def then
			assertEq(def.AssetId, 0, "Product ID must remain placeholder 0 until owner approves: " .. id)
			assertTrue(def.DisplayRobux > 0, "DisplayRobux must be positive: " .. id)
		end
	end
	assertEq(MonetisationCatalog.FindByAssetId(0), nil, "Placeholder ID 0 must never resolve as live product")
end)

-- 10. Phase 8 Deep QA Geometry & Security Invariant tests
test("All 11 businesses fit strictly inside 80x80 plot bounds with zero pairwise overlap", function()
	local defs = {}
	for _, id in ipairs(BusinessCatalog.Order) do
		local def = BusinessCatalog.Get(id)
		assertTrue(def ~= nil, "Missing business: " .. id)
		if def then
			assertTrue(
				GridMath.IsInsidePlotBounds(
					def.SlotOffset[1], 0, def.SlotOffset[2],
					def.FootprintX, 14, def.FootprintZ,
					0,
					GameConfig.Plots.SizeX, GameConfig.Plots.SizeZ, GameConfig.Plots.MaxBuildHeight
				),
				"Business footprint exceeds plot bounds: " .. id
			)
			table.insert(defs, def)
		end
	end
	for i = 1, #defs do
		for j = i + 1, #defs do
			local a, b = defs[i], defs[j]
			local overlaps = GridMath.BoxesOverlap(
				a.SlotOffset[1], 0, a.SlotOffset[2], a.FootprintX, 14, a.FootprintZ,
				b.SlotOffset[1], 0, b.SlotOffset[2], b.FootprintX, 14, b.FootprintZ
			)
			assertTrue(not overlaps, string.format("Businesses %s and %s overlap on plot!", a.Id, b.Id))
		end
	end
end)

test("RateLimits are positive integers for all registered server actions", function()
	for action, limit in pairs(GameConfig.RateLimits) do
		assertTrue(type(limit) == "number" and limit >= 1 and limit <= 30, "Invalid rate limit for " .. action)
	end
end)

-- 11. AVERON Prompt 2: Schema v6 -> v7 Migration, Housing & Career tests
test("AVERON new player starts with $1,000 Cash, $0 Bank, Starter Apartment, and Schema v7", function()
	local fresh = PlayerDataMigration.CreateDefaultData(1700000000)
	assertEq(fresh.SchemaVersion, 7, "SchemaVersion must be 7")
	assertEq(fresh.Cash, 1000, "New AVERON player must start with $1,000 Cash")
	assertEq(fresh.BankBalance, 0, "New player bank starts at $0")
	assertEq(fresh.Housing.CurrentHomeId, "starter_apartment", "Starts in starter_apartment")
	assertEq(fresh.ActiveCareerId, nil, "Starts with no career")
	assertEq(next(fresh.Businesses), nil, "Starts with no businesses")
end)

test("Non-destructive Schema v6 -> v7 migration preserves 100% of existing player progress", function()
	local mockV6 = {
		SchemaVersion = 6,
		Cash = 4250,
		LifetimeEarnings = 9800,
		PlaytimeSeconds = 3600,
		CustomersServed = 42,
		Businesses = {
			corner_coffee_kiosk = { Id = "corner_coffee_kiosk", Level = 4, FoundedAt = 1699000000, TotalEarned = 5100 },
		},
		Structures = {
			{ Uid = "uid-1", ItemId = "modern_wall", X = 4, Y = 0, Z = 8, RotationY = 90, CostPaid = 25 },
		},
		Employees = {
			{ Uid = "emp-1", RoleId = "cashier", Name = "Maya", SkillLevel = 3, HiredAt = 1699000100 },
		},
		Upgrades = { brand_identity = true },
		UnlockedDistricts = { starter_district = true, commercial_district = true },
		Collectibles = { founders_trophy = true },
		ClaimedQuests = { first_business = true },
		LastDailyClaimAt = 1699990000,
		DailyClaimCount = 3,
		PrestigeLevel = 2,
		ShowcaseLikes = 7,
		OwnedPasses = { vip_executive_pass = true },
		ProcessedReceipts = { ["receipt-abc"] = true },
		BoostExpiresAt = 0,
		FavouriteBuildItems = { modern_wall = true },
		CreatedAt = 1698000000,
		LastSavedAt = 1699995000,
	}

	local migrated = PlayerDataMigration.MigrateAndValidate(mockV6, 1700000000)
	assertEq(migrated.SchemaVersion, 7, "Upgraded to Schema v7")
	assertEq(migrated.Cash, 4250, "Existing v6 Cash preserved untouched")
	assertEq(migrated.LifetimeEarnings, 9800, "LifetimeEarnings preserved")
	assertEq(migrated.BankBalance, 0, "New BankBalance initialized cleanly to 0")
	assertEq(migrated.Businesses.corner_coffee_kiosk.Level, 4, "Existing business preserved")
	assertEq(#migrated.Structures, 1, "Existing structure preserved")
	assertEq(#migrated.Employees, 1, "Existing employee preserved")
	assertEq(migrated.Employees[1].SkillLevel, 3, "Employee skill preserved")
	assertTrue(migrated.Upgrades.brand_identity == true, "Upgrade preserved")
	assertTrue(migrated.UnlockedDistricts.commercial_district == true, "Unlocked district preserved")
	assertTrue(migrated.Collectibles.founders_trophy == true, "Collectible preserved")
	assertTrue(migrated.ClaimedQuests.first_business == true, "Claimed quest preserved")
	assertEq(migrated.PrestigeLevel, 2, "PrestigeLevel preserved")
	assertEq(migrated.ShowcaseLikes, 7, "ShowcaseLikes preserved")
	assertTrue(migrated.OwnedPasses.vip_executive_pass == true, "OwnedPass preserved")
	assertTrue(migrated.ProcessedReceipts["receipt-abc"] == true, "ProcessedReceipt preserved")
	assertEq(migrated.Housing.CurrentHomeId, "starter_apartment", "Default v7 housing assigned cleanly")
	assertEq(migrated.CreatedAt, 1698000000, "Original CreatedAt preserved")
end)

test("PlayerDataMigration safely sanitizes corrupt NaN/negative/invalid fields without crashing", function()
	local corrupt = {
		SchemaVersion = 6,
		Cash = 0 / 0,
		BankBalance = -500,
		Housing = { CurrentHomeId = "nonexistent_mansion", MissedRentCycles = -4 },
		ActiveCareerId = "fake_job",
	}
	local clean = PlayerDataMigration.MigrateAndValidate(corrupt, 1700000000)
	assertEq(clean.Cash, 1000, "NaN cash falls back safely")
	assertEq(clean.BankBalance, 0, "Negative bank balance clamped to 0")
	assertEq(clean.Housing.CurrentHomeId, "starter_apartment", "Invalid housing falls back safely")
	assertEq(clean.ActiveCareerId, nil, "Invalid career stripped safely")
end)

test("HousingCatalog guarantees free Community Shelter and fair Hardship Recovery Grant", function()
	assertEq(#HousingCatalog.Order, 5, "Must define 5 housing tiers")
	local shelter = HousingCatalog.Get("community_shelter")
	assertTrue(shelter ~= nil and shelter.RentPerCycle == 0 and shelter.CanRent, "Shelter must be free & accessible")
	assertTrue(HousingCatalog.HardshipGrantCash >= 200, "Hardship recovery grant must be meaningful")
	local starter = HousingCatalog.Get("starter_apartment")
	assertTrue(starter ~= nil and starter.RentPerCycle < GameConfig.Economy.StartingCash, "Starter apartment rent affordable")
end)

test("CareerCatalog defines 6 playable careers (5 ranks each) and 4 combinable side hustles", function()
	assertEq(#CareerCatalog.CareerOrder, 6, "Must define 6 Phase 3 Wave 1 careers")
	for _, cId in ipairs(CareerCatalog.CareerOrder) do
		local def = CareerCatalog.GetCareer(cId)
		assertTrue(def ~= nil, "Missing career: " .. cId)
		if def then
			assertEq(#def.Ranks, 5, "Each career must have 5 ranks: " .. cId)
			assertTrue(CareerCatalog.GetShiftPay(def, 5) > CareerCatalog.GetShiftPay(def, 1), "Pay scales with rank: " .. cId)
		end
	end
	assertEq(#CareerCatalog.SideHustleOrder, 4, "Must define 4 Phase 3 Wave 1 side hustles")
	for _, hId in ipairs(CareerCatalog.SideHustleOrder) do
		local def = CareerCatalog.GetSideHustle(hId)
		assertTrue(def ~= nil, "Missing hustle: " .. hId)
		if def then
			assertTrue(CareerCatalog.GetHustlePayout(def, 10) > CareerCatalog.GetHustlePayout(def, 1), "Hustle scales: " .. hId)
		end
	end
end)

print(string.format("\n=== TEST SUMMARY: %d passed, %d failed ===", passed, failed))
if failed > 0 then
	error("One or more tests failed!")
end
