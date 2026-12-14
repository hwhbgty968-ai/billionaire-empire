--!strict
--[[
	LightingPresets.luau
	Tunable AVERON lighting, sky, atmosphere, post-processing, time-of-day blend,
	and graphics quality configuration (Prompt 2 of 10).

	All final values are stored here so the owner can retune sunset hues, haze,
	bloom, reflections, or night brightness in one place without touching scripts.
]]

export type TimePresetDef = {
	Name: string,
	ClockTime: number,
	Brightness: number,
	Ambient: { number }, -- RGB 0..255
	OutdoorAmbient: { number },
	ColorShiftTop: { number },
	ColorShiftBottom: { number },
	ExposureCompensation: number,
	ShadowSoftness: number,
	Atmosphere: {
		Density: number,
		Offset: number,
		Color: { number },
		Decay: { number },
		Glare: number,
		Haze: number,
	},
	Clouds: {
		Cover: number,
		Density: number,
		Color: { number },
	},
	SunRays: {
		Intensity: number,
		Spread: number,
	},
	Bloom: {
		Intensity: number,
		Size: number,
		Threshold: number,
	},
	ColorCorrection: {
		Brightness: number,
		Contrast: number,
		Saturation: number,
		TintColor: { number },
	},
	DepthOfField: {
		FarIntensity: number,
		FocusDistance: number,
		InFocusRadius: number,
	},
	WindowGlowTransparency: number, -- 0.86 (day) -> 0.18 (night)
	LightsEnabled: boolean,
	LightBrightnessScale: number, -- 0..1 smooth dimmer
}

local LightingPresets = {}

-- Default launch time & reflection toggles
LightingPresets.DefaultClockTime = 17.65 -- Target Golden-Hour orange-pink sunset
LightingPresets.GeographicLatitude = 18.5 -- Aligns low sun azimuth down West boulevard
LightingPresets.SunAngularSize = 22
LightingPresets.EnvironmentDiffuseScale = 0.90
LightingPresets.EnvironmentSpecularScale = 1.0 -- Wet asphalt & glass sky reflections
LightingPresets.RecentRainDefault = true -- Optional wet-street puddles switch

