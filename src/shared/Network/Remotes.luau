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
