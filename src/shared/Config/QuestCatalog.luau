--!strict
--[[
	QuestCatalog.luau
	Quests, Achievements, and Daily/Weekly milestone goals for BILLIONAIRE EMPIRE.
	All progress is evaluated server-side from PlayerData.
]]

export type QuestDef = {
	Id: string,
	Title: string,
	Description: string,
	Category: string, -- "Quest" | "Achievement" | "Challenge"
	Metric: string, -- "BusinessCount" | "EmployeeCount" | "CustomersServed" | "StructureCount" | "DistrictCount" | "NetWorth" | "VehicleCount"
	Target: number,
	RewardCash: number,
}

local QuestCatalog = {}

QuestCatalog.Items = {
	first_business = {
		Id = "first_business",
		Title = "Open for Business",
		Description = "Found your very first business on your Starter District plot.",
		Category = "Quest",
		Metric = "BusinessCount",
		Target = 1,
		RewardCash = 300,
	},
	hire_first_staff = {
		Id = "hire_first_staff",
		Title = "First Executive Hire",
		Description = "Recruit your first employee to boost productivity and satisfaction.",
		Category = "Quest",
		Metric = "EmployeeCount",
		Target = 1,
		RewardCash = 400,
	},
	build_5_structures = {
		Id = "build_5_structures",
		Title = "Plot Architect",
		Description = "Construct at least 5 structures or decorations on your plot.",
		Category = "Quest",
		Metric = "StructureCount",
		Target = 5,
		RewardCash = 500,
	},
	serve_15_customers = {
		Id = "serve_15_customers",
		Title = "Neighborhood Favorite",
		Description = "Serve 15 visiting customers at your businesses.",
		Category = "Challenge",
		Metric = "CustomersServed",
		Target = 15,
		RewardCash = 750,
	},
	unlock_commercial = {
		Id = "unlock_commercial",
		Title = "City Expansion",
		Description = "Unlock a second city district from the City World Map.",
		Category = "Quest",
		Metric = "DistrictCount",
		Target = 2,
		RewardCash = 2000,
	},
	reach_business_owner = {
		Id = "reach_business_owner",
		Title = "Business Owner Rank",
		Description = "Grow your total Net Worth to $5,000.",
		Category = "Achievement",
		Metric = "NetWorth",
		Target = 5000,
		RewardCash = 1500,
	},
	collect_vehicle = {
		Id = "collect_vehicle",
		Title = "Keys to Success",
		Description = "Acquire your first luxury vehicle from the Vehicles showroom.",
		Category = "Achievement",
		Metric = "VehicleCount",
		Target = 1,
		RewardCash = 2500,
	},
	reach_millionaire = {
		Id = "reach_millionaire",
		Title = "Millionaire Mogul",
		Description = "Reach $1,000,000 Net Worth and unlock Empire Prestige eligibility.",
		Category = "Achievement",
		Metric = "NetWorth",
		Target = 1000000,
		RewardCash = 50000,
	},
} :: { [string]: QuestDef }

QuestCatalog.Order = {
	"first_business",
	"hire_first_staff",
	"build_5_structures",
	"serve_15_customers",
	"reach_business_owner",
	"unlock_commercial",
	"collect_vehicle",
	"reach_millionaire",
}

QuestCatalog.DailyRewardCooldownSeconds = 20 * 3600 -- 20 hours, never resets or punishes missed days
QuestCatalog.DailyRewardBaseCash = 500
QuestCatalog.PrestigeMinNetWorth = 1000000
QuestCatalog.PrestigeBonusPerLevelPct = 50

function QuestCatalog.Get(questId: string): QuestDef?
	return QuestCatalog.Items[questId]
end

return QuestCatalog
