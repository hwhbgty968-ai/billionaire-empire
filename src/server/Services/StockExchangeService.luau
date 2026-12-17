--!strict
--[[
	StockExchangeService.luau
	Server-authoritative AVERON Stock Exchange (ASX):
	- 10 fictional companies across 6 sectors (fictional in-game currency only)
	- 15-second market simulation ticks with mean reversion, fundamentals, World Event
	  sector boosts, and bounded player order pressure
	- Quarterly earnings reports, periodic dividend payouts to Bank, Market & Limit Orders
	- 0.5% brokerage fee, strict anti-exploit integer/NaN validation, and portfolio valuation
	  provider for EconomyService.NetWorth
]]

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StockCatalog = require(ReplicatedStorage.Shared.Config.StockCatalog)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)
local Remotes = require(ReplicatedStorage.Shared.Network.Remotes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)
local SecurityService = require(script.Parent.SecurityService)
local EventService = require(script.Parent.EventService)
local NewsService = require(script.Parent.NewsService)

type ActionResult = DataTypes.ActionResult
type PlayerData = DataTypes.PlayerData

type StockRuntime = {
	Price: number,
	OpenPrice: number,
	PrevPrice: number,
	History: { number },
	Volume: number,
	OrderPressure: number, -- Dampened net buy/sell pressure per tick
	LastRevenueM: number,
	LastProfitM: number,
	LastGrowthPct: number,
	LastEarningsText: string,
}

local StockExchangeService = {}

local _stocks: { [string]: StockRuntime } = {}
local _tickCount = 0

local function initStocks()
	for _, ticker in ipairs(StockCatalog.OrderedTickers) do
		local def = StockCatalog.Items[ticker]
		if def and not _stocks[ticker] then
			local hist = {}
			-- Seed 12 subtle opening points so charts render immediately on join
			local p = def.BasePrice
			for i = 1, 12 do
				local drift = (math.random() - 0.5) * def.Volatility * 0.45
				p = StockCatalog.RoundPrice(math.clamp(p * (1 + drift), def.MinPrice, def.MaxPrice))
				hist[i] = p
			end
			_stocks[ticker] = {
				Price = p,
				OpenPrice = hist[1],
				PrevPrice = hist[11],
				History = hist,
				Volume = math.random(1200, 8500),
				OrderPressure = 0,
				LastRevenueM = def.BaseRevenueM,
				LastProfitM = def.BaseProfitM,
				LastGrowthPct = math.random(2, 9),
				LastEarningsText = "Steady quarterly performance matching analyst expectations.",
			}
		end
	end
end

local function recordTrade(data: PlayerData, ticker: string, side: string, shares: number, price: number, total: number)
	table.insert(data.StockPortfolio.RecentTrades, 1, {
		Ticker = ticker,
		Side = side,
		Shares = shares,
		Price = StockCatalog.RoundPrice(price),
		Total = math.floor(total + 0.5),
		Timestamp = os.time(),
	})
	while #data.StockPortfolio.RecentTrades > StockCatalog.MaxTradeHistory do
		table.remove(data.StockPortfolio.RecentTrades)
	end
end

function StockExchangeService.GetPrice(ticker: string): number
	local st = _stocks[ticker]
	if st then
		return st.Price
	end
	local def = StockCatalog.Get(ticker)
	return if def then def.BasePrice else 0
end

function StockExchangeService.ComputePortfolioValue(data: PlayerData): number
	if not data or not data.StockPortfolio or not data.StockPortfolio.Positions then
		return 0
	end
	local total = 0
	for ticker, pos in pairs(data.StockPortfolio.Positions) do
		if pos.Shares > 0 then
			total += pos.Shares * StockExchangeService.GetPrice(ticker)
		end
	end
	return StockCatalog.RoundPrice(total)
end

