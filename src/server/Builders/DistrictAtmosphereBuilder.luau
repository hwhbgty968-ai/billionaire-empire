--!strict
--[[
	DistrictAtmosphereBuilder.luau
	Configures premium AVERON golden-hour Future lighting, Atmosphere, Sky,
	volumetric Terrain Clouds, SunRays, controlled Bloom, ColorCorrection,
	restrained DepthOfField, and automatic dusk/night illumination for all
	CollectionService-tagged streetlamps, shop signs, and tower windows.
]]

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local DistrictAtmosphereBuilder = {}

DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT = "AveronNightLight"
DistrictAtmosphereBuilder.TAG_WINDOW_GLOW = "AveronWindowGlow"
DistrictAtmosphereBuilder.TAG_SHOP_SIGN = "AveronShopSign"

local _nightActive: boolean? = nil

function DistrictAtmosphereBuilder.ApplyNightState(isNight: boolean)
	if _nightActive == isNight then
		return
	end
	_nightActive = isNight

	for _, inst in ipairs(CollectionService:GetTagged(DistrictAtmosphereBuilder.TAG_NIGHT_LIGHT)) do
		if inst:IsA("Light") then
			inst.Enabled = isNight
		elseif inst:IsA("BasePart") then
			inst.Material = if isNight then Enum.Material.Neon else Enum.Material.SmoothPlastic
		end
	end

	for _, inst in ipairs(CollectionService:GetTagged(DistrictAtmosphereBuilder.TAG_WINDOW_GLOW)) do
		if inst:IsA("BasePart") then
			inst.Transparency = if isNight then 0.25 else 0.82
		end
	end

	for _, inst in ipairs(CollectionService:GetTagged(DistrictAtmosphereBuilder.TAG_SHOP_SIGN)) do
		if inst:IsA("Light") then
			inst.Enabled = isNight
		end
	end
end

function DistrictAtmosphereBuilder.Init()
	-- Future lighting with crisp directional golden-hour sun & environment reflections
	pcall(function()
		Lighting.Technology = Enum.Technology.Future
	end)
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.35
	Lighting.ClockTime = 16.85 -- Warm late-afternoon golden hour default
	Lighting.GeographicLatitude = 22.3
	Lighting.Brightness = 2.65
	Lighting.Ambient = Color3.fromRGB(48, 58, 78)
	Lighting.OutdoorAmbient = Color3.fromRGB(108, 122, 148)
	Lighting.ColorShift_Top = Color3.fromRGB(255, 224, 182)
	Lighting.ColorShift_Bottom = Color3.fromRGB(62, 82, 118)
	Lighting.EnvironmentDiffuseScale = 0.85
	Lighting.EnvironmentSpecularScale = 1.0
	Lighting.ExposureCompensation = 0.12

	-- Clear any legacy lighting children we manage so reloads stay clean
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

	-- Atmospheric scattering & golden horizon haze
	local atmo = Instance.new("Atmosphere")
	atmo.Name = "AveronAtmosphere"
	atmo.Density = 0.26
	atmo.Offset = 0.15
	atmo.Color = Color3.fromRGB(218, 206, 194)
	atmo.Decay = Color3.fromRGB(104, 126, 168)
	atmo.Glare = 0.32
	atmo.Haze = 1.55
	atmo.Parent = Lighting

	-- Crisp modern skybox + volumetric clouds on Terrain
	local sky = Instance.new("Sky")
	sky.Name = "AveronSky"
	sky.SunAngularSize = 14
	sky.MoonAngularSize = 9
	sky.StarCount = 2400
	sky.CelestialBodiesShown = true
	sky.Parent = Lighting

	local terrain = Workspace.Terrain
	if terrain then
		local oldClouds = terrain:FindFirstChild("AveronClouds")
		if oldClouds then
			oldClouds:Destroy()
		end
		local clouds = Instance.new("Clouds")
		clouds.Name = "AveronClouds"
		clouds.Cover = 0.48
		clouds.Density = 0.42
		clouds.Color = Color3.fromRGB(252, 238, 220)
		clouds.Parent = terrain
	end

	-- Soft golden sunrays
	local sunRays = Instance.new("SunRaysEffect")
	sunRays.Name = "AveronSunRays"
	sunRays.Intensity = 0.08
	sunRays.Spread = 0.65
	sunRays.Parent = Lighting

	-- Controlled Bloom (warm highlights, zero eye-searing neon glare)
	local bloom = Instance.new("BloomEffect")
	bloom.Name = "AveronBloom"
	bloom.Intensity = 0.32
	bloom.Size = 20
	bloom.Threshold = 1.18
	bloom.Parent = Lighting

	-- Subtle cinematic ColorCorrection (warm highlights, cool shadows)
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "AveronColorCorrection"
	cc.Brightness = 0.02
	cc.Contrast = 0.12
	cc.Saturation = 0.14
	cc.TintColor = Color3.fromRGB(255, 248, 238)
	cc.Parent = Lighting

	-- Restrained DepthOfField (keeps foreground & midground razor sharp, softens distant skyline)
	local dof = Instance.new("DepthOfFieldEffect")
	dof.Name = "AveronDepthOfField"
	dof.FarIntensity = 0.14
	dof.FocusDistance = 65
	dof.InFocusRadius = 110
	dof.NearIntensity = 0
	dof.Parent = Lighting

	-- Watch ClockTime changes from EventService to toggle dusk/night streetlamps & tower windows smoothly
	local function syncTime()
		local t = Lighting.ClockTime
		local isNight = (t >= 18.2 or t < 6.0)
		DistrictAtmosphereBuilder.ApplyNightState(isNight)
	end
	syncTime()
	Lighting:GetPropertyChangedSignal("ClockTime"):Connect(syncTime)
end

return DistrictAtmosphereBuilder
