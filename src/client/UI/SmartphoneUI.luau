--!strict
--[[
	SmartphoneUI.luau
	Interactive AVERON Smartphone shell (toggled via Tab or Phone button).
	Provides working in-phone apps:
	- Bank (Cash/Bank balances, Deposit, Withdraw, Player Transfers)
	- Housing (Current residence, Rent countdown, Pay Rent, Rent/Buy, Hardship Grant, Teleport Home)
	- Careers (6 playable careers with 5 ranks & Work Shift)
	- Hustles (4 playable combinable side hustles with Lv 1-10 scaling)
	- GPS (Fast Travel to Home, Plot, and unlocked AVERON districts)
	- Direct launchers to Business, Build, City, and Vehicles panels
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local HousingCatalog = require(ReplicatedStorage.Shared.Config.HousingCatalog)
local CareerCatalog = require(ReplicatedStorage.Shared.Config.CareerCatalog)
local DistrictCatalog = require(ReplicatedStorage.Shared.Config.DistrictCatalog)
local Formatters = require(ReplicatedStorage.Shared.Utils.Formatters)
local Remotes = require(ReplicatedStorage.Shared.Network.Remotes)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)

local Theme = require(script.Parent.Theme)
local StockExchangeApp = require(script.Parent.PhoneApps.StockExchangeApp)
local BusinessOpsApp = require(script.Parent.PhoneApps.BusinessOpsApp)
local RelationshipsApp = require(script.Parent.PhoneApps.RelationshipsApp)
local ShopDeliveryApp = require(script.Parent.PhoneApps.ShopDeliveryApp)
local ProfileHubApp = require(script.Parent.PhoneApps.ProfileHubApp)
local AudioController = require(script.Parent.Parent.Controllers.AudioController)
local ClientState = require(script.Parent.Parent.State.ClientState)

type EconomySnapshot = DataTypes.EconomySnapshot

export type CustomPhoneApp = {
	Name: string,
	Color: Color3,
	Render: (scroll: ScrollingFrame, refresh: () -> ()) -> (),
}

local SmartphoneUI = {}
local _customApps: { CustomPhoneApp } = {}

-- Extensible app registry so future prompts can add smartphone apps without modifying core UI
function SmartphoneUI.RegisterApp(app: CustomPhoneApp)
	table.insert(_customApps, app)
end

function SmartphoneUI.Mount(screenGui: ScreenGui, onOpenMainPanel: (string) -> ()): { Toggle: () -> (), IsOpen: () -> boolean }
	local phone = Theme.CreateCard(screenGui, "AveronSmartphone", UDim2.fromOffset(316, 480), Theme.Colors.DeepNavy)
	phone.AnchorPoint = Vector2.new(1, 1)
	phone.Position = UDim2.new(1, -16, 1, -82)
	phone.BackgroundTransparency = 0.03
	phone.Visible = false
	Theme.AddCorner(phone, 22)
	Theme.AddStroke(phone, Theme.Colors.ElectricBlue, 2, 0.15)
	Theme.AddPadding(phone, 12, 12, 12, 12)

	-- Phone Top Status Bar
	local statusBar = Instance.new("Frame")
	statusBar.Name = "StatusBar"
	statusBar.Size = UDim2.new(1, 0, 0, 26)
	statusBar.BackgroundTransparency = 1
	statusBar.Parent = phone

	Theme.CreateLabel({
		Parent = statusBar,
		Text = "AVERON OS",
		Size = UDim2.new(0.45, 0, 1, 0),
		Color = Theme.Colors.Gold,
		Font = Theme.Fonts.Heading,
		TextSize = 13,
	})

	local balanceMini = Theme.CreateLabel({
		Parent = statusBar,
		Text = "Bank: $0",
		Size = UDim2.new(0.55, 0, 1, 0),
		Position = UDim2.fromScale(0.45, 0),
		Color = Theme.Colors.EmeraldGreen,
		Font = Theme.Fonts.Subheading,
		TextSize = 11,
		XAlign = Enum.TextXAlignment.Right,
	})

	-- App Header Bar (with Back button when inside an app)
	local headerBar = Instance.new("Frame")
	headerBar.Name = "AppHeader"
	headerBar.Size = UDim2.new(1, 0, 0, 28)
	headerBar.Position = UDim2.fromOffset(0, 30)
	headerBar.BackgroundTransparency = 1
	headerBar.Parent = phone

	local backBtn = Theme.CreateButton({
		Parent = headerBar,
		Name = "BackBtn",
		Text = "< Home",
		Size = UDim2.fromOffset(66, 24),
		Color = Theme.Colors.NavyElevated,
		TextColor = Theme.Colors.CrispWhite,
		TextSize = 11,
	})
	backBtn.Visible = false

	local appTitle = Theme.CreateLabel({
		Parent = headerBar,
		Text = "Apps",
		Size = UDim2.new(1, -72, 1, 0),
		Position = UDim2.fromOffset(0, 0),
		Color = Theme.Colors.CrispWhite,
		Font = Theme.Fonts.Heading,
		TextSize = 15,
	})

	-- Main Scrollable App Body
	local body = Instance.new("ScrollingFrame")
	body.Name = "PhoneBody"
	body.Size = UDim2.new(1, 0, 1, -72)
	body.Position = UDim2.fromOffset(0, 64)
	body.BackgroundTransparency = 1
	body.BorderSizePixel = 0
	body.ScrollBarThickness = 4
	body.AutomaticCanvasSize = Enum.AutomaticSize.Y
	body.CanvasSize = UDim2.new(0, 0, 0, 0)
	body.Parent = phone

	local activeApp = "Launcher"
	local busy = false

	local function clearBody()
		for _, child in ipairs(body:GetChildren()) do
			child:Destroy()
		end
	end

	local renderApp: (EconomySnapshot?) -> ()

	local function openApp(appName: string)
		AudioController.Play("click")
		activeApp = appName
		renderApp(ClientState.Get())
	end

	backBtn.MouseButton1Click:Connect(function()
		openApp("Launcher")
	end)

	local function invokeAction(remoteName: string, ...: any)
		if busy then
			return
		end
		busy = true
		local args = { ... }
		task.spawn(function()
			local fn = Remotes.GetFunction(remoteName)
			local ok, res = pcall(function()
				return fn:InvokeServer(table.unpack(args))
			end)
			if ok and res and not res.Success then
				ClientState.ToastReceived:Fire({
					Title = "AVERON Phone",
					Message = res.Message,
					Kind = "warning",
				})
			end
			busy = false
		end)
	end

	renderApp = function(snapshot: EconomySnapshot?)
		if snapshot then
			balanceMini.Text = "Bank: " .. Formatters.Currency(snapshot.BankBalance or 0)
		end

		clearBody()

		if activeApp == "Launcher" then
			backBtn.Visible = false
			appTitle.Position = UDim2.fromOffset(0, 0)
			appTitle.Text = "AVERON Smartphone"

			local grid = Instance.new("UIGridLayout")
			grid.CellSize = UDim2.fromOffset(88, 76)
			grid.CellPadding = UDim2.fromOffset(8, 8)
			grid.SortOrder = Enum.SortOrder.LayoutOrder
			grid.Parent = body

			local apps = {
				{ Name = "Bank", Color = Theme.Colors.EmeraldGreen, Action = function() openApp("Bank") end },
				{ Name = "Ledger", Color = Theme.Colors.EmeraldGreen, Action = function() openApp("Ledger") end },
				{ Name = "Housing", Color = Theme.Colors.ElectricBlue, Action = function() openApp("Housing") end },
				{ Name = "Careers", Color = Theme.Colors.Gold, Action = function() openApp("Careers") end },
				{ Name = "Hustles", Color = Theme.Colors.SubtlePurple, Action = function() openApp("Hustles") end },
				{ Name = "Stocks", Color = Theme.Colors.Gold, Action = function() openApp("Stocks") end },
				{ Name = "Biz Ops", Color = Theme.Colors.EmeraldGreen, Action = function() openApp("Biz Ops") end },
				{ Name = "Family", Color = Theme.Colors.ElectricBlue, Action = function() openApp("Family") end },
				{ Name = "Shop", Color = Theme.Colors.Gold, Action = function() openApp("Shop") end },
				{ Name = "Delivery", Color = Theme.Colors.EmeraldGreen, Action = function() openApp("Delivery") end },
				{ Name = "Bag", Color = Theme.Colors.SubtlePurple, Action = function() openApp("Inventory") end },
				{ Name = "GPS", Color = Theme.Colors.ElectricBlue, Action = function() openApp("GPS") end },
				{ Name = "News", Color = Theme.Colors.Gold, Action = function() openApp("News") end },
				{ Name = "Calendar", Color = Theme.Colors.ElectricBlue, Action = function() openApp("Calendar") end },
				{ Name = "Worlds", Color = Theme.Colors.SubtlePurple, Action = function() openApp("Worlds") end },
				{ Name = "Settings", Color = Theme.Colors.CrispWhite, Action = function() openApp("Settings") end },
				{ Name = "Business", Color = Theme.Colors.Gold, Action = function() onOpenMainPanel("Businesses") end },
				{ Name = "Build", Color = Theme.Colors.EmeraldGreen, Action = function() onOpenMainPanel("Build") end },
				{ Name = "City", Color = Theme.Colors.SubtlePurple, Action = function() onOpenMainPanel("City") end },
				{ Name = "Vehicles", Color = Theme.Colors.CrispWhite, Action = function() onOpenMainPanel("Vehicles") end },
			}
			for _, custom in ipairs(_customApps) do
				table.insert(apps, {
					Name = custom.Name,
					Color = custom.Color,
					Action = function() openApp(custom.Name) end,
				})
			end

			for i, app in ipairs(apps) do
				local btn = Theme.CreateButton({
					Parent = body,
					Name = "App_" .. app.Name,
					Text = app.Name,
					Size = UDim2.fromOffset(88, 76),
					Color = Theme.Colors.NavyElevated,
					TextColor = app.Color,
					TextSize = 13,
					OnClick = app.Action,
				})
				btn.LayoutOrder = i
				Theme.AddStroke(btn, app.Color, 1.3, 0.35)
			end
			return
		end

		backBtn.Visible = true
		appTitle.Position = UDim2.fromOffset(74, 0)
		appTitle.Text = activeApp

		local list = Instance.new("UIListLayout")
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Padding = UDim.new(0, 8)
		list.Parent = body

		local cash = if snapshot then snapshot.Cash else 0
		local bank = if snapshot then (snapshot.BankBalance or 0) else 0

		if activeApp == "Bank" then
			local balCard = Theme.CreateCard(body, "BalCard", UDim2.new(1, -6, 0, 74), Theme.Colors.NavyElevated)
			balCard.LayoutOrder = 1
			Theme.AddPadding(balCard, 10, 12, 10, 12)
			Theme.CreateLabel({
				Parent = balCard,
				Text = "Cash on Hand: " .. Formatters.Currency(cash),
				Size = UDim2.new(1, 0, 0, 22),
				Color = Theme.Colors.EmeraldGreen,
				Font = Theme.Fonts.Heading,
				TextSize = 14,
			})
			Theme.CreateLabel({
				Parent = balCard,
				Text = "AVERON Bank: " .. Formatters.Currency(bank),
				Size = UDim2.new(1, 0, 0, 22),
				Position = UDim2.fromOffset(0, 26),
				Color = Theme.Colors.ElectricBlue,
				Font = Theme.Fonts.Heading,
				TextSize = 14,
			})

			local depRow = Theme.CreateCard(body, "DepRow", UDim2.new(1, -6, 0, 72), Theme.Colors.NavyElevated)
			depRow.LayoutOrder = 2
			Theme.AddPadding(depRow, 8, 10, 8, 10)
			Theme.CreateLabel({
				Parent = depRow,
				Text = "Deposit Cash to Bank",
				Size = UDim2.new(1, 0, 0, 18),
				Color = Theme.Colors.MutedSlate,
				Font = Theme.Fonts.Subheading,
				TextSize = 11,
			})
			for i, amt in ipairs({ 100, 500, math.floor(cash) }) do
				local lbl = if i == 3 then "All" else ("$" .. tostring(amt))
				Theme.CreateButton({
					Parent = depRow,
					Name = "Dep_" .. tostring(i),
					Text = lbl,
					Size = UDim2.fromOffset(78, 30),
					Position = UDim2.fromOffset((i - 1) * 84, 24),
					Color = Theme.Colors.EmeraldGreen,
					TextColor = Theme.Colors.DeepNavy,
					TextSize = 12,
					OnClick = function()
						if amt > 0 then
							invokeAction(Remotes.Functions.DepositToBank, amt)
						end
					end,
				})
			end

			local witRow = Theme.CreateCard(body, "WitRow", UDim2.new(1, -6, 0, 72), Theme.Colors.NavyElevated)
			witRow.LayoutOrder = 3
			Theme.AddPadding(witRow, 8, 10, 8, 10)
			Theme.CreateLabel({
				Parent = witRow,
				Text = "Withdraw Bank to Cash",
				Size = UDim2.new(1, 0, 0, 18),
				Color = Theme.Colors.MutedSlate,
				Font = Theme.Fonts.Subheading,
				TextSize = 11,
			})
			for i, amt in ipairs({ 100, 500, math.floor(bank) }) do
				local lbl = if i == 3 then "All" else ("$" .. tostring(amt))
				Theme.CreateButton({
					Parent = witRow,
					Name = "Wit_" .. tostring(i),
					Text = lbl,
					Size = UDim2.fromOffset(78, 30),
					Position = UDim2.fromOffset((i - 1) * 84, 24),
					Color = Theme.Colors.ElectricBlue,
					TextColor = Theme.Colors.DeepNavy,
					TextSize = 12,
					OnClick = function()
						if amt > 0 then
							invokeAction(Remotes.Functions.WithdrawFromBank, amt)
						end
					end,
				})
			end
		elseif activeApp == "Housing" then
			local housing = if snapshot then snapshot.Housing else nil
			local currentId = if housing then housing.CurrentHomeId else "starter_apartment"
			local curDef = HousingCatalog.Get(currentId)
			local isOwned = housing ~= nil and housing.OwnedHomes[currentId] == true

			local statusCard = Theme.CreateCard(body, "HomeStatus", UDim2.new(1, -6, 0, 108), Theme.Colors.NavyElevated)
			statusCard.LayoutOrder = 1
			Theme.AddPadding(statusCard, 10, 12, 10, 12)
			Theme.CreateLabel({
				Parent = statusCard,
				Text = "Residence: " .. (if curDef then curDef.Name else "Starter Apartment"),
				Size = UDim2.new(1, 0, 0, 18),
				Color = Theme.Colors.Gold,
				Font = Theme.Fonts.Heading,
				TextSize = 13,
			})
			local rentStatus = if isOwned
				then "Status: OWNED OUTRIGHT ($0 Rent)"
				elseif curDef and curDef.RentPerCycle == 0 then "Status: Free Community Support"
				else string.format(
					"Rent: $%d  •  Due in %s",
					if curDef then curDef.RentPerCycle else 120,
					Formatters.Duration(if snapshot then (snapshot.RentDueInSeconds or 0) else 0)
				)
			Theme.CreateLabel({
				Parent = statusCard,
				Text = rentStatus,
				Size = UDim2.new(1, 0, 0, 16),
				Position = UDim2.fromOffset(0, 22),
				Color = Theme.Colors.ElectricBlue,
				TextSize = 11,
			})

			Theme.CreateButton({
				Parent = statusCard,
				Name = "GoHomeBtn",
				Text = "Go Home",
				Size = UDim2.fromOffset(118, 30),
				Position = UDim2.fromOffset(0, 50),
				Color = Theme.Colors.ElectricBlue,
				TextColor = Theme.Colors.DeepNavy,
				TextSize = 11,
				OnClick = function()
					Remotes.GetEvent(Remotes.Events.TeleportToHome):FireServer()
				end,
			})

			if not isOwned and curDef and curDef.RentPerCycle > 0 then
				Theme.CreateButton({
					Parent = statusCard,
					Name = "PayRentBtn",
					Text = "Pay Rent ($" .. tostring(curDef.RentPerCycle) .. ")",
					Size = UDim2.fromOffset(132, 30),
					Position = UDim2.fromOffset(126, 50),
					Color = Theme.Colors.EmeraldGreen,
					TextColor = Theme.Colors.DeepNavy,
					TextSize = 11,
					OnClick = function()
						invokeAction(Remotes.Functions.PayRent)
					end,
				})
			else
				Theme.CreateButton({
					Parent = statusCard,
					Name = "GrantBtn",
					Text = "Recovery Grant ($250)",
					Size = UDim2.fromOffset(138, 30),
					Position = UDim2.fromOffset(126, 50),
					Color = Theme.Colors.Gold,
					TextColor = Theme.Colors.DeepNavy,
					TextSize = 10,
					OnClick = function()
						invokeAction(Remotes.Functions.ClaimHardshipGrant)
					end,
				})
			end

			for idx, hId in ipairs(HousingCatalog.Order) do
				local hDef = HousingCatalog.Get(hId)
				if not hDef then
					continue
				end
				local owned = housing ~= nil and housing.OwnedHomes[hId] == true
				local isCur = (currentId == hId)
				local card = Theme.CreateCard(body, hId, UDim2.new(1, -6, 0, 82), Theme.Colors.NavyElevated)
				card.LayoutOrder = idx + 1
				Theme.AddPadding(card, 8, 10, 8, 10)

				Theme.CreateLabel({
					Parent = card,
					Text = hDef.Name .. (if isCur then " (Current)" else ""),
					Size = UDim2.new(1, 0, 0, 18),
					Color = if isCur then Theme.Colors.EmeraldGreen else Theme.Colors.CrispWhite,
					Font = Theme.Fonts.Heading,
					TextSize = 12,
				})
				Theme.CreateLabel({
					Parent = card,
					Text = hDef.Description,
					Size = UDim2.new(1, 0, 0, 22),
					Position = UDim2.fromOffset(0, 18),
					Color = Theme.Colors.MutedSlate,
					TextSize = 10,
					Wrapped = true,
				})

				local xPos = 0
				if hDef.CanRent and not isCur then
					local rText = if hDef.RentPerCycle == 0 then "Move In (Free)" else ("Rent $" .. tostring(hDef.RentPerCycle))
					Theme.CreateButton({
						Parent = card,
						Name = "RentBtn",
						Text = rText,
						Size = UDim2.fromOffset(118, 24),
						Position = UDim2.fromOffset(xPos, 44),
						Color = Theme.Colors.ElectricBlue,
						TextColor = Theme.Colors.DeepNavy,
						TextSize = 10,
						OnClick = function()
							invokeAction(Remotes.Functions.RentHousing, hId)
						end,
					})
					xPos += 124
				end
				if hDef.CanBuy and not owned then
					Theme.CreateButton({
						Parent = card,
						Name = "BuyBtn",
						Text = "Buy " .. Formatters.Currency(hDef.BuyPrice),
						Size = UDim2.fromOffset(122, 24),
						Position = UDim2.fromOffset(xPos, 44),
						Color = Theme.Colors.Gold,
						TextColor = Theme.Colors.DeepNavy,
						TextSize = 10,
						OnClick = function()
							invokeAction(Remotes.Functions.BuyHousing, hId)
						end,
					})
				elseif owned and not isCur then
					Theme.CreateButton({
						Parent = card,
						Name = "MoveOwnedBtn",
						Text = "Move In (Owned)",
						Size = UDim2.fromOffset(126, 24),
						Position = UDim2.fromOffset(xPos, 44),
						Color = Theme.Colors.EmeraldGreen,
						TextColor = Theme.Colors.DeepNavy,
						TextSize = 10,
						OnClick = function()
							invokeAction(Remotes.Functions.BuyHousing, hId)
						end,
					})
				end
			end
		elseif activeApp == "Careers" then
			local activeCareerId = if snapshot then snapshot.ActiveCareerId else nil
			local progressMap = if snapshot then snapshot.CareerProgress else {}

			if activeCareerId then
				local cDef = CareerCatalog.GetCareer(activeCareerId)
				local prog = progressMap[activeCareerId]
				if cDef then
					local rIdx = if prog then prog.RankIndex else 1
					local pay = CareerCatalog.GetShiftPay(cDef, rIdx)
					local activeCard = Theme.CreateCard(body, "ActiveCareer", UDim2.new(1, -6, 0, 92), Theme.Colors.NavyElevated)
					activeCard.LayoutOrder = 1
					Theme.AddPadding(activeCard, 10, 12, 10, 12)
					Theme.AddStroke(activeCard, Theme.Colors.Gold, 1.4, 0.2)

					Theme.CreateLabel({
						Parent = activeCard,
						Text = string.format("%s — %s", cDef.Name, cDef.Ranks[rIdx]),
						Size = UDim2.new(1, 0, 0, 18),
						Color = Theme.Colors.Gold,
						Font = Theme.Fonts.Heading,
						TextSize = 13,
					})
					Theme.CreateLabel({
						Parent = activeCard,
						Text = string.format("Shifts Done: %d  •  Shift Pay: $%d", if prog then prog.ShiftsCompleted else 0, pay),
						Size = UDim2.new(1, 0, 0, 16),
						Position = UDim2.fromOffset(0, 20),
						Color = Theme.Colors.EmeraldGreen,
						TextSize = 11,
					})
					Theme.CreateButton({
						Parent = activeCard,
						Name = "WorkShiftBtn",
						Text = string.format("Work Shift (+$%d)", pay),
						Size = UDim2.new(1, 0, 0, 30),
						Position = UDim2.fromOffset(0, 42),
						Color = Theme.Colors.EmeraldGreen,
						TextColor = Theme.Colors.DeepNavy,
						TextSize = 12,
						OnClick = function()
							invokeAction(Remotes.Functions.WorkCareerShift)
						end,
					})
				end
			end

			for idx, cId in ipairs(CareerCatalog.CareerOrder) do
				local cDef = CareerCatalog.GetCareer(cId)
				if not cDef then
					continue
				end
				local isCur = (activeCareerId == cId)
				local prog = progressMap[cId]
				local rIdx = if prog then prog.RankIndex else 1

				local card = Theme.CreateCard(body, cId, UDim2.new(1, -6, 0, 74), Theme.Colors.NavyElevated)
				card.LayoutOrder = idx + 1
				Theme.AddPadding(card, 8, 10, 8, 10)

				Theme.CreateLabel({
					Parent = card,
					Text = cDef.Name .. (if isCur then " (Active)" else ""),
					Size = UDim2.new(0.62, 0, 0, 18),
					Color = if isCur then Theme.Colors.Gold else Theme.Colors.CrispWhite,
					Font = Theme.Fonts.Heading,
					TextSize = 12,
				})
				Theme.CreateLabel({
					Parent = card,
					Text = string.format("%s • $%d/shift", cDef.Ranks[rIdx], CareerCatalog.GetShiftPay(cDef, rIdx)),
					Size = UDim2.new(0.65, 0, 0, 16),
					Position = UDim2.fromOffset(0, 22),
					Color = Theme.Colors.ElectricBlue,
					TextSize = 10,
				})
				if not isCur then
					Theme.CreateButton({
						Parent = card,
						Name = "ApplyBtn",
						Text = "Apply",
						Size = UDim2.fromOffset(78, 30),
						Position = UDim2.new(1, -78, 0, 12),
						Color = Theme.Colors.ElectricBlue,
						TextColor = Theme.Colors.DeepNavy,
						TextSize = 11,
						OnClick = function()
							invokeAction(Remotes.Functions.ApplyCareer, cId)
						end,
					})
				end
			end
		elseif activeApp == "Hustles" then
			local hustleMap = if snapshot then snapshot.SideHustles else {}
			for idx, hId in ipairs(CareerCatalog.SideHustleOrder) do
				local hDef = CareerCatalog.GetSideHustle(hId)
				if not hDef then
					continue
				end
				local save = hustleMap[hId]
				local lvl = if save then save.Level else 1
				local pay = CareerCatalog.GetHustlePayout(hDef, lvl)

				local card = Theme.CreateCard(body, hId, UDim2.new(1, -6, 0, 84), Theme.Colors.NavyElevated)
				card.LayoutOrder = idx
				Theme.AddPadding(card, 8, 10, 8, 10)

				Theme.CreateLabel({
					Parent = card,
					Text = string.format("%s (Lv.%d)", hDef.Name, lvl),
					Size = UDim2.new(1, 0, 0, 18),
					Color = Theme.Colors.Gold,
					Font = Theme.Fonts.Heading,
					TextSize = 12,
				})
				Theme.CreateLabel({
					Parent = card,
					Text = hDef.Description,
					Size = UDim2.new(1, 0, 0, 22),
					Position = UDim2.fromOffset(0, 18),
					Color = Theme.Colors.MutedSlate,
					TextSize = 10,
					Wrapped = true,
				})
				Theme.CreateButton({
					Parent = card,
					Name = "DoHustleBtn",
					Text = string.format("Complete Gig (+$%d)", pay),
					Size = UDim2.new(1, 0, 0, 26),
					Position = UDim2.fromOffset(0, 42),
					Color = Theme.Colors.SubtlePurple,
					TextColor = Theme.Colors.CrispWhite,
					TextSize = 11,
					OnClick = function()
						invokeAction(Remotes.Functions.CompleteSideHustle, hId)
					end,
				})
			end
		elseif activeApp == "GPS" then
			local quickStops = {
				{ Label = "My Residence (Apartment / Home)", Action = function() Remotes.GetEvent(Remotes.Events.TeleportToHome):FireServer() end },
				{ Label = "My Business Plot (Starter Blvd)", Action = function() Remotes.GetEvent(Remotes.Events.TeleportToPlot):FireServer() end },
			}
			for i, stop in ipairs(quickStops) do
				local btn = Theme.CreateButton({
					Parent = body,
					Name = "GPS_Quick_" .. tostring(i),
					Text = stop.Label,
					Size = UDim2.new(1, -6, 0, 36),
					Color = Theme.Colors.ElectricBlue,
					TextColor = Theme.Colors.DeepNavy,
					TextSize = 12,
					OnClick = stop.Action,
				})
				btn.LayoutOrder = i
			end

			local unlocked = if snapshot then snapshot.UnlockedDistricts else { starter_district = true }
			for idx, dId in ipairs(DistrictCatalog.Order) do
				local dDef = DistrictCatalog.Get(dId)
				if dDef and unlocked[dId] then
					local btn = Theme.CreateButton({
						Parent = body,
						Name = "GPS_" .. dId,
						Text = "District: " .. dDef.Name,
						Size = UDim2.new(1, -6, 0, 34),
						Color = Theme.Colors.NavyElevated,
						TextColor = Theme.Colors.CrispWhite,
						TextSize = 12,
						OnClick = function()
							if dId == "starter_district" then
								Remotes.GetEvent(Remotes.Events.TeleportToPlot):FireServer()
							else
								Remotes.GetEvent(Remotes.Events.TeleportToDistrict):FireServer(dId)
							end
						end,
					})
					btn.LayoutOrder = idx + 10
				end
			end
		elseif activeApp == "Stocks" then
			local function renderStocks(ticker: string?)
				task.spawn(function()
					StockExchangeApp.Render(body, ticker, renderStocks)
				end)
			end
			renderStocks(nil)
		elseif activeApp == "Biz Ops" then
			local function renderOps()
				task.spawn(function()
					BusinessOpsApp.Render(body, renderOps)
				end)
			end
			renderOps()
		elseif activeApp == "Family" then
			local function renderFamily(npcId: string?)
				task.spawn(function()
					RelationshipsApp.Render(body, npcId, renderFamily, nil)
				end)
			end
			renderFamily(nil)
		elseif activeApp == "Shop" or activeApp == "Delivery" or activeApp == "Inventory" then
			local mode = activeApp
			local function renderShop()
				task.spawn(function()
					ShopDeliveryApp.Render(body, mode, renderShop)
				end)
			end
			renderShop()
		elseif activeApp == "Ledger" or activeApp == "News" or activeApp == "Calendar" or activeApp == "Worlds" or activeApp == "Settings" then
			local mode = activeApp
			local function renderHub()
				task.spawn(function()
					ProfileHubApp.Render(body, mode, renderHub)
				end)
			end
			renderHub()
		else
			for _, custom in ipairs(_customApps) do
				if custom.Name == activeApp then
					local function renderCustom()
						task.spawn(function()
							custom.Render(body, renderCustom)
						end)
					end
					renderCustom()
					break
				end
			end
		end
	end

	local onDemandApps: { [string]: boolean } = {
		Stocks = true,
		["Biz Ops"] = true,
		Family = true,
		Shop = true,
		Delivery = true,
		Inventory = true,
		Ledger = true,
		News = true,
		Calendar = true,
		Worlds = true,
		Settings = true,
	}

	ClientState.Changed:Connect(function(snap)
		balanceMini.Text = "Bank: " .. Formatters.Currency(snap.BankBalance or 0)
		-- Avoid re-invoking on-demand RemoteFunction apps on every 1s HUD tick
		if phone.Visible and not onDemandApps[activeApp] then
			renderApp(snap)
		end
	end)

	-- Live 15s ASX tick refresh when Stocks app is open
	Remotes.GetEvent(Remotes.Events.StockMarketUpdated).OnClientEvent:Connect(function()
		if phone.Visible and activeApp == "Stocks" then
			renderApp(ClientState.Get())
		end
	end)

	-- Live Business Challenge alert refresh when Biz Ops app is open
	Remotes.GetEvent(Remotes.Events.BusinessChallengeAlert).OnClientEvent:Connect(function()
		if phone.Visible and activeApp == "Biz Ops" then
			renderApp(ClientState.Get())
		end
	end)

	-- In-world NPC ProximityPrompt -> opens Smartphone directly to that NPC!
	Remotes.GetEvent(Remotes.Events.NpcPromptInteract).OnClientEvent:Connect(function(npcId: string)
		AudioController.Play("click")
		phone.Visible = true
		activeApp = "Family"
		backBtn.Visible = true
		appTitle.Position = UDim2.fromOffset(74, 0)
		appTitle.Text = "Family"
		clearBody()
		local list = Instance.new("UIListLayout")
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Padding = UDim.new(0, 8)
		list.Parent = body
		local function renderFamily(selectedId: string?)
			task.spawn(function()
				RelationshipsApp.Render(body, selectedId, renderFamily, nil)
			end)
		end
		renderFamily(npcId)
	end)

	local function toggle()
		AudioController.Play("click")
		phone.Visible = not phone.Visible
		if phone.Visible then
			renderApp(ClientState.Get())
			phone.Position = UDim2.new(1, -16, 1, -54)
			TweenService:Create(
				phone,
				TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Position = UDim2.new(1, -16, 1, -82) }
			):Play()
		end
	end

	return {
		Toggle = toggle,
		IsOpen = function()
			return phone.Visible
		end,
	}
end

return SmartphoneUI
