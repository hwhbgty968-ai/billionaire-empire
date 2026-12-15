--!strict
--[[
	DistrictAtmosphereBuilder.luau
	Prompt 2 of 10 — Drives Future Lighting, Sky, Atmosphere, Clouds, SunRays,
	Bloom, ColorCorrection, DepthOfField, smooth Day/GoldenHour/Dusk/Night
	blending, RecentRain puddle reflection toggle, and budgeted dusk/night lights
	from the tunable LightingPresets config.
]]

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local LightingPresets = require(ReplicatedStorage.Shared.Config.LightingPresets)

local DistrictAtmosphereBuilder = {}

DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT = "AveronNightLight"
DistrictAtmosphereBuilder.TAG_WINDOW_GLOW = "AveronWindowGlow"
DistrictAtmosphereBuilder.TAG_SHOP_SIGN = "AveronShopSign"

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

function DistrictAtmosphereBuilder.GetActiveLightCount(): number
	local count = 0
	for _, tag in ipairs({ DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT, DistrictAtmosphereBuilder.TAG_SHOP_SIGN }) do
		for _, inst in ipairs(CollectionService:GetTagged(tag)) do
			if inst:IsA("Light") and inst.Enabled then
				count += 1
			end
		end
	end
	return count
end

local _refreshFn: (() -> ())? = nil

function DistrictAtmosphereBuilder.RefreshAll()
	if _refreshFn then
		_refreshFn()
	end
	DistrictAtmosphereBuilder.SetRecentRain(Workspace:GetAttribute("AveronRecentRain") == true)
end

function DistrictAtmosphereBuilder.SetRecentRain(enabled: boolean)
	Workspace:SetAttribute("AveronRecentRain", enabled)
	local world = Workspace:FindFirstChild("BillionaireWorld")
	if not world then
		return
	end
	local roadRef = if enabled then LightingPresets.WetSurface.RoadWetReflectance else LightingPresets.WetSurface.RoadDryReflectance
	local plazaRef = if enabled then LightingPresets.WetSurface.PlazaWetReflectance else LightingPresets.WetSurface.PlazaDryReflectance

	for _, desc in ipairs(world:GetDescendants()) do
		if desc:IsA("BasePart") then
			if string.sub(desc.Name, 1, 11) == "RainPuddle_" then
				desc.Transparency = if enabled then 0.48 else 1.0
			elseif
				desc.Name == "StarterBoulevard"
				or desc.Name == "GrandAvenueExtension"
				or desc.Name == "ResidentialBoulevard"
				or string.sub(desc.Name, 1, 18) == "NorthSouthAvenue_"
			then
				desc.Reflectance = roadRef
			elseif desc.Name == "CivicPlazaBase" or desc.Name == "Sidewalk" then
				desc.Reflectance = plazaRef
			end
		end
	end
end

local function applySampledLighting(
	sample: LightingPresets.TimePresetDef,
	atmo: Atmosphere,
	clouds: Clouds?,
	sunRays: SunRaysEffect,
	bloom: BloomEffect,
	cc: ColorCorrectionEffect,
	dof: DepthOfFieldEffect
)
	Lighting.Brightness = sample.Brightness
	Lighting.Ambient = rgb(sample.Ambient)
	Lighting.OutdoorAmbient = rgb(sample.OutdoorAmbient)
	Lighting.ColorShift_Top = rgb(sample.ColorShiftTop)
	Lighting.ColorShift_Bottom = rgb(sample.ColorShiftBottom)
	Lighting.ExposureCompensation = sample.ExposureCompensation
	Lighting.ShadowSoftness = sample.ShadowSoftness

	atmo.Density = sample.Atmosphere.Density
	atmo.Offset = sample.Atmosphere.Offset
	atmo.Color = rgb(sample.Atmosphere.Color)
	atmo.Decay = rgb(sample.Atmosphere.Decay)
	atmo.Glare = sample.Atmosphere.Glare
	atmo.Haze = sample.Atmosphere.Haze

	if clouds then
		clouds.Cover = sample.Clouds.Cover
		clouds.Density = sample.Clouds.Density
		clouds.Color = rgb(sample.Clouds.Color)
	end

	sunRays.Intensity = sample.SunRays.Intensity
	sunRays.Spread = sample.SunRays.Spread

	bloom.Intensity = sample.Bloom.Intensity
	bloom.Size = sample.Bloom.Size
	bloom.Threshold = sample.Bloom.Threshold

	cc.Brightness = sample.ColorCorrection.Brightness
	cc.Contrast = sample.ColorCorrection.Contrast
	cc.Saturation = sample.ColorCorrection.Saturation
	cc.TintColor = rgb(sample.ColorCorrection.TintColor)

	dof.FarIntensity = sample.DepthOfField.FarIntensity
	dof.FocusDistance = sample.DepthOfField.FocusDistance
	dof.InFocusRadius = sample.DepthOfField.InFocusRadius

	-- Smoothly ramp tower window glow & dusk/night lights as light drops
	for _, inst in ipairs(CollectionService:GetTagged(DistrictAtmosphereBuilder.TAG_WINDOW_GLOW)) do
		if inst:IsA("BasePart") then
			inst.Transparency = sample.WindowGlowTransparency
		end
	end

	for _, inst in ipairs(CollectionService:GetTagged(DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT)) do
		if inst:IsA("Light") then
			inst.Enabled = sample.LightsEnabled
		elseif inst:IsA("BasePart") then
			inst.Material = if sample.LightsEnabled then Enum.Material.Neon else Enum.Material.SmoothPlastic
		end
	end

	for _, inst in ipairs(CollectionService:GetTagged(DistrictAtmosphereBuilder.TAG_SHOP_SIGN)) do
		if inst:IsA("Light") then
			inst.Enabled = sample.LightsEnabled
		end
	end
end

function DistrictAtmosphereBuilder.Init()
	pcall(function()
		Lighting.Technology = Enum.Technology.Future
	end)
	Lighting.GlobalShadows = true
	Lighting.ClockTime = LightingPresets.DefaultClockTime
	Lighting.GeographicLatitude = LightingPresets.GeographicLatitude
	Lighting.EnvironmentDiffuseScale = LightingPresets.EnvironmentDiffuseScale
	Lighting.EnvironmentSpecularScale = LightingPresets.EnvironmentSpecularScale

	Workspace:SetAttribute("AveronRecentRain", LightingPresets.RecentRainDefault)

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
	sky.SunAngularSize = LightingPresets.SunAngularSize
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

	local bloom = Instance.new("BloomEffect")
	bloom.Name = "AveronBloom"
	bloom.Parent = Lighting

	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "AveronColorCorrection"
	cc.Parent = Lighting

	local dof = Instance.new("DepthOfFieldEffect")
	dof.Name = "AveronDepthOfField"
	dof.NearIntensity = 0
	dof.Parent = Lighting

	local function onTimeChanged()
		local sample = LightingPresets.SampleForClockTime(Lighting.ClockTime)
		applySampledLighting(sample, atmo, clouds, sunRays, bloom, cc, dof)
	end
	_refreshFn = onTimeChanged
	onTimeChanged()
	Lighting:GetPropertyChangedSignal("ClockTime"):Connect(onTimeChanged)

	-- React dynamically if owner/dev toggles Workspace:SetAttribute("AveronRecentRain", false/true)
	Workspace:GetAttributeChangedSignal("AveronRecentRain"):Connect(function()
		local val = Workspace:GetAttribute("AveronRecentRain")
		if type(val) == "boolean" then
			DistrictAtmosphereBuilder.SetRecentRain(val)
		end
	end)
end

return DistrictAtmosphereBuilder
