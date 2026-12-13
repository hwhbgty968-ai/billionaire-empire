--!strict
--[[
	PlayerDataService.luau
	Reliable DataStoreService persistence with schema versioning, migrations,
	deep validation, exponential backoff retries, autosaving, and safe BindToClose.
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local BusinessCatalog = require(ReplicatedStorage.Shared.Config.BusinessCatalog)
local BuildCatalog = require(ReplicatedStorage.Shared.Config.BuildCatalog)
local UpgradeCatalog = require(ReplicatedStorage.Shared.Config.UpgradeCatalog)
local EmployeeCatalog = require(ReplicatedStorage.Shared.Config.EmployeeCatalog)
local DistrictCatalog = require(ReplicatedStorage.Shared.Config.DistrictCatalog)
local CollectionCatalog = require(ReplicatedStorage.Shared.Config.CollectionCatalog)
local QuestCatalog = require(ReplicatedStorage.Shared.Config.QuestCatalog)
local MonetisationCatalog = require(ReplicatedStorage.Shared.Config.MonetisationCatalog)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)

type PlayerData = DataTypes.PlayerData
type BusinessSave = DataTypes.BusinessSave
type StructureSave = DataTypes.StructureSave
type EmployeeSave = DataTypes.EmployeeSave

local PlayerDataService = {}

local DATASTORE_NAME = "BillionaireEmpire_PlayerData_v1"
local KEY_PREFIX = "BE_PLAYER_"
local MAX_RETRIES = 4

local _store: DataStore? = nil
local _storeAvailable = false
local _profiles: { [number]: PlayerData } = {}
local _dirty: { [number]: boolean } = {}
local _sessionStart: { [number]: number } = {}
local _saving: { [number]: boolean } = {}

local function isFiniteNumber(v: any): boolean
	return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

function PlayerDataService.CreateDefaultData(): PlayerData
	local now = os.time()
	return {
		SchemaVersion = GameConfig.DataSchemaVersion,
		Cash = GameConfig.Economy.StartingCash,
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
		CreatedAt = now,
		LastSavedAt = now,
	}
end

function PlayerDataService.MigrateAndValidate(raw: any): PlayerData
	local data = PlayerDataService.CreateDefaultData()
	if type(raw) ~= "table" then
		return data
	end

	-- Future schema migrations run sequentially here:
	-- local version = if type(raw.SchemaVersion) == "number" then raw.SchemaVersion else 0
	-- if version < 2 then ... end
	data.SchemaVersion = GameConfig.DataSchemaVersion

	if isFiniteNumber(raw.Cash) then
		data.Cash = math.clamp(raw.Cash, 0, GameConfig.Economy.MaxCashCap)
	end
	if isFiniteNumber(raw.LifetimeEarnings) then
		data.LifetimeEarnings = math.clamp(raw.LifetimeEarnings, data.Cash, GameConfig.Economy.MaxCashCap)
	else
		data.LifetimeEarnings = math.max(data.Cash, GameConfig.Economy.StartingCash)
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

	-- Validate owned businesses against catalog
	if type(raw.Businesses) == "table" then
		for businessId, bSave in pairs(raw.Businesses) do
			local def = if type(businessId) == "string" then BusinessCatalog.Get(businessId) else nil
			if def and type(bSave) == "table" then
				local lvl = if isFiniteNumber(bSave.Level) then math.clamp(math.floor(bSave.Level), 1, def.MaxLevel) else 1
				local earned = if isFiniteNumber(bSave.TotalEarned) and bSave.TotalEarned >= 0 then bSave.TotalEarned else 0
				local foundedAt = if isFiniteNumber(bSave.FoundedAt) and bSave.FoundedAt > 0 then math.floor(bSave.FoundedAt) else os.time()
				data.Businesses[businessId] = {
					Id = businessId,
					Level = lvl,
					FoundedAt = foundedAt,
					TotalEarned = earned,
				}
			end
		end
	end

	-- Validate hired employees against EmployeeCatalog (v1 -> v2 migration defaults to empty)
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
						HiredAt = if isFiniteNumber(emp.HiredAt) and emp.HiredAt > 0 then math.floor(emp.HiredAt) else os.time(),
					})
				end
			end
		end
	end

	-- Validate placed structures against catalog & plot cap
	if type(raw.Structures) == "table" then
		local count = 0
		for _, s in ipairs(raw.Structures) do
			if count >= GameConfig.Plots.MaxStructuresPerPlot then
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

	-- Validate empire upgrades
	if type(raw.Upgrades) == "table" then
		for upgradeId, owned in pairs(raw.Upgrades) do
			if type(upgradeId) == "string" and owned == true and UpgradeCatalog.Get(upgradeId) then
				data.Upgrades[upgradeId] = true
			end
		end
	end

	-- Validate unlocked districts (v2 -> v3 migration always keeps starter_district unlocked)
	data.UnlockedDistricts.starter_district = true
	if type(raw.UnlockedDistricts) == "table" then
		for districtId, unlocked in pairs(raw.UnlockedDistricts) do
			if type(districtId) == "string" and unlocked == true and DistrictCatalog.Get(districtId) then
				data.UnlockedDistricts[districtId] = true
			end
		end
	end

	-- Validate collectibles & showcase likes (v3 -> v4)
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

	-- Validate quests, daily claims, and prestige (v4 -> v5)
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

	-- Validate monetisation passes, receipts, and boost expiry (v5 -> v6)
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

	-- Validate favourites
	if type(raw.FavouriteBuildItems) == "table" then
		for itemId, fav in pairs(raw.FavouriteBuildItems) do
			if type(itemId) == "string" and fav == true and BuildCatalog.Get(itemId) then
				data.FavouriteBuildItems[itemId] = true
			end
		end
	end

	return data
