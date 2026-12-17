--!strict
--[[
	EventService.luau
	Server-side World Events, Dynamic World Market Index, and Day/Night + Weather cycle.
	Includes: Festivals, Celebrity Visits, Tourism Booms, Customer Rushes,
	Business Exhibitions, and Seasonal Galas.
]]

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EconomyService = require(script.Parent.EconomyService)
local NewsService = require(script.Parent.NewsService)
local DistrictPlazaAndRoadsBuilder = require(script.Parent.Parent.Builders.DistrictPlazaAndRoadsBuilder)
local PlazaLandscapeConfig = require(ReplicatedStorage.Shared.Config.PlazaLandscapeConfig)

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
		Description = "Festivals lift local foot traffic! +18% Demand Bonus.",
		RevenueMultiplier = 1.18,
		DurationSeconds = 45,
	},
	{
		Id = "slow_market_week",
		Name = "Slow Market Week",
		Description = "Cautious consumer spending cools demand (-18%). Watch payroll & stock!",
		RevenueMultiplier = 0.82,
		DurationSeconds = 45,
	},
	{
		Id = "tourism_boom",
		Name = "Waterfront Tourism Wave",
		Description = "Visitors tour AVERON districts! +22% Demand Bonus.",
		RevenueMultiplier = 1.22,
		DurationSeconds = 45,
	},
	{
		Id = "supply_crunch",
		Name = "Regional Supply Slowdown",
		Description = "Higher wholesale friction slows commerce (-14%). Keep reserves ready.",
		RevenueMultiplier = 0.86,
		DurationSeconds = 40,
	},
	{
		Id = "global_exhibition",
		Name = "AVERON Trade Expo",
		Description = "Industry leaders visit local businesses! +15% Demand Bonus.",
		RevenueMultiplier = 1.15,
		DurationSeconds = 45,
	},
	{
		Id = "seasonal_gala",
		Name = "Seasonal Civic Gala",
		Description = "Evening spending rises across central districts! +20% Demand Bonus.",
		RevenueMultiplier = 1.20,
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

	-- World Events & Dynamic Market loop (can genuinely fall during downturns: 0.72x - 1.18x)
	task.spawn(function()
		local idx = 0
		while true do
			_activeEvent = nil
			DistrictPlazaAndRoadsBuilder.SetFestivalStageVisible(false)
			_marketIndex = math.floor((0.72 + math.random() * 0.46) * 100 + 0.5) / 100
			for _, p in ipairs(Players:GetPlayers()) do
				EconomyService.BroadcastState(p)
			end
			task.wait(45)

			-- Trigger next World Event
			idx = (idx % #EventService.Catalog) + 1
			local ev = EventService.Catalog[idx]
			_activeEvent = ev
			DistrictPlazaAndRoadsBuilder.SetFestivalStageVisible(ev.Id == PlazaLandscapeConfig.FestivalEventId)
			NewsService.Publish("World", "WORLD EVENT: " .. ev.Name, ev.Description)
			for _, p in ipairs(Players:GetPlayers()) do
				EconomyService.SendToast(p, "WORLD EVENT: " .. ev.Name, ev.Description, "warning")
				EconomyService.BroadcastState(p)
			end
			task.wait(ev.DurationSeconds)
		end
	end)

	-- Smooth Day/Night & atmospheric lighting cycle (4 Hz ticks for silky-smooth visible sun & shadow movement)
	local LightingPresets = require(ReplicatedStorage.Shared.Config.LightingPresets)
	task.spawn(function()
		local stepDt = 0.25
		while true do
			Lighting.ClockTime = (Lighting.ClockTime + LightingPresets.CycleStepPerSec * stepDt) % 24
			task.wait(stepDt)
		end
	end)
end

return EventService
