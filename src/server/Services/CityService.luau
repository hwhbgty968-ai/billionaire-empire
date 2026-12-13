--!strict
--[[
	CityService.luau
	Server-authoritative city district expansion and fast travel across all 7 districts.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DistrictCatalog = require(ReplicatedStorage.Shared.Config.DistrictCatalog)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)
local BusinessService = require(script.Parent.BusinessService)
local SecurityService = require(script.Parent.SecurityService)

type ActionResult = DataTypes.ActionResult

local CityService = {}

function CityService.UnlockDistrict(player: Player, districtId: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "UnlockDistrict") then
		return { Success = false, Message = "Too many requests. Wait a moment." }
	end
	if not SecurityService.IsValidString(districtId, 64) then
		return { Success = false, Message = "Invalid district ID." }
	end

	local def = DistrictCatalog.Get(districtId)
	if not def then
		return { Success = false, Message = "District not found." }
	end

	local data = PlayerDataService.GetData(player)
	if not data then
		return { Success = false, Message = "Profile not loaded." }
	end

	if data.UnlockedDistricts[districtId] then
		return { Success = false, Message = def.Name .. " is already unlocked!" }
	end

	if not EconomyService.SpendCash(player, def.UnlockCost) then
		return { Success = false, Message = "Not enough cash to unlock " .. def.Name .. "." }
	end

	data.UnlockedDistricts[districtId] = true
	PlayerDataService.MarkDirty(player)

	BusinessService.RefreshAllVisuals(player)
	EconomyService.SyncLeaderstats(player)
	EconomyService.BroadcastState(player)
	EconomyService.SendToast(
		player,
		"District Unlocked!",
		string.format("%s is now open! (+%d%% Empire Revenue)", def.Name, def.RevenueBonusPercent),
		"success"
	)

	return { Success = true, Message = "Unlocked " .. def.Name }
end

function CityService.TeleportToDistrict(player: Player, districtId: any): boolean
	if not SecurityService.CheckRateLimit(player, "TeleportToDistrict") then
		return false
	end
	if not SecurityService.IsValidString(districtId, 64) then
		return false
	end

	local def = DistrictCatalog.Get(districtId)
	local data = PlayerDataService.GetData(player)
	if not def or not data then
		return false
	end

	if not data.UnlockedDistricts[districtId] then
		EconomyService.SendToast(player, "District Locked", "Unlock " .. def.Name .. " in the City map first.", "warning")
		return false
	end

	local character = player.Character
	if not character then
		return false
	end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		local p = def.WorldPosition
		hrp.CFrame = CFrame.new(Vector3.new(p[1], p[2] + 4, p[3] + 18))
		return true
	end
	return false
end

return CityService
