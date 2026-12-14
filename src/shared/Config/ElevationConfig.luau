--!strict
--[[
	ElevationConfig.luau
	Central configuration for AVERON multi-level terrain, roads, ramps, flyovers,
	and pedestrian bridges (Prompt 3 of 10).

	Every sloped road, flyover approach, and pedestrian ramp MUST obey these
	maximum grade limits so characters and vehicles move smoothly with zero
	impossible slopes or sudden steps.
]]

local ElevationConfig = {}

-- Maximum allowed grades (percent = rise / run * 100)
ElevationConfig.MaxRoadGradePct = 9.0 -- Strictly <= 10% for drivable sloped avenues & flyover approaches
ElevationConfig.MaxPedestrianRampGradePct = 8.0 -- Gentler accessible grade for pedestrian ramps
ElevationConfig.MaxStairStepRiseStuds = 0.70 -- Smooth, non-snagging stair riser height

-- Canonical district ground levels (studs)
ElevationConfig.Levels = {
	StreetY = 0.0,
	RaisedPromenadeY = 5.0, -- 5 studs above street level (within 3-6 stud spec)
	UpperHillsideTerraceY = 12.0, -- Terraced hillside overlook level (2-stage 7.69% switchback ramp)
	SkybridgeDeckY = 15.0, -- Pedestrian skybridge clearance over Starter Boulevard
	FlyoverDeckY = 16.0, -- Elevated Hero Flyover clearance over avenues (14.4+ studs clear headroom)
}

-- Canonical slope dimensions (all verified <= MaxRoadGradePct / MaxPedestrianRampGradePct)
ElevationConfig.Slopes = {
	PromenadeWestRamp = { Rise = 5.0, Run = 66.0, Kind = "ramp" }, -- 7.58% <= 8%
	PromenadeEastRamp = { Rise = 5.0, Run = 66.0, Kind = "ramp" }, -- 7.58% <= 8%
	SlopedConnectorAvenue = { Rise = 5.0, Run = 60.0, Kind = "road" }, -- 8.33% <= 9%
	UpperTerraceRampStage1 = { Rise = 6.0, Run = 78.0, Kind = "ramp" }, -- 7.69% <= 8% (Y=0 -> Y=6)
	UpperTerraceRampStage2 = { Rise = 6.0, Run = 78.0, Kind = "ramp" }, -- 7.69% <= 8% (Y=6 -> Y=12)
	HeroFlyoverWestApproach = { Rise = 16.0, Run = 182.0, Kind = "road" }, -- 8.79% <= 9%
	HeroFlyoverEastApproach = { Rise = 16.0, Run = 182.0, Kind = "road" }, -- 8.79% <= 9%
}

function ElevationConfig.ComputeGradePct(rise: number, run: number): number
	if run <= 0 then
		return 999
	end
	return math.floor(((math.abs(rise) / run) * 100) * 100 + 0.5) / 100
end

function ElevationConfig.IsSlopeValid(rise: number, run: number, kind: string): boolean
	local grade = ElevationConfig.ComputeGradePct(rise, run)
	if kind == "ramp" then
		return grade <= ElevationConfig.MaxPedestrianRampGradePct
	end
	return grade <= ElevationConfig.MaxRoadGradePct
end

return ElevationConfig
