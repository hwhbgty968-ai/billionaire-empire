--!strict
--[[
	ShopPanel.luau
	Optional, fair Robux Shop for VIP Cosmetics, Builder Packs, Currency Bundles,
	and Convenience Boosts. Displays transparent pricing and placeholder status.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MonetisationCatalog = require(ReplicatedStorage.Shared.Config.MonetisationCatalog)
local Formatters = require(ReplicatedStorage.Shared.Utils.Formatters)
local Remotes = require(ReplicatedStorage.Shared.Network.Remotes)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)

local Theme = require(script.Parent.Parent.Theme)
local ClientState = require(script.Parent.Parent.Parent.State.ClientState)

type EconomySnapshot = DataTypes.EconomySnapshot

local ShopPanel = {}

function ShopPanel.Create(parent: Instance): Frame
	local frame = Instance.new("Frame")
	frame.Name = "ShopPanel"
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundTransparency = 1
	frame.Parent = parent

	Theme.CreateLabel({
		Parent = frame,
		Text = "Empire Shop (Optional & Fair)",
		Size = UDim2.new(1, 0, 0, 26),
		Color = Theme.Colors.Gold,
		Font = Theme.Fonts.Heading,
		TextSize = 20,
	})

	local boostLbl = Theme.CreateLabel({
		Parent = frame,
		Text = "100% optional cosmetics & convenience perks — everything in the game is earnable by playing.",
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

		local ownedPasses = if snapshot then snapshot.OwnedPasses else {}
		local boostRem = if snapshot then (snapshot.BoostRemainingSeconds or 0) else 0
		if boostRem > 0 then
			boostLbl.Text = "Active 2x Revenue Boost: " .. Formatters.Duration(boostRem) .. " remaining!"
			boostLbl.TextColor3 = Theme.Colors.EmeraldGreen
		else
			boostLbl.Text = "100% optional cosmetics & convenience perks — zero gambling, zero pay-to-win walls."
			boostLbl.TextColor3 = Theme.Colors.MutedSlate
		end

		for _, itemId in ipairs(MonetisationCatalog.Order) do
			local def = MonetisationCatalog.Get(itemId)
			if not def then
				continue
			end

			local owned = (def.Kind == "GamePass" and ownedPasses[itemId] == true)
			local card = Theme.CreateCard(scroll, itemId, UDim2.new(1, -8, 0, 90), Theme.Colors.NavyElevated)
			Theme.AddPadding(card, 10, 14, 10, 14)

			Theme.CreateLabel({
				Parent = card,
				Text = string.format("%s  [%s]", def.Name, def.Category),
				Size = UDim2.new(0.66, 0, 0, 20),
				Color = Theme.Colors.CrispWhite,
				Font = Theme.Fonts.Heading,
				TextSize = 15,
			})

			Theme.CreateLabel({
				Parent = card,
				Text = def.Description,
				Size = UDim2.new(0.66, 0, 0, 32),
				Position = UDim2.fromOffset(0, 22),
				Color = Theme.Colors.MutedSlate,
				TextSize = 11,
				Wrapped = true,
			})

			local statusTag = if def.AssetId <= 0 then "Configurable Placeholder ID" else "Live Roblox Marketplace"
			Theme.CreateLabel({
				Parent = card,
				Text = statusTag,
				Size = UDim2.new(0.66, 0, 0, 14),
				Position = UDim2.fromOffset(0, 56),
				Color = Theme.Colors.ElectricBlue,
				TextSize = 10,
			})

			if owned then
				Theme.CreateLabel({
					Parent = card,
					Text = "OWNED ✓",
					Size = UDim2.fromOffset(120, 36),
					Position = UDim2.new(1, -120, 0, 16),
					Color = Theme.Colors.EmeraldGreen,
					Font = Theme.Fonts.Heading,
					TextSize = 14,
					XAlign = Enum.TextXAlignment.Right,
				})
			else
				Theme.CreateButton({
					Parent = card,
					Name = "BuyShopBtn",
					Text = "R$ " .. tostring(def.DisplayRobux),
					Size = UDim2.fromOffset(128, 38),
					Position = UDim2.new(1, -128, 0, 16),
					Color = Theme.Colors.Gold,
					TextColor = Theme.Colors.DeepNavy,
					TextSize = 14,
					OnClick = function()
						if busy then
							return
						end
						busy = true
						task.spawn(function()
							local fn = Remotes.GetFunction(Remotes.Functions.RequestPurchase)
							local ok, res = pcall(function()
								return fn:InvokeServer(itemId)
							end)
							if ok and res and not res.Success then
								ClientState.ToastReceived:Fire({
									Title = "Shop",
									Message = res.Message,
									Kind = "info",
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

return ShopPanel
