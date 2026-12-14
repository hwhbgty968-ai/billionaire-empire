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
local ItemCatalog = require("../src/shared/Config/ItemCatalog")
local WorkforceRequirements = require("../src/shared/Config/WorkforceRequirements")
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

-- 11. AVERON Prompt 2, 3 & Core Foundations: Schema v6/v7/v8 -> v9 Migration & Acceptance tests
test("AVERON new player starts with $1,000 Cash, $0 Bank, Starter Apartment, Phone in Inventory, Private World, and Schema v10", function()
	local fresh = PlayerDataMigration.CreateDefaultData(1700000000)
	assertEq(fresh.SchemaVersion, 10, "SchemaVersion must be 10")
	assertEq(fresh.Cash, 1000, "New AVERON player must start with $1,000 Cash")
	assertEq(fresh.BankBalance, 0, "New player bank starts at $0")
	assertEq(fresh.Housing.CurrentHomeId, "starter_apartment", "Starts in starter_apartment")
	assertEq(fresh.ActiveCareerId, nil, "Starts with no career")
	assertEq(next(fresh.Businesses), nil, "Starts with no businesses")
	assertEq(fresh.Household.Happiness, 75, "Default household happiness is 75")
	assertEq(fresh.StockPortfolio.RealizedPnL, 0, "Starts with 0 realized PnL")
	assertEq(fresh.Inventory.averon_phone_pro, 1, "Starts with AVERON Phone Pro in Inventory")
	assertEq(fresh.Profile.Energy, 100, "Starts with 100% Energy")
	assertEq(fresh.AccountMeta.MaxWorldSlots, 1, "Default 1 personal world slot")
	assertEq(fresh.AccountMeta.PersonalWorlds[1].Privacy, "Private", "Personal world is Private by default")
end)

test("Non-destructive Schema v6 -> v10 migration preserves 100% of existing player progress", function()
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
	assertEq(migrated.SchemaVersion, 10, "Upgraded to Schema v10")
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
	assertEq(migrated.Inventory.averon_phone_pro, 1, "v9 Inventory initialized with AVERON Phone")
	assertEq(migrated.Profile.Skills.Finance, 1, "v9 Profile Skills initialized")
	assertEq(migrated.AccountMeta.PersonalWorlds[1].Privacy, "Private", "v10 Private-by-default world initialized")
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
end)

