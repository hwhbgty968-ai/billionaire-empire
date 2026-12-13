--!strict
--[[
	ShopDeliveryApp.luau
	Modular AVERON Smartphone app for Shopping, Food Delivery, Personal Inventory,
	Home Storage, and Home Furniture placement.
]]

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Formatters = require(ReplicatedStorage.Shared.Utils.Formatters)
local Remotes = require(ReplicatedStorage.Shared.Network.Remotes)

local Theme = require(script.Parent.Parent.Theme)
local AudioController = require(script.Parent.Parent.Parent.Controllers.AudioController)

local ShopDeliveryApp = {}

local function clearList(container: ScrollingFrame)
	for _, child in ipairs(container:GetChildren()) do
		if not child:IsA("UIListLayout") and not child:IsA("UIPadding") then
			child:Destroy()
		end
	end
end

function ShopDeliveryApp.Render(scroll: ScrollingFrame, mode: string, onRefresh: () -> ())
	clearList(scroll)

	local ok, overview = pcall(function()
		return Remotes.GetFunction(Remotes.Functions.GetInventoryOverview):InvokeServer()
	end)
	if not ok or type(overview) ~= "table" then
		Theme.CreateLabel({
			Parent = scroll,
			Text = "Unable to load Shop & Inventory.",
			Size = UDim2.new(1, 0, 0, 32),
			Color = Theme.Colors.DangerRed,
			Font = Theme.Fonts.Body,
			TextSize = 12,
		})
		return
	end

	local orderIdx = 1
	local hdr = Theme.CreateCard(scroll, "ShopHdr", UDim2.new(1, 0, 0, 46), Theme.Colors.NavySurface)
	hdr.LayoutOrder = orderIdx
	orderIdx += 1
	Theme.AddPadding(hdr, 6, 6, 10, 10)

	local titleTxt = if mode == "Delivery" then "AVERON Food Delivery" elseif mode == "Inventory" then "Inventory & Home Storage" else "AVERON City Shopping"
	Theme.CreateLabel({
		Parent = hdr,
		Text = titleTxt,
		Size = UDim2.new(0.65, 0, 0, 18),
		Color = Theme.Colors.Gold,
		Font = Theme.Fonts.Heading,
		TextSize = 12,
	})
	Theme.CreateLabel({
		Parent = hdr,
		Text = string.format("Energy: %d%%", overview.Energy or 100),
		Size = UDim2.new(0.35, 0, 0, 18),
		Position = UDim2.fromScale(0.65, 0),
		Color = Theme.Colors.EmeraldGreen,
		Font = Theme.Fonts.Subheading,
		TextSize = 11,
		XAlign = Enum.TextXAlignment.Right,
	})
	Theme.CreateLabel({
		Parent = hdr,
		Text = string.format("Home Furniture Placed: %d", #(overview.HomeFurniture or {})),
		Size = UDim2.new(1, 0, 0, 14),
		Position = UDim2.fromOffset(0, 20),
		Color = Theme.Colors.MutedSlate,
		Font = Theme.Fonts.Body,
		TextSize = 10,
	})

	for _, item in ipairs(overview.Catalog or {}) do
		local show = false
		if mode == "Delivery" then
			show = (item.FoodDelivery == true)
		elseif mode == "Inventory" then
			show = (item.OwnedQty > 0 or item.StoredQty > 0)
		else
			show = (item.Price > 0)
		end

		if show then
			local rowH = if mode == "Inventory" then 84 else 72
			local card = Theme.CreateCard(scroll, "Item_" .. item.Id, UDim2.new(1, 0, 0, rowH), Theme.Colors.NavySurface)
			card.LayoutOrder = orderIdx
			orderIdx += 1
			Theme.AddPadding(card, 6, 6, 8, 8)

			Theme.CreateLabel({
				Parent = card,
				Text = string.format("%s [%s]", item.Name, item.Category),
				Size = UDim2.new(0.74, 0, 0, 16),
				Color = Theme.Colors.CrispWhite,
				Font = Theme.Fonts.Heading,
				TextSize = 11,
			})
			Theme.CreateLabel({
				Parent = card,
				Text = if mode == "Inventory" then string.format("Bag:%d | Home:%d", item.OwnedQty, item.StoredQty) else Formatters.Currency(item.Price),
				Size = UDim2.new(0.26, 0, 0, 16),
				Position = UDim2.fromScale(0.74, 0),
				Color = Theme.Colors.Gold,
				Font = Theme.Fonts.Heading,
				TextSize = 10,
				XAlign = Enum.TextXAlignment.Right,
			})
			Theme.CreateLabel({
				Parent = card,
				Text = item.Description,
				Size = UDim2.new(1, 0, 0, 22),
				Position = UDim2.fromOffset(0, 17),
				Color = Theme.Colors.MutedSlate,
				Font = Theme.Fonts.Body,
				TextSize = 10,
				Wrapped = true,
			})

			if mode == "Inventory" then
				local useLbl = if item.Consumable then "Use" elseif item.Equippable then (if item.Equipped then "Equipped" else "Equip") elseif item.Category == "Furniture" then "Place Home" else "Keep"
				local uBtn = Theme.CreateButton({
					Parent = card,
					Name = "UseBtn",
					Text = useLbl,
					Size = UDim2.new(0.32, -2, 0, 24),
					Position = UDim2.new(0, 0, 0, 46),
					Color = Theme.Colors.EmeraldGreen,
					TextColor = Theme.Colors.DeepNavy,
					TextSize = 10,
				})
				uBtn.MouseButton1Click:Connect(function()
					AudioController.Play("click")
					if item.Category == "Furniture" then
						Remotes.GetFunction(Remotes.Functions.PlaceHomeFurniture):InvokeServer(item.Id, "living_room")
					else
						Remotes.GetFunction(Remotes.Functions.UseInventoryItem):InvokeServer(item.Id)
					end
					onRefresh()
				end)

				local stBtn = Theme.CreateButton({
					Parent = card,
					Name = "StoreBtn",
					Text = "Store",
					Size = UDim2.new(0.32, -2, 0, 24),
					Position = UDim2.new(0.34, 0, 0, 46),
					Color = Theme.Colors.NavyElevated,
					TextColor = Theme.Colors.CrispWhite,
					TextSize = 10,
				})
				stBtn.MouseButton1Click:Connect(function()
					AudioController.Play("click")
					Remotes.GetFunction(Remotes.Functions.StoreItemAtHome):InvokeServer(item.Id, 1)
					onRefresh()
				end)

				local tkBtn = Theme.CreateButton({
					Parent = card,
					Name = "TakeBtn",
					Text = "Take",
					Size = UDim2.new(0.32, -2, 0, 24),
					Position = UDim2.new(0.68, 0, 0, 46),
					Color = Theme.Colors.ElectricBlue,
					TextColor = Theme.Colors.DeepNavy,
					TextSize = 10,
				})
				tkBtn.MouseButton1Click:Connect(function()
					AudioController.Play("click")
					Remotes.GetFunction(Remotes.Functions.TakeItemFromHome):InvokeServer(item.Id, 1)
					onRefresh()
				end)
			else
				local buyBtn = Theme.CreateButton({
					Parent = card,
					Name = "BuyBtn",
					Text = if mode == "Delivery" then ("Order Delivery · " .. Formatters.Currency(item.Price)) else ("Buy · " .. Formatters.Currency(item.Price)),
					Size = UDim2.new(1, 0, 0, 24),
					Position = UDim2.fromOffset(0, 42),
					Color = Theme.Colors.EmeraldGreen,
					TextColor = Theme.Colors.DeepNavy,
					TextSize = 11,
				})
				buyBtn.MouseButton1Click:Connect(function()
					AudioController.Play("click")
					local txId = HttpService:GenerateGUID(false)
					local res = Remotes.GetFunction(Remotes.Functions.BuyInventoryItem):InvokeServer(item.Id, 1, txId)
					if res and res.Success then
						AudioController.Play("success")
					else
						AudioController.Play("error")
					end
					onRefresh()
				end)
			end
		end
	end
end

return ShopDeliveryApp
