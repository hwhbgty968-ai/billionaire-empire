--!strict
--[[
	PlayerDataMigration.luau
	Pure, deterministic, non-destructive player data creation & schema migration
	(v1..v6 -> v7 AVERON). Zero Roblox DataStoreService dependency so it can be
	unit-tested directly via `luau tests/run_tests.luau` before touching live data.
]]

local GameConfig = if script then require(script.Parent.Parent.Config.GameConfig) else require("../Config/GameConfig")
local BusinessCatalog = if script then require(script.Parent.Parent.Config.BusinessCatalog) else require("../Config/BusinessCatalog")
local BuildCatalog = if script then require(script.Parent.Parent.Config.BuildCatalog) else require("../Config/BuildCatalog")
local UpgradeCatalog = if script then require(script.Parent.Parent.Config.UpgradeCatalog) else require("../Config/UpgradeCatalog")
local EmployeeCatalog = if script then require(script.Parent.Parent.Config.EmployeeCatalog) else require("../Config/EmployeeCatalog")
local DistrictCatalog = if script then require(script.Parent.Parent.Config.DistrictCatalog) else require("../Config/DistrictCatalog")
local CollectionCatalog = if script then require(script.Parent.Parent.Config.CollectionCatalog) else require("../Config/CollectionCatalog")
local QuestCatalog = if script then require(script.Parent.Parent.Config.QuestCatalog) else require("../Config/QuestCatalog")
local MonetisationCatalog = if script then require(script.Parent.Parent.Config.MonetisationCatalog) else require("../Config/MonetisationCatalog")
local HousingCatalog = if script then require(script.Parent.Parent.Config.HousingCatalog) else require("../Config/HousingCatalog")
local CareerCatalog = if script then require(script.Parent.Parent.Config.CareerCatalog) else require("../Config/CareerCatalog")
local NpcCatalog = if script then require(script.Parent.Parent.Config.NpcCatalog) else require("../Config/NpcCatalog")
local BusinessChallengeCatalog = if script then require(script.Parent.Parent.Config.BusinessChallengeCatalog) else require("../Config/BusinessChallengeCatalog")
local StockCatalog = if script then require(script.Parent.Parent.Config.StockCatalog) else require("../Config/StockCatalog")
local ItemCatalog = if script then require(script.Parent.Parent.Config.ItemCatalog) else require("../Config/ItemCatalog")
local DataTypes = if script then require(script.Parent.Parent.Types.DataTypes) else require("../Types/DataTypes")

type PlayerData = DataTypes.PlayerData

local PlayerDataMigration = {}

local function isFiniteNumber(v: any): boolean
	return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

function PlayerDataMigration.CreateDefaultData(nowOverride: number?): PlayerData
	local now = nowOverride or os.time()
	return {
		SchemaVersion = GameConfig.DataSchemaVersion,
		Cash = GameConfig.Economy.StartingCash,
		BankBalance = GameConfig.Economy.StartingBankBalance,
		LifetimeEarnings = GameConfig.Economy.StartingCash,
		PlaytimeSeconds = 0,
		CustomersServed = 0,
		Businesses = {},
		Structures = {},
		Employees = {},
		Upgrades = {},
		UnlockedDistricts = {
			starter_district = true,
		},
		Collectibles = {},
		ClaimedQuests = {},
		LastDailyClaimAt = 0,
		DailyClaimCount = 0,
		PrestigeLevel = 0,
		ShowcaseLikes = 0,
		OwnedPasses = {},
		ProcessedReceipts = {},
		BoostExpiresAt = 0,
		FavouriteBuildItems = {},
		Housing = {
			CurrentHomeId = "starter_apartment",
			OwnedHomes = {},
			LastRentPaidAt = now,
			MissedRentCycles = 0,
			InHardship = false,
			LastHardshipGrantAt = 0,
		},
		ActiveCareerId = nil,
		CareerProgress = {},
		SideHustles = {},
		Relationships = {},
		Household = {
			SpouseNpcId = nil,
			EngagedNpcId = nil,
			MarriageAt = nil,
			SharedHomeId = nil,
			FamilyMembers = {},
			Happiness = 75,
			LastFamilyActivityAt = 0,
		},
		BusinessOps = {},
		StockPortfolio = {
			Positions = {},
			LimitOrders = {},
			Watchlist = { AVRN = true, BANK = true },
			RealizedPnL = 0,
			TotalDividendsEarned = 0,
			RecentTrades = {},
		},
		Profile = {
			Bio = "Building my life and empire in AVERON.",
			AppearancePreset = "Executive",
			CurrentLocation = "Oakview Starter Apartments",
			Energy = 100,
			Skills = {
				Finance = 1,
				Leadership = 1,
				Charisma = 1,
				Logistics = 1,
				Tech = 1,
			},
			Settings = {
				SoundEnabled = true,
				NotificationsEnabled = true,
				AllowHomeVisitors = true,
				DoorLocked = false,
			},
			EquippedItems = {
				Electronics = "averon_phone_pro",
			},
		},
		Inventory = {
			averon_phone_pro = 1,
		},
		HomeStorage = {},
		HomeFurniture = {},
		FinancialHistory = {},
		AccountMeta = {
			ActiveWorldId = "world_primary",
			MaxWorldSlots = 1,
			PersonalWorlds = {
				{
					WorldId = "world_primary",
					Name = "My AVERON City",
					Privacy = "Private",
					Collaborators = {},
					CreatedAt = now,
					LastVisitedAt = now,
				},
			},
		},
		CreatedAt = now,
		LastSavedAt = now,
	}
