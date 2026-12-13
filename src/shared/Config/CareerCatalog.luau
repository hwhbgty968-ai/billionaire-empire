--!strict
--[[
	CareerCatalog.luau
	Phase 3 Wave 1 Careers & Side Hustles for AVERON:
	- 6 playable traditional careers (5 promotion ranks each)
	- 4 playable side hustles (combinable with any main career, skill levels 1-10)
]]

export type CareerDef = {
	Id: string,
	Name: string,
	Organization: string,
	Description: string,
	BaseShiftPay: number,
	ShiftCooldownSeconds: number,
	ShiftsPerPromotion: number,
	Ranks: { string }, -- 5 ranks
	AccentColor: { number },
}

export type SideHustleDef = {
	Id: string,
	Name: string,
	Description: string,
	BasePayout: number,
	CooldownSeconds: number,
	MaxLevel: number,
	AccentColor: { number },
}

local CareerCatalog = {}

CareerCatalog.Careers = {
	police_officer = {
		Id = "police_officer",
		Name = "Police Officer",
		Organization = "AVERON Police Service",
		Description = "Patrol city avenues, assist residents, and keep AVERON districts safe.",
		BaseShiftPay = 160,
		ShiftCooldownSeconds = 20,
		ShiftsPerPromotion = 3,
		Ranks = { "Patrol Officer", "Senior Officer", "Detective", "Captain", "Chief of Police" },
		AccentColor = { 56, 189, 248 },
	},
	healthcare_medic = {
		Id = "healthcare_medic",
		Name = "Healthcare & Medical",
		Organization = "AVERON Medical Center",
		Description = "Respond to city medical calls and advance from EMT to Chief Medical Officer.",
		BaseShiftPay = 185,
		ShiftCooldownSeconds = 22,
		ShiftsPerPromotion = 3,
		Ranks = { "EMT Responder", "Registered Nurse", "Medical Resident", "Senior Surgeon", "Chief Medical Officer" },
		AccentColor = { 16, 185, 129 },
	},
	culinary_chef = {
		Id = "culinary_chef",
		Name = "Culinary Chef",
		Organization = "Skyline Hospitality Group",
		Description = "Prepare signature dishes during peak city dining rushes.",
		BaseShiftPay = 150,
		ShiftCooldownSeconds = 18,
		ShiftsPerPromotion = 3,
		Ranks = { "Prep Cook", "Line Chef", "Sous Chef", "Head Chef", "Executive Chef" },
		AccentColor = { 245, 185, 66 },
	},
	auto_mechanic = {
		Id = "auto_mechanic",
		Name = "Auto Mechanic",
		Organization = "Metro Auto Works",
		Description = "Service city vehicles, tune engines, and lead AVERON's premier garage.",
		BaseShiftPay = 155,
		ShiftCooldownSeconds = 18,
		ShiftsPerPromotion = 3,
		Ranks = { "Apprentice", "Certified Technician", "Master Mechanic", "Shop Lead", "Garage Director" },
		AccentColor = { 139, 92, 246 },
	},
	taxi_driver = {
		Id = "taxi_driver",
		Name = "Taxi & Chauffeur",
		Organization = "AVERON City Transit",
		Description = "Transport commuters and VIPs cleanly across AVERON's districts.",
		BaseShiftPay = 140,
		ShiftCooldownSeconds = 16,
		ShiftsPerPromotion = 3,
		Ranks = { "Rookie Driver", "City Cabbie", "Executive Chauffeur", "Fleet Captain", "Transit Director" },
		AccentColor = { 245, 185, 66 },
	},
	office_analyst = {
		Id = "office_analyst",
		Name = "Corporate Analyst",
		Organization = "AVERON Financial Tower",
		Description = "Analyze corporate accounts and climb the Downtown Financial ladder.",
		BaseShiftPay = 195,
		ShiftCooldownSeconds = 24,
		ShiftsPerPromotion = 3,
		Ranks = { "Analyst Intern", "Junior Analyst", "Senior Associate", "Vice President", "Managing Director" },
		AccentColor = { 56, 189, 248 },
	},
} :: { [string]: CareerDef }

CareerCatalog.CareerOrder = {
	"taxi_driver",
	"culinary_chef",
	"auto_mechanic",
	"police_officer",
	"healthcare_medic",
	"office_analyst",
}

CareerCatalog.SideHustles = {
	express_delivery = {
		Id = "express_delivery",
		Name = "Express City Deliveries",
		Description = "Deliver parcels and meals across the neighbourhood for quick cash.",
		BasePayout = 75,
		CooldownSeconds = 12,
		MaxLevel = 10,
		AccentColor = { 16, 185, 129 },
	},
	car_washing = {
		Id = "car_washing",
		Name = "Boulevard Car Detailing",
		Description = "Wash and polish commuter vehicles for reliable instant income.",
		BasePayout = 60,
		CooldownSeconds = 10,
		MaxLevel = 10,
		AccentColor = { 56, 189, 248 },
	},
	city_photography = {
		Id = "city_photography",
		Name = "Street & Event Photography",
		Description = "Capture skyline shots and local events for AVERON publications.",
		BasePayout = 95,
		CooldownSeconds = 15,
		MaxLevel = 10,
		AccentColor = { 139, 92, 246 },
	},
	freelance_tech = {
		Id = "freelance_tech",
		Name = "Digital & IT Freelancing",
		Description = "Complete remote web, design, and systems contracts from your Smartphone.",
		BasePayout = 115,
		CooldownSeconds = 18,
		MaxLevel = 10,
		AccentColor = { 245, 185, 66 },
	},
} :: { [string]: SideHustleDef }

CareerCatalog.SideHustleOrder = {
	"car_washing",
	"express_delivery",
	"city_photography",
	"freelance_tech",
}

function CareerCatalog.GetCareer(careerId: string): CareerDef?
	return CareerCatalog.Careers[careerId]
end

function CareerCatalog.GetSideHustle(hustleId: string): SideHustleDef?
	return CareerCatalog.SideHustles[hustleId]
end

function CareerCatalog.GetShiftPay(def: CareerDef, rankIndex: number): number
	local clamped = math.clamp(rankIndex, 1, #def.Ranks)
	return math.floor(def.BaseShiftPay * (1 + (clamped - 1) * 0.45) + 0.5)
end

function CareerCatalog.GetHustlePayout(def: SideHustleDef, level: number): number
	local clamped = math.clamp(level, 1, def.MaxLevel)
	return math.floor(def.BasePayout * (1 + (clamped - 1) * 0.25) + 0.5)
end

return CareerCatalog
