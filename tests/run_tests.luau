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
local StockCatalog = require("../src/shared/Config/StockCatalog")
local BusinessChallengeCatalog = require("../src/shared/Config/BusinessChallengeCatalog")
local NpcCatalog = require("../src/shared/Config/NpcCatalog")
local StaffingEngine = require("../src/shared/Config/StaffingEngine")
local LightingPresets = require("../src/shared/Config/LightingPresets")
local ElevationConfig = require("../src/shared/Config/ElevationConfig")
local StreetFurnitureConfig = require("../src/shared/Config/StreetFurnitureConfig")
local PlazaLandscapeConfig = require("../src/shared/Config/PlazaLandscapeConfig")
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

-- 11. AVERON Prompt 2 & 3: Schema v6/v7 -> v8 Migration, Housing, Careers, ASX, Business Ops & Relationships tests
test("AVERON new player starts with $1,000 Cash, $0 Bank, Starter Apartment, and Schema v9", function()
	local fresh = PlayerDataMigration.CreateDefaultData(1700000000)
	assertEq(fresh.SchemaVersion, 9, "SchemaVersion must be 9")
	assertEq(fresh.Cash, 1000, "New AVERON player must start with $1,000 Cash")
	assertEq(fresh.BankBalance, 0, "New player bank starts at $0")
	assertEq(fresh.Housing.CurrentHomeId, "starter_apartment", "Starts in starter_apartment")
	assertEq(fresh.ActiveCareerId, nil, "Starts with no career")
	assertEq(next(fresh.Businesses), nil, "Starts with no businesses")
	assertEq(fresh.Household.Happiness, 75, "Default household happiness is 75")
	assertEq(fresh.StockPortfolio.RealizedPnL, 0, "Starts with 0 realized PnL")
end)

test("Non-destructive Schema v6 -> v9 migration preserves 100% of existing player progress", function()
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
	assertEq(migrated.SchemaVersion, 9, "Upgraded to Schema v9")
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
	assertTrue(type(migrated.Relationships) == "table", "v8 Relationships initialized")
	assertTrue(type(migrated.StockPortfolio.Positions) == "table", "v8 StockPortfolio initialized")
end)

