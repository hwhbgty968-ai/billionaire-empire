--!strict
--[[
	UpgradePanel.luau
	Empire-wide operational, marketing, and infrastructure upgrades.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UpgradeCatalog = require(ReplicatedStorage.Shared.Config.UpgradeCatalog)
local Formatters = require(ReplicatedStorage.Shared.Utils.Formatters)
local Remotes = require(ReplicatedStorage.Shared.Network.Remotes)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)

local Theme = require(script.Parent.Parent.Theme)
local ClientState = require(script.Parent.Parent.Parent.State.ClientState)

type EconomySnapshot = DataTypes.EconomySnapshot

local UpgradePanel = {}

function UpgradePanel.Create(parent: Instance): Frame
	local frame = Instance.new("Frame")
	frame.Name = "UpgradePanel"
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundTransparency = 1
	frame.Parent = parent

	Theme.CreateLabel({
		Parent = frame,
		Text = "Empire Upgrades",
		Size = UDim2.new(1, 0, 0, 26),
		Color = Theme.Colors.CrispWhite,
		Font = Theme.Fonts.Heading,
		TextSize = 20,
	})

	Theme.CreateLabel({
		Parent = frame,
		Text = "Invest in company-wide multipliers that boost revenue across every business you own.",
		Size = UDim2.new(1, 0, 0, 18),
		Position = UDim2.fromOffset(0, 26),
		Color = Theme.Colors.MutedSlate,
		TextSize = 12,
	})

	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, 0, 1, -56)
	scroll.Position = UDim2.fromOffset(0, 52)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.Parent = frame

	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 10)
	list.Parent = scroll

	local busy = false

	local function rebuild(snapshot: EconomySnapshot?)
		for _, child in ipairs(scroll:GetChildren()) do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end

		local ownedMap = if snapshot then snapshot.Upgrades else {}
		local cash = if snapshot then snapshot.Cash else 0

		for _, upgradeId in ipairs(UpgradeCatalog.Order) do
			local def = UpgradeCatalog.Get(upgradeId)
			if not def then
				continue
			end

			local owned = ownedMap[upgradeId] == true
			local card = Theme.CreateCard(scroll, upgradeId, UDim2.new(1, -8, 0, 96), Theme.Colors.NavyElevated)
			Theme.AddPadding(card, 12, 14, 12, 14)

			Theme.CreateLabel({
				Parent = card,
				Text = string.format("%s  [%s]", def.Name, def.Category),
				Size = UDim2.new(0.68, 0, 0, 22),
				Color = if owned then Theme.Colors.EmeraldGreen else Theme.Colors.ElectricBlue,
				Font = Theme.Fonts.Heading,
				TextSize = 15,
			})

			Theme.CreateLabel({
				Parent = card,
				Text = def.Description,
				Size = UDim2.new(0.68, 0, 0, 34),
				Position = UDim2.fromOffset(0, 24),
				Color = Theme.Colors.MutedSlate,
				TextSize = 12,
				Wrapped = true,
			})

			Theme.CreateLabel({
				Parent = card,
				Text = string.format("+%d%% Revenue   |   +%s Net Worth", def.RevenueBonusPercent, Formatters.Currency(def.ValuationBonus)),
				Size = UDim2.new(0.68, 0, 0, 16),
				Position = UDim2.fromOffset(0, 58),
				Color = Theme.Colors.Gold,
				Font = Theme.Fonts.Subheading,
				TextSize = 11,
			})

			if owned then
				Theme.CreateLabel({
					Parent = card,
					Text = "OWNED",
					Size = UDim2.fromOffset(120, 36),
					Position = UDim2.new(1, -120, 0, 18),
					Color = Theme.Colors.EmeraldGreen,
					Font = Theme.Fonts.Heading,
					TextSize = 14,
					XAlign = Enum.TextXAlignment.Right,
				})
			else
				local canAfford = cash >= def.Cost
				Theme.CreateButton({
					Parent = card,
					Name = "BuyUpgradeBtn",
					Text = "Buy  " .. Formatters.Currency(def.Cost),
					Size = UDim2.fromOffset(148, 40),
					Position = UDim2.new(1, -148, 0, 16),
					Color = if canAfford then Theme.Colors.EmeraldGreen else Theme.Colors.NavySurface,
					TextColor = if canAfford then Theme.Colors.DeepNavy else Theme.Colors.MutedSlate,
					TextSize = 13,
					OnClick = function()
						if busy then
							return
						end
						busy = true
						task.spawn(function()
							local fn = Remotes.GetFunction(Remotes.Functions.BuyEmpireUpgrade)
							local ok, res = pcall(function()
								return fn:InvokeServer(upgradeId)
							end)
							if ok and res and not res.Success then
								ClientState.ToastReceived:Fire({
									Title = "Upgrade Failed",
									Message = res.Message,
									Kind = "error",
								})
							end
							busy = false
						end)
					end,
				})
			end
		end
	end

	ClientState.Changed:Connect(rebuild)
	rebuild(ClientState.Get())

	return frame
end

return UpgradePanel
