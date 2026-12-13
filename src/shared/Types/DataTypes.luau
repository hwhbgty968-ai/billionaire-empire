--!strict
--[[
	DataTypes.luau
	Shared Luau type definitions for player persistence, economy snapshots,
	businesses, employees, customers, and placed structures.
]]

export type BusinessSave = {
	Id: string,
	Level: number,
	FoundedAt: number,
	TotalEarned: number,
}

export type StructureSave = {
	Uid: string,
	ItemId: string,
	X: number, -- Local offset relative to plot center
	Y: number, -- Local height above plot surface
	Z: number, -- Local offset relative to plot center
	RotationY: number, -- Degrees: 0, 90, 180, 270
	CostPaid: number,
}

export type EmployeeSave = {
	Uid: string,
	RoleId: string,
	Name: string,
	SkillLevel: number,
	HiredAt: number,
}

export type PlayerData = {
	SchemaVersion: number,
	Cash: number,
	LifetimeEarnings: number,
	PlaytimeSeconds: number,
	CustomersServed: number,
	Businesses: { [string]: BusinessSave },
	Structures: { StructureSave },
	Employees: { EmployeeSave },
	Upgrades: { [string]: boolean },
	UnlockedDistricts: { [string]: boolean },
	Collectibles: { [string]: boolean },
	ClaimedQuests: { [string]: boolean },
	LastDailyClaimAt: number,
	DailyClaimCount: number,
	PrestigeLevel: number,
	ShowcaseLikes: number,
	OwnedPasses: { [string]: boolean },
	ProcessedReceipts: { [string]: boolean },
	BoostExpiresAt: number,
	FavouriteBuildItems: { [string]: boolean },
	CreatedAt: number,
	LastSavedAt: number,
}

export type EconomySnapshot = {
	Cash: number,
	LifetimeEarnings: number,
	NetWorth: number,
	RevenuePerSec: number,
	ExpensePerSec: number,
	PayrollPerSec: number,
	ProfitPerSec: number,
	BusinessValuation: number,
	AssetValuation: number,
	EmployeeProductivityPct: number,
	CustomerSatisfaction: number, -- 0..100
	CustomersServed: number,
	ShowcaseLikes: number,
	PrestigeLevel: number,
	DailyRewardReady: boolean,
	DailyClaimCount: number,
	ActiveEventName: string?,
	ActiveEventMultiplier: number,
	WorldMarketIndex: number,
	BoostRemainingSeconds: number,
	RankId: string,
	RankName: string,
	NextRankName: string?,
	NextRankMinNetWorth: number?,
	Businesses: { [string]: BusinessSave },
	Employees: { EmployeeSave },
	Upgrades: { [string]: boolean },
	UnlockedDistricts: { [string]: boolean },
	Collectibles: { [string]: boolean },
	ClaimedQuests: { [string]: boolean },
	OwnedPasses: { [string]: boolean },
	FavouriteBuildItems: { [string]: boolean },
	StructureCount: number,
	PlaytimeSeconds: number,
	PlotIndex: number?,
	PlotOrigin: { number }?, -- {x, y, z}
}

export type ActionResult = {
	Success: boolean,
	Message: string,
	Data: any?,
}

return {}