local function ensurePortfolio(data: PlayerData)
	if not data.StockPortfolio then
		data.StockPortfolio = {
			Positions = {},
			LimitOrders = {},
			Watchlist = {},
			RecentTrades = {},
			RealizedPnL = 0,
			TotalDividendsEarned = 0,
		}
	else
		data.StockPortfolio.Positions = data.StockPortfolio.Positions or {}
		data.StockPortfolio.LimitOrders = data.StockPortfolio.LimitOrders or {}
		data.StockPortfolio.Watchlist = data.StockPortfolio.Watchlist or {}
		data.StockPortfolio.RecentTrades = data.StockPortfolio.RecentTrades or {}
		data.StockPortfolio.RealizedPnL = data.StockPortfolio.RealizedPnL or 0
		data.StockPortfolio.TotalDividendsEarned = data.StockPortfolio.TotalDividendsEarned or 0
	end
end

local function executeBuyInternal(player: Player, ticker: string, shares: number, isLimitFill: boolean): ActionResult
	local def = StockCatalog.Get(ticker)
	local st = _stocks[ticker]
	if not def or not st then
		return { Success = false, Message = "Unknown stock ticker." }
	end
	local data = PlayerDataService.GetData(player)
	if not data then
		return { Success = false, Message = "Profile not loaded." }
	end
	ensurePortfolio(data)

	local existing = data.StockPortfolio.Positions[ticker]
	local currentShares = if existing then existing.Shares else 0
	if currentShares + shares > StockCatalog.MaxSharesPerPosition then
		return { Success = false, Message = "Position limit reached for " .. ticker .. "." }
	end

	local price = st.Price
	local totalCost, fee = StockCatalog.ComputeBuyTotal(price, shares)

	-- Portfolio Exposure Cap: ASX cannot be a 100% all-in wealth shortcut (cap at 60% Net Worth, min $25k allowance)
	local metrics = EconomyService.ComputeMetrics(data)
	local currentPortfolioVal = StockExchangeService.ComputePortfolioValue(data)
	local maxAllowedExposure = math.max(25000, math.floor(metrics.NetWorth * 0.60))
	if currentPortfolioVal + (price * shares) > maxAllowedExposure then
		return {
			Success = false,
			Message = string.format("Risk cap: stock exposure limited to $%d (60%% of Net Worth).", maxAllowedExposure),
		}
	end

	if not EconomyService.SpendFromCashOrBank(player, totalCost) then
		return { Success = false, Message = string.format("Need $%d (Cash or Bank) to buy %d %s.", totalCost, shares, ticker) }
	end

	local now = os.time()
	if existing then
		local prevCostTotal = existing.Shares * existing.AvgCost
		local newShares = existing.Shares + shares
		existing.AvgCost = StockCatalog.RoundPrice((prevCostTotal + (price * shares)) / newShares)
		existing.Shares = newShares
		existing.LastBoughtAt = now
	else
		data.StockPortfolio.Positions[ticker] = {
			Shares = shares,
			AvgCost = price,
			LastBoughtAt = now,
		}
	end

	-- Bounded order pressure (max +/- 0.012 per tick)
	st.Volume += shares
	st.OrderPressure = math.clamp(st.OrderPressure + math.min(0.004, shares * 0.00008), -0.015, 0.015)

	recordTrade(data, ticker, "buy", shares, price, totalCost)
	PlayerDataService.MarkDirty(player)
	EconomyService.SyncLeaderstats(player)
	EconomyService.BroadcastState(player)

	local tag = if isLimitFill then "Limit Buy Filled" else "Stock Purchased"
	EconomyService.SendToast(
		player,
		tag,
		string.format("Bought %d %s @ $%.2f (Fee: $%d).", shares, ticker, price, fee),
		"success"
	)
	return { Success = true, Message = string.format("Bought %d %s @ $%.2f", shares, ticker, price) }
end

