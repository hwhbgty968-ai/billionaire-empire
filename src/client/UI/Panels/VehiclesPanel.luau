--!strict
--[[
	VehiclesPanel.luau
	Purchase, spawn, and despawn drivable luxury vehicles, yachts, and jets.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CollectionCatalog = require(ReplicatedStorage.Shared.Config.CollectionCatalog)
local Formatters = require(ReplicatedStorage.Shared.Utils.Formatters)
local Remotes = require(ReplicatedStorage.Shared.Network.Remotes)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)

local Theme = require(script.Parent.Parent.Theme)
local ClientState = require(script.Parent.Parent.Parent.State.ClientState)

type EconomySnapshot = DataTypes.EconomySnapshot

local VehiclesPanel = {}

function VehiclesPanel.Create(parent: Instance, onClosePanel: () -> ()): Frame
	local frame = Instance.new("Frame")
	frame.Name = "VehiclesPanel"
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundTransparency = 1
	frame.Parent = parent

	Theme.CreateLabel({
		Parent = frame,
		Text = "Vehicles, Yachts & Jets",
		Size = UDim2.new(0.65, 0, 0, 26),
		Color = Theme.Colors.CrispWhite,
		Font = Theme.Fonts.Heading,
		TextSize = 20,
	})

	Theme.CreateButton({
		Parent = frame,
		Name = "DespawnBtn",
		Text = "Return Vehicle",
		Size = UDim2.fromOffset(128, 28),
		Position = UDim2.new(1, -128, 0, 0),
		Color = Theme.Colors.NavyElevated,
		TextColor = Theme.Colors.CrispWhite,
		TextSize = 12,
		OnClick = function()
			task.spawn(function()
				Remotes.GetFunction(Remotes.Functions.DespawnVehicle):InvokeServer()
			end)
		end,
	})

	Theme.CreateLabel({
		Parent = frame,
		Text = "Own luxury vehicles to boost your Net Worth & Prestige, and spawn them on Starter Boulevard!",
		Size = UDim2.new(1, 0, 0, 18),
		Position = UDim2.fromOffset(0, 28),
		Color = Theme.Colors.MutedSlate,
		TextSize = 12,
	})

	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, 0, 1, -58)
	scroll.Position = UDim2.fromOffset(0, 54)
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

		local ownedMap = if snapshot then snapshot.Collectibles else {}
		local cash = if snapshot then snapshot.Cash else 0

		for _, vehicleId in ipairs(CollectionCatalog.VehicleOrder) do
			local def = CollectionCatalog.Get(vehicleId)
			if not def then
				continue
			end

			local owned = ownedMap[vehicleId] == true
			local card = Theme.CreateCard(scroll, vehicleId, UDim2.new(1, -8, 0, 92), Theme.Colors.NavyElevated)
			Theme.AddPadding(card, 10, 14, 10, 14)

			Theme.CreateLabel({
				Parent = card,
				Text = def.Name,
				Size = UDim2.new(0.65, 0, 0, 20),
				Color = Theme.Colors.Gold,
				Font = Theme.Fonts.Heading,
				TextSize = 15,
			})

			Theme.CreateLabel({
				Parent = card,
				Text = def.Description,
				Size = UDim2.new(0.65, 0, 0, 28),
				Position = UDim2.fromOffset(0, 22),
				Color = Theme.Colors.MutedSlate,
				TextSize = 11,
				Wrapped = true,
			})

			Theme.CreateLabel({
				Parent = card,
				Text = string.format(
					"Top Speed: %d  •  +%d%% Prestige Revenue  •  Value: %s",
					def.MaxSpeed or 60,
					def.PrestigeBonusPercent,
					Formatters.Currency(def.Valuation)
				),
				Size = UDim2.new(0.7, 0, 0, 16),
				Position = UDim2.fromOffset(0, 54),
				Color = Theme.Colors.ElectricBlue,
				Font = Theme.Fonts.Subheading,
				TextSize = 11,
			})

			if owned then
				Theme.CreateButton({
					Parent = card,
					Name = "SpawnBtn",
					Text = "Spawn Vehicle",
					Size = UDim2.fromOffset(142, 38),
					Position = UDim2.new(1, -142, 0, 16),
					Color = Theme.Colors.ElectricBlue,
					TextColor = Theme.Colors.DeepNavy,
					TextSize = 13,
					OnClick = function()
						if busy then
							return
						end
						busy = true
						task.spawn(function()
							local fn = Remotes.GetFunction(Remotes.Functions.SpawnVehicle)
							local ok, res = pcall(function()
								return fn:InvokeServer(vehicleId)
							end)
							if ok and res and res.Success then
								onClosePanel()
							elseif ok and res then
								ClientState.ToastReceived:Fire({
									Title = "Spawn Failed",
									Message = res.Message,
									Kind = "error",
								})
							end
							busy = false
						end)
					end,
				})
			else
				local canAfford = cash >= def.Cost
				Theme.CreateButton({
					Parent = card,
					Name = "BuyVehBtn",
					Text = "Buy " .. Formatters.Currency(def.Cost),
					Size = UDim2.fromOffset(142, 38),
					Position = UDim2.new(1, -142, 0, 16),
					Color = if canAfford then Theme.Colors.Gold else Theme.Colors.NavySurface,
					TextColor = if canAfford then Theme.Colors.DeepNavy else Theme.Colors.MutedSlate,
					TextSize = 12,
					OnClick = function()
						if busy then
							return
						end
						busy = true
						task.spawn(function()
							local fn = Remotes.GetFunction(Remotes.Functions.BuyCollectible)
							local ok, res = pcall(function()
								return fn:InvokeServer(vehicleId)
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

return VehiclesPanel
