--!strict
--[[
	HudView.luau
	Top HUD bar (Cash, Profit/s, Net Worth, Rank), live Toast notifications,
	and floating mobile-friendly Build Controls bar when BuildController is active.
]]

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Formatters = require(ReplicatedStorage.Shared.Utils.Formatters)
local LightingPresets = require(ReplicatedStorage.Shared.Config.LightingPresets)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)

local Theme = require(script.Parent.Theme)
local ClientState = require(script.Parent.Parent.State.ClientState)
local BuildController = require(script.Parent.Parent.Controllers.BuildController)

type EconomySnapshot = DataTypes.EconomySnapshot

local HudView = {}

function HudView.Mount(screenGui: ScreenGui)
	-- Floating translucent dark-glass Top HUD Bar (compact top-zone footprint; never covers world signage)
	local topBar = Theme.CreateCard(screenGui, "TopHudBar", UDim2.new(0.60, 0, 0, 50), Theme.Colors.DeepNavy)
	topBar.AnchorPoint = Vector2.new(0.5, 0)
	topBar.Position = UDim2.new(0.5, 0, 0, 6)
	topBar.BackgroundTransparency = 0.30
	Theme.AddCorner(topBar, 14)
	Theme.AddStroke(topBar, Theme.Colors.ElectricBlue, 1.0, 0.68)

	local sizeConstraint = Instance.new("UISizeConstraint")
	sizeConstraint.MaxSize = Vector2.new(590, 50)
	sizeConstraint.MinSize = Vector2.new(296, 44)
	sizeConstraint.Parent = topBar

	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 7)
	list.Parent = topBar

	local function makeStatPill(order: number, name: string, labelText: string, accentColor: Color3): TextLabel
		local pill = Instance.new("Frame")
		pill.Name = name
		pill.LayoutOrder = order
		pill.Size = UDim2.new(0.236, 0, 0, 38)
		pill.BackgroundColor3 = Theme.Colors.NavySurface
		pill.BackgroundTransparency = 0.40
		pill.BorderSizePixel = 0
		pill.Parent = topBar
		Theme.AddCorner(pill, 10)
		Theme.AddStroke(pill, accentColor, 1.0, 0.76)

		-- Left coloured vertical accent bar (target HUD signature detail)
		local accentBar = Instance.new("Frame")
		accentBar.Name = "AccentBar"
		accentBar.Size = UDim2.new(0, 3, 0, 24)
		accentBar.Position = UDim2.new(0, 7, 0.5, -12)
		accentBar.BackgroundColor3 = accentColor
		accentBar.BorderSizePixel = 0
		accentBar.Parent = pill
		Theme.AddCorner(accentBar, 2)

		Theme.CreateLabel({
			Parent = pill,
			Name = "Caption",
			Text = labelText,
			Size = UDim2.new(1, -18, 0, 11),
			Position = UDim2.fromOffset(16, 4),
			Color = Theme.Colors.MutedSlate,
			Font = Theme.Fonts.Subheading,
			TextSize = 8,
		})

		local val = Theme.CreateLabel({
			Parent = pill,
			Name = "Value",
			Text = "$0",
			Size = UDim2.new(1, -18, 0, 18),
			Position = UDim2.fromOffset(16, 15),
			Color = accentColor,
			Font = Theme.Fonts.Heading,
			TextSize = 13,
		})
		return val
	end

	local cashVal = makeStatPill(1, "CashPill", "CASH ON HAND", Theme.Colors.EmeraldGreen)
	local profitVal = makeStatPill(2, "ProfitPill", "PROFIT / SEC", Theme.Colors.ElectricBlue)
	local netWorthVal = makeStatPill(3, "NetWorthPill", "NET WORTH", Theme.Colors.Gold)
	local rankVal = makeStatPill(4, "RankPill", "EMPIRE RANK", Theme.Colors.SubtlePurple)

	-- Compact centred "Dynamic World Market Index" pill tucked cleanly at Y = 60px (zero world sign overlap)
	local eventBanner = Theme.CreateCard(screenGui, "WorldEventBanner", UDim2.new(0.36, 0, 0, 20), Theme.Colors.DeepNavy)
	eventBanner.AnchorPoint = Vector2.new(0.5, 0)
	eventBanner.Position = UDim2.new(0.5, 0, 0, 60)
	eventBanner.BackgroundTransparency = 0.32
	Theme.AddCorner(eventBanner, 10)
	Theme.AddStroke(eventBanner, Theme.Colors.ElectricBlue, 1.0, 0.65)

	local bannerConstraint = Instance.new("UISizeConstraint")
	bannerConstraint.MaxSize = Vector2.new(310, 20)
	bannerConstraint.MinSize = Vector2.new(190, 18)
	bannerConstraint.Parent = eventBanner

	local eventLbl = Theme.CreateLabel({
		Parent = eventBanner,
		Text = "Dynamic World Market Index: 1.00x",
		Size = UDim2.fromScale(1, 1),
		Color = Theme.Colors.ElectricBlue,
		Font = Theme.Fonts.Subheading,
		TextSize = 9,
		XAlign = Enum.TextXAlignment.Center,
	})

	-- Client Graphics Quality Preset Toggle (tucked cleanly at bottom-right above NavDock so it NEVER overlaps world signs)
	local qualityLevels = { "High", "Med", "Low" }
	local qIdx = 1
	local qualityBtn: TextButton
	local function applyQuality(mode: string)
		local q = (LightingPresets.Quality :: any)[mode] or LightingPresets.Quality.High
		pcall(function()
			Lighting.Technology = if q.UseFutureLighting then Enum.Technology.Future else Enum.Technology.Voxel
		end)
		Lighting.GlobalShadows = q.GlobalShadows

		local bloom = Lighting:FindFirstChild("AveronBloom")
		local sunRays = Lighting:FindFirstChild("AveronSunRays")
		local dof = Lighting:FindFirstChild("AveronDepthOfField")
		if bloom and bloom:IsA("BloomEffect") then bloom.Enabled = q.BloomEnabled end
		if sunRays and sunRays:IsA("SunRaysEffect") then sunRays.Enabled = q.SunRaysEnabled end
		if dof and dof:IsA("DepthOfFieldEffect") then dof.Enabled = q.DepthOfFieldEnabled end

		-- On Low preset, disable real dynamic Lights (emissive Neon bulbs/signs remain visible for smooth mobile FPS)
		for _, tag in ipairs({ "AveronNightLight", "AveronShopSign" }) do
			for _, inst in ipairs(CollectionService:GetTagged(tag)) do
				if inst:IsA("Light") then
					inst.Enabled = q.RealLightsEnabled and (Lighting.ClockTime >= 17.25 or Lighting.ClockTime < 6.2)
				end
			end
		end

		-- Scale Central Plaza Fountain particle jets cleanly for High / Med / Low quality
		local PlazaLandscapeConfig = require(ReplicatedStorage.Shared.Config.PlazaLandscapeConfig)
		local fq = PlazaLandscapeConfig.FountainQuality[mode] or PlazaLandscapeConfig.FountainQuality.High
		for _, emitter in ipairs(CollectionService:GetTagged("AveronFountainEmitter")) do
			if emitter:IsA("ParticleEmitter") then
				local tier = emitter:GetAttribute("Tier")
				if tier == "Core" then
					emitter.Enabled = true
					emitter.Rate = fq.CoreRate
				elseif tier == "Ring4" then
					emitter.Enabled = fq.Ring4Enabled
					emitter.Rate = fq.Ring4Rate
				elseif tier == "Ring8" then
					emitter.Enabled = fq.Ring8Enabled
					emitter.Rate = fq.Ring8Rate
				elseif tier == "Mist" then
					emitter.Enabled = fq.MistEnabled
					emitter.Rate = fq.MistRate
				end
			end
		end

		-- Scale ambient crowd density (walkers, drones, skyline birds) for High / Med / Low presets
		for _, crowdModel in ipairs(CollectionService:GetTagged("AveronAmbientCrowd")) do
			local tier = crowdModel:GetAttribute("CrowdTier") or "Core"
			local visible = (tier == "Core")
				or (tier == "Med" and (mode == "High" or mode == "Med"))
				or (tier == "High" and mode == "High")
			for _, desc in ipairs(crowdModel:GetDescendants()) do
				if desc:IsA("BasePart") then
					desc.LocalTransparencyModifier = if visible then 0 else 1
				end
			end
		end
	end

	qualityBtn = Theme.CreateButton({
		Parent = screenGui,
		Name = "GraphicsQualityBtn",
		Text = "GFX: High",
		Size = UDim2.fromOffset(72, 24),
		Position = UDim2.new(1, -12, 1, -58),
		Color = Theme.Colors.DeepNavy,
		TextColor = Theme.Colors.MutedSlate,
		TextSize = 10,
		OnClick = function()
			qIdx = (qIdx % #qualityLevels) + 1
			local mode = qualityLevels[qIdx]
			qualityBtn.Text = "GFX: " .. mode
			applyQuality(mode)
		end,
	})
	qualityBtn.AnchorPoint = Vector2.new(1, 1)
	qualityBtn.BackgroundTransparency = 0.28
	Theme.AddStroke(qualityBtn, Theme.Colors.MutedSlate, 1, 0.6)

	local function formatCityClock(): string
		local ct = Lighting.ClockTime % 24
		local hrs = math.floor(ct)
		local mins = math.floor((ct - hrs) * 60)
		return string.format("%02d:%02d", hrs, mins)
	end

	local function updateHud(snapshot: EconomySnapshot?)
		if not snapshot then
			return
		end
		cashVal.Text = Formatters.Currency(snapshot.Cash)
		profitVal.Text = Formatters.CurrencyPerSec(snapshot.ProfitPerSec)
		if snapshot.ProfitPerSec > 0 then
			profitVal.TextColor3 = Theme.Colors.EmeraldGreen
		elseif snapshot.ProfitPerSec < 0 then
			profitVal.TextColor3 = Theme.Colors.DangerRed
		else
			profitVal.TextColor3 = Theme.Colors.ElectricBlue
		end
		netWorthVal.Text = Formatters.Currency(snapshot.NetWorth)
		rankVal.Text = snapshot.RankName
		local clockStr = formatCityClock()
		if snapshot.ActiveEventName then
			eventLbl.Text = string.format(
				"%s  •  ★ %s (+%d%%)  •  Market %.2fx",
				clockStr,
				snapshot.ActiveEventName,
				math.floor((snapshot.ActiveEventMultiplier - 1) * 100 + 0.5),
				snapshot.WorldMarketIndex or 1
			)
			eventLbl.TextColor3 = Theme.Colors.Gold
		else
			eventLbl.Text = string.format("%s  •  Dynamic World Market Index: %.2fx", clockStr, snapshot.WorldMarketIndex or 1)
			eventLbl.TextColor3 = Theme.Colors.ElectricBlue
		end
	end

	ClientState.Changed:Connect(updateHud)
	Lighting:GetPropertyChangedSignal("ClockTime"):Connect(function()
		updateHud(ClientState.Get())
	end)
	updateHud(ClientState.Get())

	-- Active Build Toolbar (visible whenever BuildController.Mode ~= "None")
	local buildBar = Theme.CreateCard(screenGui, "ActiveBuildBar", UDim2.new(0, 560, 0, 52), Theme.Colors.DeepNavy)
	buildBar.AnchorPoint = Vector2.new(0.5, 1)
	buildBar.Position = UDim2.new(0.5, 0, 1, -82)
	buildBar.Visible = false
	Theme.AddStroke(buildBar, Theme.Colors.Gold, 1.5, 0.2)

	local bLayout = Instance.new("UIListLayout")
	bLayout.FillDirection = Enum.FillDirection.Horizontal
	bLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	bLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	bLayout.Padding = UDim.new(0, 8)
	bLayout.Parent = buildBar

	local snapBtn = Theme.CreateButton({
		Parent = buildBar,
		Name = "SnapBtn",
		Text = "Grid: 4",
		Size = UDim2.fromOffset(78, 34),
		Color = Theme.Colors.NavyElevated,
		TextColor = Theme.Colors.CrispWhite,
		TextSize = 12,
		OnClick = function()
			BuildController.ToggleSnap()
		end,
	})

	Theme.CreateButton({
		Parent = buildBar,
		Name = "RotateBtn",
		Text = "Rotate (R)",
		Size = UDim2.fromOffset(82, 34),
		Color = Theme.Colors.ElectricBlue,
		TextColor = Theme.Colors.DeepNavy,
		TextSize = 12,
		OnClick = function()
			BuildController.Rotate()
		end,
	})

	Theme.CreateButton({
		Parent = buildBar,
		Name = "MoveBtn",
		Text = "Move",
		Size = UDim2.fromOffset(64, 34),
		Color = Theme.Colors.SubtlePurple,
		TextColor = Theme.Colors.CrispWhite,
		TextSize = 12,
		OnClick = function()
			BuildController.SetMoveMode()
		end,
	})

	Theme.CreateButton({
		Parent = buildBar,
		Name = "DeleteBtn",
		Text = "Delete",
		Size = UDim2.fromOffset(68, 34),
		Color = Theme.Colors.DangerRed,
		TextColor = Theme.Colors.CrispWhite,
		TextSize = 12,
		OnClick = function()
			BuildController.SetDeleteMode()
		end,
	})

	Theme.CreateButton({
		Parent = buildBar,
		Name = "UndoBtn",
		Text = "Undo",
		Size = UDim2.fromOffset(58, 34),
		Color = Theme.Colors.NavyElevated,
		TextColor = Theme.Colors.CrispWhite,
		TextSize = 12,
		OnClick = function()
			BuildController.Undo()
		end,
	})

	Theme.CreateButton({
		Parent = buildBar,
		Name = "RedoBtn",
		Text = "Redo",
		Size = UDim2.fromOffset(58, 34),
		Color = Theme.Colors.NavyElevated,
		TextColor = Theme.Colors.CrispWhite,
		TextSize = 12,
		OnClick = function()
			BuildController.Redo()
		end,
	})

	Theme.CreateButton({
		Parent = buildBar,
		Name = "ExitBuildBtn",
		Text = "Done",
		Size = UDim2.fromOffset(68, 34),
		Color = Theme.Colors.EmeraldGreen,
		TextColor = Theme.Colors.DeepNavy,
		TextSize = 12,
		OnClick = function()
			BuildController.ExitBuildMode()
		end,
	})

	BuildController.StateChanged:Connect(function()
		buildBar.Visible = BuildController.Mode ~= "None"
		snapBtn.Text = if BuildController.UseGridSnap then "Grid: 4" else "Fine: 1"
	end)

	-- Toast Notification Stack (top-right)
	local toastContainer = Instance.new("Frame")
	toastContainer.Name = "ToastContainer"
	toastContainer.AnchorPoint = Vector2.new(1, 0)
	toastContainer.Position = UDim2.new(1, -16, 0, 76)
	toastContainer.Size = UDim2.new(0, 300, 0, 260)
	toastContainer.BackgroundTransparency = 1
	toastContainer.Parent = screenGui

	local toastList = Instance.new("UIListLayout")
	toastList.Padding = UDim.new(0, 8)
	toastList.HorizontalAlignment = Enum.HorizontalAlignment.Right
	toastList.Parent = toastContainer

	ClientState.ToastReceived:Connect(function(payload: { Title: string, Message: string, Kind: string })
		local accent = Theme.Colors.ElectricBlue
		if payload.Kind == "success" then
			accent = Theme.Colors.EmeraldGreen
		elseif payload.Kind == "warning" then
			accent = Theme.Colors.Gold
		elseif payload.Kind == "error" then
			accent = Theme.Colors.DangerRed
		end

		local toast = Theme.CreateCard(toastContainer, "Toast", UDim2.new(1, 0, 0, 62), Theme.Colors.DeepNavy)
		toast.BackgroundTransparency = 0.08
		Theme.AddStroke(toast, accent, 1.5, 0.1)
		Theme.AddPadding(toast, 8, 12, 8, 12)

		Theme.CreateLabel({
			Parent = toast,
			Text = payload.Title,
			Size = UDim2.new(1, 0, 0, 18),
			Color = accent,
			Font = Theme.Fonts.Heading,
			TextSize = 13,
		})

		Theme.CreateLabel({
			Parent = toast,
			Text = payload.Message,
			Size = UDim2.new(1, 0, 0, 28),
			Position = UDim2.fromOffset(0, 18),
			Color = Theme.Colors.CrispWhite,
			Font = Theme.Fonts.Body,
			TextSize = 12,
			Wrapped = true,
		})

		task.delay(4.2, function()
			if toast.Parent then
				local tween = TweenService:Create(toast, TweenInfo.new(0.25), { BackgroundTransparency = 1 })
				tween:Play()
				tween.Completed:Wait()
				toast:Destroy()
			end
		end)
	end)
end

return HudView
