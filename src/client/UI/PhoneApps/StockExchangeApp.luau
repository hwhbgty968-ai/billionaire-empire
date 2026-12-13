--!strict
--[[
	StockExchangeApp.luau
	Modular AVERON Smartphone app for the AVERON Stock Exchange (ASX).
	Displays 10 fictional companies, 30-point price history sparkline charts,
	financial reports, Market Buy/Sell, Limit Orders, Dividends, Portfolio P&L, and ASX News.
	All trading uses fictional in-game currency only.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Formatters = require(ReplicatedStorage.Shared.Utils.Formatters)
local Remotes = require(ReplicatedStorage.Shared.Network.Remotes)

local Theme = require(script.Parent.Parent.Theme)
local AudioController = require(script.Parent.Parent.Parent.Controllers.AudioController)

local StockExchangeApp = {}

local function clearList(container: ScrollingFrame)
	for _, child in ipairs(container:GetChildren()) do
		if not child:IsA("UIListLayout") and not child:IsA("UIPadding") then
			child:Destroy()
		end
	end
end

function StockExchangeApp.Render(scroll: ScrollingFrame, selectedTicker: string?, onSelectTicker: (string?) -> ())
	clearList(scroll)

	local ok, overview = pcall(function()
		return Remotes.GetFunction(Remotes.Functions.GetMarketOverview):InvokeServer()
	end)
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

	-- Portfolio Summary Card
	local sumCard = Theme.CreateCard(scroll, "AsxSummary", UDim2.new(1, 0, 0, 74), Theme.Colors.NavySurface)
	sumCard.LayoutOrder = 1
	Theme.AddPadding(sumCard, 8, 8, 10, 10)
	Theme.CreateLabel({
		Parent = sumCard,
		Text = "ASX Portfolio: " .. Formatters.Currency(portfolioValue),
		Size = UDim2.new(1, 0, 0, 20),
		Color = Theme.Colors.Gold,
		Font = Theme.Fonts.Heading,
		TextSize = 13,
	})
	Theme.CreateLabel({
		Parent = sumCard,
		Text = string.format("Realized P&L: %s | Dividends: %s", Formatters.Currency(realizedPnL), Formatters.Currency(totalDivs)),
		Size = UDim2.new(1, 0, 0, 16),
		Position = UDim2.fromOffset(0, 22),
		Color = Theme.Colors.EmeraldGreen,
		Font = Theme.Fonts.Body,
		TextSize = 11,
	})
	Theme.CreateLabel({
		Parent = sumCard,
		Text = "Fictional in-game currency only. Prices rise & fall (0.5% fee).",
		Size = UDim2.new(1, 0, 0, 16),
		Position = UDim2.fromOffset(0, 42),
		Color = Theme.Colors.MutedSlate,
		Font = Theme.Fonts.Body,
		TextSize = 10,
	})

	-- Selected Stock Detail View (Chart + Trade + Report)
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

			local det = Theme.CreateCard(scroll, "StockDetail", UDim2.new(1, 0, 0, 255), Theme.Colors.NavySurface)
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

			Theme.CreateLabel({
				Parent = det,
				Text = string.format("Owned: %d shares (Avg: $%.2f) | Vol: %d", ownedShares, avgCost, stock.Volume or 0),
				Size = UDim2.new(1, 0, 0, 16),
				Position = UDim2.fromOffset(0, 104),
				Color = Theme.Colors.CrispWhite,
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

			local function bindTrade(btn: TextButton, fnName: string, qty: number)
				btn.MouseButton1Click:Connect(function()
					AudioController.Play("click")
					local res = Remotes.GetFunction(fnName):InvokeServer(stock.Ticker, qty)
					if res and res.Success then
						AudioController.Play("success")
					else
						AudioController.Play("error")
					end
					onSelectTicker(stock.Ticker)
				end)
			end

			local b1 = Theme.CreateButton({ Parent = det, Name = "Buy1", Text = "Buy 1", Size = UDim2.new(0.24, -3, 0, 28), Position = UDim2.new(0, 0, 0, 170), Color = Theme.Colors.EmeraldGreen, TextColor = Theme.Colors.DeepNavy, TextSize = 11 })
			local b10 = Theme.CreateButton({ Parent = det, Name = "Buy10", Text = "Buy 10", Size = UDim2.new(0.24, -3, 0, 28), Position = UDim2.new(0.25, 0, 0, 170), Color = Theme.Colors.ElectricBlue, TextColor = Theme.Colors.DeepNavy, TextSize = 11 })
			local s1 = Theme.CreateButton({ Parent = det, Name = "Sell1", Text = "Sell 1", Size = UDim2.new(0.24, -3, 0, 28), Position = UDim2.new(0.50, 0, 0, 170), Color = Theme.Colors.Gold, TextColor = Theme.Colors.DeepNavy, TextSize = 11 })
			local s10 = Theme.CreateButton({ Parent = det, Name = "Sell10", Text = "Sell 10", Size = UDim2.new(0.24, -3, 0, 28), Position = UDim2.new(0.75, 0, 0, 170), Color = Theme.Colors.DangerRed, TextColor = Theme.Colors.CrispWhite, TextSize = 11 })
			bindTrade(b1, Remotes.Functions.BuyStock, 1)
			bindTrade(b10, Remotes.Functions.BuyStock, 10)
			bindTrade(s1, Remotes.Functions.SellStock, 1)
			bindTrade(s10, Remotes.Functions.SellStock, 10)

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
				Remotes.GetFunction(Remotes.Functions.PlaceLimitOrder):InvokeServer(stock.Ticker, "buy", 5, dipTarget)
				onSelectTicker(stock.Ticker)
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
				Remotes.GetFunction(Remotes.Functions.PlaceLimitOrder):InvokeServer(stock.Ticker, "sell", 5, gainTarget)
				onSelectTicker(stock.Ticker)
			end)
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
