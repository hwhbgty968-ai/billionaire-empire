--!strict
--[[
	StockExchangeApp.luau
	Modular AVERON Smartphone app for the AVERON Stock Exchange (ASX).
	Displays 10 fictional companies, 30-point price history sparkline charts,
	financial reports, Market Buy/Sell, Limit Orders (with cancel), Dividends,
	Portfolio P&L, Buying Power, and ASX News.
	All trading uses fictional in-game currency only.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StockCatalog = require(ReplicatedStorage.Shared.Config.StockCatalog)
local Formatters = require(ReplicatedStorage.Shared.Utils.Formatters)
local Remotes = require(ReplicatedStorage.Shared.Network.Remotes)

local Theme = require(script.Parent.Parent.Theme)
local AudioController = require(script.Parent.Parent.Parent.Controllers.AudioController)
local ClientState = require(script.Parent.Parent.Parent.State.ClientState)

local StockExchangeApp = {}

local _renderSeq = 0
local _tradeBusy = false
local _savedBudgetText = ""
local _lastBudgetMsg = ""

local function clearList(container: ScrollingFrame)
	for _, child in ipairs(container:GetChildren()) do
		if not child:IsA("UIListLayout") and not child:IsA("UIPadding") then
			child:Destroy()
		end
	end
end

local function notifyTradeResult(title: string, ok: boolean, res: any)
	if not ok then
		AudioController.Play("error")
		ClientState.ToastReceived:Fire({
			Title = title,
			Message = "Trade request failed. Please try again.",
			Kind = "error",
		})
		return
	end
	if type(res) == "table" and res.Success then
		AudioController.Play("success")
	else
		AudioController.Play("error")
		local msg = if type(res) == "table" and type(res.Message) == "string" then res.Message else "Order could not be completed."
		ClientState.ToastReceived:Fire({
			Title = title,
			Message = msg,
			Kind = "warning",
		})
	end
end

function StockExchangeApp.Render(scroll: ScrollingFrame, selectedTicker: string?, onSelectTicker: (string?) -> ())
	_renderSeq += 1
	local mySeq = _renderSeq

	-- Fetch BEFORE clearing UI so overlapping refreshes never flash blank or duplicate rows
	local ok, overview = pcall(function()
		return Remotes.GetFunction(Remotes.Functions.GetMarketOverview):InvokeServer()
	end)
	if mySeq ~= _renderSeq or not scroll.Parent then
		return
	end

	clearList(scroll)

	if not ok or type(overview) ~= "table" then
		Theme.CreateLabel({
			Parent = scroll,
			Text = "Unable to load ASX market data.",
			Size = UDim2.new(1, 0, 0, 32),
			Color = Theme.Colors.DangerRed,
			Font = Theme.Fonts.Body,
			TextSize = 12,
		})
		return
	end

	local portfolio = overview.Portfolio
	local portfolioValue = overview.PortfolioValue or 0
	local realizedPnL = if portfolio then (portfolio.RealizedPnL or 0) else 0
	local totalDivs = if portfolio then (portfolio.TotalDividendsEarned or 0) else 0
	local cash = overview.Cash or 0
	local bank = overview.BankBalance or 0
	local buyingPower = cash + bank

	-- Portfolio Summary Card (includes Buying Power so player sees exactly what they can afford)
	local sumCard = Theme.CreateCard(scroll, "AsxSummary", UDim2.new(1, 0, 0, 88), Theme.Colors.NavySurface)
	sumCard.LayoutOrder = 1
	Theme.AddPadding(sumCard, 8, 8, 10, 10)
	Theme.CreateLabel({
		Parent = sumCard,
		Text = "ASX Portfolio: " .. Formatters.Currency(portfolioValue),
		Size = UDim2.new(1, 0, 0, 18),
		Color = Theme.Colors.Gold,
		Font = Theme.Fonts.Heading,
		TextSize = 13,
	})
	Theme.CreateLabel({
		Parent = sumCard,
		Text = string.format("Buying Power: %s (Cash %s + Bank %s)", Formatters.Currency(buyingPower), Formatters.Currency(cash), Formatters.Currency(bank)),
		Size = UDim2.new(1, 0, 0, 16),
		Position = UDim2.fromOffset(0, 20),
		Color = Theme.Colors.ElectricBlue,
		Font = Theme.Fonts.Subheading,
		TextSize = 10,
	})
	Theme.CreateLabel({
		Parent = sumCard,
		Text = string.format("Realized P&L: %s | Dividends: %s", Formatters.Currency(realizedPnL), Formatters.Currency(totalDivs)),
		Size = UDim2.new(1, 0, 0, 16),
		Position = UDim2.fromOffset(0, 38),
		Color = if realizedPnL >= 0 then Theme.Colors.EmeraldGreen else Theme.Colors.DangerRed,
		Font = Theme.Fonts.Body,
		TextSize = 10,
	})
	Theme.CreateLabel({
		Parent = sumCard,
		Text = "Fictional in-game currency only. Prices move every 15s (0.5% fee).",
		Size = UDim2.new(1, 0, 0, 14),
		Position = UDim2.fromOffset(0, 56),
		Color = Theme.Colors.MutedSlate,
		Font = Theme.Fonts.Body,
		TextSize = 9,
	})

	-- Selected Stock Detail View (Chart + Trade + Limit Orders + Report)
	if selectedTicker then
		local stock = nil
		for _, s in ipairs(overview.Stocks or {}) do
			if s.Ticker == selectedTicker then
				stock = s
				break
			end
		end

		if stock then
			local backBtn = Theme.CreateButton({
				Parent = scroll,
				Name = "BackToList",
				Text = "< All 10 ASX Stocks",
				Size = UDim2.new(1, 0, 0, 26),
				Color = Theme.Colors.NavyElevated,
				TextColor = Theme.Colors.CrispWhite,
				TextSize = 11,
			})
			backBtn.LayoutOrder = 2
			backBtn.MouseButton1Click:Connect(function()
				AudioController.Play("click")
				onSelectTicker(nil)
			end)

			local pos = if portfolio and portfolio.Positions then portfolio.Positions[stock.Ticker] else nil
			local ownedShares = if pos then pos.Shares else 0
			local avgCost = if pos then pos.AvgCost else 0

			local det = Theme.CreateCard(scroll, "StockDetail", UDim2.new(1, 0, 0, 332), Theme.Colors.NavySurface)
			det.LayoutOrder = 3
			Theme.AddPadding(det, 8, 8, 10, 10)

			local chgColor = if stock.ChangePct >= 0 then Theme.Colors.EmeraldGreen else Theme.Colors.DangerRed
			local chgSign = if stock.ChangePct >= 0 then "+" else ""

			Theme.CreateLabel({
				Parent = det,
				Text = string.format("%s — $%.2f (%s%.1f%%)", stock.Ticker, stock.Price, chgSign, stock.ChangePct),
				Size = UDim2.new(1, 0, 0, 20),
				Color = chgColor,
				Font = Theme.Fonts.Heading,
				TextSize = 14,
			})
			Theme.CreateLabel({
				Parent = det,
				Text = string.format("%s | %s | Risk: %s | Div: %.2f%%", stock.Name, stock.Sector, stock.RiskLabel, stock.DividendYieldPct),
				Size = UDim2.new(1, 0, 0, 16),
				Position = UDim2.fromOffset(0, 21),
				Color = Theme.Colors.MutedSlate,
				Font = Theme.Fonts.Body,
				TextSize = 10,
			})

			-- Lightweight 30-point sparkline chart (pure UI Frames)
			local chartBox = Instance.new("Frame")
			chartBox.Name = "SparklineChart"
			chartBox.Size = UDim2.new(1, 0, 0, 56)
			chartBox.Position = UDim2.fromOffset(0, 42)
			chartBox.BackgroundColor3 = Theme.Colors.DeepNavy
			chartBox.BorderSizePixel = 0
			chartBox.Parent = det
			Theme.AddCorner(chartBox, 6)
			Theme.AddPadding(chartBox, 4, 4, 4, 4)

			local hist = stock.History or {}
			local minP, maxP = math.huge, -math.huge
			for _, v in ipairs(hist) do
				if v < minP then minP = v end
				if v > maxP then maxP = v end
			end
			local span = math.max(0.01, maxP - minP)
			local count = math.max(1, #hist)
			local barScaleW = 1 / count
			for i, v in ipairs(hist) do
				local normH = math.clamp((v - minP) / span, 0.12, 1.0)
				local bar = Instance.new("Frame")
				bar.Size = UDim2.new(barScaleW * 0.82, 0, normH, 0)
				bar.Position = UDim2.new((i - 1) * barScaleW, 0, 1 - normH, 0)
				bar.BackgroundColor3 = chgColor
				bar.BorderSizePixel = 0
				bar.Parent = chartBox
			end

			local unrealized = if ownedShares > 0 then (stock.Price - avgCost) * ownedShares else 0
			local unrealizedSign = if unrealized >= 0 then "+" else "-"
			local ownedText = if ownedShares > 0
				then string.format("Owned: %d (Avg $%.2f) | P&L: %s$%.2f", ownedShares, avgCost, unrealizedSign, math.abs(unrealized))
				else string.format("Owned: 0 shares | Vol: %d", stock.Volume or 0)

			Theme.CreateLabel({
				Parent = det,
				Text = ownedText,
				Size = UDim2.new(1, 0, 0, 16),
				Position = UDim2.fromOffset(0, 104),
				Color = if ownedShares > 0 then (if unrealized >= 0 then Theme.Colors.EmeraldGreen else Theme.Colors.DangerRed) else Theme.Colors.CrispWhite,
				Font = Theme.Fonts.Subheading,
				TextSize = 11,
			})

			-- Financial Report Summary
			Theme.CreateLabel({
				Parent = det,
				Text = string.format("Qtr Rev: $%dM | Profit: $%dM | Debt: $%dM | Mgmt: %d/10", stock.LastRevenueM, stock.LastProfitM, stock.BaseDebtM, stock.ManagementRating),
				Size = UDim2.new(1, 0, 0, 16),
				Position = UDim2.fromOffset(0, 122),
				Color = Theme.Colors.ElectricBlue,
				Font = Theme.Fonts.Body,
				TextSize = 10,
			})
			Theme.CreateLabel({
				Parent = det,
				Text = stock.LastEarningsText or "",
				Size = UDim2.new(1, 0, 0, 26),
				Position = UDim2.fromOffset(0, 138),
				Color = Theme.Colors.MutedSlate,
				Font = Theme.Fonts.Body,
				TextSize = 10,
				Wrapped = true,
			})

			local function runTrade(title: string, fnName: string, ...: any)
				if _tradeBusy then
					return
				end
				_tradeBusy = true
				local args = { ... }
				task.spawn(function()
					local callOk, res = pcall(function()
						return Remotes.GetFunction(fnName):InvokeServer(table.unpack(args))
					end)
					_tradeBusy = false
					notifyTradeResult(title, callOk, res)
					onSelectTicker(stock.Ticker)
				end)
			end

			local sellAllQty = if ownedShares > 0 then ownedShares else 10
			local sellAllLabel = if ownedShares > 0 then ("Sell All") else "Sell 10"

			local b1 = Theme.CreateButton({ Parent = det, Name = "Buy1", Text = "Buy 1", Size = UDim2.new(0.24, -3, 0, 28), Position = UDim2.new(0, 0, 0, 170), Color = Theme.Colors.EmeraldGreen, TextColor = Theme.Colors.DeepNavy, TextSize = 11 })
			local b10 = Theme.CreateButton({ Parent = det, Name = "Buy10", Text = "Buy 10", Size = UDim2.new(0.24, -3, 0, 28), Position = UDim2.new(0.25, 0, 0, 170), Color = Theme.Colors.ElectricBlue, TextColor = Theme.Colors.DeepNavy, TextSize = 11 })
			local s1 = Theme.CreateButton({ Parent = det, Name = "Sell1", Text = "Sell 1", Size = UDim2.new(0.24, -3, 0, 28), Position = UDim2.new(0.50, 0, 0, 170), Color = Theme.Colors.Gold, TextColor = Theme.Colors.DeepNavy, TextSize = 11 })
			local sAll = Theme.CreateButton({ Parent = det, Name = "SellAll", Text = sellAllLabel, Size = UDim2.new(0.24, -3, 0, 28), Position = UDim2.new(0.75, 0, 0, 170), Color = Theme.Colors.DangerRed, TextColor = Theme.Colors.CrispWhite, TextSize = 11 })
			b1.MouseButton1Click:Connect(function()
				AudioController.Play("click")
				runTrade("ASX Buy", Remotes.Functions.BuyStock, stock.Ticker, 1)
			end)
			b10.MouseButton1Click:Connect(function()
				AudioController.Play("click")
				runTrade("ASX Buy", Remotes.Functions.BuyStock, stock.Ticker, 10)
			end)
			s1.MouseButton1Click:Connect(function()
				AudioController.Play("click")
				runTrade("ASX Sell", Remotes.Functions.SellStock, stock.Ticker, 1)
			end)
			sAll.MouseButton1Click:Connect(function()
				AudioController.Play("click")
				runTrade("ASX Sell", Remotes.Functions.SellStock, stock.Ticker, sellAllQty)
			end)

			-- Quick Limit Buy (-5% dip) & Limit Sell (+5% gain)
			local dipTarget = math.floor(stock.Price * 0.95 * 100 + 0.5) / 100
			local gainTarget = math.floor(stock.Price * 1.05 * 100 + 0.5) / 100
			local limBuy = Theme.CreateButton({
				Parent = det,
				Name = "LimitBuy",
				Text = string.format("Limit Buy 5 @ $%.2f", dipTarget),
				Size = UDim2.new(0.49, -2, 0, 28),
				Position = UDim2.new(0, 0, 0, 206),
				Color = Theme.Colors.NavyElevated,
				TextColor = Theme.Colors.EmeraldGreen,
				TextSize = 10,
			})
			limBuy.MouseButton1Click:Connect(function()
				AudioController.Play("click")
				runTrade("ASX Limit Order", Remotes.Functions.PlaceLimitOrder, stock.Ticker, "buy", 5, dipTarget)
			end)
			local limSell = Theme.CreateButton({
				Parent = det,
				Name = "LimitSell",
				Text = string.format("Limit Sell 5 @ $%.2f", gainTarget),
				Size = UDim2.new(0.49, -2, 0, 28),
				Position = UDim2.new(0.51, 2, 0, 206),
				Color = Theme.Colors.NavyElevated,
				TextColor = Theme.Colors.Gold,
				TextSize = 10,
			})
			limSell.MouseButton1Click:Connect(function()
				AudioController.Play("click")
				runTrade("ASX Limit Order", Remotes.Functions.PlaceLimitOrder, stock.Ticker, "sell", 5, gainTarget)
			end)

			-- Custom Dollar Budget Buy (buys max whole shares within budget & reports exact remainder)
			local budgetBox = Instance.new("TextBox")
			budgetBox.Name = "CustomBudgetBox"
			budgetBox.Size = UDim2.new(0.65, -4, 0, 28)
			budgetBox.Position = UDim2.new(0, 0, 0, 242)
			budgetBox.BackgroundColor3 = Theme.Colors.DeepNavy
			budgetBox.TextColor3 = Theme.Colors.CrispWhite
			budgetBox.PlaceholderText = "Custom $ amount (e.g. 500)"
			budgetBox.PlaceholderColor3 = Theme.Colors.MutedSlate
			budgetBox.Text = _savedBudgetText
			budgetBox.ClearTextOnFocus = false
			budgetBox.Font = Theme.Fonts.Body
			budgetBox.TextSize = 11
			budgetBox.TextXAlignment = Enum.TextXAlignment.Left
			budgetBox.BorderSizePixel = 0
			budgetBox.Parent = det
			Theme.AddCorner(budgetBox, 6)
			Theme.AddPadding(budgetBox, 0, 0, 8, 8)
			Theme.AddStroke(budgetBox, Theme.Colors.ElectricBlue, 1, 0.5)

			local buyBudgetBtn = Theme.CreateButton({
				Parent = det,
				Name = "BuyBudgetBtn",
				Text = "Buy $",
				Size = UDim2.new(0.35, 0, 0, 28),
				Position = UDim2.new(0.65, 2, 0, 242),
				Color = Theme.Colors.EmeraldGreen,
				TextColor = Theme.Colors.DeepNavy,
				TextSize = 11,
			})

			local previewLbl = Theme.CreateLabel({
				Parent = det,
				Name = "BudgetPreview",
				Text = "Enter $ to see max shares & remainder",
				Size = UDim2.new(1, 0, 0, 16),
				Position = UDim2.fromOffset(0, 274),
				Color = Theme.Colors.ElectricBlue,
				Font = Theme.Fonts.Body,
				TextSize = 10,
			})

			local lastResultLbl = Theme.CreateLabel({
				Parent = det,
				Name = "LastBudgetResult",
				Text = _lastBudgetMsg,
				Size = UDim2.new(1, 0, 0, 24),
				Position = UDim2.fromOffset(0, 292),
				Color = Theme.Colors.Gold,
				Font = Theme.Fonts.Subheading,
				TextSize = 9,
				Wrapped = true,
			})

			local function parseBudget(raw: string): number?
				local cleaned = string.gsub(raw, "[%$,%s]", "")
				local n = tonumber(cleaned)
				if n and n == n and n > 0 and n < math.huge then
					return n
				end
				return nil
			end

			local function updateBudgetPreview()
				_savedBudgetText = budgetBox.Text
				local amt = parseBudget(budgetBox.Text)
				if not amt then
					previewLbl.Text = "Enter $ to see max shares & remainder"
					previewLbl.TextColor3 = Theme.Colors.MutedSlate
					return
				end
				local maxSh, estCost, _, estRem = StockCatalog.ComputeMaxSharesForBudget(stock.Price, amt)
				if maxSh <= 0 then
					local oneCost = StockCatalog.ComputeBuyTotal(stock.Price, 1)
					previewLbl.Text = string.format("Needs $%.2f for 1 share · Remainder: $%.2f", oneCost, amt)
					previewLbl.TextColor3 = Theme.Colors.DangerRed
				else
					previewLbl.Text = string.format("Buys %d sh ($%.2f) · Remainder: $%.2f", maxSh, estCost, estRem)
					previewLbl.TextColor3 = Theme.Colors.EmeraldGreen
				end
			end

			budgetBox:GetPropertyChangedSignal("Text"):Connect(updateBudgetPreview)
			updateBudgetPreview()

			buyBudgetBtn.MouseButton1Click:Connect(function()
				AudioController.Play("click")
				local amt = parseBudget(budgetBox.Text)
				if not amt then
					AudioController.Play("error")
					ClientState.ToastReceived:Fire({
						Title = "Custom $ Buy",
						Message = "Enter a valid dollar amount (e.g. 500).",
						Kind = "warning",
					})
					return
				end
				if _tradeBusy then
					return
				end
				_tradeBusy = true
				task.spawn(function()
					local callOk, res = pcall(function()
						return Remotes.GetFunction(Remotes.Functions.BuyStockByBudget):InvokeServer(stock.Ticker, amt)
					end)
					_tradeBusy = false
					if callOk and type(res) == "table" and type(res.Message) == "string" then
						_lastBudgetMsg = res.Message
						if lastResultLbl.Parent then
							lastResultLbl.Text = _lastBudgetMsg
						end
					end
					notifyTradeResult("Custom $ Buy", callOk, res)
					onSelectTicker(stock.Ticker)
				end)
			end)

			-- Show open Limit Orders for this ticker with Cancel buttons
			local openOrders = if portfolio and portfolio.LimitOrders then portfolio.LimitOrders else {}
			local ordLayout = 4
			for _, ord in ipairs(openOrders) do
				if ord.Ticker == stock.Ticker then
					local ordCard = Theme.CreateCard(scroll, "Ord_" .. ord.Id, UDim2.new(1, 0, 0, 34), Theme.Colors.NavyElevated)
					ordCard.LayoutOrder = ordLayout
					ordLayout += 1
					Theme.AddPadding(ordCard, 5, 5, 8, 8)
					Theme.CreateLabel({
						Parent = ordCard,
						Text = string.format("LIMIT %s %d %s @ $%.2f", string.upper(ord.Side), ord.Shares, ord.Ticker, ord.TargetPrice),
						Size = UDim2.new(0.72, 0, 1, 0),
						Color = if ord.Side == "buy" then Theme.Colors.EmeraldGreen else Theme.Colors.Gold,
						Font = Theme.Fonts.Subheading,
						TextSize = 10,
					})
					local cancelBtn = Theme.CreateButton({
						Parent = ordCard,
						Name = "CancelOrdBtn",
						Text = "Cancel",
						Size = UDim2.fromOffset(54, 22),
						Position = UDim2.new(1, -54, 0, 1),
						Color = Theme.Colors.DangerRed,
						TextColor = Theme.Colors.CrispWhite,
						TextSize = 10,
					})
					cancelBtn.MouseButton1Click:Connect(function()
						AudioController.Play("click")
						runTrade("Cancel Order", Remotes.Functions.CancelLimitOrder, ord.Id)
					end)
				end
			end
			return
		end
	end

	-- Ticker List (all 10 companies)
	local orderIdx = 2
	for _, stock in ipairs(overview.Stocks or {}) do
		local pos = if portfolio and portfolio.Positions then portfolio.Positions[stock.Ticker] else nil
		local owned = if pos then pos.Shares else 0
		local chgColor = if stock.ChangePct >= 0 then Theme.Colors.EmeraldGreen else Theme.Colors.DangerRed
		local sign = if stock.ChangePct >= 0 then "+" else ""

		local row = Theme.CreateCard(scroll, "Row_" .. stock.Ticker, UDim2.new(1, 0, 0, 52), Theme.Colors.NavySurface)
		row.LayoutOrder = orderIdx
		orderIdx += 1
		Theme.AddPadding(row, 6, 6, 8, 8)

		Theme.CreateLabel({
			Parent = row,
			Text = string.format("%s · %s", stock.Ticker, stock.Sector),
			Size = UDim2.new(0.62, 0, 0, 18),
			Color = Theme.Colors.CrispWhite,
			Font = Theme.Fonts.Heading,
			TextSize = 12,
		})
		Theme.CreateLabel({
			Parent = row,
			Text = string.format("$%.2f (%s%.1f%%)", stock.Price, sign, stock.ChangePct),
			Size = UDim2.new(0.38, 0, 0, 18),
			Position = UDim2.fromScale(0.62, 0),
			Color = chgColor,
			Font = Theme.Fonts.Heading,
			TextSize = 11,
			XAlign = Enum.TextXAlignment.Right,
		})
		Theme.CreateLabel({
			Parent = row,
			Text = string.format("%s | Owned: %d", stock.Name, owned),
			Size = UDim2.new(0.68, 0, 0, 16),
			Position = UDim2.fromOffset(0, 21),
			Color = Theme.Colors.MutedSlate,
			Font = Theme.Fonts.Body,
			TextSize = 10,
		})

		local tradeBtn = Theme.CreateButton({
			Parent = row,
			Name = "OpenBtn",
			Text = "Trade",
			Size = UDim2.fromOffset(58, 22),
			Position = UDim2.new(1, -58, 0, 18),
			Color = Theme.Colors.ElectricBlue,
			TextColor = Theme.Colors.DeepNavy,
			TextSize = 11,
		})
		tradeBtn.MouseButton1Click:Connect(function()
			AudioController.Play("click")
			onSelectTicker(stock.Ticker)
		end)
	end

	-- Recent ASX / AVERON News
	local newsHeader = Theme.CreateLabel({
		Parent = scroll,
		Text = "AVERON MARKET NEWS",
		Size = UDim2.new(1, 0, 0, 20),
		Color = Theme.Colors.Gold,
		Font = Theme.Fonts.Heading,
		TextSize = 11,
	})
	newsHeader.LayoutOrder = orderIdx
	orderIdx += 1

	for i, item in ipairs(overview.News or {}) do
		if i > 4 then
			break
		end
		local nc = Theme.CreateCard(scroll, "News_" .. tostring(i), UDim2.new(1, 0, 0, 48), Theme.Colors.NavyElevated)
		nc.LayoutOrder = orderIdx
		orderIdx += 1
		Theme.AddPadding(nc, 5, 5, 8, 8)
		Theme.CreateLabel({
			Parent = nc,
			Text = "[" .. item.Category .. "] " .. item.Headline,
			Size = UDim2.new(1, 0, 0, 16),
			Color = Theme.Colors.CrispWhite,
			Font = Theme.Fonts.Subheading,
			TextSize = 11,
		})
		Theme.CreateLabel({
			Parent = nc,
			Text = item.Summary,
			Size = UDim2.new(1, 0, 0, 20),
			Position = UDim2.fromOffset(0, 18),
			Color = Theme.Colors.MutedSlate,
			Font = Theme.Fonts.Body,
			TextSize = 10,
			Wrapped = true,
		})
	end
end

return StockExchangeApp
