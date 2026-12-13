--!strict
--[[
	NpcCatalog.luau
	10 named AVERON NPCs with deterministic personality profiles, 4-phase daily
	schedules, world hub coordinates, branching dialogue trees, social activities,
	and age-appropriate dating/marriage/family configurations.
]]

export type NpcPersonality = {
	Ambition: number, -- 1..10
	Empathy: number, -- 1..10
	Trustworthiness: number, -- 1..10
	Patience: number, -- 1..10
	Competitiveness: number, -- 1..10
	BusinessAbility: number, -- 1..10
}

export type DialogueOption = {
	Id: string,
	Label: string,
	Style: string, -- "supportive" | "ambitious" | "humorous" | "blunt"
	AffinityDelta: number,
	TrustDelta: number,
	Reply: string,
	MemoryTag: string?,
}

export type NpcDef = {
	Id: string,
	Name: string,
	Role: string,
	Bio: string,
	HomeDistrict: string,
	HubPosition: { number }, -- {x, y, z} in AVERON world
	AccentColor: { number }, -- RGB
	Romanceable: boolean,
	SpouseIncomePerCycle: number, -- Household contribution if married
	Personality: NpcPersonality,
	Schedule: {
		Morning: string,
		Midday: string,
		Evening: string,
		Night: string,
	},
	Greeting: string,
	DialogueOptions: { DialogueOption },
}

export type SocialActivityDef = {
	Id: string,
	Name: string,
	CostCash: number,
	AffinityGain: number,
	TrustGain: number,
	HouseholdHappinessGain: number,
	Description: string,
}

local NpcCatalog = {}

NpcCatalog.MaxMemoriesPerNpc = 8
NpcCatalog.MaxFamilyMembers = 6
NpcCatalog.WeddingCostCash = 1200
NpcCatalog.AdoptionCostCash = 600
NpcCatalog.PetAdoptionCostCash = 250
NpcCatalog.InteractionCooldownSeconds = 12

NpcCatalog.Stages = {
	{ Id = "estranged", Name = "Estranged", MinAffinity = -100 },
	{ Id = "rival", Name = "Rival", MinAffinity = -40 },
	{ Id = "stranger", Name = "Stranger", MinAffinity = 0 },
	{ Id = "acquaintance", Name = "Acquaintance", MinAffinity = 15 },
	{ Id = "friend", Name = "Friend", MinAffinity = 35 },
	{ Id = "close_friend", Name = "Close Friend", MinAffinity = 60 },
}

NpcCatalog.SocialActivities = {
	coffee_chat = {
		Id = "coffee_chat",
		Name = "Coffee on Commercial Ave",
		CostCash = 25,
		AffinityGain = 8,
		TrustGain = 4,
		HouseholdHappinessGain = 6,
		Description = "Catch up over espresso at Solaris Coffee.",
	},
	park_walk = {
		Id = "park_walk",
		Name = "Waterfront Walk",
		CostCash = 0,
		AffinityGain = 5,
		TrustGain = 4,
		HouseholdHappinessGain = 5,
		Description = "A relaxing free stroll along AVERON's avenues.",
	},
	fine_dinner = {
		Id = "fine_dinner",
		Name = "Harborview Dinner",
		CostCash = 140,
		AffinityGain = 15,
		TrustGain = 8,
		HouseholdHappinessGain = 14,
		Description = "Memorable evening dining at Harborview Hospitality.",
	},
	business_mixer = {
		Id = "business_mixer",
		Name = "Executive Networking Mixer",
		CostCash = 90,
		AffinityGain = 10,
		TrustGain = 9,
		HouseholdHappinessGain = 4,
		Description = "Share ideas and market insights with AVERON leaders.",
	},
} :: { [string]: SocialActivityDef }

NpcCatalog.OrderedActivityIds = { "park_walk", "coffee_chat", "business_mixer", "fine_dinner" }

