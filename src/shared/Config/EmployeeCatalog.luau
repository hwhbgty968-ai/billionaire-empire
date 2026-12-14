--!strict
--[[
	EmployeeCatalog.luau
	Definitions for all 8 employee roles in BILLIONAIRE EMPIRE:
	Cashier, Assistant, Chef, Cleaner, Manager, Engineer, Security, Delivery Worker.
	Includes hiring costs, salaries, productivity bonuses, satisfaction impact,
	and skill training formulas (Levels 1-5).
]]

export type EmployeeRoleDef = {
	Id: string,
	Title: string,
	Description: string,
	HireCost: number,
	SalaryPerSec: number,
	ProductivityBonusPercent: number, -- Base bonus at Skill Lv 1
	SatisfactionBonus: number, -- Base satisfaction points at Skill Lv 1
	MaxSkillLevel: number,
	TrainCostBase: number,
	TrainCostMultiplier: number,
	UniformColor: { number },
	BadgeColor: { number },
}

local EmployeeCatalog = {}

EmployeeCatalog.MaxEmployeesBase = 24

EmployeeCatalog.FirstNames = {
	"Alex", "Jordan", "Maya", "Liam", "Sophia", "Ethan", "Chloe", "Noah",
	"Aria", "Lucas", "Zoe", "Marcus", "Elena", "Devon", "Nadia", "Kai",
}

EmployeeCatalog.Roles = {
	cashier = {
		Id = "cashier",
		Title = "Cashier",
		Description = "Speeds up customer checkout and increases retail sales throughput.",
		HireCost = 300,
		SalaryPerSec = 1.5,
		ProductivityBonusPercent = 12,
		SatisfactionBonus = 4,
		MaxSkillLevel = 5,
		TrainCostBase = 250,
		TrainCostMultiplier = 1.8,
		UniformColor = { 16, 185, 129 },
		BadgeColor = { 248, 250, 252 },
	},
	assistant = {
		Id = "assistant",
		Title = "Assistant",
		Description = "Supports daily store operations and greets visiting customers.",
		HireCost = 250,
		SalaryPerSec = 1.2,
		ProductivityBonusPercent = 8,
		SatisfactionBonus = 7,
		MaxSkillLevel = 5,
		TrainCostBase = 200,
		TrainCostMultiplier = 1.75,
		UniformColor = { 56, 189, 248 },
		BadgeColor = { 248, 250, 252 },
	},
	cleaner = {
		Id = "cleaner",
		Title = "Cleaner",
		Description = "Keeps your plot spotless, significantly boosting customer satisfaction.",
		HireCost = 220,
		SalaryPerSec = 1.0,
		ProductivityBonusPercent = 4,
		SatisfactionBonus = 14,
		MaxSkillLevel = 5,
		TrainCostBase = 180,
		TrainCostMultiplier = 1.7,
		UniformColor = { 248, 250, 252 },
		BadgeColor = { 56, 189, 248 },
	},
	chef = {
		Id = "chef",
		Title = "Chef",
		Description = "Crafts premium food & beverages, driving high-margin sales.",
		HireCost = 650,
		SalaryPerSec = 2.5,
		ProductivityBonusPercent = 18,
		SatisfactionBonus = 6,
		MaxSkillLevel = 5,
		TrainCostBase = 450,
		TrainCostMultiplier = 1.85,
		UniformColor = { 248, 250, 252 },
		BadgeColor = { 245, 185, 66 },
	},
	delivery_worker = {
		Id = "delivery_worker",
		Title = "Delivery Worker",
		Description = "Fulfills district-wide orders for extra off-site revenue.",
		HireCost = 550,
		SalaryPerSec = 2.0,
		ProductivityBonusPercent = 16,
		SatisfactionBonus = 3,
		MaxSkillLevel = 5,
		TrainCostBase = 400,
		TrainCostMultiplier = 1.8,
		UniformColor = { 245, 185, 66 },
		BadgeColor = { 11, 18, 33 },
	},
	security = {
		Id = "security",
		Title = "Security",
		Description = "Protects your premises and raises customer trust and prestige.",
		HireCost = 600,
		SalaryPerSec = 2.2,
		ProductivityBonusPercent = 6,
		SatisfactionBonus = 11,
		MaxSkillLevel = 5,
		TrainCostBase = 420,
		TrainCostMultiplier = 1.8,
		UniformColor = { 18, 28, 48 },
		BadgeColor = { 56, 189, 248 },
	},
	engineer = {
		Id = "engineer",
		Title = "Engineer",
		Description = "Maintains high-tech systems and optimizes equipment efficiency.",
		HireCost = 1100,
		SalaryPerSec = 3.8,
		ProductivityBonusPercent = 20,
		SatisfactionBonus = 5,
		MaxSkillLevel = 5,
		TrainCostBase = 750,
		TrainCostMultiplier = 1.9,
		UniformColor = { 139, 92, 246 },
		BadgeColor = { 248, 250, 252 },
	},
	manager = {
		Id = "manager",
		Title = "Manager",
		Description = "Executive leader who supercharges team productivity across your empire.",
		HireCost = 1400,
		SalaryPerSec = 4.2,
		ProductivityBonusPercent = 25,
		SatisfactionBonus = 8,
		MaxSkillLevel = 5,
		TrainCostBase = 950,
		TrainCostMultiplier = 1.95,
		UniformColor = { 11, 18, 33 },
		BadgeColor = { 245, 185, 66 },
	},
} :: { [string]: EmployeeRoleDef }

EmployeeCatalog.Order = {
	"assistant",
	"cashier",
	"cleaner",
	"delivery_worker",
	"security",
	"chef",
	"engineer",
	"manager",
}

function EmployeeCatalog.Get(roleId: string): EmployeeRoleDef?
	return EmployeeCatalog.Roles[roleId]
end

function EmployeeCatalog.GetTrainCost(def: EmployeeRoleDef, currentSkill: number): number
	if currentSkill >= def.MaxSkillLevel then
		return 0
	end
	return math.floor(def.TrainCostBase * (def.TrainCostMultiplier ^ (currentSkill - 1)) + 0.5)
end

function EmployeeCatalog.GetEffectiveProductivityPct(def: EmployeeRoleDef, skillLevel: number): number
	-- Each skill level adds +35% of the role's base productivity bonus
	local mult = 1 + (skillLevel - 1) * 0.35
	return math.floor(def.ProductivityBonusPercent * mult * 10 + 0.5) / 10
end

function EmployeeCatalog.GetEffectiveSatisfaction(def: EmployeeRoleDef, skillLevel: number): number
	local mult = 1 + (skillLevel - 1) * 0.25
	return math.floor(def.SatisfactionBonus * mult + 0.5)
end

function EmployeeCatalog.GetEffectiveSalary(def: EmployeeRoleDef, skillLevel: number): number
	local mult = 1 + (skillLevel - 1) * 0.2
	return math.floor(def.SalaryPerSec * mult * 10 + 0.5) / 10
end

return EmployeeCatalog
