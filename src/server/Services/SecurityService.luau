--!strict
--[[
	SecurityService.luau
	Server-side rate limiting, payload validation, and exploit telemetry.
	All RemoteEvent / RemoteFunction handlers must gate through SecurityService.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)

local SecurityService = {}

-- Sliding window timestamps per userId -> actionKey -> { number }
local _rateWindows: { [number]: { [string]: { number } } } = {}
local _violationCounts: { [number]: number } = {}

function SecurityService.CheckRateLimit(player: Player, actionKey: string): boolean
	local limitPerSec = (GameConfig.RateLimits :: { [string]: number })[actionKey] or 5
	local userId = player.UserId
	local now = os.clock()

	local userBuckets = _rateWindows[userId]
	if not userBuckets then
		userBuckets = {}
		_rateWindows[userId] = userBuckets
	end

	local timestamps = userBuckets[actionKey]
	if not timestamps then
		timestamps = {}
		userBuckets[actionKey] = timestamps
	end

	-- Prune entries older than 1 second
	local writeIdx = 1
	for i = 1, #timestamps do
		if (now - timestamps[i]) <= 1.0 then
			timestamps[writeIdx] = timestamps[i]
			writeIdx += 1
		end
	end
	for i = writeIdx, #timestamps do
		timestamps[i] = nil
	end

	if #timestamps >= limitPerSec then
		SecurityService.RecordViolation(player, "RateLimit:" .. actionKey)
		return false
	end

	table.insert(timestamps, now)
	return true
end

function SecurityService.IsFiniteNumber(value: any): boolean
	if type(value) ~= "number" then
		return false
	end
	-- Guard against NaN and +/-Inf
	if value ~= value or value == math.huge or value == -math.huge then
		return false
	end
	return true
end

function SecurityService.IsValidPositiveNumber(value: any): boolean
	return SecurityService.IsFiniteNumber(value) and (value :: number) > 0
end

function SecurityService.IsValidString(value: any, maxLen: number?): boolean
	if type(value) ~= "string" then
		return false
	end
	local limit = maxLen or 64
	if #value == 0 or #value > limit then
		return false
	end
	return true
end

function SecurityService.RecordViolation(player: Player, reason: string)
	local userId = player.UserId
	local count = (_violationCounts[userId] or 0) + 1
	_violationCounts[userId] = count
	warn(string.format("[SecurityService] Player %s (%d) flagged (%d): %s", player.Name, userId, count, reason))
end

function SecurityService.GetViolationCount(player: Player): number
	return _violationCounts[player.UserId] or 0
end

function SecurityService.ClearPlayer(player: Player)
	_rateWindows[player.UserId] = nil
	_violationCounts[player.UserId] = nil
end

return SecurityService
