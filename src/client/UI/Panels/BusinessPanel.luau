--!strict
--[[
	BusinessPanel.luau
	View available & owned businesses, found new businesses, and upgrade levels.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BusinessCatalog = require(ReplicatedStorage.Shared.Config.BusinessCatalog)
local UpgradeCatalog = require(ReplicatedStorage.Shared.Config.UpgradeCatalog)
local Formatters = require(ReplicatedStorage.Shared.Utils.Formatters)
local Remotes = require(ReplicatedStorage.Shared.Network.Remotes)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)

local Theme = require(script.Parent.Parent.Theme)
local ClientState = require(script.Parent.Parent.Parent.State.ClientState)

type EconomySnapshot = DataTypes.EconomySnapshot

local BusinessPanel = {}

function BusinessPanel.Create(parent: Instance): Frame
	local frame = Instance.new("Frame")
	frame.Name = "BusinessPanel"
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundTransparency = 1
	frame.Parent = parent

	Theme.CreateLabel({
		Parent = frame,
		Text = "Businesses — Starter Retail",
		Size = UDim2.new(1, 0, 0, 26),
		Color = Theme.Colors.CrispWhite,
		Font = Theme.Fonts.Heading,
		TextSize = 20,
	})

	Theme.CreateLabel({
		Parent = frame,
		Text = "Found businesses on your plot to earn automatic passive income and grow your valuation.",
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
	list.Padding = UDim.new(0, 12)
	list.Parent = scroll

	local busy = false

	local function rebuild(snapshot: EconomySnapshot?)
		for _, child in ipairs(scroll:GetChildren()) do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end

		local ownedMap = if snapshot then snapshot.Businesses else {}
		local upgradesMap = if snapshot then snapshot.Upgrades else {}
		local cash = if snapshot then snapshot.Cash else 0
		local mult = UpgradeCatalog.GetTotalMultiplier(upgradesMap)

		for _, businessId in ipairs(BusinessCatalog.Order) do
			local def = BusinessCatalog.Get(businessId)
			if not def then
				continue
			end

			local bSave = ownedMap[businessId]
			local card = Theme.CreateCard(scroll, businessId, UDim2.new(1, -8, 0, 124), Theme.Colors.NavyElevated)
			Theme.AddPadding(card, 12, 14, 12, 14)

			local headerText = if bSave
				then string.format("%s  •  Level %d / %d", def.Name, bSave.Level, def.MaxLevel)
				else string.format("%s  (%s)", def.Name, def.Industry)

			Theme.CreateLabel({
				Parent = card,
				Text = headerText,
				Size = UDim2.new(0.65, 0, 0, 22),
				Color = Theme.Colors.Gold,
				Font = Theme.Fonts.Heading,
				TextSize = 16,
			})

			Theme.CreateLabel({
				Parent = card,
				Text = def.Description,
				Size = UDim2.new(0.65, 0, 0, 34),
				Position = UDim2.fromOffset(0, 24),
				Color = Theme.Colors.MutedSlate,
				TextSize = 12,
				Wrapped = true,
			})

			if bSave then
				local rev = BusinessCatalog.GetRevenuePerSec(def, bSave.Level, mult)
				local exp = BusinessCatalog.GetExpensePerSec(def, bSave.Level)
				local val = BusinessCatalog.GetValuation(def, bSave.Level)
				Theme.CreateLabel({
					Parent = card,
					Text = string.format(
						"Revenue: %s   |   Expenses: %s   |   Valuation: %s",
						Formatters.CurrencyPerSec(rev),
						Formatters.CurrencyPerSec(-exp),
						Formatters.Currency(val)
					),
					Size = UDim2.new(1, 0, 0, 20),
					Position = UDim2.fromOffset(0, 74),
					Color = Theme.Colors.EmeraldGreen,
					Font = Theme.Fonts.Subheading,
					TextSize = 12,
				})

				if bSave.Level < def.MaxLevel then
					local upgCost = BusinessCatalog.GetUpgradeCost(def, bSave.Level)
					local canAfford = cash >= upgCost
					Theme.CreateButton({
						Parent = card,
						Name = "UpgradeBtn",
						Text = "Upgrade  " .. Formatters.Currency(upgCost),
						Size = UDim2.fromOffset(168, 42),
						Position = UDim2.new(1, -168, 0, 8),
						Color = if canAfford then Theme.Colors.EmeraldGreen else Theme.Colors.NavySurface,
						TextColor = if canAfford then Theme.Colors.DeepNavy else Theme.Colors.MutedSlate,
						TextSize = 13,
						OnClick = function()
							if busy then
								return
							end
							busy = true
							task.spawn(function()
								local fn = Remotes.GetFunction(Remotes.Functions.UpgradeBusiness)
								local ok, res = pcall(function()
									return fn:InvokeServer(businessId)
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
				else
					Theme.CreateLabel({
						Parent = card,
						Text = "MAX LEVEL",
						Size = UDim2.fromOffset(140, 36),
						Position = UDim2.new(1, -140, 0, 12),
						Color = Theme.Colors.Gold,
						Font = Theme.Fonts.Heading,
						TextSize = 14,
						XAlign = Enum.TextXAlignment.Right,
					})
				end
			else
				local rev = BusinessCatalog.GetRevenuePerSec(def, 1, mult)
				local exp = BusinessCatalog.GetExpensePerSec(def, 1)
				Theme.CreateLabel({
					Parent = card,
					Text = string.format(
						"Est. Profit: %s   |   Base Valuation: %s",
						Formatters.CurrencyPerSec(rev - exp),
						Formatters.Currency(def.BaseValuation)
					),
					Size = UDim2.new(1, 0, 0, 20),
					Position = UDim2.fromOffset(0, 74),
					Color = Theme.Colors.ElectricBlue,
					Font = Theme.Fonts.Subheading,
					TextSize = 12,
				})

				local canAfford = cash >= def.FoundCost
				Theme.CreateButton({
					Parent = card,
					Name = "FoundBtn",
					Text = "Found  " .. Formatters.Currency(def.FoundCost),
					Size = UDim2.fromOffset(168, 42),
					Position = UDim2.new(1, -168, 0, 8),
					Color = if canAfford then Theme.Colors.Gold else Theme.Colors.NavySurface,
					TextColor = if canAfford then Theme.Colors.DeepNavy else Theme.Colors.MutedSlate,
					TextSize = 13,
					OnClick = function()
						if busy then
							return
						end
						busy = true
						task.spawn(function()
							local fn = Remotes.GetFunction(Remotes.Functions.FoundBusiness)
							local ok, res = pcall(function()
								return fn:InvokeServer(businessId)
							end)
							if ok and res and not res.Success then
								ClientState.ToastReceived:Fire({
									Title = "Cannot Found",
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

return BusinessPanel
