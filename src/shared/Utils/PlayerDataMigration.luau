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
					table.insert(data.Employees, {
						Uid = emp.Uid,
						RoleId = emp.RoleId,
						Name = if type(emp.Name) == "string" and #emp.Name > 0 then string.sub(emp.Name, 1, 24) else rDef.Title,
						SkillLevel = skill,
						HiredAt = if isFiniteNumber(emp.HiredAt) and emp.HiredAt > 0 then math.floor(emp.HiredAt) else now,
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

	return data
end

return PlayerDataMigration
