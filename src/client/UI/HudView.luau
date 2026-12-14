--!strict
--[[
	HudView.luau
	Top HUD bar (Cash, Profit/s, Net Worth, Rank), live Toast notifications,
	and floating mobile-friendly Build Controls bar when BuildController is active.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Formatters = require(ReplicatedStorage.Shared.Utils.Formatters)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)

local Theme = require(script.Parent.Theme)
local ClientState = require(script.Parent.Parent.State.ClientState)
local BuildController = require(script.Parent.Parent.Controllers.BuildController)

type EconomySnapshot = DataTypes.EconomySnapshot

local HudView = {}

function HudView.Mount(screenGui: ScreenGui)
	-- Top Financial Dashboard (Fintech Glassmorphic Bar)
	local topBar = Theme.CreateCard(screenGui, "TopHudBar", UDim2.new(0, 636, 0, 58), Theme.Colors.DeepNavy)
	topBar.AnchorPoint = Vector2.new(0.5, 0)
	topBar.Position = UDim2.new(0.5, 0, 0, 10)
	topBar.BackgroundTransparency = 0.06
	Theme.AddCorner(topBar, 14)
	Theme.AddStroke(topBar, Theme.Colors.ElectricBlue, 1.2, 0.42)

	local topGrad = Instance.new("UIGradient")
	topGrad.Rotation = 90
	topGrad.Color = ColorSequence.new(Color3.fromRGB(20, 30, 52), Color3.fromRGB(11, 18, 33))
	topGrad.Parent = topBar

	local sizeConstraint = Instance.new("UISizeConstraint")
	sizeConstraint.MaxSize = Vector2.new(660, 58)
	sizeConstraint.MinSize = Vector2.new(320, 48)
	sizeConstraint.Parent = topBar

	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 10)
	list.Parent = topBar

	local function makeStatPill(order: number, name: string, labelText: string, valueColor: Color3): TextLabel
		local pill = Instance.new("Frame")
		pill.Name = name
		pill.LayoutOrder = order
		pill.Size = UDim2.new(0, 144, 0, 42)
		pill.BackgroundColor3 = Theme.Colors.NavySurface
		pill.BackgroundTransparency = 0.12
		pill.BorderSizePixel = 0
		pill.Parent = topBar
		Theme.AddCorner(pill, 9)
		Theme.AddStroke(pill, valueColor, 1, 0.72)

		-- Crisp vertical accent bar for instant fintech visual hierarchy
		local accent = Instance.new("Frame")
		accent.Name = "AccentBar"
		accent.Size = UDim2.new(0, 3, 0, 24)
		accent.Position = UDim2.fromOffset(6, 9)
		accent.BackgroundColor3 = valueColor
		accent.BorderSizePixel = 0
		accent.Parent = pill
		Theme.AddCorner(accent, 2)

		Theme.CreateLabel({
			Parent = pill,
			Name = "Caption",
			Text = labelText,
			Size = UDim2.new(1, -18, 0, 13),
			Position = UDim2.fromOffset(15, 4),
			Color = Theme.Colors.MutedSlate,
			Font = Theme.Fonts.Subheading,
			TextSize = 9,
		})

		local val = Theme.CreateLabel({
			Parent = pill,
			Name = "Value",
			Text = "$0",
			Size = UDim2.new(1, -18, 0, 21),
			Position = UDim2.fromOffset(15, 17),
			Color = valueColor,
			Font = Theme.Fonts.Heading,
			TextSize = 15,
		})
		return val
	end

	local cashVal = makeStatPill(1, "CashPill", "CASH ON HAND", Theme.Colors.EmeraldGreen)
	local profitVal = makeStatPill(2, "ProfitPill", "PROFIT / SEC", Theme.Colors.ElectricBlue)
	local netWorthVal = makeStatPill(3, "NetWorthPill", "NET WORTH", Theme.Colors.Gold)
	local rankVal = makeStatPill(4, "RankPill", "EMPIRE RANK", Theme.Colors.SubtlePurple)

	-- Sleek Compact World Market & Event Pill
	local eventBanner = Theme.CreateCard(screenGui, "WorldEventBanner", UDim2.new(0, 340, 0, 24), Theme.Colors.DeepNavy)
	eventBanner.AnchorPoint = Vector2.new(0.5, 0)
	eventBanner.Position = UDim2.new(0.5, 0, 0, 72)
	eventBanner.BackgroundTransparency = 0.14
	Theme.AddCorner(eventBanner, 12)
	Theme.AddStroke(eventBanner, Theme.Colors.Gold, 1, 0.45)

	local eventLbl = Theme.CreateLabel({
		Parent = eventBanner,
		Text = "AVERON Market Index: 1.00x",
		Size = UDim2.fromScale(1, 1),
		Color = Theme.Colors.Gold,
		Font = Theme.Fonts.Subheading,
		TextSize = 11,
		XAlign = Enum.TextXAlignment.Center,
	})

	local function updateHud(snapshot: EconomySnapshot?)
		if not snapshot then
			return
		end
		cashVal.Text = Formatters.Currency(snapshot.Cash)
		profitVal.Text = Formatters.CurrencyPerSec(snapshot.ProfitPerSec)
		netWorthVal.Text = Formatters.Currency(snapshot.NetWorth)
		rankVal.Text = snapshot.RankName
		if snapshot.ActiveEventName then
			eventLbl.Text = string.format(
				"★ %s (+%d%%)  •  Market %.2fx",
				snapshot.ActiveEventName,
				math.floor((snapshot.ActiveEventMultiplier - 1) * 100 + 0.5),
				snapshot.WorldMarketIndex or 1
			)
			eventLbl.TextColor3 = Theme.Colors.Gold
		else
			eventLbl.Text = string.format("Dynamic World Market Index: %.2fx", snapshot.WorldMarketIndex or 1)
			eventLbl.TextColor3 = Theme.Colors.ElectricBlue
		end
	end

	ClientState.Changed:Connect(updateHud)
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
