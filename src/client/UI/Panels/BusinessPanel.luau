--!strict
--[[
	BusinessPanel.luau
	View available & owned businesses across all 8 industries with industry filter tabs,
	district unlock indicators, founding, and Level 1-10 upgrades.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BusinessCatalog = require(ReplicatedStorage.Shared.Config.BusinessCatalog)
local DistrictCatalog = require(ReplicatedStorage.Shared.Config.DistrictCatalog)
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
		Text = "Businesses — Global Industries",
		Size = UDim2.new(1, 0, 0, 26),
		Color = Theme.Colors.CrispWhite,
		Font = Theme.Fonts.Heading,
		TextSize = 20,
	})

	-- Industry filter bar
	local filterBar = Instance.new("ScrollingFrame")
	filterBar.Size = UDim2.new(1, 0, 0, 32)
	filterBar.Position = UDim2.fromOffset(0, 32)
	filterBar.BackgroundTransparency = 1
	filterBar.BorderSizePixel = 0
	filterBar.ScrollBarThickness = 0
	filterBar.AutomaticCanvasSize = Enum.AutomaticSize.X
	filterBar.CanvasSize = UDim2.new(0, 0, 0, 0)
	filterBar.Parent = frame

	local fLayout = Instance.new("UIListLayout")
	fLayout.FillDirection = Enum.FillDirection.Horizontal
	fLayout.SortOrder = Enum.SortOrder.LayoutOrder
	fLayout.Padding = UDim.new(0, 6)
	fLayout.Parent = filterBar

	local selectedIndustry = "All"
	local filterBtns: { [string]: TextButton } = {}

	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, 0, 1, -74)
	scroll.Position = UDim2.fromOffset(0, 70)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.Parent = frame

	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 10)
	list.Parent = scroll

	local busy = false

	local function rebuild(snapshot: EconomySnapshot?)
		for _, child in ipairs(scroll:GetChildren()) do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end

		for indName, btn in pairs(filterBtns) do
			if indName == selectedIndustry then
				btn.BackgroundColor3 = Theme.Colors.ElectricBlue
				btn.TextColor3 = Theme.Colors.DeepNavy
			else
				btn.BackgroundColor3 = Theme.Colors.NavyElevated
				btn.TextColor3 = Theme.Colors.CrispWhite
			end
		end

		local ownedMap = if snapshot then snapshot.Businesses else {}
		local upgradesMap = if snapshot then snapshot.Upgrades else {}
		local unlockedDistricts = if snapshot then snapshot.UnlockedDistricts else { starter_district = true }
		local cash = if snapshot then snapshot.Cash else 0
		local mult = UpgradeCatalog.GetTotalMultiplier(upgradesMap)
			* DistrictCatalog.GetTotalRevenueMultiplier(unlockedDistricts)

		for idx, businessId in ipairs(BusinessCatalog.Order) do
			local def = BusinessCatalog.Get(businessId)
			if not def then
				continue
			end
			if selectedIndustry ~= "All" and def.Industry ~= selectedIndustry then
				continue
			end

			local bSave = ownedMap[businessId]
			local districtDef = DistrictCatalog.Get(def.DistrictId)
			local districtUnlocked = unlockedDistricts[def.DistrictId] == true

			local card = Theme.CreateCard(scroll, businessId, UDim2.new(1, -8, 0, 118), Theme.Colors.NavyElevated)
			card.LayoutOrder = idx
			Theme.AddPadding(card, 10, 14, 10, 14)

			local headerText = if bSave
				then string.format("%s  •  Lv.%d/%d  [%s]", def.Name, bSave.Level, def.MaxLevel, def.Industry)
				else string.format("%s  [%s]", def.Name, def.Industry)

			Theme.CreateLabel({
				Parent = card,
				Text = headerText,
				Size = UDim2.new(0.65, 0, 0, 20),
				Color = Theme.Colors.Gold,
				Font = Theme.Fonts.Heading,
				TextSize = 15,
			})

			Theme.CreateLabel({
				Parent = card,
				Text = def.Description,
				Size = UDim2.new(0.65, 0, 0, 32),
				Position = UDim2.fromOffset(0, 22),
				Color = Theme.Colors.MutedSlate,
				TextSize = 11,
				Wrapped = true,
			})

			if bSave then
				local rev = BusinessCatalog.GetRevenuePerSec(def, bSave.Level, mult)
				local exp = BusinessCatalog.GetExpensePerSec(def, bSave.Level)
				local val = BusinessCatalog.GetValuation(def, bSave.Level)
				Theme.CreateLabel({
					Parent = card,
					Text = string.format(
						"Revenue: %s  |  Expenses: %s  |  Value: %s",
						Formatters.CurrencyPerSec(rev),
						Formatters.CurrencyPerSec(-exp),
						Formatters.Currency(val)
					),
					Size = UDim2.new(1, 0, 0, 18),
					Position = UDim2.fromOffset(0, 72),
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
						Text = "Upgrade " .. Formatters.Currency(upgCost),
						Size = UDim2.fromOffset(164, 38),
						Position = UDim2.new(1, -164, 0, 8),
						Color = if canAfford then Theme.Colors.EmeraldGreen else Theme.Colors.NavySurface,
						TextColor = if canAfford then Theme.Colors.DeepNavy else Theme.Colors.MutedSlate,
						TextSize = 12,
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
						Position = UDim2.new(1, -140, 0, 10),
						Color = Theme.Colors.Gold,
						Font = Theme.Fonts.Heading,
						TextSize = 14,
						XAlign = Enum.TextXAlignment.Right,
					})
				end
			else
				local rev = BusinessCatalog.GetRevenuePerSec(def, 1, mult)
				local exp = BusinessCatalog.GetExpensePerSec(def, 1)
				local districtName = if districtDef then districtDef.Name else def.DistrictId
				Theme.CreateLabel({
					Parent = card,
					Text = string.format(
						"Est. Profit: %s  |  District: %s",
						Formatters.CurrencyPerSec(rev - exp),
						districtName
					),
					Size = UDim2.new(1, 0, 0, 18),
					Position = UDim2.fromOffset(0, 72),
					Color = if districtUnlocked then Theme.Colors.ElectricBlue else Theme.Colors.Gold,
					Font = Theme.Fonts.Subheading,
					TextSize = 12,
				})

				if not districtUnlocked then
					Theme.CreateLabel({
						Parent = card,
						Text = "LOCKED\n(" .. districtName .. ")",
						Size = UDim2.fromOffset(156, 38),
						Position = UDim2.new(1, -156, 0, 8),
						Color = Theme.Colors.MutedSlate,
						Font = Theme.Fonts.Subheading,
						TextSize = 11,
						XAlign = Enum.TextXAlignment.Right,
					})
				else
					local canAfford = cash >= def.FoundCost
					Theme.CreateButton({
						Parent = card,
						Name = "FoundBtn",
						Text = "Found " .. Formatters.Currency(def.FoundCost),
						Size = UDim2.fromOffset(164, 38),
						Position = UDim2.new(1, -164, 0, 8),
						Color = if canAfford then Theme.Colors.Gold else Theme.Colors.NavySurface,
						TextColor = if canAfford then Theme.Colors.DeepNavy else Theme.Colors.MutedSlate,
						TextSize = 12,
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
	end

	for idx, indName in ipairs(BusinessCatalog.Industries) do
		local btn = Theme.CreateButton({
			Parent = filterBar,
			Name = "Ind_" .. indName,
			Text = indName,
			Size = UDim2.fromOffset(math.max(60, #indName * 7 + 16), 28),
			Color = Theme.Colors.NavyElevated,
			TextColor = Theme.Colors.CrispWhite,
			TextSize = 11,
			OnClick = function()
				selectedIndustry = indName
				rebuild(ClientState.Get())
			end,
		})
		btn.LayoutOrder = idx
		filterBtns[indName] = btn
	end

	ClientState.Changed:Connect(rebuild)
	rebuild(ClientState.Get())

	return frame
end

return BusinessPanel
