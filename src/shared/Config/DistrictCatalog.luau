--!strict
--[[
	DistrictCatalog.luau
	All 7 city districts in BILLIONAIRE EMPIRE:
	Starter, Commercial, Industrial, Entertainment, Technology, Luxury,
	and International Business District.
]]

export type DistrictDef = {
	Id: string,
	Name: string,
	Description: string,
	UnlockCost: number,
	RevenueBonusPercent: number,
	LandmarkName: string,
	AccentColor: { number },
	WorldPosition: { number }, -- {x, y, z} center of district landmark plaza
	MapCoord: { number }, -- {xScale, yScale} 0..1 for City World Map UI
}

local DistrictCatalog = {}

DistrictCatalog.Districts = {
	starter_district = {
		Id = "starter_district",
		Name = "Starter District",
		Description = "Your home boulevard with 6 player plots, welcome plaza, and starter retail.",
		UnlockCost = 0,
		RevenueBonusPercent = 0,
		LandmarkName = "Founders Plaza",
		AccentColor = { 56, 189, 248 },
		WorldPosition = { 0, 0, 0 },
		MapCoord = { 0.50, 0.50 },
	},
	commercial_district = {
		Id = "commercial_district",
		Name = "Commercial District",
		Description = "Bustling midtown avenue unlocking Food & Restaurants and Real Estate.",
		UnlockCost = 3500,
		RevenueBonusPercent = 10,
		LandmarkName = "Commerce Tower",
		AccentColor = { 16, 185, 129 },
		WorldPosition = { 260, 0, 0 },
		MapCoord = { 0.78, 0.50 },
	},
	industrial_district = {
		Id = "industrial_district",
		Name = "Industrial District",
		Description = "High-output logistics & robotics zone unlocking Transport and Manufacturing.",
		UnlockCost = 15000,
		RevenueBonusPercent = 15,
		LandmarkName = "Nexus Freight Hub",
		AccentColor = { 245, 185, 66 },
		WorldPosition = { -260, 0, 0 },
		MapCoord = { 0.22, 0.50 },
	},
	entertainment_district = {
		Id = "entertainment_district",
		Name = "Entertainment District",
		Description = "Neon nightlife & media hub unlocking Entertainment venues.",
		UnlockCost = 45000,
		RevenueBonusPercent = 20,
		LandmarkName = "Starlight Arena",
		AccentColor = { 139, 92, 246 },
		WorldPosition = { 180, 0, -210 },
		MapCoord = { 0.72, 0.22 },
	},
	technology_district = {
		Id = "technology_district",
		Name = "Technology District",
		Description = "Silicon skyline of AI labs and clean-tech campuses.",
		UnlockCost = 150000,
		RevenueBonusPercent = 25,
		LandmarkName = "Quantum Spire",
		AccentColor = { 56, 189, 248 },
		WorldPosition = { -180, 0, -210 },
		MapCoord = { 0.28, 0.22 },
	},
	luxury_district = {
		Id = "luxury_district",
		Name = "Luxury District",
		Description = "Five-star waterfront promenade unlocking Hotels & Hospitality and Flagship Retail.",
		UnlockCost = 500000,
		RevenueBonusPercent = 30,
		LandmarkName = "Emerald Bay Pavilion",
		AccentColor = { 245, 185, 66 },
		WorldPosition = { 180, 0, 210 },
		MapCoord = { 0.72, 0.78 },
	},
	international_district = {
		Id = "international_district",
		Name = "International Business District",
		Description = "The global financial capital of BILLIONAIRE EMPIRE.",
		UnlockCost = 2500000,
		RevenueBonusPercent = 50,
		LandmarkName = "Global Sovereign Spire",
		AccentColor = { 248, 250, 252 },
		WorldPosition = { -180, 0, 210 },
		MapCoord = { 0.28, 0.78 },
	},
} :: { [string]: DistrictDef }

DistrictCatalog.Order = {
	"starter_district",
	"commercial_district",
	"industrial_district",
	"entertainment_district",
	"technology_district",
	"luxury_district",
	"international_district",
}

function DistrictCatalog.Get(districtId: string): DistrictDef?
	return DistrictCatalog.Districts[districtId]
end

function DistrictCatalog.GetTotalRevenueMultiplier(unlocked: { [string]: boolean }): number
	local pct = 0
	for districtId, isUnlocked in pairs(unlocked) do
		if isUnlocked then
			local def = DistrictCatalog.Districts[districtId]
			if def then
				pct += def.RevenueBonusPercent
			end
		end
	end
	return 1 + (pct / 100)
end

return DistrictCatalog
