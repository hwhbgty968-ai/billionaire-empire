--!strict
--[[
	BusinessChallengeCatalog.luau
	Pricing tiers, branch expansion rules, rival brands, and fair, resolvable
	business opportunities and setbacks for AVERON Advanced Business Operations.
]]

export type PricingTierDef = {
	Id: string, -- "value" | "standard" | "premium"
	Name: string,
	RevenueMult: number,
	DemandMult: number,
	ReputationDeltaPerCycle: number,
	MinReputationRecommended: number,
}

export type RivalBrandDef = {
	Id: string,
	Name: string,
	Sector: string,
	DistrictId: string,
	Description: string,
}

export type ChallengeChoiceDef = {
	Id: string,
	Label: string,
	CostCash: number,
	RewardCash: number,
	ReputationDelta: number,
	SupplyDelta: number,
	StaffMoraleDelta: number,
	ResultText: string,
}

export type BusinessChallengeDef = {
	Id: string,
	Title: string,
	Kind: string, -- "Setback" | "Opportunity"
	Description: string,
	Choices: { ChallengeChoiceDef },
}

local BusinessChallengeCatalog = {}

BusinessChallengeCatalog.MaxBranchesPerBusiness = 3
BusinessChallengeCatalog.MinLevelForBranch = 3
BusinessChallengeCatalog.BranchCostMultiplier = 2.2 -- Multiplied by FoundCost * (branches + 1)
BusinessChallengeCatalog.BranchRevenueBonusPerBranch = 0.45 -- +45% revenue per branch
BusinessChallengeCatalog.BranchExpenseBonusPerBranch = 0.35 -- +35% operating cost per branch
BusinessChallengeCatalog.BranchValuationBonusPerBranch = 0.50 -- +50% business valuation per branch
BusinessChallengeCatalog.RestockBaseCostPerPercent = 2.5 -- Scales gently with business level
BusinessChallengeCatalog.ChallengeIntervalSeconds = 240 -- 4 min minimum between random challenges
BusinessChallengeCatalog.SupplyBurnPerMinute = 8 -- Base supply % burned per minute while operating

BusinessChallengeCatalog.PricingTiers = {
	value = {
		Id = "value",
		Name = "Value Pricing",
		RevenueMult = 0.90,
		DemandMult = 1.18,
		ReputationDeltaPerCycle = 2,
		MinReputationRecommended = 0,
	},
	standard = {
		Id = "standard",
		Name = "Standard Pricing",
		RevenueMult = 1.00,
		DemandMult = 1.00,
		ReputationDeltaPerCycle = 0,
		MinReputationRecommended = 0,
	},
	premium = {
		Id = "premium",
		Name = "Premium Pricing",
		RevenueMult = 1.24,
		DemandMult = 0.88,
		ReputationDeltaPerCycle = -1,
		MinReputationRecommended = 65,
	},
} :: { [string]: PricingTierDef }

BusinessChallengeCatalog.Rivals = {
	{
		Id = "apex_retail",
		Name = "Apex Retail Group",
		Sector = "Retail",
		DistrictId = "starter_district",
		Description = "Aggressive discount chain competing for everyday shoppers.",
	},
	{
		Id = "vanguard_dining",
		Name = "Vanguard Culinary Co.",
		Sector = "Restaurants & Food",
		DistrictId = "commercial_district",
		Description = "Trendy restaurant group known for viral menu launches.",
	},
	{
		Id = "novatech_labs",
		Name = "NovaTech Innovations",
		Sector = "Technology",
		DistrictId = "technology_district",
		Description = "Fast-moving startup competing for enterprise tech clients.",
	},
	{
		Id = "crown_estates",
		Name = "Crown Plaza Holdings",
		Sector = "Real Estate",
		DistrictId = "luxury_district",
		Description = "Established commercial landlord targeting luxury tenants.",
	},
	{
		Id = "metro_transit",
		Name = "MetroLine Logistics",
		Sector = "Transport",
		DistrictId = "industrial_district",
		Description = "Regional freight and shuttle competitor.",
	},
} :: { RivalBrandDef }

