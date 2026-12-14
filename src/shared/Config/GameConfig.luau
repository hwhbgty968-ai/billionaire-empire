--!strict
--[[
	GameConfig.luau
	Central configuration for BILLIONAIRE EMPIRE: identity, color palette,
	economy defaults, plot dimensions, and progression ranks.
]]

local GameConfig = {}

GameConfig.GameName = "AVERON"
GameConfig.Tagline = "AMBITION · VISION · ENTERPRISE · RESILIENCE · OPPORTUNITY · NETWORK"
GameConfig.Version = "2.3.0-master-foundation"
GameConfig.DataSchemaVersion = 10

-- Visual design palette (RGB 0..255 for Color3.fromRGB)
GameConfig.Palette = {
	DeepNavy = { 11, 18, 33 },
	NavySurface = { 18, 28, 48 },
	NavyElevated = { 26, 40, 68 },
	CrispWhite = { 248, 250, 252 },
	MutedSlate = { 148, 163, 184 },
	Gold = { 245, 185, 66 },
	ElectricBlue = { 56, 189, 248 },
	SubtlePurple = { 139, 92, 246 },
	EmeraldGreen = { 16, 185, 129 },
	DangerRed = { 239, 68, 68 },
}

-- Economy defaults (server-authoritative)
GameConfig.Economy = {
	StartingCash = 1000,
	StartingBankBalance = 0,
	IncomeTickSeconds = 1,
	MaxCashCap = 1e15, -- $1 Quadrillion sanity guard against overflow/exploits
	SellRefundRate = 0.75, -- 75% refund when deleting placed structures
	AutoSaveIntervalSeconds = 120,
}

-- Plot layout & construction constraints
GameConfig.Plots = {
	Count = 6,
	SizeX = 80,
	SizeZ = 80,
	MaxBuildHeight = 48,
	GridSnapStuds = 4,
	FineSnapStuds = 1,
	MaxStructuresPerPlot = 250,
	MaxUndoHistory = 30,
	PlotSpacingX = 110,
	RowOffsetZ = 70,
}

-- Rate limits (requests per second per player)
GameConfig.RateLimits = {
	PlaceStructure = 6,
	MoveStructure = 6,
	DeleteStructure = 8,
	UndoRedo = 5,
	ApplyTemplate = 2,
	FoundBusiness = 2,
	UpgradeBusiness = 4,
	BuyEmpireUpgrade = 3,
	ToggleFavourite = 10,
	TeleportToPlot = 1,
	TeleportToDistrict = 2,
	TeleportToHome = 2,
	UnlockDistrict = 2,
	HireEmployee = 3,
	TrainEmployee = 4,
	FireEmployee = 4,
	PromoteEmployee = 3,
	SetEmployeeShift = 4,
	BuyCollectible = 3,
	SpawnVehicle = 1,
	VisitPlayerPlot = 2,
	LikeShowcase = 2,
	TogglePartner = 3,
	ClaimQuest = 4,
	ClaimDailyReward = 1,
	TriggerPrestige = 1,
	RequestPurchase = 2,
	BankOperation = 4,
	HousingAction = 3,
	CareerAction = 3,
	SideHustleAction = 3,
	StockTrade = 4,
	StockOrder = 3,
	BusinessOps = 4,
	ResolveChallenge = 3,
	NpcInteract = 4,
	FamilyAction = 2,
	InventoryAction = 5,
	ProfileAction = 3,
	WorldInteract = 4,
	WorldManage = 3,
}

-- Progression Ranks (based on Net Worth)
export type RankDef = {
	Id: string,
	Name: string,
	MinNetWorth: number,
	BadgeColor: { number },
	Unlocks: { string },
}

GameConfig.Ranks = {
	{
		Id = "entrepreneur",
		Name = "Entrepreneur",
		MinNetWorth = 0,
		BadgeColor = { 56, 189, 248 },
		Unlocks = { "Starter District", "Starter Retail" },
	},
	{
		Id = "business_owner",
		Name = "Business Owner",
		MinNetWorth = 5000,
		BadgeColor = { 16, 185, 129 },
		Unlocks = { "Expanded Retail", "Commercial Permits" },
	},
	{
		Id = "millionaire",
		Name = "Millionaire",
		MinNetWorth = 1000000,
		BadgeColor = { 139, 92, 246 },
		Unlocks = { "Entertainment & Tech Permits" },
	},
	{
		Id = "billionaire",
		Name = "Billionaire",
		MinNetWorth = 1000000000,
		BadgeColor = { 245, 185, 66 },
		Unlocks = { "Luxury District", "Global Headquarters" },
	},
	{
		Id = "global_tycoon",
		Name = "Global Tycoon",
		MinNetWorth = 100000000000,
		BadgeColor = { 248, 250, 252 },
		Unlocks = { "International Business District", "Empire Prestige" },
	},
} :: { RankDef }

function GameConfig.GetRankForNetWorth(netWorth: number): (RankDef, RankDef?)
	local current = GameConfig.Ranks[1]
	local nextRank: RankDef? = GameConfig.Ranks[2]
	for i, rank in ipairs(GameConfig.Ranks) do
		if netWorth >= rank.MinNetWorth then
			current = rank
			nextRank = GameConfig.Ranks[i + 1]
		else
			break
		end
	end
	return current, nextRank
end

return GameConfig
