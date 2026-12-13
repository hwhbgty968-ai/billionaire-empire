--!strict
--[[
	DataTypes.luau
	Shared Luau type definitions for AVERON (Schema v7) player persistence,
	economy snapshots, banking, housing, careers, side hustles, businesses,
	employees, and placed structures.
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

export type HousingSave = {
	CurrentHomeId: string, -- e.g. "starter_apartment" | "community_shelter"
	OwnedHomes: { [string]: boolean },
	LastRentPaidAt: number,
	MissedRentCycles: number,
	InHardship: boolean,
	LastHardshipGrantAt: number,
}

export type CareerProgressSave = {
	RankIndex: number, -- 1..5
	ShiftsCompleted: number,
	TotalEarned: number,
}

export type SideHustleSave = {
	Level: number, -- 1..10
	CompletedCount: number,
	TotalEarned: number,
}

export type PlayerData = {
	SchemaVersion: number,
	Cash: number,
	BankBalance: number,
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
	-- AVERON Schema v7 domains (non-destructively migrated from v6)
	Housing: HousingSave,
	ActiveCareerId: string?,
	CareerProgress: { [string]: CareerProgressSave },
	SideHustles: { [string]: SideHustleSave },
	CreatedAt: number,
	LastSavedAt: number,
}

export type EconomySnapshot = {
	Cash: number,
	BankBalance: number,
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
	Housing: HousingSave,
	RentDueInSeconds: number,
	ActiveCareerId: string?,
	CareerProgress: { [string]: CareerProgressSave },
	SideHustles: { [string]: SideHustleSave },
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