BusinessChallengeCatalog.Challenges = {
	supplier_delay = {
		Id = "supplier_delay",
		Title = "Supplier Shipment Delayed",
		Kind = "Setback",
		Description = "Traffic along Industrial Avenue delayed your scheduled stock delivery.",
		Choices = {
			{
				Id = "express_courier",
				Label = "Pay Express Courier ($180)",
				CostCash = 180,
				RewardCash = 0,
				ReputationDelta = 4,
				SupplyDelta = 35,
				StaffMoraleDelta = 2,
				ResultText = "Express shipment arrived on time — customers praised your reliability!",
			},
			{
				Id = "wait_standard",
				Label = "Wait Out Delay (Free)",
				CostCash = 0,
				RewardCash = 0,
				ReputationDelta = -4,
				SupplyDelta = -12,
				StaffMoraleDelta = -2,
				ResultText = "Shelves ran light for a short while, dipping customer satisfaction slightly.",
			},
		},
	},
	equipment_fault = {
		Id = "equipment_fault",
		Title = "Equipment Maintenance Alert",
		Kind = "Setback",
		Description = "A primary POS terminal and cooling unit needs urgent servicing.",
		Choices = {
			{
				Id = "certified_tech",
				Label = "Hire Certified Technician ($220)",
				CostCash = 220,
				RewardCash = 0,
				ReputationDelta = 5,
				SupplyDelta = 0,
				StaffMoraleDelta = 5,
				ResultText = "Systems restored cleanly — staff productivity and morale rose!",
			},
			{
				Id = "quick_patch",
				Label = "Temporary DIY Patch (Free)",
				CostCash = 0,
				RewardCash = 0,
				ReputationDelta = -5,
				SupplyDelta = -5,
				StaffMoraleDelta = -4,
				ResultText = "The quick patch held, but queues moved slower than usual.",
			},
		},
	},
	customer_complaint = {
		Id = "customer_complaint",
		Title = "Customer Service Complaint",
		Kind = "Setback",
		Description = "A regular customer had a billing error and asked for a refund.",
		Choices = {
			{
				Id = "refund_voucher",
				Label = "Refund + Goodwill Voucher ($95)",
				CostCash = 95,
				RewardCash = 0,
				ReputationDelta = 7,
				SupplyDelta = 0,
				StaffMoraleDelta = 3,
				ResultText = "They left a glowing 5-star review praising your integrity!",
			},
			{
				Id = "decline_refund",
				Label = "Decline Refund (Free)",
				CostCash = 0,
				RewardCash = 0,
				ReputationDelta = -8,
				SupplyDelta = 0,
				StaffMoraleDelta = -2,
				ResultText = "You saved cash today, but negative word-of-mouth hurt reputation.",
			},
		},
	},
	safety_inspection = {
		Id = "safety_inspection",
		Title = "City Quality Inspection",
		Kind = "Setback",
		Description = "AVERON Municipal Inspectors arrived for a routine quality & safety check.",
		Choices = {
			{
				Id = "deep_audit",
				Label = "Full Compliance Prep ($150)",
				CostCash = 150,
				RewardCash = 250,
				ReputationDelta = 8,
				SupplyDelta = 0,
				StaffMoraleDelta = 4,
				ResultText = "Passed with Gold Certification and earned a $250 City Quality Grant!",
			},
			{
				Id = "standard_walkthrough",
				Label = "Standard Walkthrough (Free)",
				CostCash = 0,
				RewardCash = 0,
				ReputationDelta = 1,
				SupplyDelta = 0,
				StaffMoraleDelta = 0,
				ResultText = "Passed routine inspection with minor recommendations.",
			},
		},
	},
	corporate_contract = {
		Id = "corporate_contract",
		Title = "Major Corporate Order",
		Kind = "Opportunity",
		Description = "An AVERON Downtown firm wants a rush bulk order from your business!",
		Choices = {
			{
				Id = "accept_rush",
				Label = "Fulfill Bulk Order (-25% Supply, +$480)",
				CostCash = 0,
				RewardCash = 480,
				ReputationDelta = 6,
				SupplyDelta = -25,
				StaffMoraleDelta = 3,
				ResultText = "Bulk order delivered! Earned $480 and boosted your commercial reputation.",
			},
			{
				Id = "decline_politely",
				Label = "Pass Politely (Preserve Stock)",
				CostCash = 0,
				RewardCash = 0,
				ReputationDelta = 0,
				SupplyDelta = 0,
				StaffMoraleDelta = 1,
				ResultText = "You kept your stock steady for everyday walk-in customers.",
			},
		},
	},
	vip_visit = {
		Id = "vip_visit",
		Title = "VIP & Press Feature",
		Kind = "Opportunity",
		Description = "AVERON Business Daily wants to spotlight your flagship location.",
		Choices = {
			{
				Id = "host_showcase",
				Label = "Host Press Showcase ($140)",
				CostCash = 140,
				RewardCash = 360,
				ReputationDelta = 10,
				SupplyDelta = -10,
				StaffMoraleDelta = 6,
				ResultText = "Front-page feature drove a surge of new customers (+$360 & +10 Rep)!",
			},
			{
				Id = "quick_interview",
				Label = "Brief Interview (Free)",
				CostCash = 0,
				RewardCash = 120,
				ReputationDelta = 4,
				SupplyDelta = 0,
				StaffMoraleDelta = 2,
				ResultText = "Nice positive mention in AVERON Business Daily (+$120 & +4 Rep).",
			},
		},
	},
	slow_week = {
		Id = "slow_week",
		Title = "Slow Foot Traffic Week",
		Kind = "Setback",
		Description = "Rainy weather and local roadworks slowed walk-in customers across the district.",
		Choices = {
			{
				Id = "local_promo",
				Label = "Run Local Promo ($150)",
				CostCash = 150,
				RewardCash = 0,
				ReputationDelta = 6,
				SupplyDelta = 0,
				StaffMoraleDelta = 3,
				ResultText = "Neighborhood flyers brought regulars back and lifted reputation (+6 Rep).",
			},
			{
				Id = "ride_out_slowdown",
				Label = "Keep Overhead Tight (Free)",
				CostCash = 0,
				RewardCash = 0,
				ReputationDelta = -3,
				SupplyDelta = 0,
				StaffMoraleDelta = -3,
				ResultText = "You conserved cash through the slow week, though morale dipped slightly.",
			},
		},
	},
	rent_increase = {
		Id = "rent_increase",
		Title = "Commercial Lease Renewal",
		Kind = "Setback",
		Description = "Your district landlord proposed a lease renewal fee due to rising commercial demand.",
		Choices = {
			{
				Id = "negotiate_lease",
				Label = "Pay Lease Renewal Fee ($260)",
				CostCash = 260,
				RewardCash = 0,
				ReputationDelta = 3,
				SupplyDelta = 0,
				StaffMoraleDelta = 4,
				ResultText = "Locked in a stable commercial lease with full landlord support.",
			},
			{
				Id = "dispute_terms",
				Label = "Negotiate Lean Terms (Free)",
				CostCash = 0,
				RewardCash = 0,
				ReputationDelta = -4,
				SupplyDelta = -8,
				StaffMoraleDelta = -3,
				ResultText = "Avoided upfront fees, though temporary disruption slowed deliveries slightly.",
			},
		},
	},
} :: { [string]: BusinessChallengeDef }

