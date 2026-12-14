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
	Experience: number?,
	Reliability: number?,
	JobSatisfaction: number?,
	Shift: string?, -- "day" | "evening" | "night"
	RankStep: number?, -- 1..4 within role ladder (or promoted to "manager")
	LastTrainedAt: number?,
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

export type NpcMemorySave = {
	Tag: string,
	Timestamp: number,
	Impact: number,
}

export type NpcRelationshipSave = {
	Affinity: number, -- -100..100
	Trust: number, -- 0..100
	Stage: string, -- "estranged"|"rival"|"stranger"|"acquaintance"|"friend"|"close_friend"|"dating"|"engaged"|"spouse"
	LastInteractedAt: number,
	Memories: { NpcMemorySave },
}

export type FamilyMemberSave = {
	Id: string,
	Name: string,
	Kind: string, -- "Child" | "Pet"
	JoinedAt: number,
}

export type HouseholdSave = {
	SpouseNpcId: string?,
	EngagedNpcId: string?,
	MarriageAt: number?,
	SharedHomeId: string?,
	FamilyMembers: { FamilyMemberSave },
	Happiness: number, -- 0..100
	LastFamilyActivityAt: number,
}

export type BusinessOpsSave = {
	Reputation: number, -- 0..100
	SupplyPct: number, -- 0..100
	PricingTier: string, -- "value" | "standard" | "premium"
	Branches: number, -- 0..3
	StaffMorale: number, -- 0..100
	AutoRestock: boolean,
	ShiftMode: string?, -- "standard_8h" | "extended_16h" | "ops_24h"
}

export type StockPositionSave = {
	Shares: number,
	AvgCost: number,
}

export type LimitOrderSave = {
	Id: string,
	Ticker: string,
	Side: string, -- "buy" | "sell"
	Shares: number,
	TargetPrice: number,
	CreatedAt: number,
}

export type TradeRecordSave = {
	Ticker: string,
	Side: string, -- "buy" | "sell" | "dividend"
	Shares: number,
	Price: number,
	Total: number,
	Timestamp: number,
}

export type StockPortfolioSave = {
	Positions: { [string]: StockPositionSave },
	LimitOrders: { LimitOrderSave },
	Watchlist: { [string]: boolean },
	RealizedPnL: number,
	TotalDividendsEarned: number,
	RecentTrades: { TradeRecordSave },
}

export type FinancialTxSave = {
	Id: string,
	Kind: string, -- "income" | "expense" | "deposit" | "withdraw" | "transfer" | "purchase"
	Amount: number,
	Source: string,
	Account: string, -- "Cash" | "Bank"
	Timestamp: number,
}

export type PlayerSkillsSave = {
	Finance: number,
	Leadership: number,
	Charisma: number,
	Logistics: number,
	Tech: number,
}

export type PlayerSettingsSave = {
	SoundEnabled: boolean,
	NotificationsEnabled: boolean,
	AllowHomeVisitors: boolean,
	DoorLocked: boolean,
}

export type PlayerProfileSave = {
	Bio: string,
	AppearancePreset: string, -- "Executive" | "Casual" | "Tech" | "Luxury"
	CurrentLocation: string,
	Energy: number, -- 0..100
	Skills: PlayerSkillsSave,
	Settings: PlayerSettingsSave,
	EquippedItems: { [string]: string }, -- category -> itemId
}

export type HomeFurnitureSave = {
	Uid: string,
	ItemId: string,
	Slot: string,
}

export type PersonalWorldSlotSave = {
	WorldId: string,
	Name: string,
	Privacy: string, -- "Private" | "Friends" | "Public" (Private by default)
	Collaborators: { number },
	CreatedAt: number,
	LastVisitedAt: number,
}

export type AccountMetaSave = {
	ActiveWorldId: string,
	MaxWorldSlots: number, -- Default 1; future additional slots via owner-approved Robux product
	PersonalWorlds: { PersonalWorldSlotSave },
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
	-- AVERON Schema v8 domains (non-destructively migrated from v7)
	Relationships: { [string]: NpcRelationshipSave },
	Household: HouseholdSave,
	BusinessOps: { [string]: BusinessOpsSave },
	StockPortfolio: StockPortfolioSave,
	-- AVERON Schema v9 Core Foundations domains (non-destructively migrated from v8)
	Profile: PlayerProfileSave,
	Inventory: { [string]: number }, -- itemId -> quantity
	HomeStorage: { [string]: number }, -- itemId -> quantity stored at home
	HomeFurniture: { HomeFurnitureSave },
	FinancialHistory: { FinancialTxSave },
	-- AVERON Schema v10 Account-level vs. Personal World separation (non-destructively migrated from v9)
	AccountMeta: AccountMetaSave,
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
	StockPortfolioValue: number,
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
	-- Lean Prompt 3 summary fields (full details fetched on-demand per app)
	SpouseName: string?,
	FamilyCount: number,
	HouseholdHappiness: number,
	ActiveChallengeTitle: string?,
	ActiveChallengeId: string?,
	ActiveChallengeBusinessId: string?,
	-- Lean Core Foundations summary fields (Schema v9)
	CurrentLocation: string,
	Energy: number,
	InventoryCount: number,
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