NpcCatalog.Items = {
	maya_lin = {
		Id = "maya_lin",
		Name = "Maya Lin",
		Role = "Urban Architect",
		Bio = "Designs sustainable residential blocks near Oakview Apartments.",
		HomeDistrict = "starter_district",
		HubPosition = { -32, 3, 134 },
		AccentColor = { 56, 189, 248 },
		Romanceable = true,
		SpouseIncomePerCycle = 110,
		Personality = { Ambition = 8, Empathy = 8, Trustworthiness = 9, Patience = 7, Competitiveness = 5, BusinessAbility = 7 },
		Schedule = { Morning = "Oakview Cafe", Midday = "City Planning Studio", Evening = "Oakview Plaza", Night = "Home" },
		Greeting = "Good to see a friendly face in Oakview! How are your plans in AVERON shaping up?",
		DialogueOptions = {
			{ Id = "support", Label = "Ask about her latest city design project", Style = "supportive", AffinityDelta = 7, TrustDelta = 5, Reply = "Thank you for asking! I'm designing green walkways linking Oakview to the waterfront.", MemoryTag = "Supported architecture vision" },
			{ Id = "ambition", Label = "Discuss building a commercial empire together", Style = "ambitious", AffinityDelta = 6, TrustDelta = 4, Reply = "I love that drive — smart growth makes the whole city thrive.", MemoryTag = "Shared empire ambition" },
			{ Id = "blunt", Label = "Say design doesn't matter, only profits do", Style = "blunt", AffinityDelta = -8, TrustDelta = -6, Reply = "Short-sighted buildings never last, and neither do businesses that ignore people.", MemoryTag = "Clashed over city values" },
		},
	},
	marcus_vance = {
		Id = "marcus_vance",
		Name = "Marcus Vance",
		Role = "Senior Banker",
		Bio = "Branch Director at AVERON Central Bank and financial mentor.",
		HomeDistrict = "starter_district",
		HubPosition = { 108, 3, 134 },
		AccentColor = { 245, 185, 66 },
		Romanceable = true,
		SpouseIncomePerCycle = 145,
		Personality = { Ambition = 9, Empathy = 6, Trustworthiness = 9, Patience = 6, Competitiveness = 8, BusinessAbility = 10 },
		Schedule = { Morning = "Central Bank", Midday = "ASX Trading Floor", Evening = "Midtown Lounge", Night = "Home" },
		Greeting = "Discipline compounds faster than luck. Keeping your balance sheet healthy?",
		DialogueOptions = {
			{ Id = "ambition", Label = "Ask for advice on ASX blue-chip stocks", Style = "ambitious", AffinityDelta = 8, TrustDelta = 6, Reply = "Diversify across sectors and watch dividends from BANK and VOLT during volatility.", MemoryTag = "Sought financial mentorship" },
			{ Id = "support", Label = "Thank him for keeping AVERON's banking steady", Style = "supportive", AffinityDelta = 6, TrustDelta = 5, Reply = "Appreciate that — trust is the real currency of this city.", MemoryTag = "Expressed mutual respect" },
			{ Id = "blunt", Label = "Joke that banks only take fees", Style = "blunt", AffinityDelta = -7, TrustDelta = -5, Reply = "Every secure ledger has a cost. Reckless speculation costs far more.", MemoryTag = "Tension over banking ethics" },
		},
	},
	elena_rostova = {
		Id = "elena_rostova",
		Name = "Elena Rostova",
		Role = "Restaurateur & Chef",
		Bio = "Runs an acclaimed bistro in Commercial District and loves community events.",
		HomeDistrict = "commercial_district",
		HubPosition = { 34, 3, 134 },
		AccentColor = { 16, 185, 129 },
		Romanceable = true,
		SpouseIncomePerCycle = 120,
		Personality = { Ambition = 7, Empathy = 9, Trustworthiness = 8, Patience = 8, Competitiveness = 6, BusinessAbility = 8 },
		Schedule = { Morning = "Fresh Market", Midday = "Bistro Kitchen", Evening = "Midtown Lofts", Night = "Home" },
		Greeting = "Welcome! Good food brings the whole neighbourhood together, doesn't it?",
		DialogueOptions = {
			{ Id = "support", Label = "Compliment her hospitality and community spirit", Style = "supportive", AffinityDelta = 8, TrustDelta = 6, Reply = "You just made my day! When you treat guests like family, they always return.", MemoryTag = "Bonded over hospitality" },
			{ Id = "humorous", Label = "Swap funny customer stories from work", Style = "humorous", AffinityDelta = 7, TrustDelta = 4, Reply = "Haha, every founder has a wild rush-hour story! We should collaborate sometime.", MemoryTag = "Shared laughs over work" },
			{ Id = "blunt", Label = "Suggest cutting ingredient quality to save cash", Style = "blunt", AffinityDelta = -9, TrustDelta = -7, Reply = "Never! Cutting corners ruins your reputation overnight.", MemoryTag = "Disagreed on quality standards" },
		},
	},
	devon_brooks = {
		Id = "devon_brooks",
		Name = "Devon Brooks",
		Role = "Tech Founder",
		Bio = "Software engineer prototyping tools for AVERON's Technology District.",
		HomeDistrict = "technology_district",
		HubPosition = { -12, 3, 24 },
		AccentColor = { 139, 92, 246 },
		Romanceable = true,
		SpouseIncomePerCycle = 135,
		Personality = { Ambition = 9, Empathy = 7, Trustworthiness = 8, Patience = 5, Competitiveness = 8, BusinessAbility = 9 },
		Schedule = { Morning = "Coffee Kiosk", Midday = "Tech Campus", Evening = "Central Plaza", Night = "Coding Studio" },
		Greeting = "Hey! Just pushed a fresh build. Are you scaling up your ventures or watching QBIT today?",
		DialogueOptions = {
			{ Id = "ambition", Label = "Brainstorm tech automation for local businesses", Style = "ambitious", AffinityDelta = 8, TrustDelta = 5, Reply = "Now you're talking! Automation + happy staff is the ultimate multiplier.", MemoryTag = "Brainstormed tech ideas" },
			{ Id = "support", Label = "Remind him to take a break and recharge", Style = "supportive", AffinityDelta = 6, TrustDelta = 6, Reply = "Honestly, I needed to hear that. Easy to forget balance when shipping fast.", MemoryTag = "Cared about burnout" },
			{ Id = "blunt", Label = "Say tech startups are all hype", Style = "blunt", AffinityDelta = -7, TrustDelta = -5, Reply = "Tell that to everyone using AVERON OS on their smartphone right now.", MemoryTag = "Debated tech value" },
		},
	},
	clara_montgomery = {
		Id = "clara_montgomery",
		Name = "Clara Montgomery",
		Role = "Community Director",
		Bio = "Coordinates the AVERON Community Shelter and local recovery grants.",
		HomeDistrict = "starter_district",
		HubPosition = { -108, 3, 134 },
		AccentColor = { 16, 185, 129 },
		Romanceable = true,
		SpouseIncomePerCycle = 95,
		Personality = { Ambition = 6, Empathy = 10, Trustworthiness = 10, Patience = 9, Competitiveness = 3, BusinessAbility = 6 },
		Schedule = { Morning = "Community Shelter", Midday = "Civic Hall", Evening = "Oakview Park", Night = "Home" },
		Greeting = "Hello! Everyone in AVERON deserves a fair chance to rebuild and thrive.",
		DialogueOptions = {
			{ Id = "support", Label = "Offer to champion fair business practices in AVERON", Style = "supportive", AffinityDelta = 9, TrustDelta = 8, Reply = "That means the world. Strong cities grow from compassion as well as enterprise.", MemoryTag = "Aligned on community impact" },
			{ Id = "humorous", Label = "Share an encouraging story from your starter days", Style = "humorous", AffinityDelta = 6, TrustDelta = 5, Reply = "Every great founder remembers where they started — thank you for sharing that!", MemoryTag = "Shared humble beginnings" },
			{ Id = "blunt", Label = "Say everyone should fend for themselves", Style = "blunt", AffinityDelta = -10, TrustDelta = -8, Reply = "Resilience works best when a community lifts people back up.", MemoryTag = "Clashed over social support" },
		},
	},
	julian_sterling = {
		Id = "julian_sterling",
		Name = "Julian Sterling",
		Role = "Market Analyst",
		Bio = "Tracks AVERON Stock Exchange filings and publishes daily market briefs.",
		HomeDistrict = "international_district",
		HubPosition = { 14, 3, 24 },
		AccentColor = { 245, 185, 66 },
		Romanceable = true,
		SpouseIncomePerCycle = 140,
		Personality = { Ambition = 9, Empathy = 5, Trustworthiness = 7, Patience = 7, Competitiveness = 9, BusinessAbility = 9 },
		Schedule = { Morning = "ASX Hall", Midday = "Financial Press", Evening = "Waterfront", Night = "Study" },
		Greeting = "Volatility is opportunity in disguise — if you read the earnings reports first.",
		DialogueOptions = {
			{ Id = "ambition", Label = "Compare notes on sector rotation and World Events", Style = "ambitious", AffinityDelta = 8, TrustDelta = 6, Reply = "Smart! Tourism booms lift DINE and EST8, while Expos energize AVRN and FORG.", MemoryTag = "Exchanged ASX strategy" },
			{ Id = "humorous", Label = "Tease him about never looking away from charts", Style = "humorous", AffinityDelta = 5, TrustDelta = 4, Reply = "Guilty as charged! Maybe I should step outside the trading floor more often.", MemoryTag = "Lighthearted banter" },
			{ Id = "blunt", Label = "Dismiss financial reports as guesswork", Style = "blunt", AffinityDelta = -7, TrustDelta = -6, Reply = "Numbers don't guess — ignoring fundamentals is how portfolios evaporate.", MemoryTag = "Disagreed on market analysis" },
		},
	},
	sophia_chen = {
		Id = "sophia_chen",
		Name = "Sophia Chen",
		Role = "Hospitality Manager",
		Bio = "Manages events and luxury guest experiences along the Waterfront.",
		HomeDistrict = "luxury_district",
		HubPosition = { 62, 3, 134 },
		AccentColor = { 56, 189, 248 },
		Romanceable = true,
		SpouseIncomePerCycle = 125,
		Personality = { Ambition = 8, Empathy = 8, Trustworthiness = 8, Patience = 8, Competitiveness = 6, BusinessAbility = 8 },
		Schedule = { Morning = "Midtown Lofts", Midday = "Waterfront Hotel", Evening = "Gala Venue", Night = "Home" },
		Greeting = "Every detail tells a story — welcome! Planning any big milestones soon?",
		DialogueOptions = {
			{ Id = "support", Label = "Ask for tips on hosting unforgettable events", Style = "supportive", AffinityDelta = 7, TrustDelta = 6, Reply = "Warmth and timing! Whether it's a grand opening or a wedding, guests remember how you made them feel.", MemoryTag = "Discussed memorable hospitality" },
			{ Id = "ambition", Label = "Talk about expanding into luxury hospitality", Style = "ambitious", AffinityDelta = 7, TrustDelta = 5, Reply = "Keep your reputation above 70% and Premium Pricing will reward you generously!", MemoryTag = "Planned luxury growth" },
			{ Id = "blunt", Label = "Say customer satisfaction is overrated", Style = "blunt", AffinityDelta = -8, TrustDelta = -6, Reply = "Reputation is the hardest asset to earn and the easiest to lose.", MemoryTag = "Clashed over guest care" },
		},
	},
	liam_oconnor = {
		Id = "liam_oconnor",
		Name = "Liam O'Connor",
		Role = "Logistics & Fleet Lead",
		Bio = "Keeps supply chains moving between Industrial and Commercial districts.",
		HomeDistrict = "industrial_district",
		HubPosition = { -66, 3, 134 },
		AccentColor = { 245, 185, 66 },
		Romanceable = true,
		SpouseIncomePerCycle = 115,
		Personality = { Ambition = 7, Empathy = 8, Trustworthiness = 9, Patience = 7, Competitiveness = 6, BusinessAbility = 7 },
		Schedule = { Morning = "Depot", Midday = "Starter Boulevard", Evening = "Oakview Diner", Night = "Home" },
		Greeting = "Keep your shelves stocked and your crew respected — that's the secret to smooth ops.",
		DialogueOptions = {
			{ Id = "support", Label = "Thank him for keeping AVERON's supply lines reliable", Style = "supportive", AffinityDelta = 8, TrustDelta = 7, Reply = "Means a lot! If you ever hit a supplier delay, act fast and your customers won't even notice.", MemoryTag = "Respected logistics crew" },
			{ Id = "humorous", Label = "Joke about rush-hour traffic on Starter Boulevard", Style = "humorous", AffinityDelta = 6, TrustDelta = 5, Reply = "Haha, tell me about it — good thing our GPS never fails!", MemoryTag = "Shared commuter humor" },
			{ Id = "blunt", Label = "Complain that deliveries are always too expensive", Style = "blunt", AffinityDelta = -7, TrustDelta = -5, Reply = "Fair wages and safe fleets cost real money — cutting corners causes breakdowns.", MemoryTag = "Tense words over freight costs" },
		},
	},
} :: { [string]: NpcDef }