BusinessChallengeCatalog.OrderedChallengeIds = {
	"supplier_delay",
	"equipment_fault",
	"customer_complaint",
	"safety_inspection",
	"corporate_contract",
	"vip_visit",
	"slow_week",
	"rent_increase",
}

function BusinessChallengeCatalog.GetPricingTier(id: string): PricingTierDef?
	return BusinessChallengeCatalog.PricingTiers[id]
end

function BusinessChallengeCatalog.GetChallenge(id: string): BusinessChallengeDef?
	return BusinessChallengeCatalog.Challenges[id]
end

function BusinessChallengeCatalog.GetBranchCost(foundCost: number, currentBranches: number): number
	return math.floor(foundCost * BusinessChallengeCatalog.BranchCostMultiplier * (currentBranches + 1) + 0.5)
end

function BusinessChallengeCatalog.ComputeOpsMultiplier(
	reputation: number,
	supplyPct: number,
	pricingTierId: string,
	branches: number,
	staffMorale: number,
	rivalDemandMult: number
): number
	local tier = BusinessChallengeCatalog.PricingTiers[pricingTierId] or BusinessChallengeCatalog.PricingTiers.standard
	local rep = math.clamp(reputation, 0, 100)
	local sup = math.clamp(supplyPct, 0, 100)
	local morale = math.clamp(staffMorale, 0, 100)

	-- Supply factor: 0.25x if completely out of stock, scales smoothly to 1.0x at 25%+ supply
	local supplyFactor = if sup >= 25 then 1.0 else (0.25 + (sup / 25) * 0.75)
	-- Reputation factor: 0.75x at 0, 1.0x at 50, 1.30x at 100
	local repFactor = 0.75 + (rep / 100) * 0.55
	-- Premium pricing penalty if reputation is too low
	local pricingMult = tier.RevenueMult * tier.DemandMult
	if tier.Id == "premium" and rep < tier.MinReputationRecommended then
		pricingMult *= 0.85
	end
	-- Staff morale factor: 0.85x at 0, 1.0x at 50, 1.15x at 100
	local moraleFactor = 0.85 + (morale / 100) * 0.30
	-- Branch expansion multiplier
	local branchMult = 1 + (math.clamp(branches, 0, BusinessChallengeCatalog.MaxBranchesPerBusiness) * BusinessChallengeCatalog.BranchRevenueBonusPerBranch)

	return supplyFactor * repFactor * pricingMult * moraleFactor * branchMult * math.clamp(rivalDemandMult, 0.75, 1.35)
end

return BusinessChallengeCatalog
