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

-- Default launch time, day-night speed & reflection toggles
LightingPresets.DefaultClockTime = 17.65 -- Vibrant arcade-crisp Golden Hour sunset
LightingPresets.CycleStepPerSec = 0.05 -- Visibly moving time (~20 real sec per in-game hour; 8-min full day-night cycle)
LightingPresets.GeographicLatitude = 24.0 -- Aligns low sun azimuth cleanly down the West avenue
LightingPresets.SunAngularSize = 24
LightingPresets.EnvironmentDiffuseScale = 1.0
LightingPresets.EnvironmentSpecularScale = 1.0 -- Full sky & sun reflections on wet roads, paving & glass
LightingPresets.RecentRainDefault = true -- Optional wet-street puddles & glossy reflectance switch

-- Tunable wet-surface reflectance values (toggled by AveronRecentRain)
LightingPresets.WetSurface = {
	RoadWetReflectance = 0.42,
	RoadDryReflectance = 0.06,
	PlazaWetReflectance = 0.26,
	PlazaDryReflectance = 0.04,
}

-- Four canonical time presets (ordered chronologically for smooth cyclic blending)
LightingPresets.TimePresets = {
	Day = {
		Name = "Day",
		ClockTime = 12.0,
		Brightness = 3.15,
		Ambient = { 88, 102, 124 },
		OutdoorAmbient = { 142, 158, 182 },
		ColorShiftTop = { 250, 252, 255 },
		ColorShiftBottom = { 112, 134, 168 },
		ExposureCompensation = 0.14,
		ShadowSoftness = 0.28,
		Atmosphere = {
			Density = 0.20,
			Offset = 0.20,
			Color = { 208, 228, 248 },
			Decay = { 88, 128, 188 },
			Glare = 0.22,
			Haze = 0.95,
		},
		Clouds = {
			Cover = 0.42,
			Density = 0.36,
			Color = { 254, 254, 255 },
		},
		SunRays = { Intensity = 0.10, Spread = 0.62 },
		Bloom = { Intensity = 0.28, Size = 18, Threshold = 1.25 },
		ColorCorrection = {
			Brightness = 0.03,
			Contrast = 0.16,
			Saturation = 0.20,
			TintColor = { 252, 253, 255 },
		},
		DepthOfField = { FarIntensity = 0.08, FocusDistance = 88, InFocusRadius = 150 },
		WindowGlowTransparency = 0.84,
		LightsEnabled = false,
		LightBrightnessScale = 0.0,
	},
	GoldenHour = {
		Name = "Golden Hour",
		ClockTime = 17.65,
		Brightness = 3.25,
		Ambient = { 74, 82, 118 }, -- Crisp cool blue-violet shadow fill (arcade warm/cool pop!)
		OutdoorAmbient = { 128, 114, 148 },
		ColorShiftTop = { 255, 164, 96 }, -- Rich golden directional sunlight
		ColorShiftBottom = { 62, 92, 146 }, -- Clean cobalt bounce in shadows
		ExposureCompensation = 0.24,
		ShadowSoftness = 0.18, -- Crisp arcade-sharp sunset shadows
		Atmosphere = {
			Density = 0.28, -- Clear enough that expanded skyline towers stay crisp & vibrant
			Offset = 0.12,
			Color = { 255, 154, 102 }, -- Warm orange-gold horizon
			Decay = { 188, 86, 148 }, -- Vibrant pink-magenta sunset sky
			Glare = 0.95, -- Controlled golden horizon glow (no muddy orange washout!)
			Haze = 1.85, -- Crisp atmospheric depth
		},
		Clouds = {
			Cover = 0.62,
			Density = 0.50,
			Color = { 255, 168, 132 }, -- Luminous coral-pink sunset clouds
		},
		SunRays = { Intensity = 0.20, Spread = 0.85 },
		Bloom = { Intensity = 0.48, Size = 22, Threshold = 1.02 },
		ColorCorrection = {
			Brightness = 0.04,
			Contrast = 0.24,
			Saturation = 0.30,
			TintColor = { 255, 240, 228 },
		},
		DepthOfField = { FarIntensity = 0.08, FocusDistance = 86, InFocusRadius = 145 },
		WindowGlowTransparency = 0.26,
		LightsEnabled = true,
		LightBrightnessScale = 0.92,
	},
	Dusk = {
		Name = "Dusk",
		ClockTime = 18.45,
		Brightness = 2.25,
		Ambient = { 66, 74, 108 },
		OutdoorAmbient = { 118, 112, 148 },
		ColorShiftTop = { 214, 146, 178 },
		ColorShiftBottom = { 68, 82, 128 },
		ExposureCompensation = 0.20,
		ShadowSoftness = 0.30,
		Atmosphere = {
			Density = 0.30,
			Offset = 0.12,
			Color = { 196, 128, 158 },
			Decay = { 82, 76, 134 },
			Glare = 0.38,
			Haze = 1.85,
		},
		Clouds = {
			Cover = 0.54,
			Density = 0.42,
			Color = { 226, 152, 172 },
		},
		SunRays = { Intensity = 0.08, Spread = 0.62 },
		Bloom = { Intensity = 0.34, Size = 20, Threshold = 1.18 },
		ColorCorrection = {
			Brightness = 0.04,
			Contrast = 0.15,
			Saturation = 0.20,
			TintColor = { 246, 240, 252 },
		},
		DepthOfField = { FarIntensity = 0.10, FocusDistance = 72, InFocusRadius = 118 },
		WindowGlowTransparency = 0.24,
		LightsEnabled = true,
		LightBrightnessScale = 0.94,
	},
	Night = {
		Name = "Night",
		ClockTime = 21.25,
		Brightness = 1.65,
		Ambient = { 56, 72, 108 }, -- Readable architectural silhouettes (zero pitch-black boxes!)
		OutdoorAmbient = { 82, 106, 148 },
		ColorShiftTop = { 104, 142, 208 },
		ColorShiftBottom = { 42, 58, 92 },
		ExposureCompensation = 0.22,
		ShadowSoftness = 0.34,
		Atmosphere = {
			Density = 0.30,
			Offset = 0.10,
			Color = { 74, 104, 158 },
			Decay = { 34, 48, 82 },
			Glare = 0.18,
			Haze = 1.55,
		},
		Clouds = {
			Cover = 0.44,
			Density = 0.38,
			Color = { 96, 118, 162 },
		},
		SunRays = { Intensity = 0.02, Spread = 0.45 },
		Bloom = { Intensity = 0.30, Size = 18, Threshold = 1.24 }, -- Restrained night bloom (zero glare)
		ColorCorrection = {
			Brightness = 0.03,
			Contrast = 0.14,
			Saturation = 0.18,
			TintColor = { 236, 244, 255 },
		},
		DepthOfField = { FarIntensity = 0.09, FocusDistance = 70, InFocusRadius = 115 },
		WindowGlowTransparency = 0.16,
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
	{ t = 17.78, preset = LightingPresets.TimePresets.GoldenHour },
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
