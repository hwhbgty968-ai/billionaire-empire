--!strict
--[[
	ProfilePanel.luau
	Executive player profile: lifetime earnings, net worth, rank, businesses owned,
	structures built, plot number, and total playtime.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Formatters = require(ReplicatedStorage.Shared.Utils.Formatters)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)

local Theme = require(script.Parent.Parent.Theme)
local ClientState = require(script.Parent.Parent.Parent.State.ClientState)

type EconomySnapshot = DataTypes.EconomySnapshot

local ProfilePanel = {}

function ProfilePanel.Create(parent: Instance): Frame
	local frame = Instance.new("Frame")
	frame.Name = "ProfilePanel"
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundTransparency = 1
	frame.Parent = parent

	local player = Players.LocalPlayer

	Theme.CreateLabel({
		Parent = frame,
		Text = player.DisplayName .. " (@" .. player.Name .. ")",
		Size = UDim2.new(1, 0, 0, 28),
		Color = Theme.Colors.Gold,
		Font = Theme.Fonts.Heading,
		TextSize = 20,
	})

	local subtitle = Theme.CreateLabel({
		Parent = frame,
		Text = "Empire Rank: Entrepreneur",
		Size = UDim2.new(1, 0, 0, 18),
		Position = UDim2.fromOffset(0, 28),
		Color = Theme.Colors.ElectricBlue,
		Font = Theme.Fonts.Subheading,
		TextSize = 13,
	})

	local listCard = Theme.CreateCard(frame, "ProfileStats", UDim2.new(1, 0, 0, 280), Theme.Colors.NavyElevated)
	listCard.Position = UDim2.fromOffset(0, 58)
	Theme.AddPadding(listCard, 12, 16, 12, 16)

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 10)
	layout.Parent = listCard

	local function makeRow(labelText: string): TextLabel
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, 26)
		row.BackgroundTransparency = 1
		row.Parent = listCard

		Theme.CreateLabel({
			Parent = row,
			Text = labelText,
			Size = UDim2.new(0.55, 0, 1, 0),
			Color = Theme.Colors.MutedSlate,
			Font = Theme.Fonts.Subheading,
			TextSize = 14,
		})

		return Theme.CreateLabel({
			Parent = row,
			Text = "—",
			Size = UDim2.new(0.45, 0, 1, 0),
			Position = UDim2.fromScale(0.55, 0),
			Color = Theme.Colors.CrispWhite,
			Font = Theme.Fonts.Heading,
			TextSize = 14,
			XAlign = Enum.TextXAlignment.Right,
		})
	end

	local cashRow = makeRow("Available Cash")
	local lifetimeRow = makeRow("Lifetime Earnings")
	local netWorthRow = makeRow("Total Net Worth")
	local bizCountRow = makeRow("Businesses Owned")
	local empCountRow = makeRow("Employees Hired")
	local custRow = makeRow("Customers Served")
	local structCountRow = makeRow("Structures Built")
	local plotRow = makeRow("Assigned Plot")
	local playtimeRow = makeRow("Total Playtime")

	local function refresh(snapshot: EconomySnapshot?)
		if not snapshot then
			return
		end
		subtitle.Text = "Empire Rank: " .. snapshot.RankName
		cashRow.Text = Formatters.Currency(snapshot.Cash)
		lifetimeRow.Text = Formatters.Currency(snapshot.LifetimeEarnings)
		netWorthRow.Text = Formatters.Currency(snapshot.NetWorth)

		local bizCount = 0
		for _ in pairs(snapshot.Businesses) do
			bizCount += 1
		end
		bizCountRow.Text = tostring(bizCount)
		empCountRow.Text = tostring(#snapshot.Employees)
		custRow.Text = Formatters.AddCommas(snapshot.CustomersServed)
		structCountRow.Text = tostring(snapshot.StructureCount)
		plotRow.Text = if snapshot.PlotIndex then ("Starter District • Plot #" .. tostring(snapshot.PlotIndex)) else "Unassigned"
		playtimeRow.Text = Formatters.Duration(snapshot.PlaytimeSeconds)
	end

	ClientState.Changed:Connect(refresh)
	refresh(ClientState.Get())

	return frame
end

return ProfilePanel