-- Four canonical time presets (ordered chronologically for smooth cyclic blending)
LightingPresets.TimePresets = {
	Day = {
		Name = "Day",
		ClockTime = 12.0,
		Brightness = 2.85,
		Ambient = { 68, 78, 96 },
		OutdoorAmbient = { 122, 136, 158 },
		ColorShiftTop = { 246, 250, 255 },
		ColorShiftBottom = { 98, 118, 148 },
		ExposureCompensation = 0.08,
		ShadowSoftness = 0.35,
		Atmosphere = {
			Density = 0.22,
			Offset = 0.18,
			Color = { 206, 222, 240 },
			Decay = { 92, 126, 174 },
			Glare = 0.25,
			Haze = 1.20,
		},
		Clouds = {
			Cover = 0.45,
			Density = 0.38,
			Color = { 252, 252, 255 },
		},
		SunRays = { Intensity = 0.08, Spread = 0.65 },
		Bloom = { Intensity = 0.24, Size = 18, Threshold = 1.35 },
		ColorCorrection = {
			Brightness = 0.01,
			Contrast = 0.10,
			Saturation = 0.12,
			TintColor = { 252, 252, 255 },
		},
		DepthOfField = { FarIntensity = 0.10, FocusDistance = 78, InFocusRadius = 125 },
		WindowGlowTransparency = 0.86,
		LightsEnabled = false,
		LightBrightnessScale = 0.0,
	},
	GoldenHour = {
		Name = "Golden Hour",
		ClockTime = 17.65,
		Brightness = 2.90,
		Ambient = { 58, 52, 82 },
		OutdoorAmbient = { 134, 108, 128 },
		ColorShiftTop = { 255, 182, 134 },
		ColorShiftBottom = { 82, 68, 118 },
		ExposureCompensation = 0.16,
		ShadowSoftness = 0.28,
		Atmosphere = {
			Density = 0.30,
			Offset = 0.12,
			Color = { 255, 168, 128 }, -- Warm orange-peach horizon
			Decay = { 118, 72, 134 }, -- Pink-violet upper sky fade
			Glare = 0.62,
			Haze = 2.15,
		},
		Clouds = {
			Cover = 0.62,
			Density = 0.48,
			Color = { 255, 184, 152 }, -- Orange-pink lit clouds
		},
		SunRays = { Intensity = 0.16, Spread = 0.85 },
		Bloom = { Intensity = 0.40, Size = 22, Threshold = 1.12 },
		ColorCorrection = {
			Brightness = 0.03,
			Contrast = 0.18,
			Saturation = 0.22,
			TintColor = { 255, 238, 224 },
		},
		DepthOfField = { FarIntensity = 0.13, FocusDistance = 72, InFocusRadius = 115 },
		WindowGlowTransparency = 0.42,
		LightsEnabled = true,
		LightBrightnessScale = 0.72,
	},
	Dusk = {
		Name = "Dusk",
		ClockTime = 18.45,
		Brightness = 1.95,
		Ambient = { 42, 46, 78 },
		OutdoorAmbient = { 84, 78, 114 },
		ColorShiftTop = { 196, 132, 164 },
		ColorShiftBottom = { 46, 56, 98 },
		ExposureCompensation = 0.13,
		ShadowSoftness = 0.32,
		Atmosphere = {
			Density = 0.32,
			Offset = 0.10,
			Color = { 174, 112, 142 },
			Decay = { 58, 52, 102 },
			Glare = 0.34,
			Haze = 1.90,
		},
		Clouds = {
			Cover = 0.56,
			Density = 0.44,
			Color = { 208, 138, 156 },
		},
		SunRays = { Intensity = 0.07, Spread = 0.60 },
		Bloom = { Intensity = 0.36, Size = 20, Threshold = 1.16 },
		ColorCorrection = {
			Brightness = 0.02,
			Contrast = 0.16,
			Saturation = 0.20,
			TintColor = { 244, 238, 250 },
		},
		DepthOfField = { FarIntensity = 0.12, FocusDistance = 70, InFocusRadius = 115 },
		WindowGlowTransparency = 0.26,
		LightsEnabled = true,
		LightBrightnessScale = 0.92,
	},
	Night = {
		Name = "Night",
		ClockTime = 21.25,
		Brightness = 1.35,
		Ambient = { 28, 36, 58 },
		OutdoorAmbient = { 44, 58, 88 },
		ColorShiftTop = { 78, 112, 178 },
		ColorShiftBottom = { 24, 34, 58 },
		ExposureCompensation = 0.10,
		ShadowSoftness = 0.36,
		Atmosphere = {
			Density = 0.34,
			Offset = 0.08,
			Color = { 46, 68, 112 },
			Decay = { 18, 26, 48 },
			Glare = 0.15,
			Haze = 1.65,
		},
		Clouds = {
			Cover = 0.46,
			Density = 0.40,
			Color = { 72, 88, 126 },
		},
		SunRays = { Intensity = 0.02, Spread = 0.45 },
		Bloom = { Intensity = 0.30, Size = 18, Threshold = 1.24 }, -- Restrained night bloom (zero glare)
		ColorCorrection = {
			Brightness = 0.01,
			Contrast = 0.15,
			Saturation = 0.18,
			TintColor = { 234, 242, 255 },
		},
		DepthOfField = { FarIntensity = 0.10, FocusDistance = 68, InFocusRadius = 115 },
		WindowGlowTransparency = 0.18,
		LightsEnabled = true,
		LightBrightnessScale = 1.0,
	},
} :: { [string]: TimePresetDef }

-- Graphics Quality Presets (controlled by GFX: High / Med / Low button)
LightingPresets.Quality = {
	High = {
		UseFutureLighting = true,
		GlobalShadows = true,
		BloomEnabled = true,
		SunRaysEnabled = true,
		DepthOfFieldEnabled = true,
		RealLightsEnabled = true,
	},
	Med = {
		UseFutureLighting = true,
		GlobalShadows = true,
		BloomEnabled = true,
		SunRaysEnabled = false,
		DepthOfFieldEnabled = false,
		RealLightsEnabled = true,
	},
	Low = {
		UseFutureLighting = false, -- Falls back to Voxel/ShadowMap for smooth mobile FPS
		GlobalShadows = false,
		BloomEnabled = false,
		SunRaysEnabled = false,
		DepthOfFieldEnabled = false,
		RealLightsEnabled = false, -- Emissive Neon bulbs/windows stay lit with zero dynamic light cost
	},
}

-- Chronological keyframes across 0..24h for seamless cyclic interpolation
local KEYFRAMES: { { t: number, preset: TimePresetDef } } = {
	{ t = 0.0, preset = LightingPresets.TimePresets.Night },
	{ t = 5.5, preset = LightingPresets.TimePresets.Night },
	{ t = 6.8, preset = LightingPresets.TimePresets.GoldenHour }, -- Warm sunrise mirrors golden hour
	{ t = 9.0, preset = LightingPresets.TimePresets.Day },
	{ t = 15.8, preset = LightingPresets.TimePresets.Day },
	{ t = 17.65, preset = LightingPresets.TimePresets.GoldenHour },
	{ t = 18.45, preset = LightingPresets.TimePresets.Dusk },
	{ t = 19.6, preset = LightingPresets.TimePresets.Night },
	{ t = 24.0, preset = LightingPresets.TimePresets.Night },
}

