--!strict
--[[
	LeaderboardService.luau
	Global Top Net Worth leaderboard backed by Roblox OrderedDataStore
	with automatic graceful fallback to live in-server rankings in Studio.
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)

export type LeaderboardEntry = {
	Rank: number,
	UserId: number,
	DisplayName: string,
	NetWorth: number,
}

local LeaderboardService = {}

local ORDERED_STORE_NAME = "BillionaireEmpire_NetWorth_v1"
local _orderedStore: OrderedDataStore? = nil
local _cachedGlobal: { LeaderboardEntry } = {}

local function refreshCache()
	if not _orderedStore then
		return
	end
	local store = _orderedStore
	local ok, pages = pcall(function()
		return store:GetSortedAsync(false, 10)
	end)
	if not ok or not pages then
		return
	end

	local entries: { LeaderboardEntry } = {}
	local currentPage = pages:GetCurrentPage()
	for rank, item in ipairs(currentPage) do
		local uid = tonumber(item.key) or 0
		local name = "Tycoon #" .. tostring(uid)
		local p = Players:GetPlayerByUserId(uid)
		if p then
			name = p.DisplayName
		else
			local okName, resolved = pcall(function()
				return Players:GetNameFromUserIdAsync(uid)
			end)
			if okName and type(resolved) == "string" then
				name = resolved
			end
		end
		table.insert(entries, {
			Rank = rank,
			UserId = uid,
			DisplayName = name,
			NetWorth = tonumber(item.value) or 0,
		})
	end
	_cachedGlobal = entries
end

function LeaderboardService.Init()
	local ok, store = pcall(function()
		return DataStoreService:GetOrderedDataStore(ORDERED_STORE_NAME)
	end)
	if ok and store then
		_orderedStore = store
	end

	task.spawn(function()
		while true do
			-- Push current server players' Net Worth scores
			if _orderedStore then
				local store = _orderedStore
				for _, player in ipairs(Players:GetPlayers()) do
					local data = PlayerDataService.GetData(player)
					if data then
						local nw = EconomyService.ComputeMetrics(data).NetWorth
						pcall(function()
							store:SetAsync(tostring(player.UserId), math.floor(nw))
						end)
					end
				end
				refreshCache()
			end
			task.wait(60)
		end
	end)
end

function LeaderboardService.GetTopPlayers(): { LeaderboardEntry }
	if #_cachedGlobal > 0 then
		return _cachedGlobal
	end

	-- Live server fallback (used in Studio local testing or before first flush)
	local entries: { LeaderboardEntry } = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local data = PlayerDataService.GetData(player)
		if data then
			table.insert(entries, {
				Rank = 0,
				UserId = player.UserId,
				DisplayName = player.DisplayName,
				NetWorth = EconomyService.ComputeMetrics(data).NetWorth,
			})
		end
	end
	table.sort(entries, function(a, b)
		return a.NetWorth > b.NetWorth
	end)
	for i, e in ipairs(entries) do
		e.Rank = i
	end
	return entries
end

return LeaderboardService