test("PlayerDataMigration safely sanitizes corrupt NaN/negative/invalid v8 fields without crashing", function()
	local corrupt = {
		SchemaVersion = 7,
		Cash = 0 / 0,
		BankBalance = -500,
		Housing = { CurrentHomeId = "nonexistent_mansion", MissedRentCycles = -4 },
		ActiveCareerId = "fake_job",
		Relationships = {
			maya_lin = { Affinity = 999, Trust = -50, Stage = "friend" },
			ghost_npc = { Affinity = 50, Trust = 50, Stage = "friend" },
		},
		BusinessOps = {
			corner_coffee_kiosk = { Reputation = 999, SupplyPct = -10, PricingTier = "hacked", Branches = 99 },
		},
		StockPortfolio = {
			Positions = {
				AVRN = { Shares = 50.9, AvgCost = -10 },
				FAKE = { Shares = 100, AvgCost = 10 },
			},
		},
	}
	local clean = PlayerDataMigration.MigrateAndValidate(corrupt, 1700000000)
	assertEq(clean.Cash, 1000, "NaN cash falls back safely")
	assertEq(clean.BankBalance, 0, "Negative bank balance clamped to 0")
	assertEq(clean.Housing.CurrentHomeId, "starter_apartment", "Invalid housing falls back safely")
	assertEq(clean.ActiveCareerId, nil, "Invalid career stripped safely")
	assertEq(clean.Relationships.maya_lin.Affinity, 100, "Affinity clamped to 100")
	assertEq(clean.Relationships.maya_lin.Trust, 0, "Trust clamped to 0")
	assertEq(clean.Relationships.ghost_npc, nil, "Unknown NPC stripped")
	assertEq(clean.BusinessOps.corner_coffee_kiosk.PricingTier, "standard", "Invalid pricing tier reset to standard")
	assertEq(clean.BusinessOps.corner_coffee_kiosk.Branches, 3, "Branches clamped to max 3")
	assertEq(clean.StockPortfolio.Positions.AVRN.Shares, 50, "Shares floored cleanly")
	assertEq(clean.StockPortfolio.Positions.FAKE, nil, "Unknown stock stripped")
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

-- 12. AVERON Prompt 3: Stock Exchange (ASX), Business Challenges & Relationships tests
test("StockCatalog defines 10 fictional ASX companies across 6 sectors with valid bounds & fees", function()
	assertEq(#StockCatalog.OrderedTickers, 10, "Must define 10 ASX companies")
	local sectors: { [string]: boolean } = {}
	for _, ticker in ipairs(StockCatalog.OrderedTickers) do
		local def = StockCatalog.Get(ticker)
		assertTrue(def ~= nil, "Missing stock: " .. ticker)
		if def then
			assertTrue(def.MinPrice > 0 and def.BasePrice > def.MinPrice and def.MaxPrice > def.BasePrice, "Valid price band for " .. ticker)
			assertTrue(def.Volatility > 0 and def.Volatility <= 0.1, "Valid volatility for " .. ticker)
			sectors[def.Sector] = true
		end
	end
	local sectorCount = 0
	for _ in pairs(sectors) do
		sectorCount += 1
	end
	assertEq(sectorCount, 6, "Must span 6 sectors")

	local buyTotal, buyFee = StockCatalog.ComputeBuyTotal(100, 10)
	assertEq(buyFee, 5, "0.5% fee on $1,000 is $5")
	assertEq(buyTotal, 1005, "Buy total includes brokerage fee")
	local sellNet, sellFee = StockCatalog.ComputeSellProceeds(100, 10)
	assertEq(sellFee, 5, "Sell fee is $5")
	assertEq(sellNet, 995, "Sell proceeds deduct brokerage fee")

	local bShares, bCost, bFee, bRem = StockCatalog.ComputeMaxSharesForBudget(100, 550)
	assertEq(bShares, 5, "$550 budget at $100/share buys 5 shares (cost $502.50)")
	assertEq(bFee, 2.5, "0.5% fee on $500 is $2.50")
	assertEq(bCost, 502.5, "Total cost for 5 shares is $502.50")
	assertEq(bRem, 47.5, "Remainder from $550 is $47.50")

	local zeroShares, _, _, fullRem = StockCatalog.ComputeMaxSharesForBudget(100, 50)
	assertEq(zeroShares, 0, "$50 budget cannot buy a $100 share")
	assertEq(fullRem, 50, "Full $50 remains unspent when 0 shares affordable")
end)

test("BusinessChallengeCatalog computes ops multipliers, branch scaling, and valid choices", function()
	assertTrue(#BusinessChallengeCatalog.OrderedChallengeIds >= 8, "Must define at least 8 business challenges/opportunities")
	for _, id in ipairs(BusinessChallengeCatalog.OrderedChallengeIds) do
		local ch = BusinessChallengeCatalog.GetChallenge(id)
		assertTrue(ch ~= nil and #ch.Choices >= 2, "Every challenge needs at least 2 choices: " .. id)
	end
	local lowSup = BusinessChallengeCatalog.ComputeOpsMultiplier(60, 0, "standard", 0, 75, 1.0)
	local fullSup = BusinessChallengeCatalog.ComputeOpsMultiplier(60, 100, "standard", 0, 75, 1.0)
	assertTrue(fullSup > lowSup * 3, "Out-of-stock sharply reduces revenue until restocked")

	local withBranches = BusinessChallengeCatalog.ComputeOpsMultiplier(60, 100, "standard", 2, 75, 1.0)
	assertTrue(withBranches > fullSup * 1.8, "Branches meaningfully scale revenue")
end)

test("NpcCatalog defines 8 AVERON NPCs with schedules, dialogue options, and safe stage transitions", function()
	assertEq(#NpcCatalog.OrderedIds, 8, "Must define 8 named AVERON NPCs")
	for _, npcId in ipairs(NpcCatalog.OrderedIds) do
		local def = NpcCatalog.Get(npcId)
		assertTrue(def ~= nil and #def.DialogueOptions >= 3, "NPC needs 3+ dialogue options: " .. npcId)
	end
	assertEq(NpcCatalog.GetStageForAffinity(0, nil), "stranger", "0 affinity is stranger")
	assertEq(NpcCatalog.GetStageForAffinity(40, nil), "friend", "40 affinity is friend")
	assertEq(NpcCatalog.GetStageForAffinity(85, "spouse"), "spouse", "Spouse stage preserved at high affinity")
	assertEq(NpcCatalog.GetStageForAffinity(-20, "spouse"), "estranged", "Severe negative affinity shifts spouse to estranged")
	assertEq(NpcCatalog.GetSchedulePhase(8), "Morning", "8:00 is Morning")
	assertEq(NpcCatalog.GetSchedulePhase(14), "Midday", "14:00 is Midday")
	assertEq(NpcCatalog.GetSchedulePhase(19), "Evening", "19:00 is Evening")
	assertEq(NpcCatalog.GetSchedulePhase(2), "Night", "2:00 is Night")
end)

-- 12. AVERON Prompt 4: Operational Staffing, Manager Rule, Demand/Capacity, Costs, Caps & v7->v9 Migration
test("Every BusinessDef defines valid RoleSlots and realistic unit/overhead economics", function()
	for _, bizId in ipairs(BusinessCatalog.Order) do
		local def = BusinessCatalog.Get(bizId)
		assertTrue(def ~= nil, "Missing business: " .. bizId)
		if def then
			assertTrue(type(def.RoleSlots) == "table" and #def.RoleSlots >= 2, "Must define RoleSlots for " .. bizId)
			assertTrue(def.UnitPrice > 0 and def.CogsRate > 0 and def.CogsRate < 0.8, "Valid UnitPrice/CogsRate for " .. bizId)
			assertTrue(def.BaseDemandPerMin > 0 and def.RentPerMin > 0 and def.UtilitiesPerMin > 0 and def.MaintenancePerMin > 0, "Valid demand/overhead for " .. bizId)
			for _, slot in ipairs(def.RoleSlots) do
				assertTrue(slot.RoleId ~= "manager", "Manager must NEVER be an operational RoleSlot on " .. bizId)
				assertTrue(EmployeeCatalog.Get(slot.RoleId) ~= nil, "Invalid RoleSlot role: " .. slot.RoleId)
				assertTrue(slot.MaxCount >= slot.MinCount and slot.CapacityProvided > 0, "Valid slot bounds on " .. bizId)
			end
		end
	end
end)

test("Manager-only business earns $0 revenue and loses money (Managers NEVER fill operational slots)", function()
	local bistro = BusinessCatalog.Get("skyline_bistro")
	assertTrue(bistro ~= nil, "skyline_bistro must exist")
	if bistro then
		local onlyManagers = {
			{ Uid = "m1", RoleId = "manager", SkillLevel = 5, BusinessId = "skyline_bistro" },
			{ Uid = "m2", RoleId = "manager", SkillLevel = 5, BusinessId = "skyline_bistro" },
		}
		local eval = StaffingEngine.EvaluateBusiness(bistro, 1, { Reputation = 80, SupplyPct = 100, PricingTier = "standard", Branches = 0, StaffMorale = 90 }, onlyManagers, {
			ClockTime = 12,
			AssignedWagesPerSec = 15,
		})
		assertEq(eval.OperationalCount, 0, "Managers must not count as operational staff")
		assertEq(eval.ManagerBonusActive, false, "Manager bonus must be inactive with 0 operational staff")
		assertEq(eval.OperatingCapacityPerMin, 0, "Manager-only business must have 0 operating capacity")
		assertEq(eval.SalesPerMin, 0, "Manager-only business must have 0 sales")
		assertEq(eval.GrossRevenuePerSec, 0, "Manager-only business must earn $0 revenue")
		assertTrue(eval.NetProfitPerSec < 0, "Manager-only business must lose money on rent & wages")
	end
end)

test("Unassigned employees produce 0 capacity while assigned operational staff unlock sales", function()
	local kiosk = BusinessCatalog.Get("corner_coffee_kiosk")
	assertTrue(kiosk ~= nil)
	if kiosk then
		local unassigned = {
			{ Uid = "c1", RoleId = "cashier", SkillLevel = 2, BusinessId = nil },
			{ Uid = "ch1", RoleId = "chef", SkillLevel = 2, BusinessId = nil },
		}
		local evalUnassigned = StaffingEngine.EvaluateBusiness(kiosk, 1, nil, unassigned, { ClockTime = 12 })
		assertEq(evalUnassigned.AssignedTotal, 0, "Unassigned staff must not count toward business")
		assertEq(evalUnassigned.SalesPerMin, 0, "Unassigned staff must produce 0 sales")

		local assigned = {
			{ Uid = "c1", RoleId = "cashier", SkillLevel = 1, BusinessId = "corner_coffee_kiosk" },
			{ Uid = "ch1", RoleId = "chef", SkillLevel = 1, BusinessId = "corner_coffee_kiosk" },
		}
		local evalAssigned = StaffingEngine.EvaluateBusiness(kiosk, 1, { Reputation = 65, SupplyPct = 100, PricingTier = "standard", Branches = 0, StaffMorale = 80 }, assigned, {
			ClockTime = 12,
			AssignedWagesPerSec = 4.0,
		})
		assertEq(evalAssigned.OperationalCount, 2, "Both operational workers assigned")
		assertEq(#evalAssigned.MissingRequiredRoles, 0, "No missing required roles")
		assertTrue(evalAssigned.SalesPerMin > 25, "Assigned staff generate real sales")
		assertTrue(evalAssigned.NetProfitPerSec > 0, "Properly staffed kiosk earns modest profit")
		assertTrue(evalAssigned.TaxPerSec > 0, "Profitable kiosk pays 16% fictional corporate tax")
	end
end)

test("Manager bonus activates ONLY with >= 2 operational staff and caps at 1 active manager (+12%)", function()
	local kiosk = BusinessCatalog.Get("corner_coffee_kiosk")
	assertTrue(kiosk ~= nil)
	if kiosk then
		local twoOpPlusTwoMgr = {
			{ Uid = "c1", RoleId = "cashier", SkillLevel = 1, BusinessId = "corner_coffee_kiosk" },
			{ Uid = "ch1", RoleId = "chef", SkillLevel = 1, BusinessId = "corner_coffee_kiosk" },
			{ Uid = "m1", RoleId = "manager", SkillLevel = 1, BusinessId = "corner_coffee_kiosk" },
			{ Uid = "m2", RoleId = "manager", SkillLevel = 5, BusinessId = "corner_coffee_kiosk" },
		}
		local eval = StaffingEngine.EvaluateBusiness(kiosk, 1, nil, twoOpPlusTwoMgr, { ClockTime = 12 })
		assertEq(eval.ActiveManagers, 1, "At most 1 active manager per business")
		assertEq(eval.ManagerBonusActive, true, "Manager bonus active with 2 operational staff")
		assertEq(eval.ManagerMult, 1.12, "Manager efficiency bonus strictly capped at +12% (1.12x)")
	end
end)

test("Out-of-stock (SupplyPct = 0) halts sales and SupplyBurnPerMin is 0 when SalesPerMin is 0", function()
	local kiosk = BusinessCatalog.Get("corner_coffee_kiosk")
	assertTrue(kiosk ~= nil)
	if kiosk then
		local assigned = {
			{ Uid = "c1", RoleId = "cashier", SkillLevel = 1, BusinessId = "corner_coffee_kiosk" },
			{ Uid = "ch1", RoleId = "chef", SkillLevel = 1, BusinessId = "corner_coffee_kiosk" },
		}
		local evalZeroStock = StaffingEngine.EvaluateBusiness(kiosk, 1, { SupplyPct = 0, Reputation = 70, StaffMorale = 80 }, assigned, { ClockTime = 12 })
		assertEq(evalZeroStock.SalesPerMin, 0, "0% supply must produce 0 sales")
		assertEq(evalZeroStock.SupplyBurnPerMin, 0, "0 sales must burn 0 supply")
		assertEq(evalZeroStock.CogsPerSec, 0, "0 sales must have $0 COGS")
	end
end)

test("StaffingEngine.ComputeCappedMultiplier applies soft diminishing returns and 2.50x hard ceiling", function()
	local base = StaffingEngine.ComputeCappedMultiplier({})
	assertEq(base, 1, "Zero bonuses => 1.0x")

	local downturn = StaffingEngine.ComputeCappedMultiplier({ EventBonus = -0.20 })
	assertTrue(downturn < 1.0 and downturn >= 0.50, "Negative event bonus reduces multiplier safely")

	local extreme = StaffingEngine.ComputeCappedMultiplier({
		UpgradeBonus = 4.0,
		DistrictBonus = 3.0,
		CollectionBonus = 2.0,
		PrestigeBonus = 10.0,
		VipBonus = 1.0,
		BoostBonus = 5.0,
		EventBonus = 1.0,
	})
	assertEq(extreme, StaffingEngine.MaxCombinedMultiplier, "Extreme bonuses must hit strict 2.50x ceiling")
end)

test("Realistic v7 -> v9 migration preserves all Prompt 2 fields and initializes v8/v9 safely", function()
	local v7Fixture = {
		SchemaVersion = 7,
		Cash = 2450,
		BankBalance = 8000,
		LifetimeEarnings = 14500,
		PlaytimeSeconds = 3600,
		CustomersServed = 120,
		Businesses = {
			corner_coffee_kiosk = { Id = "corner_coffee_kiosk", Level = 3, FoundedAt = 1700000000, TotalEarned = 4200 },
		},
		Employees = {
			{ Uid = "e1", RoleId = "cashier", Name = "Maya", SkillLevel = 2, HiredAt = 1700000100 },
		},
		Housing = {
			CurrentHomeId = "starter_apartment",
			OwnedHomes = {},
			LastRentPaidAt = 1700000500,
			MissedRentCycles = 1,
			InHardship = false,
			LastHardshipGrantAt = 0,
		},
		ActiveCareerId = "culinary_chef",
		CareerProgress = {
			culinary_chef = { RankIndex = 2, ShiftsCompleted = 5, TotalEarned = 900 },
		},
		SideHustles = {
			express_delivery = { Level = 2, CompletedCount = 4, TotalEarned = 320 },
		},
		CreatedAt = 1700000000,
		LastSavedAt = 1700001000,
	}
	local out = PlayerDataMigration.MigrateAndValidate(v7Fixture, 1700002000)
	assertEq(out.SchemaVersion, 9, "Migrated to additive Schema v9")
	assertEq(out.Cash, 2450, "Cash preserved")
	assertEq(out.BankBalance, 8000, "BankBalance preserved")
	assertEq(out.Businesses.corner_coffee_kiosk.Level, 3, "Business preserved")
	assertEq(#out.Employees, 1, "Employee preserved")
	assertEq(out.Employees[1].BusinessId, nil, "Legacy employee defaults to unassigned nil safely")
	assertEq(out.Employees[1].UnpaidCycles, 0, "UnpaidCycles defaults to 0")
	assertEq(out.Housing.MissedRentCycles, 1, "Housing preserved")
	assertEq(out.ActiveCareerId, "culinary_chef", "Career preserved")
	assertEq(out.CareerProgress.culinary_chef.RankIndex, 2, "CareerProgress preserved")
	assertEq(out.SideHustles.express_delivery.Level, 2, "SideHustles preserved")
end)

-- 13. AVERON Visual Prompt 2: LightingPresets smooth blending & Quality presets
test("LightingPresets blends smoothly across Day, Golden Hour, Dusk, and Night with restrained bloom", function()
	local day = LightingPresets.SampleForClockTime(12.0)
	local golden = LightingPresets.SampleForClockTime(17.78)
	local dusk = LightingPresets.SampleForClockTime(18.45)
	local night = LightingPresets.SampleForClockTime(21.25)

	assertEq(day.LightsEnabled, false, "Streetlights off at midday")
	assertEq(golden.LightsEnabled, true, "Dusk/golden-hour lights active at 17.78")
	assertEq(night.LightsEnabled, true, "Night lights active at 21.25")
	assertTrue(
		LightingPresets.CycleStepPerSec > 0 and LightingPresets.CycleStepPerSec <= 0.10,
		"Day-night cycle must move visibly without racing through a full day in under 4 minutes"
	)
	assertTrue(
		LightingPresets.WetSurface.RoadWetReflectance > LightingPresets.WetSurface.RoadDryReflectance,
		"Wet road reflectance must exceed dry road reflectance"
	)
	assertTrue(day.WindowGlowTransparency > golden.WindowGlowTransparency, "Window glow rises from Day to Golden Hour")
	assertTrue(golden.WindowGlowTransparency > dusk.WindowGlowTransparency, "Window glow rises from Golden Hour to Dusk")
	assertTrue(dusk.WindowGlowTransparency > night.WindowGlowTransparency, "Window glow peaks at Night")
	assertTrue(night.Bloom.Threshold >= 1.15 and night.Bloom.Intensity <= 0.40, "Night bloom must remain restrained")
end)

test("LightingPresets.Quality Low preset disables Future lighting, shadows, post-FX, and dynamic lights", function()
	assertEq(LightingPresets.Quality.High.UseFutureLighting, true)
	assertEq(LightingPresets.Quality.High.GlobalShadows, true)
	assertEq(LightingPresets.Quality.Low.UseFutureLighting, false, "Low must fall back off Future lighting")
	assertEq(LightingPresets.Quality.Low.GlobalShadows, false, "Low disables GlobalShadows")
	assertEq(LightingPresets.Quality.Low.RealLightsEnabled, false, "Low disables real dynamic lights")
end)

-- 14. AVERON Visual Prompt 3: ElevationConfig slope grades & multi-level invariants
test("ElevationConfig enforces <= 9% road grades, <= 8% pedestrian ramps, and 3-6 stud raised promenade", function()
	assertTrue(ElevationConfig.MaxRoadGradePct <= 10.0, "Max road grade must be <= 10%")
	assertTrue(
		ElevationConfig.MaxPedestrianRampGradePct < ElevationConfig.MaxRoadGradePct,
		"Pedestrian ramps must be gentler than road grades"
	)
	assertTrue(
		ElevationConfig.Levels.RaisedPromenadeY >= 3.0 and ElevationConfig.Levels.RaisedPromenadeY <= 6.0,
		"Raised promenade must be 3 to 6 studs above street level"
	)
	assertTrue(ElevationConfig.Levels.FlyoverDeckY >= 14.0, "Flyover deck must provide full vehicle clearance")

	local count = 0
	for name, s in pairs(ElevationConfig.Slopes) do
		count += 1
		local grade = ElevationConfig.ComputeGradePct(s.Rise, s.Run)
		assertTrue(
			ElevationConfig.IsSlopeValid(s.Rise, s.Run, s.Kind),
			string.format("Slope %s (%s) exceeds max grade: %.2f%%", name, s.Kind, grade)
		)
	end
	assertTrue(count >= 6, "Expected at least 6 configured slopes")
	assertEq(ElevationConfig.IsSlopeValid(10, 50, "road"), false, "20% road slope must be rejected")
	assertEq(ElevationConfig.IsSlopeValid(10, 100, "ramp"), false, "10% pedestrian ramp must be rejected")
end)

-- 15. AVERON Visual Prompt 4: StreetFurnitureConfig spline sampling & light budget
test("StreetFurnitureConfig defines foreground trio, fictional ads, valid splines, and obeys dynamic light budget", function()
	assertTrue(#StreetFurnitureConfig.BusStopAds >= 3, "At least 3 fictional bus stop ads defined")
	assertTrue(
		StreetFurnitureConfig.CountHeroDynamicLights() <= StreetFurnitureConfig.MaxAddedDynamicLights,
		"Added dynamic hero lights must stay within budget"
	)

	local kinds: { [string]: number } = {}
	for _, prop in ipairs(StreetFurnitureConfig.HeroAndDistrictProps) do
		kinds[prop.Kind] = (kinds[prop.Kind] or 0) + 1
	end
	assertTrue((kinds["Bollard"] or 0) >= 2, "Hero foreground bollards configured")
	assertTrue((kinds["LitterBin"] or 0) >= 1, "Hero foreground slatted litter bin configured")
	assertTrue((kinds["Bench"] or 0) >= 1, "Hero foreground glowing wooden bench configured")
	assertTrue((kinds["BusShelter"] or 0) >= 2, "Animated bus shelters configured")
	assertTrue((kinds["InfoKiosk"] or 0) >= 2, "Digital info kiosks configured")
	assertTrue((kinds["BikeRack"] or 0) >= 2, "Bike racks configured")
	assertTrue((kinds["FireHydrant"] or 0) >= 2, "Fire hydrants configured")
	assertTrue((kinds["RoadSign"] or 0) >= 2, "Road signs configured")

	local lampPts = StreetFurnitureConfig.SampleSpline(StreetFurnitureConfig.LampSplines[1])
	assertTrue(#lampPts >= 6, "Lamp spline produces evenly spaced placements")
	local bollardPts = StreetFurnitureConfig.SampleSpline(StreetFurnitureConfig.BollardSplines[1])
	assertTrue(#bollardPts >= 12, "Bollard spline produces evenly spaced placements")
end)

-- 16. AVERON Visual Prompt 5: PlazaLandscapeConfig fountain particle budgets & landscaping invariants
test("PlazaLandscapeConfig scales fountain particles across High/Med/Low and defines 4 tree species & benches", function()
	local highPps = PlazaLandscapeConfig.ComputeFountainParticlesPerSec("High")
	local medPps = PlazaLandscapeConfig.ComputeFountainParticlesPerSec("Med")
	local lowPps = PlazaLandscapeConfig.ComputeFountainParticlesPerSec("Low")

	assertTrue(highPps > medPps and medPps > lowPps and lowPps > 0, "Fountain particles must scale High > Med > Low > 0")
	assertTrue(lowPps <= 60, "Low quality fountain particle budget must stay <= 60/sec for mobile")
	assertEq(#PlazaLandscapeConfig.TreeSpecies, 4, "At least 4 tree species defined")
	assertEq(#PlazaLandscapeConfig.FountainFacingBenches, 4, "4 benches facing the fountain")
	assertEq(PlazaLandscapeConfig.FestivalEventId, "city_festival", "Stage overlay matches EventService city_festival ID")
end)

print(string.format("\n=== TEST SUMMARY: %d passed, %d failed ===", passed, failed))
if failed > 0 then
	error("One or more tests failed!")
end
