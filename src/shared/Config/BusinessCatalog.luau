--!strict
--[[
	BusinessCatalog.luau
	Definitions for industries and playable businesses.
	Phase 1 launches with Starter Retail (Corner Coffee Kiosk & Neighborhood Mini-Mart)
	while establishing the industry schema for Phases 2-3.
]]

export type BusinessDef = {
	Id: string,
	Name: string,
	Industry: string,
	Description: string,
	FoundCost: number,
	BaseRevenuePerSec: number,
	BaseExpensePerSec: number,
	BaseValuation: number,
	MaxLevel: number,
	UpgradeCostBase: number,
	UpgradeCostMultiplier: number,
	RevenuePerLevelMultiplier: number,
	FootprintX: number,
	FootprintZ: number,
	AccentColor: { number },
	RequiredRankId: string,
	SlotOffset: { number }, -- Default local plot offset {x, z}
}

local BusinessCatalog = {}

BusinessCatalog.Industries = {
	"Retail",
	"Food & Restaurants",
	"Entertainment",
	"Technology",
	"Real Estate",
	"Transport",
	"Hotels & Hospitality",
	"Manufacturing",
}

BusinessCatalog.Items = {
	corner_coffee_kiosk = {
		Id = "corner_coffee_kiosk",
		Name = "Corner Coffee Kiosk",
		Industry = "Retail",
		Description = "A sleek modern espresso & pastry kiosk. Your first step toward a global empire.",
		FoundCost = 250,
		BaseRevenuePerSec = 12,
		BaseExpensePerSec = 2,
		BaseValuation = 400,
		MaxLevel = 10,
		UpgradeCostBase = 200,
		UpgradeCostMultiplier = 1.65,
		RevenuePerLevelMultiplier = 1.45,
		FootprintX = 16,
		FootprintZ = 16,
		AccentColor = { 16, 185, 129 }, -- Emerald Green
		RequiredRankId = "entrepreneur",
		SlotOffset = { -16, -12 },
	},
	neighborhood_minimart = {
		Id = "neighborhood_minimart",
		Name = "Metro Mini-Mart",
		Industry = "Retail",
		Description = "A 24/7 urban convenience store with high foot traffic and steady margins.",
		FoundCost = 1500,
		BaseRevenuePerSec = 55,
		BaseExpensePerSec = 10,
		BaseValuation = 2200,
		MaxLevel = 10,
		UpgradeCostBase = 900,
		UpgradeCostMultiplier = 1.7,
		RevenuePerLevelMultiplier = 1.5,
		FootprintX = 24,
		FootprintZ = 20,
		AccentColor = { 56, 189, 248 }, -- Electric Blue
		RequiredRankId = "entrepreneur",
		SlotOffset = { 18, -12 },
	},
} :: { [string]: BusinessDef }

BusinessCatalog.Order = {
	"corner_coffee_kiosk",
	"neighborhood_minimart",
}

function BusinessCatalog.Get(businessId: string): BusinessDef?
	return BusinessCatalog.Items[businessId]
end

function BusinessCatalog.GetUpgradeCost(def: BusinessDef, currentLevel: number): number
	if currentLevel >= def.MaxLevel then
		return 0
	end
	return math.floor(def.UpgradeCostBase * (def.UpgradeCostMultiplier ^ (currentLevel - 1)) + 0.5)
end

function BusinessCatalog.GetRevenuePerSec(def: BusinessDef, level: number, globalMultiplier: number?): number
	local mult = globalMultiplier or 1
	local raw = def.BaseRevenuePerSec * (def.RevenuePerLevelMultiplier ^ (level - 1)) * mult
	return math.floor(raw * 10 + 0.5) / 10
end

function BusinessCatalog.GetExpensePerSec(def: BusinessDef, level: number): number
	local raw = def.BaseExpensePerSec * (1 + (level - 1) * 0.25)
	return math.floor(raw * 10 + 0.5) / 10
end

function BusinessCatalog.GetValuation(def: BusinessDef, level: number): number
	return math.floor(def.BaseValuation * (1.55 ^ (level - 1)) + 0.5)
end

return BusinessCatalog