local function executeSellInternal(player: Player, ticker: string, shares: number, isLimitFill: boolean): ActionResult
	local def = StockCatalog.Get(ticker)
	local st = _stocks[ticker]
	if not def or not st then
		return { Success = false, Message = "Unknown stock ticker." }
	end
	local data = PlayerDataService.GetData(player)
	if not data then
		return { Success = false, Message = "Profile not loaded." }
	end
	ensurePortfolio(data)

	local pos = data.StockPortfolio.Positions[ticker]
	if not pos or pos.Shares < shares then
		return { Success = false, Message = "Insufficient shares of " .. ticker .. " to sell." }
	end

	local price = st.Price
	local netProceeds, fee = StockCatalog.ComputeSellProceeds(price, shares)
	local costBasis = pos.AvgCost * shares
	local realizedDelta = StockCatalog.RoundPrice(netProceeds - costBasis)

	pos.Shares -= shares
	if pos.Shares <= 0 then
		data.StockPortfolio.Positions[ticker] = nil
	end
	data.StockPortfolio.RealizedPnL = StockCatalog.RoundPrice((data.StockPortfolio.RealizedPnL or 0) + realizedDelta)

	-- Credit sale proceeds directly to Cash on Hand so HUD Cash updates immediately on sell
	EconomyService.AddCash(player, netProceeds, false)
	if realizedDelta > 0 then
		data.LifetimeEarnings += realizedDelta
	end

	st.Volume += shares
	st.OrderPressure = math.clamp(st.OrderPressure - math.min(0.004, shares * 0.00008), -0.015, 0.015)

	recordTrade(data, ticker, "sell", shares, price, netProceeds)
	PlayerDataService.MarkDirty(player)
	EconomyService.SyncLeaderstats(player)
	EconomyService.BroadcastState(player)

	local tag = if isLimitFill then "Limit Sell Filled" else "Stock Sold"
	local pnlSign = if realizedDelta >= 0 then "+" else "-"
	EconomyService.SendToast(
		player,
		tag,
		string.format("Sold %d %s @ $%.2f -> +$%.2f Cash (P&L: %s$%.2f, Fee: $%.2f).", shares, ticker, price, netProceeds, pnlSign, math.abs(realizedDelta), fee),
		"success"
	)
	return { Success = true, Message = string.format("Sold %d %s for $%.2f", shares, ticker, netProceeds) }
end

function StockExchangeService.BuyStock(player: Player, ticker: any, shares: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "StockTrade") then
		return { Success = false, Message = "Trading too fast. Please wait." }
	end
	if not SecurityService.IsValidString(ticker, 10) then
		return { Success = false, Message = "Invalid ticker." }
	end
	if not SecurityService.IsValidPositiveNumber(shares) then
		return { Success = false, Message = "Enter a valid share quantity." }
	end
	local qty = math.floor(shares)
	if qty < 1 or qty > StockCatalog.MaxSharesPerOrder then
		return { Success = false, Message = string.format("Order size must be 1 to %d shares.", StockCatalog.MaxSharesPerOrder) }
	end
	return executeBuyInternal(player, string.upper(ticker), qty, false)
end

