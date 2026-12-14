--!strict
--[[
	Remotes.luau
	Centralized registry for all RemoteEvents and RemoteFunctions.
	Server creates instances once at boot; client waits cleanly for them.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = {}

Remotes.FolderName = "BillionaireEmpireRemotes"

Remotes.Events = {
	StateUpdated = "StateUpdated", -- Server -> Client: full/partial EconomySnapshot
	ToastNotification = "ToastNotification", -- Server -> Client: { Title, Message, Kind }
	StockMarketUpdated = "StockMarketUpdated", -- Server -> Client: lightweight 15s ASX tick summary
	BusinessChallengeAlert = "BusinessChallengeAlert", -- Server -> Client: { BusinessId, ChallengeId, Title }
	NpcPromptInteract = "NpcPromptInteract", -- Server -> Client: open smartphone to specific NPC
	TeleportToPlot = "TeleportToPlot", -- Client -> Server
	TeleportToDistrict = "TeleportToDistrict", -- Client -> Server: (districtId: string)
	TeleportToHome = "TeleportToHome", -- Client -> Server
	ToggleFavourite = "ToggleFavourite", -- Client -> Server: (itemId: string)
}

Remotes.Functions = {
	GetInitialState = "GetInitialState", -- Client -> Server -> EconomySnapshot
	FoundBusiness = "FoundBusiness", -- Client -> Server: (businessId: string) -> ActionResult
	UpgradeBusiness = "UpgradeBusiness", -- Client -> Server: (businessId: string) -> ActionResult
	BuyEmpireUpgrade = "BuyEmpireUpgrade", -- Client -> Server: (upgradeId: string) -> ActionResult
	PlaceStructure = "PlaceStructure", -- Client -> Server: (itemId, localX, localY, localZ, rotY) -> ActionResult
	MoveStructure = "MoveStructure", -- Client -> Server: (uid, localX, localY, localZ, rotY) -> ActionResult
	DeleteStructure = "DeleteStructure", -- Client -> Server: (uid) -> ActionResult
	UndoBuild = "UndoBuild", -- Client -> Server -> ActionResult
	RedoBuild = "RedoBuild", -- Client -> Server -> ActionResult
	ApplyTemplate = "ApplyTemplate", -- Client -> Server: (templateId: string) -> ActionResult
	HireEmployee = "HireEmployee", -- Client -> Server: (roleId: string) -> ActionResult
	TrainEmployee = "TrainEmployee", -- Client -> Server: (uid: string) -> ActionResult
	FireEmployee = "FireEmployee", -- Client -> Server: (uid: string) -> ActionResult
	UnlockDistrict = "UnlockDistrict", -- Client -> Server: (districtId: string) -> ActionResult
	BuyCollectible = "BuyCollectible", -- Client -> Server: (itemId: string) -> ActionResult
	SpawnVehicle = "SpawnVehicle", -- Client -> Server: (vehicleId: string) -> ActionResult
	DespawnVehicle = "DespawnVehicle", -- Client -> Server -> ActionResult
	GetServerPlayers = "GetServerPlayers", -- Client -> Server -> { PlayerSummary }
	VisitPlayerPlot = "VisitPlayerPlot", -- Client -> Server: (targetUserId: number) -> ActionResult
	LikeShowcase = "LikeShowcase", -- Client -> Server: (targetUserId: number) -> ActionResult
	TogglePartner = "TogglePartner", -- Client -> Server: (targetUserId: number) -> ActionResult
	ClaimQuest = "ClaimQuest", -- Client -> Server: (questId: string) -> ActionResult
	ClaimDailyReward = "ClaimDailyReward", -- Client -> Server -> ActionResult
	TriggerPrestige = "TriggerPrestige", -- Client -> Server -> ActionResult
	GetGlobalLeaderboard = "GetGlobalLeaderboard", -- Client -> Server -> { LeaderboardEntry }
	RequestPurchase = "RequestPurchase", -- Client -> Server: (shopItemId: string) -> ActionResult
	-- AVERON Prompt 2: Banking, Housing, Careers & Side Hustles
	DepositToBank = "DepositToBank", -- Client -> Server: (amount: number) -> ActionResult
	WithdrawFromBank = "WithdrawFromBank", -- Client -> Server: (amount: number) -> ActionResult
	TransferBankFunds = "TransferBankFunds", -- Client -> Server: (targetUserId: number, amount: number) -> ActionResult
	PayRent = "PayRent", -- Client -> Server -> ActionResult
	RentHousing = "RentHousing", -- Client -> Server: (housingId: string) -> ActionResult
	BuyHousing = "BuyHousing", -- Client -> Server: (housingId: string) -> ActionResult
	ClaimHardshipGrant = "ClaimHardshipGrant", -- Client -> Server -> ActionResult
	ApplyCareer = "ApplyCareer", -- Client -> Server: (careerId: string) -> ActionResult
	WorkCareerShift = "WorkCareerShift", -- Client -> Server -> ActionResult
	CompleteSideHustle = "CompleteSideHustle", -- Client -> Server: (hustleId: string) -> ActionResult
	-- AVERON Prompt 3: Stock Exchange (ASX), Business Ops, Relationships & Family, News
	GetMarketOverview = "GetMarketOverview", -- Client -> Server -> MarketOverview
	BuyStock = "BuyStock", -- Client -> Server: (ticker: string, shares: number) -> ActionResult
	SellStock = "SellStock", -- Client -> Server: (ticker: string, shares: number) -> ActionResult
	PlaceLimitOrder = "PlaceLimitOrder", -- Client -> Server: (ticker, side, shares, targetPrice) -> ActionResult
	CancelLimitOrder = "CancelLimitOrder", -- Client -> Server: (orderId: string) -> ActionResult
	ToggleWatchlist = "ToggleWatchlist", -- Client -> Server: (ticker: string) -> ActionResult
	GetBusinessOpsOverview = "GetBusinessOpsOverview", -- Client -> Server -> BusinessOpsOverview
	SetBusinessPricing = "SetBusinessPricing", -- Client -> Server: (businessId, tierId) -> ActionResult
	RestockBusiness = "RestockBusiness", -- Client -> Server: (businessId) -> ActionResult
	ToggleAutoRestock = "ToggleAutoRestock", -- Client -> Server: (businessId) -> ActionResult
	OpenBusinessBranch = "OpenBusinessBranch", -- Client -> Server: (businessId) -> ActionResult
	RunStaffAction = "RunStaffAction", -- Client -> Server: (businessId, actionId) -> ActionResult
	ResolveBusinessChallenge = "ResolveBusinessChallenge", -- Client -> Server: (choiceId: string) -> ActionResult
	GetRelationshipsOverview = "GetRelationshipsOverview", -- Client -> Server -> RelationshipsOverview
	TalkToNpc = "TalkToNpc", -- Client -> Server: (npcId, optionId) -> ActionResult
	DoSocialActivity = "DoSocialActivity", -- Client -> Server: (npcId, activityId) -> ActionResult
	RelationshipAction = "RelationshipAction", -- Client -> Server: (npcId, actionId) -> ActionResult
	FamilyAction = "FamilyAction", -- Client -> Server: (actionId, arg) -> ActionResult
	GetNewsFeed = "GetNewsFeed", -- Client -> Server -> { NewsItem }
	-- AVERON Core Foundations (Schema v9): Inventory, Delivery, Profile/Settings, Ledger, Home Storage & Visitors
	GetInventoryOverview = "GetInventoryOverview", -- Client -> Server -> InventoryOverview
	BuyInventoryItem = "BuyInventoryItem", -- Client -> Server: (itemId: string, qty: number?, txId: string?) -> ActionResult
	UseInventoryItem = "UseInventoryItem", -- Client -> Server: (itemId: string) -> ActionResult
	StoreItemAtHome = "StoreItemAtHome", -- Client -> Server: (itemId: string, qty: number?) -> ActionResult
	TakeItemFromHome = "TakeItemFromHome", -- Client -> Server: (itemId: string, qty: number?) -> ActionResult
	PlaceHomeFurniture = "PlaceHomeFurniture", -- Client -> Server: (itemId: string, slot: string) -> ActionResult
	GetProfileOverview = "GetProfileOverview", -- Client -> Server -> ProfileOverview
	UpdatePlayerSettings = "UpdatePlayerSettings", -- Client -> Server: (patch: table) -> ActionResult
	GetFinancialHistory = "GetFinancialHistory", -- Client -> Server -> { FinancialTxSave }
	InviteHomeVisitor = "InviteHomeVisitor", -- Client -> Server: (targetUserId: number) -> ActionResult
	GetWorldsOverview = "GetWorldsOverview", -- Client -> Server -> AccountMetaSave
	UpdateWorldSettings = "UpdateWorldSettings", -- Client -> Server: (worldId: string, patch: table) -> ActionResult
	-- AVERON Realistic Workforce & Business Operations
	PromoteEmployee = "PromoteEmployee", -- Client -> Server: (uid: string) -> ActionResult
	SetEmployeeShift = "SetEmployeeShift", -- Client -> Server: (uid: string, shiftId: string) -> ActionResult
	SetBusinessShiftMode = "SetBusinessShiftMode", -- Client -> Server: (businessId: string, shiftModeId: string) -> ActionResult
}

function Remotes.InitServer(): Folder
	local existing = ReplicatedStorage:FindFirstChild(Remotes.FolderName)
	if existing and existing:IsA("Folder") then
		return existing
	end

	local folder = Instance.new("Folder")
	folder.Name = Remotes.FolderName
	folder.Parent = ReplicatedStorage

	for _, eventName in pairs(Remotes.Events) do
		local ev = Instance.new("RemoteEvent")
		ev.Name = eventName
		ev.Parent = folder
	end

	for _, fnName in pairs(Remotes.Functions) do
		local fn = Instance.new("RemoteFunction")
		fn.Name = fnName
		fn.Parent = folder
	end

	return folder
end

function Remotes.GetFolder(): Folder
	local folder = ReplicatedStorage:WaitForChild(Remotes.FolderName, 30)
	assert(folder and folder:IsA("Folder"), "BillionaireEmpireRemotes folder failed to initialize")
	return folder
end

function Remotes.GetEvent(name: string): RemoteEvent
	local folder = Remotes.GetFolder()
	local obj = folder:WaitForChild(name, 15)
	assert(obj and obj:IsA("RemoteEvent"), "Missing RemoteEvent: " .. name)
	return obj
end

function Remotes.GetFunction(name: string): RemoteFunction
	local folder = Remotes.GetFolder()
	local obj = folder:WaitForChild(name, 15)
	assert(obj and obj:IsA("RemoteFunction"), "Missing RemoteFunction: " .. name)
	return obj
end

return Remotes
