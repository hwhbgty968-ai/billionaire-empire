--!strict
--[[
	CollectionCatalog.luau
	Vehicles, Trophies, Outfits, and Luxury Real Estate / Amenities
	(Mansions, Pools, Gardens, Garages, Private Cinemas, Offices, Yachts, Jets).
]]

export type CollectibleDef = {
	Id: string,
	Name: string,
	Category: string, -- "Vehicle" | "Luxury Estate" | "Trophy" | "Outfit"
	Description: string,
	Cost: number,
	Valuation: number,
	PrestigeBonusPercent: number,
	PrimaryColor: { number },
	AccentColor: { number },
	MaxSpeed: number?, -- For spawnable vehicles
}

local CollectionCatalog = {}

CollectionCatalog.Items = {
	-- Spawnable / Drivable Vehicles
	ev_city_coupe = {
		Id = "ev_city_coupe",
		Name = "Volt City Coupe",
		Category = "Vehicle",
		Description = "Whisper-quiet electric coupe for cruising Starter Boulevard.",
		Cost = 2500,
		Valuation = 3000,
		PrestigeBonusPercent = 2,
		PrimaryColor = { 248, 250, 252 },
		AccentColor = { 56, 189, 248 },
		MaxSpeed = 52,
	},
	executive_sedan = {
		Id = "executive_sedan",
		Name = "Sovereign Executive Sedan",
		Category = "Vehicle",
		Description = "Chauffeured deep-navy luxury sedan with gold trim.",
		Cost = 9500,
		Valuation = 12000,
		PrestigeBonusPercent = 4,
		PrimaryColor = { 18, 28, 48 },
		AccentColor = { 245, 185, 66 },
		MaxSpeed = 68,
	},
	hypercar_apex = {
		Id = "hypercar_apex",
		Name = "Apex Gold Hypercar",
		Category = "Vehicle",
		Description = "Track-tuned electric hypercar engineered for billionaires.",
		Cost = 75000,
		Valuation = 95000,
		PrestigeBonusPercent = 8,
		PrimaryColor = { 245, 185, 66 },
		AccentColor = { 11, 18, 33 },
		MaxSpeed = 95,
	},
	sovereign_yacht = {
		Id = "sovereign_yacht",
		Name = "Emerald Sovereign Yacht",
		Category = "Vehicle",
		Description = "180-foot private superyacht with helipad and infinity deck.",
		Cost = 500000,
		Valuation = 650000,
		PrestigeBonusPercent = 15,
		PrimaryColor = { 248, 250, 252 },
		AccentColor = { 16, 185, 129 },
		MaxSpeed = 60,
	},
	sky_private_jet = {
		Id = "sky_private_jet",
		Name = "Stratos Private Jet",
		Category = "Vehicle",
		Description = "Long-range executive jet connecting your global empire.",
		Cost = 2000000,
		Valuation = 2600000,
		PrestigeBonusPercent = 25,
		PrimaryColor = { 248, 250, 252 },
		AccentColor = { 56, 189, 248 },
		MaxSpeed = 110,
	},

	-- Luxury Real Estate & Amenities
	botanical_garden = {
		Id = "botanical_garden",
		Name = "Private Botanical Gardens",
		Category = "Luxury Estate",
		Description = "Sculpted emerald gardens and reflection ponds.",
		Cost = 6000,
		Valuation = 8500,
		PrestigeBonusPercent = 4,
		PrimaryColor = { 16, 185, 129 },
		AccentColor = { 248, 250, 252 },
	},
	infinity_pool = {
		Id = "infinity_pool",
		Name = "Skyline Infinity Pool",
		Category = "Luxury Estate",
		Description = "Illuminated glass-edge resort pool with cabanas.",
		Cost = 14000,
		Valuation = 19000,
		PrestigeBonusPercent = 6,
		PrimaryColor = { 56, 189, 248 },
		AccentColor = { 248, 250, 252 },
	},
	supercar_garage = {
		Id = "supercar_garage",
		Name = "Glass Supercar Garage",
		Category = "Luxury Estate",
		Description = "Climate-controlled gallery displaying your vehicle fleet.",
		Cost = 32000,
		Valuation = 45000,
		PrestigeBonusPercent = 8,
		PrimaryColor = { 18, 28, 48 },
		AccentColor = { 56, 189, 248 },
	},
	private_cinema = {
		Id = "private_cinema",
		Name = "VIP Private Cinema",
		Category = "Luxury Estate",
		Description = "Dolby-grade private screening theater for VIP guests.",
		Cost = 55000,
		Valuation = 75000,
		PrestigeBonusPercent = 10,
		PrimaryColor = { 139, 92, 246 },
		AccentColor = { 245, 185, 66 },
	},
	executive_hq_office = {
		Id = "executive_hq_office",
		Name = "Personal Headquarters Suite",
		Category = "Luxury Estate",
		Description = "Panoramic penthouse command center for your global operations.",
		Cost = 120000,
		Valuation = 165000,
		PrestigeBonusPercent = 14,
		PrimaryColor = { 11, 18, 33 },
		AccentColor = { 245, 185, 66 },
	},
	hillside_mansion = {
		Id = "hillside_mansion",
		Name = "Billionaire Estate Mansion",
		Category = "Luxury Estate",
		Description = "Architectural glass-and-marble mansion crowning your legacy.",
		Cost = 450000,
		Valuation = 620000,
		PrestigeBonusPercent = 20,
		PrimaryColor = { 248, 250, 252 },
		AccentColor = { 245, 185, 66 },
	},

	-- Trophies
	founders_trophy = {
		Id = "founders_trophy",
		Name = "Founder's Gold Trophy",
		Category = "Trophy",
		Description = "Commemorating the birth of your business empire.",
		Cost = 1000,
		Valuation = 1500,
		PrestigeBonusPercent = 2,
		PrimaryColor = { 245, 185, 66 },
		AccentColor = { 248, 250, 252 },
	},
	millionaire_statue = {
		Id = "millionaire_statue",
		Name = "Crystal Obelisk Award",
		Category = "Trophy",
		Description = "Awarded to elite moguls reshaping the skyline.",
		Cost = 25000,
		Valuation = 35000,
		PrestigeBonusPercent = 7,
		PrimaryColor = { 56, 189, 248 },
		AccentColor = { 139, 92, 246 },
	},
	global_tycoon_globe = {
		Id = "global_tycoon_globe",
		Name = "Sovereign Golden Globe",
		Category = "Trophy",
		Description = "Iconic gold-and-navy globe symbolizing worldwide influence.",
		Cost = 250000,
		Valuation = 350000,
		PrestigeBonusPercent = 16,
		PrimaryColor = { 245, 185, 66 },
		AccentColor = { 11, 18, 33 },
	},

	-- Outfits
	navy_bespoke_suit = {
		Id = "navy_bespoke_suit",
		Name = "Bespoke Navy Executive Suit",
		Category = "Outfit",
		Description = "Tailored executive attire with electric-blue lapel pin.",
		Cost = 1800,
		Valuation = 2200,
		PrestigeBonusPercent = 3,
		PrimaryColor = { 18, 28, 48 },
		AccentColor = { 56, 189, 248 },
	},
	gold_gala_attire = {
		Id = "gold_gala_attire",
		Name = "Royal Gold Gala Ensemble",
		Category = "Outfit",
		Description = "Red-carpet couture worn at international billionaire summits.",
		Cost = 40000,
		Valuation = 52000,
		PrestigeBonusPercent = 9,
		PrimaryColor = { 245, 185, 66 },
		AccentColor = { 248, 250, 252 },
	},
} :: { [string]: CollectibleDef }