function StockExchangeService.BuyStockByBudget(player: Player, ticker: any, budget: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "StockTrade") then
		return { Success = false, Message = "Trading too fast. Please wait." }
	end
	if not SecurityService.IsValidString(ticker, 10) then
		return { Success = false, Message = "Invalid ticker." }
	end
	if not SecurityService.IsValidPositiveNumber(budget) then
		return { Success = false, Message = "Enter a valid positive dollar amount." }
	end

	local tUp = string.upper(ticker)
	local def = StockCatalog.Get(tUp)
	local st = _stocks[tUp]
	if not def or not st then
		return { Success = false, Message = "Unknown stock ticker." }
	end

	local data = PlayerDataService.GetData(player)
	if not data then
		return { Success = false, Message = "Profile not loaded." }
	end
	ensurePortfolio(data)

	local cleanBudget = StockCatalog.RoundPrice(budget)
	local totalAvailable = (data.Cash or 0) + (data.BankBalance or 0)
	local effectiveBudget = math.min(cleanBudget, totalAvailable)
	local oneShareCost = StockCatalog.ComputeBuyTotal(st.Price, 1)

	if totalAvailable < oneShareCost then
		return {
			Success = false,
			Message = string.format("Need at least $%.2f for 1 %s (you have $%.2f). Remainder: $%.2f.", oneShareCost, tUp, totalAvailable, totalAvailable),
		}
	end
	if cleanBudget < oneShareCost then
		return {
			Success = false,
			Message = string.format("$%.2f is not enough for 1 %s (needs $%.2f). Remainder: $%.2f.", cleanBudget, tUp, oneShareCost, cleanBudget),
		}
	end

	local shares = StockCatalog.ComputeMaxSharesForBudget(st.Price, effectiveBudget)

	-- Respect position cap and 60% Net Worth exposure cap cleanly
	local existing = data.StockPortfolio.Positions[tUp]
	local currentShares = if existing then existing.Shares else 0
	local posRoom = math.max(0, StockCatalog.MaxSharesPerPosition - currentShares)
	local metrics = EconomyService.ComputeMetrics(data)
	local currentPortfolioVal = StockExchangeService.ComputePortfolioValue(data)
	local maxAllowedExposure = math.max(25000, math.floor(metrics.NetWorth * 0.60))
	local exposureRoomShares = math.max(0, math.floor((maxAllowedExposure - currentPortfolioVal) / st.Price))

	shares = math.min(shares, posRoom, exposureRoomShares)
	if shares < 1 then
		return {
			Success = false,
			Message = string.format("Risk/position cap reached for %s. Remainder: $%.2f.", tUp, cleanBudget),
		}
	end

	local res = executeBuyInternal(player, tUp, shares, false)
	if not res.Success then
		return res
	end

	local spent, fee = StockCatalog.ComputeBuyTotal(st.Price, shares)
	local budgetRemainder = StockCatalog.RoundPrice(math.max(0, cleanBudget - spent))
	local msg = string.format(
		"Bought %d %s for $%.2f (Fee: $%.2f) · Remainder: $%.2f",
		shares,
		tUp,
		spent,
		fee,
		budgetRemainder
	)
	EconomyService.SendToast(player, "Custom $ Stock Buy", msg, "success")
	return { Success = true, Message = msg }
end

function StockExchangeService.SellStock(player: Player, ticker: any, shares: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "StockTrade") then
		return { Success = false, Message = "Trading too fast. Please wait." }
	end
	if not SecurityService.IsValidString(ticker, 10) then
		return { Success = false, Message = "Invalid ticker." }
	end
	if not SecurityService.IsValidPositiveNumber(shares) then
		return { Success = false, Message = "Enter a valid share quantity." }
	end
	local qty = math.floor(shares)
	if qty < 1 or qty > StockCatalog.MaxSharesPerOrder then
		return { Success = false, Message = string.format("Order size must be 1 to %d shares.", StockCatalog.MaxSharesPerOrder) }
	end
	return executeSellInternal(player, string.upper(ticker), qty, false)
end

function StockExchangeService.PlaceLimitOrder(player: Player, ticker: any, side: any, shares: any, targetPrice: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "StockOrder") then
		return { Success = false, Message = "Please wait a moment." }
	end
	if not SecurityService.IsValidString(ticker, 10) then
		return { Success = false, Message = "Invalid ticker." }
	end
	local tUp = string.upper(ticker)
	local def = StockCatalog.Get(tUp)
	if not def then
		return { Success = false, Message = "Unknown ticker." }
	end
	if side ~= "buy" and side ~= "sell" then
		return { Success = false, Message = "Order side must be buy or sell." }
	end
	if not SecurityService.IsValidPositiveNumber(shares) or not SecurityService.IsValidPositiveNumber(targetPrice) then
		return { Success = false, Message = "Invalid shares or target price." }
	end
	local qty = math.floor(shares)
	if qty < 1 or qty > StockCatalog.MaxSharesPerOrder then
		return { Success = false, Message = "Invalid share count." }
	end
	local tp = StockCatalog.RoundPrice(targetPrice)
	if tp < def.MinPrice or tp > def.MaxPrice then
		return { Success = false, Message = string.format("Target price must be between $%.2f and $%.2f.", def.MinPrice, def.MaxPrice) }
	end

	local data = PlayerDataService.GetData(player)
	if not data then
		return { Success = false, Message = "Profile not loaded." }
	end
	ensurePortfolio(data)
	if #data.StockPortfolio.LimitOrders >= StockCatalog.MaxOpenLimitOrders then
		return { Success = false, Message = "Max open limit orders reached (10)." }
	end
	if side == "sell" then
		local pos = data.StockPortfolio.Positions[tUp]
		if not pos or pos.Shares < qty then
			return { Success = false, Message = "You must own enough shares to place a limit sell." }
		end
	end

	local orderId = "ORD_" .. string.sub(HttpService:GenerateGUID(false), 1, 8)
	table.insert(data.StockPortfolio.LimitOrders, {
		Id = orderId,
		Ticker = tUp,
		Side = side,
		Shares = qty,
		TargetPrice = tp,
		CreatedAt = os.time(),
	})
	PlayerDataService.MarkDirty(player)
	EconomyService.SendToast(
		player,
		"Limit Order Placed",
		string.format("%s %d %s @ $%.2f", string.upper(side), qty, tUp, tp),
		"info"
	)
	return { Success = true, Message = "Limit order placed." }