local function lerp(a: number, b: number, alpha: number): number
	return a + (b - a) * alpha
end

local function lerpRgb(a: { number }, b: { number }, alpha: number): { number }
	return {
		math.floor(lerp(a[1], b[1], alpha) + 0.5),
		math.floor(lerp(a[2], b[2], alpha) + 0.5),
		math.floor(lerp(a[3], b[3], alpha) + 0.5),
	}
end

--[[
	Pure, deterministic smooth blend of all lighting, sky, atmosphere & post-processing
	parameters for any ClockTime in [0, 24). Zero abrupt pops during day-night cycle.
]]
function LightingPresets.SampleForClockTime(clockTime: number): TimePresetDef
	local t = clockTime % 24
	local kA = KEYFRAMES[1]
	local kB = KEYFRAMES[2]
	for i = 1, #KEYFRAMES - 1 do
		if t >= KEYFRAMES[i].t and t <= KEYFRAMES[i + 1].t then
			kA = KEYFRAMES[i]
			kB = KEYFRAMES[i + 1]
			break
		end
	end

	local span = math.max(0.0001, kB.t - kA.t)
	local alpha = math.clamp((t - kA.t) / span, 0, 1)
	local a = kA.preset
	local b = kB.preset
	local lightScale = lerp(a.LightBrightnessScale, b.LightBrightnessScale, alpha)

	return {
		Name = if alpha < 0.5 then a.Name else b.Name,
		ClockTime = t,
		Brightness = lerp(a.Brightness, b.Brightness, alpha),
		Ambient = lerpRgb(a.Ambient, b.Ambient, alpha),
		OutdoorAmbient = lerpRgb(a.OutdoorAmbient, b.OutdoorAmbient, alpha),
		ColorShiftTop = lerpRgb(a.ColorShiftTop, b.ColorShiftTop, alpha),
		ColorShiftBottom = lerpRgb(a.ColorShiftBottom, b.ColorShiftBottom, alpha),
		ExposureCompensation = lerp(a.ExposureCompensation, b.ExposureCompensation, alpha),
		ShadowSoftness = lerp(a.ShadowSoftness, b.ShadowSoftness, alpha),
		Atmosphere = {
			Density = lerp(a.Atmosphere.Density, b.Atmosphere.Density, alpha),
			Offset = lerp(a.Atmosphere.Offset, b.Atmosphere.Offset, alpha),
			Color = lerpRgb(a.Atmosphere.Color, b.Atmosphere.Color, alpha),
			Decay = lerpRgb(a.Atmosphere.Decay, b.Atmosphere.Decay, alpha),
			Glare = lerp(a.Atmosphere.Glare, b.Atmosphere.Glare, alpha),
			Haze = lerp(a.Atmosphere.Haze, b.Atmosphere.Haze, alpha),
		},
		Clouds = {
			Cover = lerp(a.Clouds.Cover, b.Clouds.Cover, alpha),
			Density = lerp(a.Clouds.Density, b.Clouds.Density, alpha),
			Color = lerpRgb(a.Clouds.Color, b.Clouds.Color, alpha),
		},
		SunRays = {
			Intensity = lerp(a.SunRays.Intensity, b.SunRays.Intensity, alpha),
			Spread = lerp(a.SunRays.Spread, b.SunRays.Spread, alpha),
		},
		Bloom = {
			Intensity = lerp(a.Bloom.Intensity, b.Bloom.Intensity, alpha),
			Size = lerp(a.Bloom.Size, b.Bloom.Size, alpha),
			Threshold = lerp(a.Bloom.Threshold, b.Bloom.Threshold, alpha),
		},
		ColorCorrection = {
			Brightness = lerp(a.ColorCorrection.Brightness, b.ColorCorrection.Brightness, alpha),
			Contrast = lerp(a.ColorCorrection.Contrast, b.ColorCorrection.Contrast, alpha),
			Saturation = lerp(a.ColorCorrection.Saturation, b.ColorCorrection.Saturation, alpha),
			TintColor = lerpRgb(a.ColorCorrection.TintColor, b.ColorCorrection.TintColor, alpha),
		},
		DepthOfField = {
			FarIntensity = lerp(a.DepthOfField.FarIntensity, b.DepthOfField.FarIntensity, alpha),
			FocusDistance = lerp(a.DepthOfField.FocusDistance, b.DepthOfField.FocusDistance, alpha),
			InFocusRadius = lerp(a.DepthOfField.InFocusRadius, b.DepthOfField.InFocusRadius, alpha),
		},
		WindowGlowTransparency = lerp(a.WindowGlowTransparency, b.WindowGlowTransparency, alpha),
		LightsEnabled = lightScale >= 0.25,
		LightBrightnessScale = lightScale,
	}
end

return LightingPresets
