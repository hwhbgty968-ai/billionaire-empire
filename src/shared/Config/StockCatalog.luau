--!strict
--[[
	StockCatalog.luau
	Fictional AVERON Stock Exchange (ASX) catalog: 10 companies across 6 sectors,
	fundamentals, volatility profiles, dividend yields, and deterministic trade/fee math.
	100% fictional in-game currency only — zero real-money trading or Robux involvement.
]]

export type StockDef = {
	Ticker: string,
	Name: string,
	Sector: string, -- "Technology" | "Retail" | "Hospitality" | "Energy" | "Industrial" | "Finance"
	Description: string,
	BasePrice: number,
	MinPrice: number,
	MaxPrice: number,
	Volatility: number, -- Per-tick std-like swing factor (0.015 .. 0.065)
	RiskLabel: string, -- "Low" | "Moderate" | "High"
	DividendYieldPct: number, -- Periodic dividend % of share price (0 if growth stock)
	BaseRevenueM: number, -- Simulated quarterly revenue ($M)
	BaseProfitM: number, -- Simulated quarterly net profit ($M)
	BaseDebtM: number, -- Simulated debt ($M)
	ManagementRating: number, -- 1..10
	LinkedEventIds: { string }, -- EventService IDs that boost this sector
}

local StockCatalog = {}

StockCatalog.BrokerageFeeRate = 0.005 -- 0.5% fee prevents zero-cost spam & exploits
StockCatalog.TickIntervalSeconds = 15 -- Market price update cadence
StockCatalog.DividendIntervalTicks = 12 -- Pays dividends every ~3 minutes (12 ticks)
StockCatalog.EarningsIntervalTicks = 16 -- Financial report every ~4 minutes
StockCatalog.HistoryLength = 30 -- Rolling 30-point chart history
StockCatalog.MaxSharesPerOrder = 10000
StockCatalog.MaxSharesPerPosition = 250000
StockCatalog.MaxOpenLimitOrders = 10
StockCatalog.MaxTradeHistory = 20

StockCatalog.Items = {
	AVRN = {
		Ticker = "AVRN",
		Name = "Averon Cloud Systems",
		Sector = "Technology",
		Description = "Enterprise cloud infrastructure and citywide digital backbone.",
		BasePrice = 142.0,
		MinPrice = 40.0,
		MaxPrice = 600.0,
		Volatility = 0.042,
		RiskLabel = "Moderate",
		DividendYieldPct = 0.25,
		BaseRevenueM = 480,
		BaseProfitM = 96,
		BaseDebtM = 110,
		ManagementRating = 9,
		LinkedEventIds = { "global_exhibition" },
	},
	QBIT = {
		Ticker = "QBIT",
		Name = "Quantum Pulse Labs",
		Sector = "Technology",
		Description = "High-growth semiconductor and next-gen compute R&D.",
		BasePrice = 88.0,
		MinPrice = 18.0,
		MaxPrice = 480.0,
		Volatility = 0.062,
		RiskLabel = "High",
		DividendYieldPct = 0,
		BaseRevenueM = 190,
		BaseProfitM = 28,
		BaseDebtM = 95,
		ManagementRating = 7,
		LinkedEventIds = { "global_exhibition", "celebrity_visit" },
	},
	MKTZ = {
		Ticker = "MKTZ",
		Name = "MetroMart Holdings",
		Sector = "Retail",
		Description = "Everyday retail supermarkets and logistics hubs across AVERON.",
		BasePrice = 64.0,
		MinPrice = 25.0,
		MaxPrice = 220.0,
		Volatility = 0.022,
		RiskLabel = "Low",
		DividendYieldPct = 0.75,
		BaseRevenueM = 620,
		BaseProfitM = 58,
		BaseDebtM = 160,
		ManagementRating = 8,
		LinkedEventIds = { "customer_rush", "city_festival" },
	},
	LUXE = {
		Ticker = "LUXE",
		Name = "Sovereign Luxury Group",
		Sector = "Retail",
		Description = "Designer fashion, watches, and waterfront flagship boutiques.",
		BasePrice = 215.0,
		MinPrice = 65.0,
		MaxPrice = 850.0,
		Volatility = 0.048,
		RiskLabel = "Moderate",
		DividendYieldPct = 0.40,
		BaseRevenueM = 310,
		BaseProfitM = 74,
		BaseDebtM = 80,
		ManagementRating = 8,
		LinkedEventIds = { "seasonal_gala", "celebrity_visit" },
	},
	DINE = {
		Ticker = "DINE",
		Name = "Harborview Hospitality",
		Sector = "Hospitality",
		Description = "Boutique hotels, fine dining venues, and event resorts.",
		BasePrice = 76.0,
		MinPrice = 24.0,
		MaxPrice = 300.0,
		Volatility = 0.036,
		RiskLabel = "Moderate",
		DividendYieldPct = 0.50,
		BaseRevenueM = 280,
		BaseProfitM = 42,
		BaseDebtM = 140,
		ManagementRating = 8,
		LinkedEventIds = { "tourism_boom", "city_festival", "seasonal_gala" },
	},
	BREW = {
		Ticker = "BREW",
		Name = "Solaris Coffee Co.",
		Sector = "Hospitality",
		Description = "Fast-growing artisan roasteries and commuter cafe kiosks.",
		BasePrice = 34.0,
		MinPrice = 12.0,
		MaxPrice = 160.0,
		Volatility = 0.038,
		RiskLabel = "Moderate",
		DividendYieldPct = 0.30,
		BaseRevenueM = 145,
		BaseProfitM = 22,
		BaseDebtM = 45,
		ManagementRating = 7,
		LinkedEventIds = { "customer_rush", "tourism_boom" },
	},
	VOLT = {
		Ticker = "VOLT",
		Name = "Helios Grid Energy",
		Sector = "Energy",
		Description = "Clean solar-grid utility powering AVERON districts with steady dividends.",
		BasePrice = 52.0,
		MinPrice = 22.0,
		MaxPrice = 175.0,
		Volatility = 0.018,
		RiskLabel = "Low",
		DividendYieldPct = 0.90,
		BaseRevenueM = 540,
		BaseProfitM = 82,
		BaseDebtM = 210,
		ManagementRating = 9,
		LinkedEventIds = { "global_exhibition" },
	},
	FORG = {
		Ticker = "FORG",
		Name = "Ironworks Industrial",
		Sector = "Industrial",
		Description = "Heavy manufacturing, robotics lines, and construction materials.",
		BasePrice = 94.0,
		MinPrice = 30.0,
		MaxPrice = 360.0,
		Volatility = 0.034,
		RiskLabel = "Moderate",
		DividendYieldPct = 0.55,
		BaseRevenueM = 430,
		BaseProfitM = 61,
		BaseDebtM = 175,
		ManagementRating = 8,
		LinkedEventIds = { "global_exhibition", "customer_rush" },
	},
	BANK = {
		Ticker = "BANK",
		Name = "Averon Central Financial",
		Sector = "Finance",
		Description = "Commercial banking, mortgages, and corporate treasury services.",
		BasePrice = 118.0,
		MinPrice = 45.0,
		MaxPrice = 380.0,
		Volatility = 0.020,
		RiskLabel = "Low",
		DividendYieldPct = 0.85,
		BaseRevenueM = 710,
		BaseProfitM = 135,
		BaseDebtM = 290,
		ManagementRating = 9,
		LinkedEventIds = { "seasonal_gala", "global_exhibition" },
	},
	EST8 = {
		Ticker = "EST8",
		Name = "Skyline Properties REIT",
		Sector = "Finance",
		Description = "Real estate investment trust owning commercial plazas and lofts.",
		BasePrice = 48.0,
		MinPrice = 18.0,
		MaxPrice = 190.0,
		Volatility = 0.024,
		RiskLabel = "Low",
		DividendYieldPct = 1.00,
		BaseRevenueM = 260,
		BaseProfitM = 68,
		BaseDebtM = 185,
		ManagementRating = 8,
		LinkedEventIds = { "tourism_boom", "seasonal_gala" },
	},
} :: { [string]: StockDef }

