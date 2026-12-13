--!strict
--[[
	UpgradeCatalog.luau
	Empire-wide starter upgrades available in Phase 1.
]]

export type EmpireUpgradeDef = {
	Id: string,
	Name: string,
	Description: string,
	Cost: number,
	RevenueBonusPercent: number,
	ValuationBonus: number,
	Category: string,
}

local UpgradeCatalog = {}

UpgradeCatalog.Items = {
	brand_identity = {
		Id = "brand_identity",
		Name = "Premium Brand Identity",
		Description = "Professional signage & unified visual identity boosts all business revenue by +15%.",
		Cost = 600,
		RevenueBonusPercent = 15,
		ValuationBonus = 750,
		Category = "Marketing",
	},
	pos_automation = {
		Id = "pos_automation",
		Name = "Smart POS Systems",
		Description = "Streamlined point-of-sale terminals increase all business revenue by +25%.",
		Cost = 1800,
		RevenueBonusPercent = 25,
		ValuationBonus = 2500,
		Category = "Operations",
	},
	solar_grid = {
		Id = "solar_grid",
		Name = "Clean Energy Microgrid",
		Description = "Modern green infrastructure increases property value and boosts revenue by +35%.",
		Cost = 4500,
		RevenueBonusPercent = 35,
		ValuationBonus = 6000,
		Category = "Infrastructure",
	},
} :: { [string]: EmpireUpgradeDef }

UpgradeCatalog.Order = {
	"brand_identity",
	"pos_automation",
	"solar_grid",
}

function UpgradeCatalog.Get(upgradeId: string): EmpireUpgradeDef?
	return UpgradeCatalog.Items[upgradeId]
end

function UpgradeCatalog.GetTotalMultiplier(ownedUpgrades: { [string]: boolean }): number
	local bonusPct = 0
	for upgradeId, owned in pairs(ownedUpgrades) do
		if owned then
			local def = UpgradeCatalog.Items[upgradeId]
			if def then
				bonusPct += def.RevenueBonusPercent
			end
		end
	end
	return 1 + (bonusPct / 100)
end

function UpgradeCatalog.GetTotalValuationBonus(ownedUpgrades: { [string]: boolean }): number
	local total = 0
	for upgradeId, owned in pairs(ownedUpgrades) do
		if owned then
			local def = UpgradeCatalog.Items[upgradeId]
			if def then
				total += def.ValuationBonus
			end
		end
	end
	return total
end

return UpgradeCatalog