CollectionCatalog.VehicleOrder = {
	"ev_city_coupe",
	"executive_sedan",
	"hypercar_apex",
	"sovereign_yacht",
	"sky_private_jet",
}

CollectionCatalog.CollectionOrder = {
	"founders_trophy",
	"navy_bespoke_suit",
	"botanical_garden",
	"infinity_pool",
	"millionaire_statue",
	"supercar_garage",
	"gold_gala_attire",
	"private_cinema",
	"executive_hq_office",
	"global_tycoon_globe",
	"hillside_mansion",
}

function CollectionCatalog.Get(id: string): CollectibleDef?
	return CollectionCatalog.Items[id]
end

function CollectionCatalog.GetTotalValuation(owned: { [string]: boolean }): number
	local total = 0
	for id, isOwned in pairs(owned) do
		if isOwned then
			local def = CollectionCatalog.Items[id]
			if def then
				total += def.Valuation
			end
		end
	end
	return total
end

function CollectionCatalog.GetTotalRevenueMultiplier(owned: { [string]: boolean }): number
	local pct = 0
	for id, isOwned in pairs(owned) do
		if isOwned then
			local def = CollectionCatalog.Items[id]
			if def then
				pct += def.PrestigeBonusPercent
			end
		end
	end
	return 1 + (pct / 100)
end

return CollectionCatalog
