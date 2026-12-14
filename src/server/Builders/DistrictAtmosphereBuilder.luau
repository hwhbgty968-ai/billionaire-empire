--!strict
--[[
	DistrictAtmosphereBuilder.luau
	Prompt 2 of 10 — Orange-Pink Sunset Sky, Low-Horizon Sun, Wet-World Reflections,
	and Dynamic Day/Sunset/Night Lighting Curve for AVERON.

	- Default ClockTime = 17.65 (orange-pink sunset with low horizon sun AND dusk
	  lights/fountain/shopfronts/headlights glowing simultaneously, matching target!)
	- Lighting.Technology = Future, EnvironmentSpecularScale = 1.0
	- Dynamic Atmosphere, Clouds, SunRays, controlled Bloom, ColorCorrection, DoF
	- CollectionService-tagged dusk/night automation (AveronNightLight, AveronWindowGlow, AveronShopSign)
]]

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local DistrictAtmosphereBuilder = {}

DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT = "AveronNightLight"
DistrictAtmosphereBuilder.TAG_WINDOW_GLOW = "AveronWindowGlow"
DistrictAtmosphereBuilder.TAG_SHOP_SIGN = "AveronShopSign"

local _duskLightsActive: boolean? = nil

function DistrictAtmosphereBuilder.ApplyDuskLightState(enabled: boolean)
	if _duskLightsActive == enabled then
		return
	end
	_duskLightsActive = enabled

	for _, inst in ipairs(CollectionService:GetTagged(DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT)) do
		if inst:IsA("Light") then
			inst.Enabled = enabled
		elseif inst:IsA("BasePart") then
			inst.Material = if enabled then Enum.Material.Neon else Enum.Material.SmoothPlastic
		end
	end

	for _, inst in ipairs(CollectionService:GetTagged(DistrictAtmosphereBuilder.TAG_WINDOW_GLOW)) do
		if inst:IsA("BasePart") then
			inst.Transparency = if enabled then 0.22 else 0.84
		end
	end

	for _, inst in ipairs(CollectionService:GetTagged(DistrictAtmosphereBuilder.TAG_SHOP_SIGN)) do
		if inst:IsA("Light") then
			inst.Enabled = enabled
		end
	end
end

local function syncAtmosphereToClockTime(atmo: Atmosphere, clouds: Clouds?, sunRays: SunRaysEffect, cc: ColorCorrectionEffect)
	local t = Lighting.ClockTime
	-- Dusk/sunset lights turn ON at 17.25 so golden sunset & glowing city coexist (matching target!)
	local duskOn = (t >= 17.25 or t < 6.2)
	DistrictAtmosphereBuilder.ApplyDuskLightState(duskOn)

	if t >= 16.4 and t <= 18.4 then
		-- Orange-Pink Sunset Peak (Target Look)
		Lighting.Brightness = 2.9
		Lighting.Ambient = Color3.fromRGB(58, 52, 82)
		Lighting.OutdoorAmbient = Color3.fromRGB(134, 108, 128)
		Lighting.ColorShift_Top = Color3.fromRGB(255, 182, 134)
		Lighting.ColorShift_Bottom = Color3.fromRGB(82, 68, 118)
		Lighting.ExposureCompensation = 0.16

		atmo.Density = 0.30
		atmo.Offset = 0.12
		atmo.Color = Color3.fromRGB(255, 168, 128) -- Warm orange-peach horizon
		atmo.Decay = Color3.fromRGB(118, 72, 134) -- Pink-violet upper sky fade
		atmo.Glare = 0.62
		atmo.Haze = 2.15

		if clouds then
			clouds.Cover = 0.62
			clouds.Density = 0.48
			clouds.Color = Color3.fromRGB(255, 184, 152)
		end

		sunRays.Intensity = 0.16
		sunRays.Spread = 0.85
		cc.Contrast = 0.18
		cc.Saturation = 0.22
		cc.TintColor = Color3.fromRGB(255, 238, 224)
	elseif t > 18.4 or t < 5.8 then
		-- Crisp Modern Night (deep cobalt sky, controlled bloom, rich reflections)
		Lighting.Brightness = 1.4
		Lighting.Ambient = Color3.fromRGB(28, 36, 58)
		Lighting.OutdoorAmbient = Color3.fromRGB(44, 58, 88)
		Lighting.ColorShift_Top = Color3.fromRGB(78, 112, 178)
		Lighting.ColorShift_Bottom = Color3.fromRGB(24, 34, 58)
		Lighting.ExposureCompensation = 0.10

		atmo.Density = 0.34
		atmo.Offset = 0.08
		atmo.Color = Color3.fromRGB(46, 68, 112)
		atmo.Decay = Color3.fromRGB(18, 26, 48)
		atmo.Glare = 0.15
		atmo.Haze = 1.65

		if clouds then
			clouds.Cover = 0.46
			clouds.Density = 0.40
			clouds.Color = Color3.fromRGB(72, 88, 126)
		end

		sunRays.Intensity = 0.03
		sunRays.Spread = 0.5
		cc.Contrast = 0.15
		cc.Saturation = 0.18
		cc.TintColor = Color3.fromRGB(234, 242, 255)
	else
		-- Crisp Coastal Daylight
		Lighting.Brightness = 2.85
		Lighting.Ambient = Color3.fromRGB(68, 78, 96)
		Lighting.OutdoorAmbient = Color3.fromRGB(122, 136, 158)
		Lighting.ColorShift_Top = Color3.fromRGB(246, 250, 255)
		Lighting.ColorShift_Bottom = Color3.fromRGB(98, 118, 148)
		Lighting.ExposureCompensation = 0.08

		atmo.Density = 0.22
		atmo.Offset = 0.18
		atmo.Color = Color3.fromRGB(206, 222, 240)
		atmo.Decay = Color3.fromRGB(92, 126, 174)
		atmo.Glare = 0.25
		atmo.Haze = 1.2

		if clouds then
			clouds.Cover = 0.45
			clouds.Density = 0.38
			clouds.Color = Color3.fromRGB(252, 252, 255)
		end

		sunRays.Intensity = 0.08
		sunRays.Spread = 0.65
		cc.Contrast = 0.10
		cc.Saturation = 0.12
		cc.TintColor = Color3.fromRGB(252, 252, 255)
	end
