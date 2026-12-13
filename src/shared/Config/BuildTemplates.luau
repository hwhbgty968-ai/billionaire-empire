--!strict
--[[
	BuildTemplates.luau
	Pre-designed architectural building templates that players can deploy
	onto their plot with a single server-validated action.
]]

export type TemplatePart = {
	ItemId: string,
	X: number,
	Y: number,
	Z: number,
	RotationY: number,
}

export type BuildTemplateDef = {
	Id: string,
	Name: string,
	Description: string,
	Parts: { TemplatePart },
}

local BuildCatalog = if script then require(script.Parent.BuildCatalog) else require("./BuildCatalog")

local BuildTemplates = {}

BuildTemplates.Items = {
	modern_courtyard = {
		Id = "modern_courtyard",
		Name = "Modern Courtyard Plaza",
		Description = "Polished marble patio with bistro seating, emerald planter trees, and blue lamps.",
		Parts = {
			{ ItemId = "marble_floor", X = -4, Y = 0, Z = 20, RotationY = 0 },
			{ ItemId = "marble_floor", X = 4, Y = 0, Z = 20, RotationY = 0 },
			{ ItemId = "cafe_table_set", X = -4, Y = 0.5, Z = 20, RotationY = 0 },
			{ ItemId = "cafe_table_set", X = 4, Y = 0.5, Z = 20, RotationY = 0 },
			{ ItemId = "planter_tree", X = -10, Y = 0, Z = 20, RotationY = 0 },
			{ ItemId = "planter_tree", X = 10, Y = 0, Z = 20, RotationY = 0 },
			{ ItemId = "street_lamp", X = -10, Y = 0, Z = 26, RotationY = 0 },
			{ ItemId = "street_lamp", X = 10, Y = 0, Z = 26, RotationY = 0 },
		},
	},
	executive_entrance = {
		Id = "executive_entrance",
		Name = "Executive Driveway & Signage",
		Description = "City driveway entrance flanked by trimmed hedges, street lamps, and a Gold Monolith Sign.",
		Parts = {
			{ ItemId = "asphalt_road", X = 0, Y = 0, Z = 32, RotationY = 0 },
			{ ItemId = "hedge_border", X = -12, Y = 0, Z = 34, RotationY = 0 },
			{ ItemId = "hedge_border", X = 12, Y = 0, Z = 34, RotationY = 0 },
			{ ItemId = "neon_brand_sign", X = 14, Y = 0, Z = 28, RotationY = 0 },
			{ ItemId = "street_lamp", X = -8, Y = 0, Z = 30, RotationY = 0 },
			{ ItemId = "street_lamp", X = 8, Y = 0, Z = 30, RotationY = 0 },
		},
	},
	glass_pavilion = {
		Id = "glass_pavilion",
		Name = "Glass Showroom Pavilion",
		Description = "Sleek modern glass-walled pavilion with marble flooring, executive door, and canopy roof.",
		Parts = {
			{ ItemId = "marble_floor", X = -28, Y = 0, Z = 20, RotationY = 0 },
			{ ItemId = "marble_floor", X = -20, Y = 0, Z = 20, RotationY = 0 },
			{ ItemId = "glass_window_wall", X = -28, Y = 0.5, Z = 16, RotationY = 0 },
			{ ItemId = "glass_window_wall", X = -20, Y = 0.5, Z = 16, RotationY = 0 },
			{ ItemId = "entry_door", X = -24, Y = 0.5, Z = 24, RotationY = 0 },
			{ ItemId = "flat_roof", X = -28, Y = 10.5, Z = 20, RotationY = 0 },
			{ ItemId = "flat_roof", X = -20, Y = 10.5, Z = 20, RotationY = 0 },
		},
	},
} :: { [string]: BuildTemplateDef }

BuildTemplates.Order = {
	"modern_courtyard",
	"executive_entrance",
	"glass_pavilion",
}

function BuildTemplates.Get(templateId: string): BuildTemplateDef?
	return BuildTemplates.Items[templateId]
end

function BuildTemplates.GetTotalCost(def: BuildTemplateDef): number
	local total = 0
	for _, part in ipairs(def.Parts) do
		local itemDef = BuildCatalog.Get(part.ItemId)
		if itemDef then
			total += itemDef.Cost
		end
	end
	return total
end

return BuildTemplates
