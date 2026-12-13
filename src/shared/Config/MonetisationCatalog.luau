--!strict
--[[
	MonetisationCatalog.luau
	Optional, fair Robux monetisation definitions for BILLIONAIRE EMPIRE.
	All ProductId / GamePassId values are configurable placeholders (0)
	until explicitly approved and created by the game owner.
	Zero gambling, zero lootboxes, zero misleading mechanics.
]]

export type ShopProductDef = {
	Id: string,
	Name: string,
	Description: string,
	Kind: string, -- "GamePass" | "DeveloperProduct"
	Category: string, -- "VIP Cosmetics" | "Builder Pack" | "Currency Bundle" | "Convenience Boost"
	AssetId: number, -- Configurable placeholder (0 until owner sets live Roblox ID)
	DisplayRobux: number, -- Informative UI price preview
	RewardCash: number?,
	BoostDurationSeconds: number?,
	BoostMultiplier: number?,
}

local MonetisationCatalog = {}

MonetisationCatalog.Items = {
	vip_executive_pass = {
		Id = "vip_executive_pass",
		Name = "VIP Executive Cosmetics",
		Description = "Gold VIP nameplate styling, executive crown emblem, and +10% passive convenience bonus.",
		Kind = "GamePass",
		Category = "VIP Cosmetics",
		AssetId = 0, -- PLACEHOLDER: replace with approved Roblox GamePass ID
		DisplayRobux = 199,
	},
	architect_builder_pack = {
		Id = "architect_builder_pack",
		Name = "Master Builder Pack",
		Description = "Expands your plot structure limit from 250 to 400 pieces for mega-empire architecture.",
		Kind = "GamePass",
		Category = "Builder Pack",
		AssetId = 0, -- PLACEHOLDER: replace with approved Roblox GamePass ID
		DisplayRobux = 249,
	},
	revenue_boost_15m = {
		Id = "revenue_boost_15m",
		Name = "2x Revenue Boost (15 Min)",
		Description = "Optional 15-minute 2x empire revenue convenience boost. Stacks duration if purchased again.",
		Kind = "DeveloperProduct",
		Category = "Convenience Boost",
		AssetId = 0, -- PLACEHOLDER: replace with approved Roblox Developer Product ID
		DisplayRobux = 49,
		BoostDurationSeconds = 900,
		BoostMultiplier = 2.0,
	},
	seed_capital_pack = {
		Id = "seed_capital_pack",
		Name = "Starter Capital Bundle",
		Description = "Optional instant $5,000 in-game cash injection to accelerate early expansion.",
		Kind = "DeveloperProduct",
		Category = "Currency Bundle",
		AssetId = 0, -- PLACEHOLDER: replace with approved Roblox Developer Product ID
		DisplayRobux = 79,
		RewardCash = 5000,
	},
	growth_capital_pack = {
		Id = "growth_capital_pack",
		Name = "Executive Capital Bundle",
		Description = "Optional instant $50,000 in-game cash injection for commercial & industrial growth.",
		Kind = "DeveloperProduct",
		Category = "Currency Bundle",
		AssetId = 0, -- PLACEHOLDER: replace with approved Roblox Developer Product ID
		DisplayRobux = 299,
		RewardCash = 50000,
	},
} :: { [string]: ShopProductDef }

MonetisationCatalog.Order = {
	"vip_executive_pass",
	"architect_builder_pack",
	"revenue_boost_15m",
	"seed_capital_pack",
	"growth_capital_pack",
}

function MonetisationCatalog.Get(id: string): ShopProductDef?
	return MonetisationCatalog.Items[id]
end

function MonetisationCatalog.FindByAssetId(assetId: number): ShopProductDef?
	if assetId <= 0 then
		return nil
	end
	for _, def in pairs(MonetisationCatalog.Items) do
		if def.AssetId == assetId then
			return def
		end
	end
	return nil
end

return MonetisationCatalog
