--!strict
--[[
	ProfileService.luau
	Server-authoritative Player Identity, Skills, Settings, Location Tracking,
	and Home Visitor Invitations for AVERON (Schema v9).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HousingCatalog = require(ReplicatedStorage.Shared.Config.HousingCatalog)
local CareerCatalog = require(ReplicatedStorage.Shared.Config.CareerCatalog)
local NpcCatalog = require(ReplicatedStorage.Shared.Config.NpcCatalog)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)
local SecurityService = require(script.Parent.SecurityService)

type ActionResult = DataTypes.ActionResult

local ProfileService = {}

function ProfileService.SetLocation(player: Player, locationName: string)
	local data = PlayerDataService.GetData(player)
	if data and data.Profile then
		data.Profile.CurrentLocation = string.sub(locationName, 1, 64)
		PlayerDataService.MarkDirty(player)
	end
end

function ProfileService.UpdateSettings(player: Player, patch: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "ProfileAction") then
		return { Success = false, Message = "Please wait." }
	end
	if type(patch) ~= "table" then
		return { Success = false, Message = "Invalid settings payload." }
	end
	local data = PlayerDataService.GetData(player)
	if not data or not data.Profile then
		return { Success = false, Message = "Profile not loaded." }
	end

	if type(patch.Bio) == "string" and #patch.Bio > 0 then
		data.Profile.Bio = string.sub(patch.Bio, 1, 140)
	end
	if type(patch.AppearancePreset) == "string" then
		if patch.AppearancePreset == "Executive" or patch.AppearancePreset == "Casual" or patch.AppearancePreset == "Tech" or patch.AppearancePreset == "Luxury" then
			data.Profile.AppearancePreset = patch.AppearancePreset
		end
	end
	if type(patch.SoundEnabled) == "boolean" then
		data.Profile.Settings.SoundEnabled = patch.SoundEnabled
	end
	if type(patch.NotificationsEnabled) == "boolean" then
		data.Profile.Settings.NotificationsEnabled = patch.NotificationsEnabled
	end
	if type(patch.AllowHomeVisitors) == "boolean" then
		data.Profile.Settings.AllowHomeVisitors = patch.AllowHomeVisitors
	end
	if type(patch.DoorLocked) == "boolean" then
		data.Profile.Settings.DoorLocked = patch.DoorLocked
	end

	PlayerDataService.MarkDirty(player)
	EconomyService.BroadcastState(player)
	return { Success = true, Message = "Profile & household settings updated." }
end

function ProfileService.InviteHomeVisitor(player: Player, targetUserId: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "ProfileAction") then
		return { Success = false, Message = "Please wait." }
	end
	if not SecurityService.IsValidPositiveNumber(targetUserId) then
		return { Success = false, Message = "Invalid player ID." }
	end
	local data = PlayerDataService.GetData(player)
	if not data or not data.Profile or not data.Housing then
		return { Success = false, Message = "Profile not loaded." }
	end
	if not data.Profile.Settings.AllowHomeVisitors or data.Profile.Settings.DoorLocked then
		return { Success = false, Message = "Unlock your door and allow visitors in Settings first." }
	end

	local target = Players:GetPlayerByUserId(math.floor(targetUserId))
	if not target or target == player then
		return { Success = false, Message = "Player not found in this server." }
	end

	local homeDef = HousingCatalog.Get(data.Housing.CurrentHomeId)
	if not homeDef then
		return { Success = false, Message = "Residence not found." }
	end

	local char = target.Character
	local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
	if hrp and hrp:IsA("BasePart") then
		local p = homeDef.SpawnPosition
		local targetPos = Vector3.new(p[1] + 4, p[2] + 1.5, p[3])
		pcall(function()
			target:RequestStreamAroundAsync(targetPos)
		end)
		if char and char.Parent then
			char:PivotTo(CFrame.new(targetPos))
		end
		EconomyService.SendToast(target, "Home Invitation", player.DisplayName .. " invited you into " .. homeDef.Name .. "!", "info")
		EconomyService.SendToast(player, "Visitor Arrived", target.DisplayName .. " arrived at your residence.", "success")
		return { Success = true, Message = "Invited " .. target.DisplayName .. " to your home!" }
	end

	return { Success = false, Message = target.DisplayName .. "'s character is not ready yet." }
end

function ProfileService.GetOverview(player: Player): any
	local data = PlayerDataService.GetData(player)
	if not data then
		return nil
	end
	local metrics = EconomyService.ComputeMetrics(data)
	local homeDef = HousingCatalog.Get(data.Housing.CurrentHomeId)
	local careerDef = if data.ActiveCareerId then CareerCatalog.GetCareer(data.ActiveCareerId) else nil
	local spouseDef = if data.Household and data.Household.SpouseNpcId then NpcCatalog.Get(data.Household.SpouseNpcId) else nil

	local bizCount = 0
	for _ in pairs(data.Businesses) do bizCount += 1 end
	local ownedHomesCount = 0
	for _, owned in pairs(data.Housing.OwnedHomes) do
		if owned then ownedHomesCount += 1 end
	end
	local questCount = 0
	for _, claimed in pairs(data.ClaimedQuests) do
		if claimed then questCount += 1 end
	end

	return {
		Username = player.Name,
		DisplayName = player.DisplayName,
		UserId = player.UserId,
		Profile = data.Profile,
		RankName = metrics.RankName,
		NetWorth = metrics.NetWorth,
		Cash = data.Cash,
		BankBalance = data.BankBalance,
		CurrentHomeName = if homeDef then homeDef.Name else "Starter Apartment",
		OwnedHomesCount = ownedHomesCount,
		BusinessCount = bizCount,
		CareerName = if careerDef then careerDef.Name else "Unemployed (Freelance)",
		SpouseName = if spouseDef then spouseDef.Name else "Single",
		AchievementsCount = questCount,
		PrestigeLevel = data.PrestigeLevel,
	}
end

return ProfileService