end

function StockExchangeService.CancelLimitOrder(player: Player, orderId: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "StockOrder") then
		return { Success = false, Message = "Please wait." }
	end
	if not SecurityService.IsValidString(orderId, 40) then
		return { Success = false, Message = "Invalid order ID." }
	end
	local data = PlayerDataService.GetData(player)
	if not data then
		return { Success = false, Message = "Profile not loaded." }
	end
	ensurePortfolio(data)
	for i, ord in ipairs(data.StockPortfolio.LimitOrders) do
		if ord.Id == orderId then
			table.remove(data.StockPortfolio.LimitOrders, i)
			PlayerDataService.MarkDirty(player)
			return { Success = true, Message = "Limit order cancelled." }
		end
	end
	return { Success = false, Message = "Order not found." }
end

function StockExchangeService.ToggleWatchlist(player: Player, ticker: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "StockOrder") then
		return { Success = false, Message = "Please wait." }
	end
	if not SecurityService.IsValidString(ticker, 10) then
		return { Success = false, Message = "Invalid ticker." }
	end
	local tUp = string.upper(ticker)
	if not StockCatalog.Get(tUp) then
		return { Success = false, Message = "Unknown ticker." }
	end
	local data = PlayerDataService.GetData(player)
	if not data then
		return { Success = false, Message = "Profile not loaded." }
	end
	ensurePortfolio(data)
	if data.StockPortfolio.Watchlist[tUp] then
		data.StockPortfolio.Watchlist[tUp] = nil
	else
		data.StockPortfolio.Watchlist[tUp] = true
	end
	PlayerDataService.MarkDirty(player)
	return { Success = true, Message = "Watchlist updated." }
end

function StockExchangeService.GetMarketOverview(player: Player): any
	local data = PlayerDataService.GetData(player)
	if data then
		ensurePortfolio(data)
	end
	local stocksList = {}
	for _, ticker in ipairs(StockCatalog.OrderedTickers) do
		local def = StockCatalog.Items[ticker]
		local st = _stocks[ticker]
		if def and st then
			local changePct = if st.OpenPrice > 0 then math.floor(((st.Price - st.OpenPrice) / st.OpenPrice) * 1000 + 0.5) / 10 else 0
			table.insert(stocksList, {
				Ticker = ticker,
				Name = def.Name,
				Sector = def.Sector,
				Description = def.Description,
				Price = st.Price,
				PrevPrice = st.PrevPrice,
				ChangePct = changePct,
				RiskLabel = def.RiskLabel,
				DividendYieldPct = def.DividendYieldPct,
				Volume = st.Volume,
				History = st.History,
				LastRevenueM = st.LastRevenueM,
				LastProfitM = st.LastProfitM,
				BaseDebtM = def.BaseDebtM,
				LastGrowthPct = st.LastGrowthPct,
				ManagementRating = def.ManagementRating,
				LastEarningsText = st.LastEarningsText,
			})
		end
	end

	local portfolioValue = if data then StockExchangeService.ComputePortfolioValue(data) else 0
	return {
		Stocks = stocksList,
		Portfolio = if data then data.StockPortfolio else nil,
		PortfolioValue = portfolioValue,
		Cash = if data then (data.Cash or 0) else 0,
		BankBalance = if data then (data.BankBalance or 0) else 0,
		BrokerageFeePct = StockCatalog.BrokerageFeeRate * 100,
		News = NewsService.GetFeed(),
	}