end

local function retryAsync(fn: () -> any): (boolean, any)
	local lastErr: any = nil
	for attempt = 1, MAX_RETRIES do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		lastErr = result
		if attempt < MAX_RETRIES then
			task.wait(0.5 * (2 ^ (attempt - 1)))
		end
	end
	return false, lastErr
end

function PlayerDataService.Init()
	local ok, storeOrErr = pcall(function()
		return DataStoreService:GetDataStore(DATASTORE_NAME)
	end)
	if ok and storeOrErr then
		_store = storeOrErr
		_storeAvailable = true
	else
		_storeAvailable = false
		warn("[PlayerDataService] DataStoreService unavailable (Studio local mode?): " .. tostring(storeOrErr))
	end

	-- Periodic autosave loop
	task.spawn(function()
		while true do
			task.wait(GameConfig.Economy.AutoSaveIntervalSeconds)
			for _, player in ipairs(Players:GetPlayers()) do
				if _dirty[player.UserId] then
					PlayerDataService.SavePlayer(player)
				end
			end
		end
	end)

	-- Safe shutdown handling
	game:BindToClose(function()
		local activePlayers = Players:GetPlayers()
		local remaining = #activePlayers
		if remaining == 0 then
			return
		end
		for _, player in ipairs(activePlayers) do
			task.spawn(function()
				PlayerDataService.SavePlayer(player)
				remaining -= 1
			end)
		end
		local deadline = os.clock() + 20
		while remaining > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

function PlayerDataService.LoadPlayer(player: Player): PlayerData
	local userId = player.UserId
	_sessionStart[userId] = os.time()

	if not _storeAvailable or not _store then
		local fallback = PlayerDataService.CreateDefaultData()
		_profiles[userId] = fallback
		_dirty[userId] = false
		return fallback
	end

	local key = KEY_PREFIX .. tostring(userId)
	local store = _store
	local ok, raw = retryAsync(function()
		return store:GetAsync(key)
	end)

	if not ok then
		warn(string.format("[PlayerDataService] Failed to load data for %s (%d): %s", player.Name, userId, tostring(raw)))
		-- In Studio unpublished places, GetAsync fails with 403/502; fall back cleanly without overwriting cloud data.
		if RunService:IsStudio() then
			_storeAvailable = false
		end
		local fallback = PlayerDataService.CreateDefaultData()
		_profiles[userId] = fallback
		_dirty[userId] = false
		return fallback
	end

	local profile = PlayerDataService.MigrateAndValidate(raw)
	_profiles[userId] = profile
	_dirty[userId] = false
	return profile
end

function PlayerDataService.GetData(player: Player): PlayerData?
	return _profiles[player.UserId]
end

function PlayerDataService.MarkDirty(player: Player)
	_dirty[player.UserId] = true
end

function PlayerDataService.GetCurrentPlaytime(player: Player): number
	local data = _profiles[player.UserId]
	if not data then
		return 0
	end
	local started = _sessionStart[player.UserId] or os.time()
	return data.PlaytimeSeconds + math.max(0, os.time() - started)
end

function PlayerDataService.SavePlayer(player: Player): boolean
	local userId = player.UserId
	local data = _profiles[userId]
	if not data then
		return false
	end
	if _saving[userId] then
		return false
	end

	-- Fold session playtime into stored playtime
	local now = os.time()
	local started = _sessionStart[userId] or now
	data.PlaytimeSeconds += math.max(0, now - started)
	_sessionStart[userId] = now
	data.LastSavedAt = now

	if not _storeAvailable or not _store then
		_dirty[userId] = false
		return true
	end

	_saving[userId] = true
	local key = KEY_PREFIX .. tostring(userId)
	local store = _store

	local ok, err = retryAsync(function()
		store:UpdateAsync(key, function(_oldData)
			return data
		end)
		return true
	end)

	_saving[userId] = false

	if not ok then
		warn(string.format("[PlayerDataService] Failed to save data for %s (%d): %s", player.Name, userId, tostring(err)))
		return false
	end

	_dirty[userId] = false
	return true
end

function PlayerDataService.UnloadPlayer(player: Player)
	PlayerDataService.SavePlayer(player)
	local userId = player.UserId
	_profiles[userId] = nil
	_dirty[userId] = nil
	_sessionStart[userId] = nil
	_saving[userId] = nil
end

return PlayerDataService
