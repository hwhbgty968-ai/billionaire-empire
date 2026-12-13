--!strict
--[[
	CollectionsPanel.luau
	Luxury Real Estate (Mansions, Pools, Gardens, Garages, Cinemas, Offices),
	Trophies, and Executive Outfits boosting Net Worth & Prestige.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CollectionCatalog = require(ReplicatedStorage.Shared.Config.CollectionCatalog)
local Formatters = require(ReplicatedStorage.Shared.Utils.Formatters)
local Remotes = require(ReplicatedStorage.Shared.Network.Remotes)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)

local Theme = require(script.Parent.Parent.Theme)
local ClientState = require(script.Parent.Parent.Parent.State.ClientState)

type EconomySnapshot = DataTypes.EconomySnapshot

local CollectionsPanel = {}

function CollectionsPanel.Create(parent: Instance): Frame
	local frame = Instance.new("Frame")
	frame.Name = "CollectionsPanel"
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundTransparency = 1
	frame.Parent = parent

	Theme.CreateLabel({
		Parent = frame,
		Text = "Luxury Collections & Estates",
		Size = UDim2.new(1, 0, 0, 26),
		Color = Theme.Colors.CrispWhite,
		Font = Theme.Fonts.Heading,
		TextSize = 20,
	})

	local summaryLbl = Theme.CreateLabel({
		Parent = frame,
		Text = "Collect trophies, outfits, and billionaire estates to skyrocket your Net Worth.",
		Size = UDim2.new(1, 0, 0, 18),
		Position = UDim2.fromOffset(0, 26),
		Color = Theme.Colors.Gold,
		Font = Theme.Fonts.Subheading,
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
	list.Padding = UDim.new(0, 8)
	list.Parent = scroll

	local busy = false

	local function rebuild(snapshot: EconomySnapshot?)
		for _, child in ipairs(scroll:GetChildren()) do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end

		local ownedMap = if snapshot then snapshot.Collectibles else {}
		local cash = if snapshot then snapshot.Cash else 0
		local totalVal = CollectionCatalog.GetTotalValuation(ownedMap)
		local mult = CollectionCatalog.GetTotalRevenueMultiplier(ownedMap)
		summaryLbl.Text = string.format(
			"Luxury Portfolio Value: %s   •   Prestige Revenue Bonus: +%d%%",
			Formatters.Currency(totalVal),
			math.floor((mult - 1) * 100 + 0.5)
		)

		for _, itemId in ipairs(CollectionCatalog.CollectionOrder) do
			local def = CollectionCatalog.Get(itemId)
			if not def then
				continue
			end

			local owned = ownedMap[itemId] == true
			local card = Theme.CreateCard(scroll, itemId, UDim2.new(1, -8, 0, 86), Theme.Colors.NavyElevated)
			Theme.AddPadding(card, 10, 14, 10, 14)

			Theme.CreateLabel({
				Parent = card,
				Text = string.format("%s  [%s]", def.Name, def.Category),
				Size = UDim2.new(0.66, 0, 0, 20),
				Color = if owned then Theme.Colors.EmeraldGreen else Theme.Colors.CrispWhite,
				Font = Theme.Fonts.Heading,
				TextSize = 14,
			})

			Theme.CreateLabel({
				Parent = card,
				Text = def.Description,
				Size = UDim2.new(0.66, 0, 0, 26),
				Position = UDim2.fromOffset(0, 22),
				Color = Theme.Colors.MutedSlate,
				TextSize = 11,
				Wrapped = true,
			})

			Theme.CreateLabel({
				Parent = card,
				Text = string.format("+%d%% Prestige Revenue  •  Net Worth +%s", def.PrestigeBonusPercent, Formatters.Currency(def.Valuation)),
				Size = UDim2.new(0.68, 0, 0, 16),
				Position = UDim2.fromOffset(0, 50),
				Color = Theme.Colors.Gold,
				Font = Theme.Fonts.Subheading,
				TextSize = 11,
			})

			if owned then
				Theme.CreateLabel({
					Parent = card,
					Text = "COLLECTED",
					Size = UDim2.fromOffset(120, 34),
					Position = UDim2.new(1, -120, 0, 16),
					Color = Theme.Colors.EmeraldGreen,
					Font = Theme.Fonts.Heading,
					TextSize = 13,
					XAlign = Enum.TextXAlignment.Right,
				})
			else
				local canAfford = cash >= def.Cost
				Theme.CreateButton({
					Parent = card,
					Name = "BuyColBtn",
					Text = "Buy " .. Formatters.Currency(def.Cost),
					Size = UDim2.fromOffset(142, 36),
					Position = UDim2.new(1, -142, 0, 16),
					Color = if canAfford then Theme.Colors.SubtlePurple else Theme.Colors.NavySurface,
					TextColor = if canAfford then Theme.Colors.CrispWhite else Theme.Colors.MutedSlate,
					TextSize = 12,
					OnClick = function()
						if busy then
							return
						end
						busy = true
						task.spawn(function()
							local fn = Remotes.GetFunction(Remotes.Functions.BuyCollectible)
							local ok, res = pcall(function()
								return fn:InvokeServer(itemId)
							end)
							if ok and res and not res.Success then
								ClientState.ToastReceived:Fire({
									Title = "Purchase Failed",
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

return CollectionsPanel
