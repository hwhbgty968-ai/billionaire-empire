--!strict
--[[
	HousingCatalog.luau
	Residential properties, rent schedules, purchase prices, and respectful
	temporary shelter / financial hardship recovery rules for AVERON.
]]

export type HousingDef = {
	Id: string,
	Name: string,
	Tier: string, -- "Shelter" | "Apartment" | "Loft" | "Condo" | "Villa"
	Description: string,
	RentPerCycle: number, -- 0 if free or owned
	BuyPrice: number, -- 0 if cannot be purchased (e.g., shelter)
	CanRent: boolean,
	CanBuy: boolean,
	Valuation: number,
	SpawnPosition: { number }, -- World {x, y, z}
}

local HousingCatalog = {}

HousingCatalog.RentCycleSeconds = 300 -- 5 minutes per rent billing cycle
HousingCatalog.EvictionGraceCycles = 2 -- 2 missed rent cycles before respectful transition to Community Shelter
HousingCatalog.HardshipGrantCash = 250 -- Community assistance recovery grant (fair, anti-soft-lock)
HousingCatalog.HardshipGrantCooldownSeconds = 300 -- 5 min cooldown if still in hardship

HousingCatalog.Items = {
	community_shelter = {
		Id = "community_shelter",
		Name = "AVERON Community Shelter",
		Tier = "Shelter",
		Description = "Safe, free transitional accommodation with community recovery grants and instant access to work.",
		RentPerCycle = 0,
		BuyPrice = 0,
		CanRent = true,
		CanBuy = false,
		Valuation = 0,
		SpawnPosition = { -120, 3, 148 },
	},
	starter_apartment = {
		Id = "starter_apartment",
		Name = "Oakview Starter Apartment",
		Tier = "Apartment",
		Description = "A clean, modern studio apartment in AVERON's Starter Residential Neighbourhood.",
		RentPerCycle = 120,
		BuyPrice = 2400,
		CanRent = true,
		CanBuy = true,
		Valuation = 2400,
		SpawnPosition = { -45, 3, 148 },
	},
	midtown_loft = {
		Id = "midtown_loft",
		Name = "Midtown Executive Loft",
		Tier = "Loft",
		Description = "Bright open-plan loft near Commercial Avenue with skyline views.",
		RentPerCycle = 450,
		BuyPrice = 9500,
		CanRent = true,
		CanBuy = true,
		Valuation = 9500,
		SpawnPosition = { 45, 3, 148 },
	},
	waterfront_condo = {
		Id = "waterfront_condo",
		Name = "Emerald Waterfront Condo",
		Tier = "Condo",
		Description = "Panoramic glass residence overlooking the Luxury Waterfront District.",
		RentPerCycle = 1200,
		BuyPrice = 28000,
		CanRent = true,
		CanBuy = true,
		Valuation = 28000,
		SpawnPosition = { 180, 3, 195 },
	},
	hillside_villa = {
		Id = "hillside_villa",
		Name = "AVERON Sovereign Villa",
		Tier = "Villa",
		Description = "Prestigious private architectural villa owned outright with zero rent.",
		RentPerCycle = 0,
		BuyPrice = 95000,
		CanRent = false,
		CanBuy = true,
		Valuation = 95000,
		SpawnPosition = { 120, 3, 148 },
	},
} :: { [string]: HousingDef }

HousingCatalog.Order = {
	"community_shelter",
	"starter_apartment",
	"midtown_loft",
	"waterfront_condo",
	"hillside_villa",
}

function HousingCatalog.Get(housingId: string): HousingDef?
	return HousingCatalog.Items[housingId]
end

return HousingCatalog
