--!strict
--[[
	HomePanel.luau
	Empire Overview dashboard: tagline, financial breakdown, rank progress bar,
	and quick teleport back to player's plot.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Formatters = require(ReplicatedStorage.Shared.Utils.Formatters)
local Remotes = require(ReplicatedStorage.Shared.Network.Remotes)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)

local Theme = require(script.Parent.Parent.Theme)
local ClientState = require(script.Parent.Parent.Parent.State.ClientState)

type EconomySnapshot = DataTypes.EconomySnapshot

local HomePanel = {}

function HomePanel.Create(parent: Instance, onNavigate: (string) -> ()): Frame
	local frame = Instance.new("Frame")
	frame.Name = "HomePanel"
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundTransparency = 1
	frame.Parent = parent

	Theme.CreateLabel({
		Parent = frame,
		Text = GameConfig.GameName,
		Size = UDim2.new(1, 0, 0, 28),
		Color = Theme.Colors.Gold,
		Font = Theme.Fonts.Heading,
		TextSize = 22,
	})

	Theme.CreateLabel({
		Parent = frame,
		Text = GameConfig.Tagline,
		Size = UDim2.new(1, 0, 0, 18),
		Position = UDim2.fromOffset(0, 28),
		Color = Theme.Colors.MutedSlate,
		Font = Theme.Fonts.Subheading,
		TextSize = 12,
	})

	-- Financial Summary Grid
	local grid = Instance.new("Frame")
	grid.Name = "StatsGrid"
	grid.Size = UDim2.new(1, 0, 0, 150)
	grid.Position = UDim2.fromOffset(0, 58)
	grid.BackgroundTransparency = 1
	grid.Parent = frame

	local gridLayout = Instance.new("UIGridLayout")
	gridLayout.CellSize = UDim2.new(0.48, 0, 0, 68)
	gridLayout.CellPadding = UDim2.fromOffset(10, 10)
	gridLayout.Parent = grid

	local function makeMetricCard(title: string, color: Color3): TextLabel
		local card = Theme.CreateCard(grid, title, UDim2.fromOffset(100, 68), Theme.Colors.NavyElevated)
		Theme.AddPadding(card, 8, 12, 8, 12)
		Theme.CreateLabel({
			Parent = card,
			Text = title,
			Size = UDim2.new(1, 0, 0, 16),
			Color = Theme.Colors.MutedSlate,
			Font = Theme.Fonts.Subheading,
			TextSize = 11,
		})
		return Theme.CreateLabel({
			Parent = card,
			Text = "$0",
			Size = UDim2.new(1, 0, 0, 28),
			Position = UDim2.fromOffset(0, 20),
			Color = color,
			Font = Theme.Fonts.Heading,
			TextSize = 20,
		})
	end

	local revLbl = makeMetricCard("REVENUE / SEC", Theme.Colors.EmeraldGreen)
	local expLbl = makeMetricCard("EXPENSES & PAYROLL", Theme.Colors.DangerRed)
	local bizValLbl = makeMetricCard("BUSINESS VALUATION", Theme.Colors.ElectricBlue)
	local satLbl = makeMetricCard("CUSTOMER SATISFACTION", Theme.Colors.Gold)

	-- Rank Progress Card
	local rankCard = Theme.CreateCard(frame, "RankCard", UDim2.new(1, 0, 0, 82), Theme.Colors.NavyElevated)
	rankCard.Position = UDim2.fromOffset(0, 218)
	Theme.AddPadding(rankCard, 10, 14, 10, 14)

	local rankTitle = Theme.CreateLabel({
		Parent = rankCard,
		Text = "Rank: Entrepreneur",
		Size = UDim2.new(1, 0, 0, 20),
		Color = Theme.Colors.CrispWhite,
		Font = Theme.Fonts.Heading,
		TextSize = 15,
	})

	local rankSub = Theme.CreateLabel({
		Parent = rankCard,
		Text = "Next Rank: Business Owner ($5,000 Net Worth)",
		Size = UDim2.new(1, 0, 0, 16),
		Position = UDim2.fromOffset(0, 22),
		Color = Theme.Colors.MutedSlate,
		TextSize = 12,
	})

	local barBg = Instance.new("Frame")
	barBg.Size = UDim2.new(1, 0, 0, 10)
	barBg.Position = UDim2.fromOffset(0, 46)
	barBg.BackgroundColor3 = Theme.Colors.DeepNavy
	barBg.BorderSizePixel = 0
	barBg.Parent = rankCard
	Theme.AddCorner(barBg, 5)

	local barFill = Instance.new("Frame")
	barFill.Size = UDim2.fromScale(0, 1)
	barFill.BackgroundColor3 = Theme.Colors.Gold
	barFill.BorderSizePixel = 0
	barFill.Parent = barBg
	Theme.AddCorner(barFill, 5)

	-- Quick Action Buttons
	local actions = Instance.new("Frame")
	actions.Size = UDim2.new(1, 0, 0, 44)
	actions.Position = UDim2.fromOffset(0, 314)
	actions.BackgroundTransparency = 1
	actions.Parent = frame

	local aLayout = Instance.new("UIListLayout")
	aLayout.FillDirection = Enum.FillDirection.Horizontal
	aLayout.Padding = UDim.new(0, 10)
	aLayout.Parent = actions

	Theme.CreateButton({
		Parent = actions,
		Name = "TeleportPlotBtn",
		Text = "Return to My Plot",
		Size = UDim2.new(0.32, 0, 1, 0),
		Color = Theme.Colors.ElectricBlue,
		TextColor = Theme.Colors.DeepNavy,
		OnClick = function()
			Remotes.GetEvent(Remotes.Events.TeleportToPlot):FireServer()
		end,
	})

	Theme.CreateButton({
		Parent = actions,
		Name = "GoBusinessesBtn",
		Text = "Manage Businesses",
		Size = UDim2.new(0.32, 0, 1, 0),
		Color = Theme.Colors.EmeraldGreen,
		TextColor = Theme.Colors.DeepNavy,
		OnClick = function()
			onNavigate("Businesses")
		end,
	})

	Theme.CreateButton({
		Parent = actions,
		Name = "GoEmployeesBtn",
		Text = "Hire Employees",
		Size = UDim2.new(0.32, 0, 1, 0),
		Color = Theme.Colors.Gold,
		TextColor = Theme.Colors.DeepNavy,
		OnClick = function()
			onNavigate("Employees")
		end,
	})

	local function refresh(snapshot: EconomySnapshot?)
		if not snapshot then
			return
		end
		revLbl.Text = Formatters.CurrencyPerSec(snapshot.RevenuePerSec)
		expLbl.Text = Formatters.CurrencyPerSec(-snapshot.ExpensePerSec)
		bizValLbl.Text = Formatters.Currency(snapshot.BusinessValuation)
		satLbl.Text = string.format("%d%%  (%d Served)", snapshot.CustomerSatisfaction, snapshot.CustomersServed)

		rankTitle.Text = "Current Rank: " .. snapshot.RankName
		if snapshot.NextRankName and snapshot.NextRankMinNetWorth and snapshot.NextRankMinNetWorth > 0 then
			rankSub.Text = string.format(
				"Next: %s (%s / %s Net Worth)",
				snapshot.NextRankName,
				Formatters.Currency(snapshot.NetWorth),
				Formatters.Currency(snapshot.NextRankMinNetWorth)
			)
			local pct = math.clamp(snapshot.NetWorth / snapshot.NextRankMinNetWorth, 0, 1)
			barFill.Size = UDim2.fromScale(pct, 1)
		else
			rankSub.Text = "Maximum Empire Rank Achieved!"
			barFill.Size = UDim2.fromScale(1, 1)
		end
	end

	ClientState.Changed:Connect(refresh)
	refresh(ClientState.Get())

	return frame
end

return HomePanel
