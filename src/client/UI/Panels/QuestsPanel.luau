--!strict
--[[
	QuestsPanel.luau
	Quests, Achievements, non-punishing Daily Reward, Empire Prestige Reset,
	and Global Net Worth Leaderboard.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local QuestCatalog = require(ReplicatedStorage.Shared.Config.QuestCatalog)
local CollectionCatalog = require(ReplicatedStorage.Shared.Config.CollectionCatalog)
local Formatters = require(ReplicatedStorage.Shared.Utils.Formatters)
local Remotes = require(ReplicatedStorage.Shared.Network.Remotes)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)

local Theme = require(script.Parent.Parent.Theme)
local ClientState = require(script.Parent.Parent.Parent.State.ClientState)

type EconomySnapshot = DataTypes.EconomySnapshot

local QuestsPanel = {}

local function getMetricProgress(snapshot: EconomySnapshot, metric: string): number
	if metric == "BusinessCount" then
		local n = 0
		for _ in pairs(snapshot.Businesses) do
			n += 1
		end
		return n
	elseif metric == "EmployeeCount" then
		return #snapshot.Employees
	elseif metric == "StructureCount" then
		return snapshot.StructureCount
	elseif metric == "CustomersServed" then
		return snapshot.CustomersServed
	elseif metric == "DistrictCount" then
		local n = 0
		for _ in pairs(snapshot.UnlockedDistricts) do
			n += 1
		end
		return n
	elseif metric == "VehicleCount" then
		local n = 0
		for itemId, owned in pairs(snapshot.Collectibles) do
			if owned then
				local c = CollectionCatalog.Get(itemId)
				if c and c.Category == "Vehicle" then
					n += 1
				end
			end
		end
		return n
	elseif metric == "NetWorth" then
		return snapshot.NetWorth
	end
	return 0
end

function QuestsPanel.Create(parent: Instance): Frame
	local frame = Instance.new("Frame")
	frame.Name = "QuestsPanel"
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundTransparency = 1
	frame.Parent = parent

	Theme.CreateLabel({
		Parent = frame,
		Text = "Quests, Prestige & Leaderboard",
		Size = UDim2.new(0.65, 0, 0, 26),
		Color = Theme.Colors.CrispWhite,
		Font = Theme.Fonts.Heading,
		TextSize = 20,
	})

	local dailyBtn = Theme.CreateButton({
		Parent = frame,
		Name = "DailyRewardBtn",
		Text = "Claim Daily Gift",
		Size = UDim2.fromOffset(148, 30),
		Position = UDim2.new(1, -148, 0, 0),
		Color = Theme.Colors.Gold,
		TextColor = Theme.Colors.DeepNavy,
		TextSize = 12,
		OnClick = function()
			task.spawn(function()
				local fn = Remotes.GetFunction(Remotes.Functions.ClaimDailyReward)
				local ok, res = pcall(function()
					return fn:InvokeServer()
				end)
				if ok and res and not res.Success then
					ClientState.ToastReceived:Fire({
						Title = "Daily Reward",
						Message = res.Message,
						Kind = "info",
					})
				end
			end)
		end,
	})

	local activeTab = "Quests"
	local tabBar = Instance.new("Frame")
	tabBar.Size = UDim2.new(1, 0, 0, 32)
	tabBar.Position = UDim2.fromOffset(0, 34)
	tabBar.BackgroundTransparency = 1
	tabBar.Parent = frame

	local tLayout = Instance.new("UIListLayout")
	tLayout.FillDirection = Enum.FillDirection.Horizontal
	tLayout.Padding = UDim.new(0, 8)
	tLayout.Parent = tabBar

	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, 0, 1, -78)
	scroll.Position = UDim2.fromOffset(0, 74)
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
	local tabBtns: { [string]: TextButton } = {}

	local function rebuild(snapshot: EconomySnapshot?)
		for _, child in ipairs(scroll:GetChildren()) do
			if child:IsA("Frame") or child:IsA("TextLabel") then
				child:Destroy()
			end
		end

		for id, btn in pairs(tabBtns) do
			btn.BackgroundColor3 = if id == activeTab then Theme.Colors.ElectricBlue else Theme.Colors.NavyElevated
			btn.TextColor3 = if id == activeTab then Theme.Colors.DeepNavy else Theme.Colors.CrispWhite
		end

		if snapshot then
			dailyBtn.Text = if snapshot.DailyRewardReady then "Claim Daily Gift!" else "Daily Claimed ✓"
			dailyBtn.BackgroundColor3 = if snapshot.DailyRewardReady then Theme.Colors.Gold else Theme.Colors.NavyElevated
			dailyBtn.TextColor3 = if snapshot.DailyRewardReady then Theme.Colors.DeepNavy else Theme.Colors.MutedSlate
		end

		if activeTab == "Quests" then
			local claimed = if snapshot then snapshot.ClaimedQuests else {}
			for _, qId in ipairs(QuestCatalog.Order) do
				local def = QuestCatalog.Get(qId)
				if not def then
					continue
				end
				local isClaimed = claimed[qId] == true
				local progress = if snapshot then getMetricProgress(snapshot, def.Metric) else 0
				local done = progress >= def.Target

				local card = Theme.CreateCard(scroll, qId, UDim2.new(1, -8, 0, 82), Theme.Colors.NavyElevated)
				Theme.AddPadding(card, 10, 14, 10, 14)

				Theme.CreateLabel({
					Parent = card,
					Text = string.format("%s  [%s]", def.Title, def.Category),
					Size = UDim2.new(0.66, 0, 0, 20),
					Color = if isClaimed then Theme.Colors.EmeraldGreen else Theme.Colors.Gold,
					Font = Theme.Fonts.Heading,
					TextSize = 14,
				})

				Theme.CreateLabel({
					Parent = card,
					Text = def.Description,
					Size = UDim2.new(0.66, 0, 0, 22),
					Position = UDim2.fromOffset(0, 22),
					Color = Theme.Colors.MutedSlate,
					TextSize = 11,
					Wrapped = true,
				})

				Theme.CreateLabel({
					Parent = card,
					Text = string.format(
						"Progress: %s / %s  •  Reward: %s",
						Formatters.AddCommas(math.min(progress, def.Target)),
						Formatters.AddCommas(def.Target),
						Formatters.Currency(def.RewardCash)
					),
					Size = UDim2.new(0.68, 0, 0, 16),
					Position = UDim2.fromOffset(0, 46),
					Color = Theme.Colors.ElectricBlue,
					Font = Theme.Fonts.Subheading,
					TextSize = 11,
				})

				if isClaimed then
					Theme.CreateLabel({
						Parent = card,
						Text = "CLAIMED ✓",
						Size = UDim2.fromOffset(120, 34),
						Position = UDim2.new(1, -120, 0, 16),
						Color = Theme.Colors.EmeraldGreen,
						Font = Theme.Fonts.Heading,
						TextSize = 13,
						XAlign = Enum.TextXAlignment.Right,
					})
				else
					Theme.CreateButton({
						Parent = card,
						Name = "ClaimBtn",
						Text = if done then "Claim Reward" else "In Progress",
						Size = UDim2.fromOffset(132, 36),
						Position = UDim2.new(1, -132, 0, 14),
						Color = if done then Theme.Colors.EmeraldGreen else Theme.Colors.NavySurface,
						TextColor = if done then Theme.Colors.DeepNavy else Theme.Colors.MutedSlate,
						TextSize = 12,
						OnClick = function()
							if not done or busy then
								return
							end
							busy = true
							task.spawn(function()
								Remotes.GetFunction(Remotes.Functions.ClaimQuest):InvokeServer(qId)
								busy = false
							end)
						end,
					})
				end
			end
		elseif activeTab == "Prestige" then
			local pLevel = if snapshot then snapshot.PrestigeLevel else 0
			local nw = if snapshot then snapshot.NetWorth else 0
			local eligible = nw >= QuestCatalog.PrestigeMinNetWorth

			local card = Theme.CreateCard(scroll, "PrestigeCard", UDim2.new(1, -8, 0, 180), Theme.Colors.NavyElevated)
			Theme.AddPadding(card, 14, 16, 14, 16)

			Theme.CreateLabel({
				Parent = card,
				Text = string.format("Empire Prestige — Level %d (+%d%% Permanent Revenue)", pLevel, pLevel * QuestCatalog.PrestigeBonusPerLevelPct),
				Size = UDim2.new(1, 0, 0, 24),
				Color = Theme.Colors.Gold,
				Font = Theme.Fonts.Heading,
				TextSize = 16,
			})

			Theme.CreateLabel({
				Parent = card,
				Text = "Reset your businesses, plot structures, and districts at $1,000,000+ Net Worth to ascend to the next Prestige Level. You permanently KEEP all Luxury Collectibles, Vehicles, Achievements, and gain +50% permanent empire revenue!",
				Size = UDim2.new(1, 0, 0, 62),
				Position = UDim2.fromOffset(0, 30),
				Color = Theme.Colors.CrispWhite,
				TextSize = 12,
				Wrapped = true,
			})

			Theme.CreateButton({
				Parent = card,
				Name = "PrestigeBtn",
				Text = if eligible then "Ascend to Prestige Lv." .. tostring(pLevel + 1) else "Requires $1.00M Net Worth",
				Size = UDim2.fromOffset(240, 42),
				Position = UDim2.fromOffset(0, 108),
				Color = if eligible then Theme.Colors.Gold else Theme.Colors.NavySurface,
				TextColor = if eligible then Theme.Colors.DeepNavy else Theme.Colors.MutedSlate,
				TextSize = 13,
				OnClick = function()
					if not eligible or busy then
						return
					end
					busy = true
					task.spawn(function()
						local res = Remotes.GetFunction(Remotes.Functions.TriggerPrestige):InvokeServer()
						if res and not res.Success then
							ClientState.ToastReceived:Fire({ Title = "Prestige", Message = res.Message, Kind = "warning" })
						end
						busy = false
					end)
				end,
			})
		elseif activeTab == "Leaderboard" then
			task.spawn(function()
				local ok, entries = pcall(function()
					return Remotes.GetFunction(Remotes.Functions.GetGlobalLeaderboard):InvokeServer()
				end)
				if not ok or type(entries) ~= "table" then
					return
				end
				for _, child in ipairs(scroll:GetChildren()) do
					if child:IsA("Frame") then
						child:Destroy()
					end
				end
				for _, row in ipairs(entries) do
					local card = Theme.CreateCard(scroll, "LB_" .. tostring(row.Rank), UDim2.new(1, -8, 0, 44), Theme.Colors.NavyElevated)
					Theme.AddPadding(card, 8, 14, 8, 14)

					Theme.CreateLabel({
						Parent = card,
						Text = string.format("#%d   %s", row.Rank, row.DisplayName),
						Size = UDim2.new(0.6, 0, 1, 0),
						Color = if row.Rank == 1 then Theme.Colors.Gold else Theme.Colors.CrispWhite,
						Font = Theme.Fonts.Heading,
						TextSize = 14,
					})
					Theme.CreateLabel({
						Parent = card,
						Text = Formatters.Currency(row.NetWorth),
						Size = UDim2.new(0.4, 0, 1, 0),
						Position = UDim2.fromScale(0.6, 0),
						Color = Theme.Colors.EmeraldGreen,
						Font = Theme.Fonts.Heading,
						TextSize = 14,
						XAlign = Enum.TextXAlignment.Right,
					})
				end
			end)
		end
	end

	for _, tabName in ipairs({ "Quests", "Prestige", "Leaderboard" }) do
		tabBtns[tabName] = Theme.CreateButton({
			Parent = tabBar,
			Name = "Tab_" .. tabName,
			Text = tabName,
			Size = UDim2.fromOffset(118, 28),
			Color = Theme.Colors.NavyElevated,
			TextColor = Theme.Colors.CrispWhite,
			TextSize = 12,
			OnClick = function()
				activeTab = tabName
				rebuild(ClientState.Get())
			end,
		})
	end

	ClientState.Changed:Connect(rebuild)
	rebuild(ClientState.Get())

	return frame
end

return QuestsPanel
