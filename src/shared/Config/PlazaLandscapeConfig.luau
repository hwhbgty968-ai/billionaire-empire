--!strict
--[[
	PlazaLandscapeConfig.luau
	Prompt 5 of 10 — Central Plaza, Multi-Jet Electric-Blue Fountain,
	Clipped Hedges, Multi-Species Uplit Trees, Seating & Event Stage config.

	Defines strict particle budgets across High / Med / Low GFX presets so
	mobile stays smooth while High delivers the full showpiece fountain.
]]

export type FountainQualityPreset = {
	CoreRate: number,
	Ring4Enabled: boolean,
	Ring4Rate: number,
	Ring8Enabled: boolean,
	Ring8Rate: number,
	MistEnabled: boolean,
	MistRate: number,
	LeafSwayEnabled: boolean,
}

local PlazaLandscapeConfig = {}

-- Center of the showpiece fountain (middle distance of HERO and PLAZA shots)
PlazaLandscapeConfig.FountainCenter = { -22, 0, 0 }

-- Strict particle emission budgets per GFX tier
PlazaLandscapeConfig.FountainQuality = {
	High = {
		CoreRate = 48,
		Ring4Enabled = true,
		Ring4Rate = 18,
		Ring8Enabled = true,
		Ring8Rate = 16,
		MistEnabled = true,
		MistRate = 22,
		LeafSwayEnabled = true,
	},
	Med = {
		CoreRate = 34,
		Ring4Enabled = true,
		Ring4Rate = 14,
		Ring8Enabled = false,
		Ring8Rate = 0,
		MistEnabled = true,
		MistRate = 14,
		LeafSwayEnabled = false,
	},
	Low = {
		CoreRate = 24,
		Ring4Enabled = true,
		Ring4Rate = 6,
		Ring8Enabled = false,
		Ring8Rate = 0,
		MistEnabled = false,
		MistRate = 0,
		LeafSwayEnabled = false,
	},
} :: { [string]: FountainQualityPreset }

-- 4 glowing wooden benches arranged around the circular fountain facing inward toward the water
PlazaLandscapeConfig.FountainFacingBenches = {
	{ Position = { -22, 0, 14.5 }, YawDeg = 180 }, -- South bench facing North toward fountain
	{ Position = { -22, 0, -14.5 }, YawDeg = 0 }, -- North bench facing South toward fountain
	{ Position = { -7.5, 0, 0 }, YawDeg = -90 }, -- East bench facing West toward fountain
	{ Position = { -36.5, 0, 0 }, YawDeg = 90 }, -- West bench facing East toward fountain
}

-- Supported multi-species uplit trees
PlazaLandscapeConfig.TreeSpecies = { "oak", "cypress", "flowering", "maple" }

-- Event ID that reveals the Plaza Festival Stage overlay (matches EventService.Catalog)
PlazaLandscapeConfig.FestivalEventId = "city_festival"

-- Pure helper to compute total particles/sec emitted by the fountain at a given quality tier
function PlazaLandscapeConfig.ComputeFountainParticlesPerSec(mode: string): number
	local q = PlazaLandscapeConfig.FountainQuality[mode] or PlazaLandscapeConfig.FountainQuality.High
	local total = q.CoreRate
	if q.Ring4Enabled then
		total += q.Ring4Rate * 4
	end
	if q.Ring8Enabled then
		total += q.Ring8Rate * 4
	end
	if q.MistEnabled then
		total += q.MistRate
	end
	return total
end

return PlazaLandscapeConfig