test("BusinessChallengeCatalog computes ops multipliers, branch scaling, and valid choices", function()
	assertEq(#BusinessChallengeCatalog.OrderedChallengeIds, 6, "Must define 6 business challenges/opportunities")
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

-- 13. AVERON Core Foundations (Schema v9) Acceptance Tests
test("ItemCatalog covers all 8 required inventory categories and Food Delivery items", function()
	local seen: { [string]: boolean } = {}
	local deliveryCount = 0
	for _, id in ipairs(ItemCatalog.OrderedIds) do
		local def = ItemCatalog.Get(id)
		assertTrue(def ~= nil, "Missing item: " .. id)
		if def then
			seen[def.Category] = true
			if def.FoodDelivery then
				deliveryCount += 1
			end
		end
	end
	for _, reqCat in ipairs(ItemCatalog.Categories) do
		assertTrue(seen[reqCat] == true, "ItemCatalog missing required category: " .. reqCat)
	end
	assertTrue(deliveryCount >= 3, "Must define at least 3 Food Delivery items")
end)

test("10-step Acceptance Test: Join -> Load -> Earn -> Bank -> Inventory -> Leave -> Rejoin -> Persist", function()
	-- 1-3. Player joins, profile loads, receives correct starting state
	local p1 = PlayerDataMigration.CreateDefaultData(1700000000)
	assertEq(p1.Cash, 1000, "Step 3: Correct $1,000 starting Cash")
	assertEq(p1.BankBalance, 0, "Step 3: Correct $0 starting Bank")
	assertEq(p1.Inventory.averon_phone_pro, 1, "Step 3: Correct starting Phone")

	-- 4. Player earns fictional money through a test transaction
	p1.Cash += 350
	p1.LifetimeEarnings += 350
	table.insert(p1.FinancialHistory, 1, {
		Id = "TX_ACCEPT_1",
		Kind = "income",
		Amount = 350,
		Source = "Acceptance Test Shift",
		Account = "Cash",
		Timestamp = 1700000010,
	})

	-- 5. Bank balance updates (deposit $500)
	p1.Cash -= 500
	p1.BankBalance += 500
	table.insert(p1.FinancialHistory, 1, {
		Id = "TX_ACCEPT_2",
		Kind = "deposit",
		Amount = 500,
		Source = "Bank Deposit",
		Account = "Bank",
		Timestamp = 1700000020,
	})

	-- 6. Inventory changes (buy espresso + store briefcase at home + place sofa)
	p1.Inventory.artisan_espresso = 2
	p1.HomeStorage.leather_briefcase = 1
	table.insert(p1.HomeFurniture, { Uid = "FURN_1", ItemId = "modern_lounge_sofa", Slot = "living_room" })
	p1.Profile.Skills.Finance = 5

	-- 7-9. Player leaves & rejoins (round-trip through MigrateAndValidate) -> all changes persist!
	local reloaded = PlayerDataMigration.MigrateAndValidate(p1, 1700000100)
	assertEq(reloaded.Cash, 850, "Step 9: Cash persisted accurately")
	assertEq(reloaded.BankBalance, 500, "Step 9: Bank balance persisted accurately")
	assertEq(reloaded.Inventory.artisan_espresso, 2, "Step 9: Inventory change persisted")
	assertEq(reloaded.HomeStorage.leather_briefcase, 1, "Step 9: HomeStorage persisted")
	assertEq(#reloaded.HomeFurniture, 1, "Step 9: HomeFurniture persisted")
	assertEq(#reloaded.FinancialHistory, 2, "Step 9: FinancialHistory persisted")
	assertEq(reloaded.Profile.Skills.Finance, 5, "Step 9: Skills persisted")
	assertEq(reloaded.Housing.CurrentHomeId, "starter_apartment", "Step 10: Existing housing intact")
end)

-- 11. Realistic Economy, Employee Role Dependencies & P&L Tests
test("WorkforceRequirements blocks Manager-only exploit (0 operational staff => 0% manager boost)", function()
	local onlyManagers = {
		{ Uid = "m1", RoleId = "manager", SkillLevel = 5, Reliability = 100, JobSatisfaction = 100 },
		{ Uid = "m2", RoleId = "manager", SkillLevel = 5, Reliability = 100, JobSatisfaction = 100 },
		{ Uid = "m3", RoleId = "manager", SkillLevel = 5, Reliability = 100, JobSatisfaction = 100 },
	}
	local eval = WorkforceRequirements.EvaluateBusinessStaffing("Food & Restaurants", 1, 0, "standard_8h", onlyManagers)
	assertEq(eval.ManagerBonusMult, 1.0, "Managers with 0 operational staff must give strictly 1.0x (0% boost)")
	assertTrue(eval.OperationalCoverage <= 0.25, "Operational coverage must stay at baseline when all required roles are missing")
	assertTrue(#eval.MissingRoles >= 3, "Restaurant without chef/cashier/cleaner must report missing operational roles")
end)

test("WorkforceRequirements rewards balanced operational staff + manager coordination", function()
	local balancedTeam = {
		{ Uid = "c1", RoleId = "chef", SkillLevel = 2, Reliability = 95, JobSatisfaction = 90 },
		{ Uid = "k1", RoleId = "cashier", SkillLevel = 2, Reliability = 95, JobSatisfaction = 90 },
		{ Uid = "cl1", RoleId = "cleaner", SkillLevel = 2, Reliability = 95, JobSatisfaction = 90 },
		{ Uid = "m1", RoleId = "manager", SkillLevel = 2, Reliability = 95, JobSatisfaction = 90 },
	}
	local eval = WorkforceRequirements.EvaluateBusinessStaffing("Food & Restaurants", 1, 0, "standard_8h", balancedTeam)
	assertEq(eval.OperationalCoverage, 1.0, "Balanced team must hit 100% operational coverage")
	assertEq(#eval.MissingRoles, 0, "Balanced team must have 0 missing roles")
	assertTrue(eval.ManagerBonusMult > 1.1, "Manager with real operational staff must provide coordination bonus")
	assertTrue(eval.EffectiveWorkforceMult > 1.1, "Effective workforce multiplier must exceed 1.1x")
end)

test("WorkforceRequirements.ComputeBusinessPnL allows operating losses and applies 16% corporate tax on profit", function()
	-- Profitable business: positive net profit and 16% corporate tax applied
	local profitPnL = WorkforceRequirements.ComputeBusinessPnL(100, 10, 15, 1, 0, 5000, "standard_8h")
	assertTrue(profitPnL.TaxPerSec > 0, "Profitable business must pay fictional corporate tax")
	assertTrue(profitPnL.NetProfitPerSec > 0, "Well-managed business should earn net profit")
	assertTrue(profitPnL.ProfitMarginPct > 0 and profitPnL.ProfitMarginPct < 100, "Profit margin must be realistic")

	-- Overstaffed / poorly managed business: negative net profit (can lose money!) and $0 tax
	local lossPnL = WorkforceRequirements.ComputeBusinessPnL(12, 10, 45, 2, 0, 5000, "ops_24h")
	assertEq(lossPnL.TaxPerSec, 0, "Unprofitable business must pay $0 corporate tax")
	assertTrue(lossPnL.NetProfitPerSec < 0, "Overstaffed 24h business with low revenue must lose money")
end)

test("WorkforceRequirements shift modes scale staff requirements and utility overhead", function()
	local smallTeam = {
		{ Uid = "ca1", RoleId = "cashier", SkillLevel = 1, Reliability = 90, JobSatisfaction = 85 },
		{ Uid = "as1", RoleId = "assistant", SkillLevel = 1, Reliability = 90, JobSatisfaction = 85 },
		{ Uid = "cl1", RoleId = "cleaner", SkillLevel = 1, Reliability = 90, JobSatisfaction = 85 },
	}
	local eval8h = WorkforceRequirements.EvaluateBusinessStaffing("Retail", 1, 0, "standard_8h", smallTeam)
	local eval24h = WorkforceRequirements.EvaluateBusinessStaffing("Retail", 1, 0, "ops_24h", smallTeam)
	assertEq(eval8h.OperationalCoverage, 1.0, "3-person team covers 8h Standard")
	assertTrue(eval24h.OperationalCoverage < 1.0, "Same 3-person team cannot fully cover 24h Operations")
	assertTrue(#eval24h.MissingRoles > 0, "24h Operations must report staffing shortage for 3-person team")
end)

test("PlayerDataMigration non-destructively preserves and defaults new Employee & ShiftMode fields", function()
	local legacySave = {
		SchemaVersion = 10,
		Cash = 5000,
		Employees = {
			{ Uid = "emp_old_1", RoleId = "cashier", Name = "Maya", SkillLevel = 2, HiredAt = 1700000000 },
		},
		BusinessOps = {
			corner_coffee_kiosk = { Reputation = 80, SupplyPct = 90, PricingTier = "standard", Branches = 1, StaffMorale = 85, AutoRestock = true },
		},
	}
	local migrated = PlayerDataMigration.MigrateAndValidate(legacySave, 1700001000)
	assertEq(#migrated.Employees, 1, "Existing employee preserved")
	assertEq(migrated.Employees[1].Name, "Maya")
	assertEq(migrated.Employees[1].Shift, "day", "Default shift populated safely")
	assertEq(migrated.Employees[1].RankStep, 1, "Default rank step populated safely")
	assertEq(migrated.Employees[1].Reliability, 85, "Default reliability populated safely")
	assertEq(migrated.BusinessOps.corner_coffee_kiosk.ShiftMode, "standard_8h", "Default ShiftMode populated safely")
	assertEq(migrated.BusinessOps.corner_coffee_kiosk.Branches, 1, "Existing branches preserved")
end)

print(string.format("\n=== TEST SUMMARY: %d passed, %d failed ===", passed, failed))
if failed > 0 then
	error("One or more tests failed!")
end