end

local function processLimitOrders()
	for _, player in ipairs(Players:GetPlayers()) do
		local data = PlayerDataService.GetData(player)
		if data and data.StockPortfolio and #data.StockPortfolio.LimitOrders > 0 then
			local remaining = {}
			for _, ord in ipairs(data.StockPortfolio.LimitOrders) do
				local curPrice = StockExchangeService.GetPrice(ord.Ticker)
				local triggered = false
				if ord.Side == "buy" and curPrice <= ord.TargetPrice then
					local res = executeBuyInternal(player, ord.Ticker, ord.Shares, true)
					triggered = res.Success
				elseif ord.Side == "sell" and curPrice >= ord.TargetPrice then
					local res = executeSellInternal(player, ord.Ticker, ord.Shares, true)
					triggered = res.Success
				end
				if not triggered then
					table.insert(remaining, ord)
				end
			end
			data.StockPortfolio.LimitOrders = remaining
		end
	end
end

local function distributeDividends()
	local now = os.time()
	for _, player in ipairs(Players:GetPlayers()) do
		local data = PlayerDataService.GetData(player)
		if data and data.StockPortfolio then
			local totalDiv = 0
			for ticker, pos in pairs(data.StockPortfolio.Positions) do
				local def = StockCatalog.Get(ticker)
				-- Anti-exploit: must hold position at least 120s to qualify for dividend payout
				local heldSec = now - (pos.LastBoughtAt or 0)
				if def and def.DividendYieldPct > 0 and pos.Shares > 0 and heldSec >= 120 then
					local payout = math.floor(pos.Shares * StockExchangeService.GetPrice(ticker) * (def.DividendYieldPct / 100) + 0.5)
					if payout > 0 then
						totalDiv += payout
						recordTrade(data, ticker, "dividend", pos.Shares, StockExchangeService.GetPrice(ticker), payout)
					end
				end
			end
			if totalDiv > 0 then
				data.BankBalance = math.min(data.BankBalance + totalDiv, 1e15)
				data.LifetimeEarnings += totalDiv
				data.StockPortfolio.TotalDividendsEarned += totalDiv
				PlayerDataService.MarkDirty(player)
				EconomyService.SyncLeaderstats(player)
				EconomyService.BroadcastState(player)
				EconomyService.SendToast(
					player,
					"ASX Dividend Payout",
					string.format("Received $%d in stock dividends directly into your Bank Account!", totalDiv),
					"success"
				)
			end
		end
	end
end