end

--[[
	Non-destructively migrates any v1..v6 (or v7) raw save table to Schema v7.
	Never discards valid existing progress; sanitizes corrupt/out-of-range fields safely.
]]
function PlayerDataMigration.MigrateAndValidate(raw: any, nowOverride: number?): PlayerData
	local now = nowOverride or os.time()
	local data = PlayerDataMigration.CreateDefaultData(now)
	if type(raw) ~= "table" then
		return data
	end

	-- Preserve SchemaVersion at latest (v7)
	data.SchemaVersion = GameConfig.DataSchemaVersion

	-- Core finances (preserve existing Cash untouched for returning v1-v6 players!)
	if isFiniteNumber(raw.Cash) then
		data.Cash = math.clamp(raw.Cash, 0, GameConfig.Economy.MaxCashCap)
	end
	if isFiniteNumber(raw.BankBalance) then
		data.BankBalance = math.clamp(raw.BankBalance, 0, GameConfig.Economy.MaxCashCap)
	else
		data.BankBalance = 0
	end
	if isFiniteNumber(raw.LifetimeEarnings) then
		data.LifetimeEarnings = math.clamp(raw.LifetimeEarnings, data.Cash, GameConfig.Economy.MaxCashCap)
	else
		data.LifetimeEarnings = math.max(data.Cash + data.BankBalance, GameConfig.Economy.StartingCash)
	end
	if isFiniteNumber(raw.PlaytimeSeconds) and raw.PlaytimeSeconds >= 0 then
		data.PlaytimeSeconds = math.floor(raw.PlaytimeSeconds)
	end
	if isFiniteNumber(raw.CustomersServed) and raw.CustomersServed >= 0 then
		data.CustomersServed = math.floor(raw.CustomersServed)
	end
	if isFiniteNumber(raw.CreatedAt) and raw.CreatedAt > 0 then
		data.CreatedAt = math.floor(raw.CreatedAt)
	end
	if isFiniteNumber(raw.LastSavedAt) and raw.LastSavedAt > 0 then
		data.LastSavedAt = math.floor(raw.LastSavedAt)
	end

	-- Businesses (v1+)
	if type(raw.Businesses) == "table" then
		for businessId, bSave in pairs(raw.Businesses) do
			local def = if type(businessId) == "string" then BusinessCatalog.Get(businessId) else nil
			if def and type(bSave) == "table" then
				local lvl = if isFiniteNumber(bSave.Level) then math.clamp(math.floor(bSave.Level), 1, def.MaxLevel) else 1
				local earned = if isFiniteNumber(bSave.TotalEarned) and bSave.TotalEarned >= 0 then bSave.TotalEarned else 0
				local foundedAt = if isFiniteNumber(bSave.FoundedAt) and bSave.FoundedAt > 0 then math.floor(bSave.FoundedAt) else now
				data.Businesses[businessId] = {
					Id = businessId,
					Level = lvl,
					FoundedAt = foundedAt,
					TotalEarned = earned,
				}
			end
		end
	end

	-- Employees (v2+)
	if type(raw.Employees) == "table" then
		local empCount = 0
		for _, emp in ipairs(raw.Employees) do
			if empCount >= EmployeeCatalog.MaxEmployeesBase then
				break
			end
			if type(emp) == "table" and type(emp.Uid) == "string" and type(emp.RoleId) == "string" then
				local rDef = EmployeeCatalog.Get(emp.RoleId)
				if rDef then
					empCount += 1
					local skill = if isFiniteNumber(emp.SkillLevel)
						then math.clamp(math.floor(emp.SkillLevel), 1, rDef.MaxSkillLevel)
						else 1
					local shiftVal = if type(emp.Shift) == "string" and EmployeeCatalog.IsValidShift(emp.Shift) then emp.Shift else "day"
					table.insert(data.Employees, {
						Uid = emp.Uid,
						RoleId = emp.RoleId,
						Name = if type(emp.Name) == "string" and #emp.Name > 0 then string.sub(emp.Name, 1, 24) else rDef.Title,
						SkillLevel = skill,
						HiredAt = if isFiniteNumber(emp.HiredAt) and emp.HiredAt > 0 then math.floor(emp.HiredAt) else now,
						Experience = if isFiniteNumber(emp.Experience) and emp.Experience >= 0 then math.clamp(math.floor(emp.Experience), 0, 1000) else 0,
						Reliability = if isFiniteNumber(emp.Reliability) then math.clamp(math.floor(emp.Reliability), 50, 100) else 85,
						JobSatisfaction = if isFiniteNumber(emp.JobSatisfaction) then math.clamp(math.floor(emp.JobSatisfaction), 0, 100) else 80,
						Shift = shiftVal,
						RankStep = if isFiniteNumber(emp.RankStep) then math.clamp(math.floor(emp.RankStep), 1, 4) else 1,
						LastTrainedAt = if isFiniteNumber(emp.LastTrainedAt) and emp.LastTrainedAt >= 0 then math.floor(emp.LastTrainedAt) else 0,
					})
				end
			end
		end
	end

	-- Structures (v1+, supports Builder Pack 400 cap)
	local maxStructCap = 400
	if type(raw.Structures) == "table" then
		local count = 0
		for _, s in ipairs(raw.Structures) do
			if count >= maxStructCap then
				break
			end
			if type(s) == "table" and type(s.Uid) == "string" and type(s.ItemId) == "string" then
				local def = BuildCatalog.Get(s.ItemId)
				if def and isFiniteNumber(s.X) and isFiniteNumber(s.Y) and isFiniteNumber(s.Z) and isFiniteNumber(s.RotationY) then
					count += 1
					table.insert(data.Structures, {
						Uid = s.Uid,
						ItemId = s.ItemId,
						X = s.X,
						Y = s.Y,
						Z = s.Z,
						RotationY = s.RotationY,
						CostPaid = if isFiniteNumber(s.CostPaid) and s.CostPaid >= 0 then s.CostPaid else def.Cost,
					})
				end
			end
		end
	end

	-- Upgrades (v1+)
	if type(raw.Upgrades) == "table" then
		for upgradeId, owned in pairs(raw.Upgrades) do
			if type(upgradeId) == "string" and owned == true and UpgradeCatalog.Get(upgradeId) then
				data.Upgrades[upgradeId] = true
			end
		end
	end

	-- UnlockedDistricts (v3+)
	data.UnlockedDistricts.starter_district = true
	if type(raw.UnlockedDistricts) == "table" then
		for districtId, unlocked in pairs(raw.UnlockedDistricts) do
			if type(districtId) == "string" and unlocked == true and DistrictCatalog.Get(districtId) then
				data.UnlockedDistricts[districtId] = true
			end
		end
	end

	-- Collectibles & ShowcaseLikes (v4+)
	if type(raw.Collectibles) == "table" then
		for itemId, owned in pairs(raw.Collectibles) do
			if type(itemId) == "string" and owned == true and CollectionCatalog.Get(itemId) then
				data.Collectibles[itemId] = true
			end
		end
	end
	if isFiniteNumber(raw.ShowcaseLikes) and raw.ShowcaseLikes >= 0 then
		data.ShowcaseLikes = math.floor(raw.ShowcaseLikes)
	end

	-- Quests, Daily Claims & Prestige (v5+)
	if type(raw.ClaimedQuests) == "table" then
		for qId, claimed in pairs(raw.ClaimedQuests) do
			if type(qId) == "string" and claimed == true and QuestCatalog.Get(qId) then
				data.ClaimedQuests[qId] = true
			end
		end
	end
	if isFiniteNumber(raw.LastDailyClaimAt) and raw.LastDailyClaimAt >= 0 then
		data.LastDailyClaimAt = math.floor(raw.LastDailyClaimAt)
	end
	if isFiniteNumber(raw.DailyClaimCount) and raw.DailyClaimCount >= 0 then
		data.DailyClaimCount = math.floor(raw.DailyClaimCount)
	end
	if isFiniteNumber(raw.PrestigeLevel) and raw.PrestigeLevel >= 0 then
		data.PrestigeLevel = math.clamp(math.floor(raw.PrestigeLevel), 0, 100)
	end

	-- Monetisation Passes, Receipts & Boost (v6+)
	if type(raw.OwnedPasses) == "table" then
		for passId, owned in pairs(raw.OwnedPasses) do
			if type(passId) == "string" and owned == true and MonetisationCatalog.Get(passId) then
				data.OwnedPasses[passId] = true
			end
		end
	end
	if type(raw.ProcessedReceipts) == "table" then
		local count = 0
		for receiptId, done in pairs(raw.ProcessedReceipts) do
			if count >= 200 then
				break
			end
			if type(receiptId) == "string" and done == true then
				data.ProcessedReceipts[receiptId] = true
				count += 1
			end
		end
	end
	if isFiniteNumber(raw.BoostExpiresAt) and raw.BoostExpiresAt >= 0 then
		data.BoostExpiresAt = math.floor(raw.BoostExpiresAt)
	end

	-- Favourites (v1+)
	if type(raw.FavouriteBuildItems) == "table" then
		for itemId, fav in pairs(raw.FavouriteBuildItems) do
			if type(itemId) == "string" and fav == true and BuildCatalog.Get(itemId) then
				data.FavouriteBuildItems[itemId] = true
			end
		end
	end

	-- AVERON Housing (v7 — non-destructively defaults returning v6 players to starter_apartment)
	if type(raw.Housing) == "table" then
		if type(raw.Housing.CurrentHomeId) == "string" and HousingCatalog.Get(raw.Housing.CurrentHomeId) then
			data.Housing.CurrentHomeId = raw.Housing.CurrentHomeId
		end
		if type(raw.Housing.OwnedHomes) == "table" then
			for homeId, owned in pairs(raw.Housing.OwnedHomes) do
				if type(homeId) == "string" and owned == true and HousingCatalog.Get(homeId) then
					data.Housing.OwnedHomes[homeId] = true
				end
			end
		end
		if isFiniteNumber(raw.Housing.LastRentPaidAt) and raw.Housing.LastRentPaidAt > 0 then
			data.Housing.LastRentPaidAt = math.floor(raw.Housing.LastRentPaidAt)
		end
		if isFiniteNumber(raw.Housing.MissedRentCycles) and raw.Housing.MissedRentCycles >= 0 then
			data.Housing.MissedRentCycles = math.clamp(math.floor(raw.Housing.MissedRentCycles), 0, 10)
		end
		data.Housing.InHardship = (raw.Housing.InHardship == true)
		if isFiniteNumber(raw.Housing.LastHardshipGrantAt) and raw.Housing.LastHardshipGrantAt >= 0 then
			data.Housing.LastHardshipGrantAt = math.floor(raw.Housing.LastHardshipGrantAt)
		end
	end

	-- AVERON Careers & Side Hustles (v7)
	if type(raw.ActiveCareerId) == "string" and CareerCatalog.GetCareer(raw.ActiveCareerId) then
		data.ActiveCareerId = raw.ActiveCareerId
	end
	if type(raw.CareerProgress) == "table" then
		for cId, prog in pairs(raw.CareerProgress) do
			local cDef = if type(cId) == "string" then CareerCatalog.GetCareer(cId) else nil
			if cDef and type(prog) == "table" then
				local rIdx = if isFiniteNumber(prog.RankIndex) then math.clamp(math.floor(prog.RankIndex), 1, #cDef.Ranks) else 1
				local shifts = if isFiniteNumber(prog.ShiftsCompleted) and prog.ShiftsCompleted >= 0 then math.floor(prog.ShiftsCompleted) else 0
				local earned = if isFiniteNumber(prog.TotalEarned) and prog.TotalEarned >= 0 then prog.TotalEarned else 0
				data.CareerProgress[cId] = {
					RankIndex = rIdx,
					ShiftsCompleted = shifts,
					TotalEarned = earned,
				}
			end
		end
	end
	if type(raw.SideHustles) == "table" then
		for hId, hSave in pairs(raw.SideHustles) do
			local hDef = if type(hId) == "string" then CareerCatalog.GetSideHustle(hId) else nil
			if hDef and type(hSave) == "table" then
				local lvl = if isFiniteNumber(hSave.Level) then math.clamp(math.floor(hSave.Level), 1, hDef.MaxLevel) else 1
				local cnt = if isFiniteNumber(hSave.CompletedCount) and hSave.CompletedCount >= 0 then math.floor(hSave.CompletedCount) else 0
				local earned = if isFiniteNumber(hSave.TotalEarned) and hSave.TotalEarned >= 0 then hSave.TotalEarned else 0
				data.SideHustles[hId] = {
					Level = lvl,
					CompletedCount = cnt,
					TotalEarned = earned,
				}
			end
		end
	end

	-- AVERON Relationships & Family (v8 — non-destructively migrated from v7)
	if type(raw.Relationships) == "table" then
		for npcId, rel in pairs(raw.Relationships) do
			if type(npcId) == "string" and NpcCatalog.Get(npcId) and type(rel) == "table" then
				local aff = if isFiniteNumber(rel.Affinity) then math.clamp(math.floor(rel.Affinity + 0.5), -100, 100) else 0
				local tr = if isFiniteNumber(rel.Trust) then math.clamp(math.floor(rel.Trust + 0.5), 0, 100) else 50
				local rawStage = if type(rel.Stage) == "string" then rel.Stage else nil
				local stage = NpcCatalog.GetStageForAffinity(aff, rawStage)
				local lastAt = if isFiniteNumber(rel.LastInteractedAt) and rel.LastInteractedAt >= 0 then math.floor(rel.LastInteractedAt) else 0
				local memories = {}
				if type(rel.Memories) == "table" then
					for _, m in ipairs(rel.Memories) do
						if #memories >= NpcCatalog.MaxMemoriesPerNpc then
							break
						end
						if type(m) == "table" and type(m.Tag) == "string" and #m.Tag > 0 then
							table.insert(memories, {
								Tag = string.sub(m.Tag, 1, 64),
								Timestamp = if isFiniteNumber(m.Timestamp) and m.Timestamp > 0 then math.floor(m.Timestamp) else now,
								Impact = if isFiniteNumber(m.Impact) then math.clamp(math.floor(m.Impact + 0.5), -25, 25) else 0,
							})
						end
					end
				end
				data.Relationships[npcId] = {
					Affinity = aff,
					Trust = tr,
					Stage = stage,
					LastInteractedAt = lastAt,
					Memories = memories,
				}
			end
		end
	end

	if type(raw.Household) == "table" then
		if type(raw.Household.SpouseNpcId) == "string" and NpcCatalog.Get(raw.Household.SpouseNpcId) then
			data.Household.SpouseNpcId = raw.Household.SpouseNpcId
		end
		if type(raw.Household.EngagedNpcId) == "string" and NpcCatalog.Get(raw.Household.EngagedNpcId) then
			data.Household.EngagedNpcId = raw.Household.EngagedNpcId
		end
		if isFiniteNumber(raw.Household.MarriageAt) and raw.Household.MarriageAt > 0 then
			data.Household.MarriageAt = math.floor(raw.Household.MarriageAt)
		end
		if type(raw.Household.SharedHomeId) == "string" and HousingCatalog.Get(raw.Household.SharedHomeId) then
			data.Household.SharedHomeId = raw.Household.SharedHomeId
		end
		if isFiniteNumber(raw.Household.Happiness) then
			data.Household.Happiness = math.clamp(math.floor(raw.Household.Happiness + 0.5), 0, 100)
		end
		if isFiniteNumber(raw.Household.LastFamilyActivityAt) and raw.Household.LastFamilyActivityAt >= 0 then
			data.Household.LastFamilyActivityAt = math.floor(raw.Household.LastFamilyActivityAt)
		end
		if type(raw.Household.FamilyMembers) == "table" then
			for _, fm in ipairs(raw.Household.FamilyMembers) do
				if #data.Household.FamilyMembers >= NpcCatalog.MaxFamilyMembers then
					break
				end
				if type(fm) == "table" and type(fm.Id) == "string" and type(fm.Name) == "string" and #fm.Name > 0 then
					local kind = if fm.Kind == "Pet" then "Pet" else "Child"
					table.insert(data.Household.FamilyMembers, {
						Id = string.sub(fm.Id, 1, 32),
						Name = string.sub(fm.Name, 1, 24),
						Kind = kind,
						JoinedAt = if isFiniteNumber(fm.JoinedAt) and fm.JoinedAt > 0 then math.floor(fm.JoinedAt) else now,
					})
				end
			end
		end
	end

	-- AVERON Advanced Business Operations (v8)
	if type(raw.BusinessOps) == "table" then
		for bId, ops in pairs(raw.BusinessOps) do
			if type(bId) == "string" and BusinessCatalog.Get(bId) and type(ops) == "table" then
				local tier = if type(ops.PricingTier) == "string" and BusinessChallengeCatalog.GetPricingTier(ops.PricingTier)
					then ops.PricingTier
					else "standard"
				local shiftMode = if ops.ShiftMode == "extended_16h" or ops.ShiftMode == "ops_24h"
					then ops.ShiftMode
					else "standard_8h"
				data.BusinessOps[bId] = {
					Reputation = if isFiniteNumber(ops.Reputation) then math.clamp(math.floor(ops.Reputation + 0.5), 0, 100) else 60,
					SupplyPct = if isFiniteNumber(ops.SupplyPct) then math.clamp(math.floor(ops.SupplyPct + 0.5), 0, 100) else 100,
					PricingTier = tier,
					Branches = if isFiniteNumber(ops.Branches) then math.clamp(math.floor(ops.Branches), 0, BusinessChallengeCatalog.MaxBranchesPerBusiness) else 0,
					StaffMorale = if isFiniteNumber(ops.StaffMorale) then math.clamp(math.floor(ops.StaffMorale + 0.5), 0, 100) else 75,
					AutoRestock = (ops.AutoRestock == true),
					ShiftMode = shiftMode,
				}
			end
		end
	end

	-- AVERON Stock Exchange Portfolio (v8)
	if type(raw.StockPortfolio) == "table" then
		local sp = raw.StockPortfolio
		if type(sp.Positions) == "table" then
			for ticker, pos in pairs(sp.Positions) do
				local sDef = if type(ticker) == "string" then StockCatalog.Get(ticker) else nil
				if sDef and type(pos) == "table" and isFiniteNumber(pos.Shares) then
					local shares = math.clamp(math.floor(pos.Shares), 0, StockCatalog.MaxSharesPerPosition)
					if shares > 0 then
						local avgCost = if isFiniteNumber(pos.AvgCost) and pos.AvgCost > 0
							then math.clamp(StockCatalog.RoundPrice(pos.AvgCost), sDef.MinPrice * 0.25, sDef.MaxPrice * 4)
							else sDef.BasePrice
						data.StockPortfolio.Positions[ticker] = {
							Shares = shares,
							AvgCost = avgCost,
						}
					end
				end
			end
		end
		if type(sp.LimitOrders) == "table" then
			for _, ord in ipairs(sp.LimitOrders) do
				if #data.StockPortfolio.LimitOrders >= StockCatalog.MaxOpenLimitOrders then
					break
				end
				if type(ord) == "table" and type(ord.Id) == "string" and type(ord.Ticker) == "string" then
					local sDef = StockCatalog.Get(ord.Ticker)
					local sideValid = (ord.Side == "buy" or ord.Side == "sell")
					if sDef and sideValid and isFiniteNumber(ord.Shares) and isFiniteNumber(ord.TargetPrice) then
						local sh = math.clamp(math.floor(ord.Shares), 1, StockCatalog.MaxSharesPerOrder)
						local tp = math.clamp(StockCatalog.RoundPrice(ord.TargetPrice), sDef.MinPrice, sDef.MaxPrice)
						table.insert(data.StockPortfolio.LimitOrders, {
							Id = string.sub(ord.Id, 1, 32),
							Ticker = ord.Ticker,
							Side = ord.Side,
							Shares = sh,
							TargetPrice = tp,
							CreatedAt = if isFiniteNumber(ord.CreatedAt) and ord.CreatedAt > 0 then math.floor(ord.CreatedAt) else now,
						})
					end
				end
			end
		end
		if type(sp.Watchlist) == "table" then
			local wl: { [string]: boolean } = {}
			for ticker, watched in pairs(sp.Watchlist) do
				if type(ticker) == "string" and watched == true and StockCatalog.Get(ticker) then
					wl[ticker] = true
				end
			end
			data.StockPortfolio.Watchlist = wl
		end
		if isFiniteNumber(sp.RealizedPnL) then
			data.StockPortfolio.RealizedPnL = math.clamp(math.floor(sp.RealizedPnL + 0.5), -GameConfig.Economy.MaxCashCap, GameConfig.Economy.MaxCashCap)
		end
		if isFiniteNumber(sp.TotalDividendsEarned) and sp.TotalDividendsEarned >= 0 then
			data.StockPortfolio.TotalDividendsEarned = math.clamp(math.floor(sp.TotalDividendsEarned + 0.5), 0, GameConfig.Economy.MaxCashCap)
		end
		if type(sp.RecentTrades) == "table" then
			for _, tr in ipairs(sp.RecentTrades) do
				if #data.StockPortfolio.RecentTrades >= StockCatalog.MaxTradeHistory then
					break
				end
				if type(tr) == "table" and type(tr.Ticker) == "string" and StockCatalog.Get(tr.Ticker) then
					if isFiniteNumber(tr.Shares) and isFiniteNumber(tr.Price) and isFiniteNumber(tr.Total) then
						table.insert(data.StockPortfolio.RecentTrades, {
							Ticker = tr.Ticker,
							Side = if tr.Side == "sell" or tr.Side == "dividend" then tr.Side else "buy",
							Shares = math.max(0, math.floor(tr.Shares)),
							Price = math.max(0, StockCatalog.RoundPrice(tr.Price)),
							Total = math.max(0, math.floor(tr.Total + 0.5)),
							Timestamp = if isFiniteNumber(tr.Timestamp) and tr.Timestamp > 0 then math.floor(tr.Timestamp) else now,
						})
					end
				end
			end
		end
	end

	-- AVERON Core Foundations (v9 — non-destructively migrated from v8)
	if type(raw.Profile) == "table" then
		local p = raw.Profile
		if type(p.Bio) == "string" and #p.Bio > 0 then
			data.Profile.Bio = string.sub(p.Bio, 1, 140)
		end
		if type(p.AppearancePreset) == "string" and (p.AppearancePreset == "Executive" or p.AppearancePreset == "Casual" or p.AppearancePreset == "Tech" or p.AppearancePreset == "Luxury") then
			data.Profile.AppearancePreset = p.AppearancePreset
		end
		if type(p.CurrentLocation) == "string" and #p.CurrentLocation > 0 then
			data.Profile.CurrentLocation = string.sub(p.CurrentLocation, 1, 64)
		end
		if isFiniteNumber(p.Energy) then
			data.Profile.Energy = math.clamp(math.floor(p.Energy + 0.5), 0, 100)
		end
		if type(p.Skills) == "table" then
			for _, sk in ipairs({ "Finance", "Leadership", "Charisma", "Logistics", "Tech" }) do
				local v = (p.Skills :: any)[sk]
				if isFiniteNumber(v) then
					(data.Profile.Skills :: any)[sk] = math.clamp(math.floor(v), 1, 100)
				end
			end
		end
		if type(p.Settings) == "table" then
			if type(p.Settings.SoundEnabled) == "boolean" then
				data.Profile.Settings.SoundEnabled = p.Settings.SoundEnabled
			end
			if type(p.Settings.NotificationsEnabled) == "boolean" then
				data.Profile.Settings.NotificationsEnabled = p.Settings.NotificationsEnabled
			end
			if type(p.Settings.AllowHomeVisitors) == "boolean" then
				data.Profile.Settings.AllowHomeVisitors = p.Settings.AllowHomeVisitors
			end
			if type(p.Settings.DoorLocked) == "boolean" then
				data.Profile.Settings.DoorLocked = p.Settings.DoorLocked
			end
		end
		if type(p.EquippedItems) == "table" then
			for cat, itemId in pairs(p.EquippedItems) do
				if type(cat) == "string" and type(itemId) == "string" and ItemCatalog.Get(itemId) then
					data.Profile.EquippedItems[cat] = itemId
				end
			end
		end
	end

	if type(raw.Inventory) == "table" then
		local inv: { [string]: number } = { averon_phone_pro = 1 }
		local slots = 1
		for itemId, qty in pairs(raw.Inventory) do
			if slots >= ItemCatalog.MaxInventorySlots then
				break
			end
			local def = if type(itemId) == "string" then ItemCatalog.Get(itemId) else nil
			if def and isFiniteNumber(qty) then
				local cleanQty = math.clamp(math.floor(qty), 0, def.MaxStack)
				if cleanQty > 0 then
					inv[itemId] = cleanQty
					slots += 1
				end
			end
		end
		data.Inventory = inv
	end

	if type(raw.HomeStorage) == "table" then
		local slots = 0
		for itemId, qty in pairs(raw.HomeStorage) do
			if slots >= ItemCatalog.MaxHomeStorageSlots then
				break
			end
			local def = if type(itemId) == "string" then ItemCatalog.Get(itemId) else nil
			if def and isFiniteNumber(qty) then
				local cleanQty = math.clamp(math.floor(qty), 0, def.MaxStack * 2)
				if cleanQty > 0 then
					data.HomeStorage[itemId] = cleanQty
					slots += 1
				end
			end
		end
	end

	if type(raw.HomeFurniture) == "table" then
		for _, f in ipairs(raw.HomeFurniture) do
			if #data.HomeFurniture >= 30 then
				break
			end
			if type(f) == "table" and type(f.Uid) == "string" and type(f.ItemId) == "string" and ItemCatalog.Get(f.ItemId) then
				table.insert(data.HomeFurniture, {
					Uid = string.sub(f.Uid, 1, 32),
					ItemId = f.ItemId,
					Slot = if type(f.Slot) == "string" then string.sub(f.Slot, 1, 24) else "living_room",
				})
			end
		end
	end

	if type(raw.FinancialHistory) == "table" then
		for _, tx in ipairs(raw.FinancialHistory) do
			if #data.FinancialHistory >= 30 then
				break
			end
			if type(tx) == "table" and type(tx.Id) == "string" and type(tx.Kind) == "string" and isFiniteNumber(tx.Amount) then
				table.insert(data.FinancialHistory, {
					Id = string.sub(tx.Id, 1, 32),
					Kind = string.sub(tx.Kind, 1, 16),
					Amount = math.clamp(math.floor(tx.Amount + 0.5), -GameConfig.Economy.MaxCashCap, GameConfig.Economy.MaxCashCap),
					Source = if type(tx.Source) == "string" then string.sub(tx.Source, 1, 48) else "AVERON",
					Account = if tx.Account == "Bank" then "Bank" else "Cash",
					Timestamp = if isFiniteNumber(tx.Timestamp) and tx.Timestamp > 0 then math.floor(tx.Timestamp) else now,
				})
			end
		end
	end

	-- AVERON Account-Level vs. Personal World Separation (v10 — private-by-default)
	if type(raw.AccountMeta) == "table" then
		local am = raw.AccountMeta
		if isFiniteNumber(am.MaxWorldSlots) then
			data.AccountMeta.MaxWorldSlots = math.clamp(math.floor(am.MaxWorldSlots), 1, 10)
		end
		if type(am.PersonalWorlds) == "table" and #am.PersonalWorlds > 0 then
			local worlds = {}
			for _, w in ipairs(am.PersonalWorlds) do
				if #worlds >= data.AccountMeta.MaxWorldSlots then
					break
				end
				if type(w) == "table" and type(w.WorldId) == "string" and #w.WorldId > 0 then
					local priv = if w.Privacy == "Friends" or w.Privacy == "Public" then w.Privacy else "Private"
					local collabs = {}
					if type(w.Collaborators) == "table" then
						for _, uid in ipairs(w.Collaborators) do
							if #collabs >= 20 then break end
							if isFiniteNumber(uid) and uid > 0 then
								table.insert(collabs, math.floor(uid))
							end
						end
					end
					table.insert(worlds, {
						WorldId = string.sub(w.WorldId, 1, 32),
						Name = if type(w.Name) == "string" and #w.Name > 0 then string.sub(w.Name, 1, 40) else "My AVERON City",
						Privacy = priv,
						Collaborators = collabs,
						CreatedAt = if isFiniteNumber(w.CreatedAt) and w.CreatedAt > 0 then math.floor(w.CreatedAt) else now,
						LastVisitedAt = if isFiniteNumber(w.LastVisitedAt) and w.LastVisitedAt > 0 then math.floor(w.LastVisitedAt) else now,
					})
				end
			end
			if #worlds > 0 then
				data.AccountMeta.PersonalWorlds = worlds
			end
		end
		if type(am.ActiveWorldId) == "string" and #am.ActiveWorldId > 0 then
			data.AccountMeta.ActiveWorldId = string.sub(am.ActiveWorldId, 1, 32)
		end
	end

	return data
end

return PlayerDataMigration