end

function DistrictAtmosphereBuilder.Init()
	pcall(function()
		Lighting.Technology = Enum.Technology.Future
	end)
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.28
	Lighting.ClockTime = 17.65 -- Low orange-pink sunset matching target reference
	Lighting.GeographicLatitude = 18.5 -- Aligns low sun azimuth down West boulevard skyline
	Lighting.EnvironmentDiffuseScale = 0.90
	Lighting.EnvironmentSpecularScale = 1.0 -- Critical for wet asphalt & glass reflections

	for _, name in ipairs({
		"AveronAtmosphere",
		"AveronSky",
		"AveronSunRays",
		"AveronBloom",
		"AveronColorCorrection",
		"AveronDepthOfField",
	}) do
		local old = Lighting:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end

	local atmo = Instance.new("Atmosphere")
	atmo.Name = "AveronAtmosphere"
	atmo.Parent = Lighting

	local sky = Instance.new("Sky")
	sky.Name = "AveronSky"
	sky.SunAngularSize = 22 -- Prominent warm low sun disc on the horizon
	sky.MoonAngularSize = 10
	sky.StarCount = 2600
	sky.CelestialBodiesShown = true
	sky.Parent = Lighting

	local clouds: Clouds? = nil
	local terrain = Workspace.Terrain
	if terrain then
		local oldClouds = terrain:FindFirstChild("AveronClouds")
		if oldClouds then
			oldClouds:Destroy()
		end
		local c = Instance.new("Clouds")
		c.Name = "AveronClouds"
		c.Parent = terrain
		clouds = c
	end

	local sunRays = Instance.new("SunRaysEffect")
	sunRays.Name = "AveronSunRays"
	sunRays.Parent = Lighting

	-- Controlled Bloom: lets blue fountain, neon signs, bollards & headlights pop without glare
	local bloom = Instance.new("BloomEffect")
	bloom.Name = "AveronBloom"
	bloom.Intensity = 0.42
	bloom.Size = 24
	bloom.Threshold = 1.10
	bloom.Parent = Lighting

	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "AveronColorCorrection"
	cc.Brightness = 0.03
	cc.Parent = Lighting

	local dof = Instance.new("DepthOfFieldEffect")
	dof.Name = "AveronDepthOfField"
	dof.FarIntensity = 0.12
	dof.FocusDistance = 72
	dof.InFocusRadius = 115
	dof.NearIntensity = 0
	dof.Parent = Lighting

	local function onTimeChanged()
		syncAtmosphereToClockTime(atmo, clouds, sunRays, cc)
	end
	onTimeChanged()
	Lighting:GetPropertyChangedSignal("ClockTime"):Connect(onTimeChanged)
end

return DistrictAtmosphereBuilder
