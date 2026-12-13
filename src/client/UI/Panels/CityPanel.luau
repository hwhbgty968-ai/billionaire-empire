--!strict
--[[
	CityPanel.luau
	Interactive City Expansion & World Map view for all 7 districts:
	Starter, Commercial, Industrial, Entertainment, Technology, Luxury,
	and International Business District.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DistrictCatalog = require(ReplicatedStorage.Shared.Config.DistrictCatalog)
local Formatters = require(ReplicatedStorage.Shared.Utils.Formatters)
local Remotes = require(ReplicatedStorage.Shared.Network.Remotes)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)

local Theme = require(script.Parent.Parent.Theme)
local ClientState = require(script.Parent.Parent.Parent.State.ClientState)

type EconomySnapshot = DataTypes.EconomySnapshot

local CityPanel = {}

function CityPanel.Create(parent: Instance, onClosePanel: () -> ()): Frame
	local frame = Instance.new("Frame")
	frame.Name = "CityPanel"
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundTransparency = 1
	frame.Parent = parent

	Theme.CreateLabel({
		Parent = frame,
		Text = "City Expansion & World Map",
		Size = UDim2.new(1, 0, 0, 26),
		Color = Theme.Colors.CrispWhite,
		Font = Theme.Fonts.Heading,
		TextSize = 20,
	})

	local summaryLbl = Theme.CreateLabel({
		Parent = frame,
		Text = "Unlock districts to gain empire-wide revenue bonuses and open new industries.",
		Size = UDim2.new(1, 0, 0, 18),
		Position = UDim2.fromOffset(0, 26),
		Color = Theme.Colors.ElectricBlue,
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
	list.Padding = UDim.new(0, 10)
	list.Parent = scroll

	local busy = false

	local function rebuild(snapshot: EconomySnapshot?)
		for _, child in ipairs(scroll:GetChildren()) do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end

		local unlockedMap = if snapshot then snapshot.UnlockedDistricts else { starter_district = true }
		local cash = if snapshot then snapshot.Cash else 0

		local count = 0
		for _ in pairs(unlockedMap) do
			count += 1
		end
		local mult = DistrictCatalog.GetTotalRevenueMultiplier(unlockedMap)
		summaryLbl.Text = string.format(
			"Unlocked Districts: %d / %d   •   City Revenue Bonus: +%d%%",
			count,
			#DistrictCatalog.Order,
			math.floor((mult - 1) * 100 + 0.5)
		)

		for _, districtId in ipairs(DistrictCatalog.Order) do
			local def = DistrictCatalog.Get(districtId)
			if not def then
				continue
			end

			local isUnlocked = unlockedMap[districtId] == true
			local card = Theme.CreateCard(scroll, districtId, UDim2.new(1, -8, 0, 96), Theme.Colors.NavyElevated)
			Theme.AddPadding(card, 10, 14, 10, 14)

			local accent = Color3.fromRGB(def.AccentColor[1], def.AccentColor[2], def.AccentColor[3])
			local stripe = Instance.new("Frame")
			stripe.Size = UDim2.fromOffset(5, 74)
			stripe.BackgroundColor3 = accent
			stripe.BorderSizePixel = 0
			stripe.Parent = card
			Theme.AddCorner(stripe, 3)

			Theme.CreateLabel({
				Parent = card,
				Text = string.format("%s  •  %s", def.Name, def.LandmarkName),
				Size = UDim2.new(0.65, -14, 0, 20),
				Position = UDim2.fromOffset(14, 0),
				Color = if isUnlocked then accent else Theme.Colors.CrispWhite,
				Font = Theme.Fonts.Heading,
				TextSize = 15,
			})

			Theme.CreateLabel({
				Parent = card,
				Text = def.Description,
				Size = UDim2.new(0.65, -14, 0, 32),
				Position = UDim2.fromOffset(14, 22),
				Color = Theme.Colors.MutedSlate,
				TextSize = 11,
				Wrapped = true,
			})

			local bonusText = if def.RevenueBonusPercent > 0
				then string.format("+%d%% Empire Revenue Bonus", def.RevenueBonusPercent)
				else "Home District (Player Plots)"
			Theme.CreateLabel({
				Parent = card,
				Text = bonusText,
				Size = UDim2.new(0.65, -14, 0, 16),
				Position = UDim2.fromOffset(14, 56),
				Color = Theme.Colors.EmeraldGreen,
				Font = Theme.Fonts.Subheading,
				TextSize = 11,
			})

			if isUnlocked then
				Theme.CreateButton({
					Parent = card,
					Name = "TravelBtn",
					Text = "Fast Travel",
					Size = UDim2.fromOffset(136, 38),
					Position = UDim2.new(1, -136, 0, 18),
					Color = Theme.Colors.ElectricBlue,
					TextColor = Theme.Colors.DeepNavy,
					TextSize = 13,
					OnClick = function()
						onClosePanel()
						if districtId == "starter_district" then
							Remotes.GetEvent(Remotes.Events.TeleportToPlot):FireServer()
						else
							Remotes.GetEvent(Remotes.Events.TeleportToDistrict):FireServer(districtId)
						end
					end,
				})
			else
				local canAfford = cash >= def.UnlockCost
				Theme.CreateButton({
					Parent = card,
					Name = "UnlockBtn",
					Text = "Unlock " .. Formatters.Currency(def.UnlockCost),
					Size = UDim2.fromOffset(152, 38),
					Position = UDim2.new(1, -152, 0, 18),
					Color = if canAfford then Theme.Colors.Gold else Theme.Colors.NavySurface,
					TextColor = if canAfford then Theme.Colors.DeepNavy else Theme.Colors.MutedSlate,
					TextSize = 12,
					OnClick = function()
						if busy then
							return
						end
						busy = true
						task.spawn(function()
							local fn = Remotes.GetFunction(Remotes.Functions.UnlockDistrict)
							local ok, res = pcall(function()
								return fn:InvokeServer(districtId)
							end)
							if ok and res and not res.Success then
								ClientState.ToastReceived:Fire({
									Title = "Cannot Unlock",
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

return CityPanel