StockCatalog.OrderedTickers = {
	"AVRN",
	"QBIT",
	"MKTZ",
	"LUXE",
	"DINE",
	"BREW",
	"VOLT",
	"FORG",
	"BANK",
	"EST8",
}

function StockCatalog.Get(ticker: string): StockDef?
	return StockCatalog.Items[ticker]
end

function StockCatalog.RoundPrice(price: number): number
	return math.floor(price * 100 + 0.5) / 100
end

function StockCatalog.ComputeBuyTotal(price: number, shares: number): (number, number)
	local gross = price * shares
	local fee = StockCatalog.RoundPrice(gross * StockCatalog.BrokerageFeeRate)
	local total = StockCatalog.RoundPrice(gross + fee)
	return total, fee
end

function StockCatalog.ComputeSellProceeds(price: number, shares: number): (number, number)
	local gross = price * shares
	local fee = StockCatalog.RoundPrice(gross * StockCatalog.BrokerageFeeRate)
	local net = math.max(0, StockCatalog.RoundPrice(gross - fee))
	return net, fee
end

function StockCatalog.ComputeMaxSharesForBudget(price: number, budget: number): (number, number, number, number)
	if price <= 0 or budget <= 0 then
		return 0, 0, 0, StockCatalog.RoundPrice(math.max(0, budget))
	end
	local shares = math.floor(budget / (price * (1 + StockCatalog.BrokerageFeeRate)))
	shares = math.clamp(shares, 0, StockCatalog.MaxSharesPerOrder)

	-- Adjust up if rounding allows 1 more share within budget
	while shares < StockCatalog.MaxSharesPerOrder do
		local nextTotal = StockCatalog.ComputeBuyTotal(price, shares + 1)
		if nextTotal <= budget + 1e-6 then
			shares += 1
		else
			break
		end
	end
	-- Adjust down if fee rounding pushed total above budget
	while shares > 0 do
		local curTotal = StockCatalog.ComputeBuyTotal(price, shares)
		if curTotal <= budget + 1e-6 then
			break
		end
		shares -= 1
	end

	if shares <= 0 then
		return 0, 0, 0, StockCatalog.RoundPrice(budget)
	end
	local totalCost, fee = StockCatalog.ComputeBuyTotal(price, shares)
	local remainder = StockCatalog.RoundPrice(math.max(0, budget - totalCost))
	return shares, totalCost, fee, remainder
end

return StockCatalog
