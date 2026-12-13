--!strict
--[[
	Formatters.luau
	Pure formatting utilities for currency, compact numbers, rates, and durations.
]]

local Formatters = {}

local SUFFIXES = {
	{ Threshold = 1e12, Suffix = "T" },
	{ Threshold = 1e9, Suffix = "B" },
	{ Threshold = 1e6, Suffix = "M" },
	{ Threshold = 1e3, Suffix = "K" },
}

function Formatters.AddCommas(amount: number): string
	local sign = if amount < 0 then "-" else ""
	local whole = math.floor(math.abs(amount) + 0.5)
	local str = tostring(whole)
	local formatted = str
	while true do
		local nextStr, count = string.gsub(formatted, "^(%d+)(%d%d%d)", "%1,%2")
		formatted = nextStr
		if count == 0 then
			break
		end
	end
	return sign .. formatted
end

function Formatters.Currency(amount: number): string
	if amount ~= amount then -- NaN guard
		return "$0"
	end
	local absVal = math.abs(amount)
	local sign = if amount < 0 then "-" else ""

	if absVal < 10000 then
		return sign .. "$" .. Formatters.AddCommas(absVal)
	end

	for _, entry in ipairs(SUFFIXES) do
		if absVal >= entry.Threshold then
			local scaled = absVal / entry.Threshold
			return string.format("%s$%.2f%s", sign, scaled, entry.Suffix)
		end
	end

	return sign .. "$" .. Formatters.AddCommas(absVal)
end

function Formatters.CurrencyPerSec(rate: number): string
	local sign = if rate >= 0 then "+" else "-"
	local absRate = math.abs(rate)
	if absRate < 1000 then
		if math.abs(absRate - math.floor(absRate)) < 0.05 then
			return string.format("%s$%d/s", sign, math.floor(absRate + 0.5))
		end
		return string.format("%s$%.1f/s", sign, absRate)
	end
	return sign .. Formatters.Currency(absRate) .. "/s"
end

function Formatters.Duration(seconds: number): string
	local total = math.max(0, math.floor(seconds))
	local hours = math.floor(total / 3600)
	local mins = math.floor((total % 3600) / 60)
	local secs = total % 60
	if hours > 0 then
		return string.format("%dh %dm", hours, mins)
	elseif mins > 0 then
		return string.format("%dm %ds", mins, secs)
	else
		return string.format("%ds", secs)
	end
end

return Formatters
