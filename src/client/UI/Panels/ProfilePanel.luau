--!strict
--[[
	ProfilePanel.luau
	Dual-tab Executive Profile & Multiplayer Social Directory:
	- My Profile: career stats, Net Worth, Rank, Showcase Likes, Playtime
	- Server Empires: visit other players' plots, endorse showcases, manage partnerships
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Formatters = require(ReplicatedStorage.Shared.Utils.Formatters)
local Remotes = require(ReplicatedStorage.Shared.Network.Remotes)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)

local Theme = require(script.Parent.Parent.Theme)
local ClientState = require(script.Parent.Parent.Parent.State.ClientState)

type EconomySnapshot = DataTypes.EconomySnapshot

local ProfilePanel = {}

function ProfilePanel.Create(parent: Instance, onClosePanel: (() -> ())?): Frame
	local frame = Instance.new("Frame")
	frame.Name = "ProfilePanel"
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundTransparency = 1
	frame.Parent = parent

	local player = Players.LocalPlayer

	Theme.CreateLabel({
		Parent = frame,
		Text = player.DisplayName .. " (@" .. player.Name .. ")",
		Size = UDim2.new(1, 0, 0, 26),
		Color = Theme.Colors.Gold,
		Font = Theme.Fonts.Heading,
		TextSize = 20,
	})

	local subtitle = Theme.CreateLabel({
		Parent = frame,
		Text = "Empire Rank: Entrepreneur",
		Size = UDim2.new(1, 0, 0, 18),
		Position = UDim2.fromOffset(0, 26),
		Color = Theme.Colors.ElectricBlue,
		Font = Theme.Fonts.Subheading,
		TextSize = 12,
	})

	-- Tab switcher: My Stats vs Server Empires
	local tabBar = Instance.new("Frame")
	tabBar.Size = UDim2.new(1, 0, 0, 32)
	tabBar.Position = UDim2.fromOffset(0, 50)
	tabBar.BackgroundTransparency = 1
	tabBar.Parent = frame

	local tLayout = Instance.new("UIListLayout")
	tLayout.FillDirection = Enum.FillDirection.Horizontal
	tLayout.Padding = UDim.new(0, 8)
	tLayout.Parent = tabBar

	local statsCard = Theme.CreateCard(frame, "ProfileStats", UDim2.new(1, 0, 1, -94), Theme.Colors.NavyElevated)
	statsCard.Position = UDim2.fromOffset(0, 90)
	Theme.AddPadding(statsCard, 10, 16, 10, 16)

	local sLayout = Instance.new("UIListLayout")
	sLayout.Padding = UDim.new(0, 6)
	sLayout.Parent = statsCard

	local socialScroll = Instance.new("ScrollingFrame")
	socialScroll.Name = "ServerEmpires"
	socialScroll.Size = UDim2.new(1, 0, 1, -94)
	socialScroll.Position = UDim2.fromOffset(0, 90)
	socialScroll.BackgroundTransparency = 1
	socialScroll.BorderSizePixel = 0
	socialScroll.ScrollBarThickness = 6
	socialScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	socialScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	socialScroll.Visible = false
	socialScroll.Parent = frame

	local socLayout = Instance.new("UIListLayout")
	socLayout.Padding = UDim.new(0, 8)
	socLayout.Parent = socialScroll

	local function makeRow(labelText: string): TextLabel
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, 22)
		row.BackgroundTransparency = 1
		row.Parent = statsCard

		Theme.CreateLabel({
			Parent = row,
			Text = labelText,
			Size = UDim2.new(0.55, 0, 1, 0),
			Color = Theme.Colors.MutedSlate,
			Font = Theme.Fonts.Subheading,
			TextSize = 13,
		})

		return Theme.CreateLabel({
			Parent = row,
			Text = "—",
			Size = UDim2.new(0.45, 0, 1, 0),
			Position = UDim2.fromScale(0.55, 0),
			Color = Theme.Colors.CrispWhite,
			Font = Theme.Fonts.Heading,
			TextSize = 13,
			XAlign = Enum.TextXAlignment.Right,
		})
	end

	local cashRow = makeRow("Available Cash")
	local lifetimeRow = makeRow("Lifetime Earnings")
	local netWorthRow = makeRow("Total Net Worth")
	local bizCountRow = makeRow("Businesses Owned")
	local empCountRow = makeRow("Employees Hired")
	local custRow = makeRow("Customers Served")
	local likesRow = makeRow("Showcase Endorsements")
	local structCountRow = makeRow("Structures Built")
	local plotRow = makeRow("Assigned Plot")
	local playtimeRow = makeRow("Total Playtime")

	local function refreshSocial()
		for _, child in ipairs(socialScroll:GetChildren()) do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end

		task.spawn(function()
			local fn = Remotes.GetFunction(Remotes.Functions.GetServerPlayers)
			local ok, list = pcall(function()
				return fn:InvokeServer()
			end)
			if not ok or type(list) ~= "table" then
				return
			end

			for _, entry in ipairs(list) do
				local isSelf = (entry.UserId == player.UserId)
				local card = Theme.CreateCard(socialScroll, tostring(entry.UserId), UDim2.new(1, -8, 0, 74), Theme.Colors.NavyElevated)
				Theme.AddPadding(card, 10, 12, 10, 12)

				Theme.CreateLabel({
					Parent = card,
					Text = string.format("%s  •  %s%s", entry.DisplayName, entry.RankName, if isSelf then " (You)" else ""),
					Size = UDim2.new(0.6, 0, 0, 20),
					Color = if isSelf then Theme.Colors.Gold else Theme.Colors.CrispWhite,
					Font = Theme.Fonts.Heading,
					TextSize = 14,
				})

				Theme.CreateLabel({
					Parent = card,
					Text = string.format(
						"Net Worth: %s  •  Likes: %d  •  Plot #%s",
						Formatters.Currency(entry.NetWorth),
						entry.ShowcaseLikes or 0,
						if entry.PlotIndex then tostring(entry.PlotIndex) else "—"
					),
					Size = UDim2.new(0.62, 0, 0, 18),
					Position = UDim2.fromOffset(0, 26),
					Color = Theme.Colors.ElectricBlue,
					TextSize = 11,
				})

				Theme.CreateButton({
					Parent = card,
					Name = "VisitBtn",
					Text = "Visit Plot",
					Size = UDim2.fromOffset(78, 32),
					Position = UDim2.new(1, -242, 0, 12),
					Color = Theme.Colors.ElectricBlue,
					TextColor = Theme.Colors.DeepNavy,
					TextSize = 11,
					OnClick = function()
						task.spawn(function()
							local vFn = Remotes.GetFunction(Remotes.Functions.VisitPlayerPlot)
							local vOk, res = pcall(function()
								return vFn:InvokeServer(entry.UserId)
							end)
							if vOk and res and res.Success and onClosePanel then
								onClosePanel()
							end
						end)
					end,
				})

				if not isSelf then
					Theme.CreateButton({
						Parent = card,
						Name = "LikeBtn",
						Text = "Endorse",
						Size = UDim2.fromOffset(72, 32),
						Position = UDim2.new(1, -158, 0, 12),
						Color = Theme.Colors.Gold,
						TextColor = Theme.Colors.DeepNavy,
						TextSize = 11,
						OnClick = function()
							task.spawn(function()
								local lFn = Remotes.GetFunction(Remotes.Functions.LikeShowcase)
								local lOk, res = pcall(function()
									return lFn:InvokeServer(entry.UserId)
								end)
								if lOk and res then
									ClientState.ToastReceived:Fire({
										Title = "Showcase",
										Message = res.Message,
										Kind = if res.Success then "success" else "warning",
									})
									refreshSocial()
								end
							end)
						end,
					})

					Theme.CreateButton({
						Parent = card,
						Name = "PartnerBtn",
						Text = if entry.IsPartner then "Partner ✓" else "Partner",
						Size = UDim2.fromOffset(80, 32),
						Position = UDim2.new(1, -80, 0, 12),
						Color = if entry.IsPartner then Theme.Colors.EmeraldGreen else Theme.Colors.SubtlePurple,
						TextColor = Theme.Colors.CrispWhite,
						TextSize = 11,
						OnClick = function()
							task.spawn(function()
								Remotes.GetFunction(Remotes.Functions.TogglePartner):InvokeServer(entry.UserId)
								refreshSocial()
							end)
						end,
					})
				end
			end
		end)
	end

	local statsTabBtn: TextButton
	local socialTabBtn: TextButton

	statsTabBtn = Theme.CreateButton({
		Parent = tabBar,
		Name = "MyProfileTab",
		Text = "My Profile",
		Size = UDim2.fromOffset(120, 30),
		Color = Theme.Colors.ElectricBlue,
		TextColor = Theme.Colors.DeepNavy,
		TextSize = 12,
		OnClick = function()
			statsCard.Visible = true
			socialScroll.Visible = false
			statsTabBtn.BackgroundColor3 = Theme.Colors.ElectricBlue
			statsTabBtn.TextColor3 = Theme.Colors.DeepNavy
			socialTabBtn.BackgroundColor3 = Theme.Colors.NavyElevated
			socialTabBtn.TextColor3 = Theme.Colors.CrispWhite
		end,
	})

	socialTabBtn = Theme.CreateButton({
		Parent = tabBar,
		Name = "ServerEmpiresTab",
		Text = "Server Empires & Tours",
		Size = UDim2.fromOffset(180, 30),
		Color = Theme.Colors.NavyElevated,
		TextColor = Theme.Colors.CrispWhite,
		TextSize = 12,
		OnClick = function()
			statsCard.Visible = false
			socialScroll.Visible = true
			socialTabBtn.BackgroundColor3 = Theme.Colors.ElectricBlue
			socialTabBtn.TextColor3 = Theme.Colors.DeepNavy
			statsTabBtn.BackgroundColor3 = Theme.Colors.NavyElevated
			statsTabBtn.TextColor3 = Theme.Colors.CrispWhite
			refreshSocial()
		end,
	})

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
		likesRow.Text = Formatters.AddCommas(snapshot.ShowcaseLikes or 0)
		structCountRow.Text = tostring(snapshot.StructureCount)
		plotRow.Text = if snapshot.PlotIndex then ("Starter District • Plot #" .. tostring(snapshot.PlotIndex)) else "Unassigned"
		playtimeRow.Text = Formatters.Duration(snapshot.PlaytimeSeconds)
	end

	ClientState.Changed:Connect(refresh)
	refresh(ClientState.Get())

	return frame
end

return ProfilePanel