NpcCatalog.OrderedIds = {
	"maya_lin",
	"marcus_vance",
	"elena_rostova",
	"devon_brooks",
	"clara_montgomery",
	"julian_sterling",
	"sophia_chen",
	"liam_oconnor",
}

function NpcCatalog.Get(id: string): NpcDef?
	return NpcCatalog.Items[id]
end

function NpcCatalog.GetActivity(id: string): SocialActivityDef?
	return NpcCatalog.SocialActivities[id]
end

function NpcCatalog.GetStageForAffinity(affinity: number, currentStage: string?): string
	-- Preserve romantic stages unless affinity drops severely below threshold
	if currentStage == "spouse" then
		if affinity < -10 then
			return "estranged"
		end
		return "spouse"
	elseif currentStage == "engaged" then
		if affinity < 20 then
			return "friend"
		end
		return "engaged"
	elseif currentStage == "dating" then
		if affinity < 10 then
			return "acquaintance"
		end
		return "dating"
	end

	local stageId = "estranged"
	for _, s in ipairs(NpcCatalog.Stages) do
		if affinity >= s.MinAffinity then
			stageId = s.Id
		end
	end
	return stageId
end

function NpcCatalog.GetSchedulePhase(clockTime: number): string
	local h = clockTime % 24
	if h >= 6 and h < 11 then
		return "Morning"
	elseif h >= 11 and h < 17 then
		return "Midday"
	elseif h >= 17 and h < 22 then
		return "Evening"
	else
		return "Night"
	end
end

return NpcCatalog
