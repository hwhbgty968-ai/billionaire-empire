--!strict
--[[
	PlayerDataService.luau
	Reliable DataStoreService persistence for AVERON (retaining the existing
	BillionaireEmpire_PlayerData_v1 namespace for non-destructive v6 -> v7 migration).
	Delegates schema creation & validation to pure PlayerDataMigration so migrations
	are 100% unit-tested before touching live player data.
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)
local PlayerDataMigration = require(ReplicatedStorage.Shared.Utils.PlayerDataMigration)

type PlayerData = DataTypes.PlayerData

local PlayerDataService = {}

-- Retained intentionally per owner approval for lossless v6 -> v7 compatibility
local DATASTORE_NAME = "BillionaireEmpire_PlayerData_v1"
local KEY_PREFIX = "BE_PLAYER_"
local MAX_RETRIES = 4

local _store: DataStore? = nil
local _storeAvailable = false
local _profiles: { [number]: PlayerData } = {}
local _dirty: { [number]: boolean } = {}
local _sessionStart: { [number]: number } = {}
local _saving: { [number]: boolean } = {}
local _loadFailed: { [number]: boolean } = {} -- Recovery safeguard: never overwrite cloud data if load failed

function PlayerDataService.CreateDefaultData(): PlayerData
	return PlayerDataMigration.CreateDefaultData()
end

function PlayerDataService.MigrateAndValidate(raw: any): PlayerData
	return PlayerDataMigration.MigrateAndValidate(raw)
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
	_loadFailed[userId] = false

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
		-- Safeguard: mark loadFailed so we NEVER overwrite existing cloud data on leave
		_loadFailed[userId] = true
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
	if _loadFailed[userId] then
		warn(string.format("[PlayerDataService] Skipping save for %s (%d) to protect cloud data after load failure.", player.Name, userId))
		return false
	end
	if _saving[userId] then
		return false
	end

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
		store:UpdateAsync(key, function(oldData)
			-- Compatibility safeguard: never downgrade a newer schema version in cloud storage
			if type(oldData) == "table" and type(oldData.SchemaVersion) == "number" and oldData.SchemaVersion > data.SchemaVersion then
				warn("[PlayerDataService] Cloud schema is newer than server schema; preserving cloud record.")
				return nil
			end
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
	_loadFailed[userId] = nil
end

return PlayerDataService