local function runEarningsReport()
	local pickIdx = math.random(1, #StockCatalog.OrderedTickers)
	local ticker = StockCatalog.OrderedTickers[pickIdx]
	local def = StockCatalog.Items[ticker]
	local st = _stocks[ticker]
	if not def or not st then
		return
	end

	-- Unbiased two-way earnings risk (-12% to +12%)
	local surprise = (math.random() - 0.50) * 0.24
	st.LastRevenueM = math.max(10, math.floor(def.BaseRevenueM * (1 + surprise) + 0.5))
	st.LastProfitM = math.floor(def.BaseProfitM * (1 + surprise * 1.4) + 0.5)
	st.LastGrowthPct = math.floor(surprise * 100 + 0.5)

	local priceShock = math.clamp(surprise * 0.45, -0.09, 0.11)
	st.PrevPrice = st.Price
	st.Price = StockCatalog.RoundPrice(math.clamp(st.Price * (1 + priceShock), def.MinPrice, def.MaxPrice))

	if surprise >= 0.03 then
		st.LastEarningsText = string.format("Beat estimates! Revenue $%dM, Profit $%dM.", st.LastRevenueM, st.LastProfitM)
		NewsService.Publish("Market", ticker .. " Beats Quarterly Earnings", def.Name .. " posted $" .. tostring(st.LastRevenueM) .. "M revenue and strong margins.")
	elseif surprise <= -0.03 then
		st.LastEarningsText = string.format("Missed outlook. Revenue $%dM, Profit $%dM.", st.LastRevenueM, st.LastProfitM)
		NewsService.Publish("Market", ticker .. " Reports Softer Quarter", def.Name .. " revenue dipped to $" .. tostring(st.LastRevenueM) .. "M amid sector headwinds.")
	else
		st.LastEarningsText = string.format("In-line quarter: Revenue $%dM, Profit $%dM.", st.LastRevenueM, st.LastProfitM)
		NewsService.Publish("Market", ticker .. " Delivers In-Line Results", def.Name .. " maintained steady margins with $" .. tostring(st.LastProfitM) .. "M net profit.")
	end
end

local function stepMarketTick()
	_tickCount += 1
	local activeEventId = EventService.GetActiveEventId()
	local _, _, marketIdx = EventService.GetWorldModifiers()
	local macroDrift = (marketIdx - 1.0) * 0.015

	local compactSummary: { [string]: { Price: number, ChangePct: number } } = {}

	for _, ticker in ipairs(StockCatalog.OrderedTickers) do
		local def = StockCatalog.Items[ticker]
		local st = _stocks[ticker]
		if def and st then
			local eventBoost = 0
			if activeEventId then
				for _, linkedId in ipairs(def.LinkedEventIds) do
					if linkedId == activeEventId then
						eventBoost = 0.012
						break
					end
				end
			end

			-- Mean reversion gently pulls extreme outliers back toward fundamentals
			local reversion = ((def.BasePrice - st.Price) / def.BasePrice) * 0.025
			local noise = (math.random() - 0.5) * 2 * def.Volatility
			local deltaPct = math.clamp(noise + macroDrift + eventBoost + reversion + st.OrderPressure, -0.10, 0.10)

			st.PrevPrice = st.Price
			st.Price = StockCatalog.RoundPrice(math.clamp(st.Price * (1 + deltaPct), def.MinPrice, def.MaxPrice))
			st.OrderPressure *= 0.35
			st.Volume += math.random(80, 900)

			table.insert(st.History, st.Price)
			while #st.History > StockCatalog.HistoryLength do
				table.remove(st.History, 1)
			end

			local chgPct = if st.OpenPrice > 0 then math.floor(((st.Price - st.OpenPrice) / st.OpenPrice) * 1000 + 0.5) / 10 else 0
			compactSummary[ticker] = {
				Price = st.Price,
				ChangePct = chgPct,
			}
		end
	end

	if _tickCount % StockCatalog.EarningsIntervalTicks == 0 then
		runEarningsReport()
	end

	processLimitOrders()

	if _tickCount % StockCatalog.DividendIntervalTicks == 0 then
		distributeDividends()
	end

	-- Live-update Net Worth & leaderstats for every player holding stock positions
	for _, player in ipairs(Players:GetPlayers()) do
		local data = PlayerDataService.GetData(player)
		if data and data.StockPortfolio and data.StockPortfolio.Positions and next(data.StockPortfolio.Positions) ~= nil then
			EconomyService.SyncLeaderstats(player)
			EconomyService.BroadcastState(player)
		end
	end

	local marketEv = Remotes.GetEvent(Remotes.Events.StockMarketUpdated)
	marketEv:FireAllClients(compactSummary)
end

function StockExchangeService.Init()
	initStocks()
	EconomyService.SetPortfolioValuationProvider(StockExchangeService.ComputePortfolioValue)

	task.spawn(function()
		while true do
			task.wait(StockCatalog.TickIntervalSeconds)
			stepMarketTick()
		end
	end)
end

return StockExchangeService
