--!strict
--[[
	ReferenceCameraShots.luau
	Deterministic, version-controlled camera framing presets for AVERON visual QA
	(Prompts 1-10). Every visual prompt captures before/after screenshots from
	these exact coordinates so progress is judged objectively against the target.
]]

export type CameraShotDef = {
	Id: string,
	Label: string,
	Description: string,
	Position: { number }, -- { x, y, z }
	LookAt: { number }, -- { x, y, z }
	FieldOfView: number,
	ClockTimeOverride: number?, -- Optional Lighting.ClockTime override (dev-only)
	MobileAspectGuide: boolean?, -- True for MOBILE shot (9:16 phone framing overlay)
}

local ReferenceCameraShots = {}

ReferenceCameraShots.Order = { "HERO", "PLAZA", "OVERLOOK", "NIGHT", "MOBILE" }

ReferenceCameraShots.Shots = {
	HERO = {
		Id = "HERO",
		Label = "1. HERO",
		Description = "Street-level looking across zebra crossing toward central plaza fountain, Business Centre behind, flyover & AVERON skyline left.",
		Position = { -52, 6.2, 22 },
		LookAt = { -16, 6.5, -14 },
		FieldOfView = 58,
		ClockTimeOverride = 17.55,
		MobileAspectGuide = false,
	},
	PLAZA = {
		Id = "PLAZA",
		Label = "2. PLAZA",
		Description = "Low angle on foreground bench, clipped hedge/planter, bollard/lamp, and central fountain.",
		Position = { -36, 3.8, 22 },
		LookAt = { -18, 4.2, -2 },
		FieldOfView = 54,
		ClockTimeOverride = 17.55,
		MobileAspectGuide = false,
	},
	OVERLOOK = {
		Id = "OVERLOOK",
		Label = "3. OVERLOOK",
		Description = "Elevated district-wide overview from the Upper Hillside Promenade.",
		Position = { 168, 46, -98 },
		LookAt = { -18, 6, 4 },
		FieldOfView = 62,
		ClockTimeOverride = 16.85,
		MobileAspectGuide = false,
	},
	NIGHT = {
		Id = "NIGHT",
		Label = "4. NIGHT",
		Description = "Identical HERO framing at night to inspect lit windows, streetlamps, signage, fountain glow, and headlights.",
		Position = { -52, 6.2, 22 },
		LookAt = { -16, 6.5, -14 },
		FieldOfView = 58,
		ClockTimeOverride = 21.25,
		MobileAspectGuide = false,
	},
	MOBILE = {
		Id = "MOBILE",
		Label = "5. MOBILE",
		Description = "Identical HERO framing with 9:16 phone-aspect framing guide & safe-area check.",
		Position = { -52, 6.2, 22 },
		LookAt = { -16, 6.5, -14 },
		FieldOfView = 64,
		ClockTimeOverride = 17.55,
		MobileAspectGuide = true,
	},
} :: { [string]: CameraShotDef }

function ReferenceCameraShots.Get(shotId: string): CameraShotDef?
	return ReferenceCameraShots.Shots[shotId]
end

return ReferenceCameraShots
