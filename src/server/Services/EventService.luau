--!strict
--[[
	EventService.luau
	Server-side World Events, Dynamic World Market Index, and Day/Night + Weather cycle.
	Includes: Festivals, Celebrity Visits, Tourism Booms, Customer Rushes,
	Business Exhibitions, and Seasonal Galas.
]]

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")

local EconomyService = require(script.Parent.EconomyService)
local NewsService = require(script.Parent.NewsService)

export type WorldEventDef = {
	Id: string,
	Name: string,
	Description: string,
	RevenueMultiplier: number,
	DurationSeconds: number,
}

local EventService = {}

EventService.Catalog = {
	{
		Id = "city_festival",
		Name = "City Music Festival",
		Description = "Thousands flock to the districts! +35% Empire Revenue.",
		RevenueMultiplier = 1.35,
		DurationSeconds = 45,
	},
	{
		Id = "celebrity_visit",
		Name = "VIP Celebrity Visit",
		Description = "A-list icons are touring local shops! +50% Empire Revenue.",
		RevenueMultiplier = 1.50,
		DurationSeconds = 40,
	},
	{
		Id = "tourism_boom",
		Name = "International Tourism Boom",
		Description = "Global travelers flood the boulevard! +40% Empire Revenue.",
		RevenueMultiplier = 1.40,
		DurationSeconds = 50,
	},
	{
		Id = "customer_rush",
		Name = "Golden Customer Rush",
		Description = "Peak shopping frenzy across all industries! +60% Empire Revenue.",
		RevenueMultiplier = 1.60,
		DurationSeconds = 35,
	},
	{
		Id = "global_exhibition",
		Name = "Global Business Expo",
		Description = "Investors are scouting standout empires! +30% Empire Revenue.",
		RevenueMultiplier = 1.30,
		DurationSeconds = 50,
	},
	{
		Id = "seasonal_gala",
		Name = "Seasonal Billionaire Gala",
		Description = "Luxury spending surges citywide! +45% Empire Revenue.",
		RevenueMultiplier = 1.45,
		DurationSeconds = 45,
	},
} :: { WorldEventDef }

local _activeEvent: WorldEventDef? = nil
local _marketIndex = 1.00

function EventService.GetActiveEventId(): string?
	return if _activeEvent then _activeEvent.Id else nil
end

function EventService.GetWorldModifiers(): (string?, number, number)
	local evName = if _activeEvent then _activeEvent.Name else nil
	local evMult = if _activeEvent then _activeEvent.RevenueMultiplier else 1.0
	return evName, evMult, _marketIndex
end

function EventService.Init()
	EconomyService.SetWorldModifierProvider(EventService.GetWorldModifiers)

	-- World Events & Dynamic Market loop
	task.spawn(function()
		local idx = 0
		while true do
			-- Calm market period (45s) with gentle dynamic market index fluctuation (0.95x - 1.20x)
			_activeEvent = nil
			_marketIndex = math.floor((0.95 + math.random() * 0.25) * 100 + 0.5) / 100
			for _, p in ipairs(Players:GetPlayers()) do
				EconomyService.BroadcastState(p)
			end
			task.wait(45)

			-- Trigger next World Event
			idx = (idx % #EventService.Catalog) + 1
			local ev = EventService.Catalog[idx]
			_activeEvent = ev
			NewsService.Publish("World", "WORLD EVENT: " .. ev.Name, ev.Description)
			for _, p in ipairs(Players:GetPlayers()) do
				EconomyService.SendToast(p, "WORLD EVENT: " .. ev.Name, ev.Description, "warning")
				EconomyService.BroadcastState(p)
			end
			task.wait(ev.DurationSeconds)
		end
	end)

	-- Smooth cinematic Day/Night & atmospheric lighting cycle
	task.spawn(function()
		while true do
			Lighting.ClockTime = (Lighting.ClockTime + 0.008) % 24
			task.wait(1)
		end
	end)
end

return EventService
