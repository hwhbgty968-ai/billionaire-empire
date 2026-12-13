--!strict
--[[
	WorldManagementService.luau
	Server-authoritative foundation for AVERON's Account-Level vs. Personal World
	separation (Schema v10):
	- Private-by-default personal world slots (MaxWorldSlots = 1 default, ready for
	  future owner-approved multi-world slot expansion)
	- Privacy modes: Private | Friends | Public
	- Collaborator permissions & world naming
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)
local SecurityService = require(script.Parent.SecurityService)

type ActionResult = DataTypes.ActionResult

local WorldManagementService = {}

function WorldManagementService.GetOverview(player: Player): any
	local data = PlayerDataService.GetData(player)
	if not data or not data.AccountMeta then
		return nil
	end
	return data.AccountMeta
end

function WorldManagementService.UpdateWorldSettings(player: Player, worldId: any, patch: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "WorldManage") then
		return { Success = false, Message = "Please wait a moment." }
	end
	if not SecurityService.IsValidString(worldId, 32) or type(patch) ~= "table" then
		return { Success = false, Message = "Invalid world settings payload." }
	end
	local data = PlayerDataService.GetData(player)
	if not data or not data.AccountMeta then
		return { Success = false, Message = "Account data not loaded." }
	end

	local target = nil
	for _, w in ipairs(data.AccountMeta.PersonalWorlds) do
		if w.WorldId == worldId then
			target = w
			break
		end
	end
	if not target then
		return { Success = false, Message = "Personal world not found." }
	end

	if type(patch.Name) == "string" and #patch.Name >= 2 then
		target.Name = string.sub(patch.Name, 1, 40)
	end
	if patch.Privacy == "Private" or patch.Privacy == "Friends" or patch.Privacy == "Public" then
		target.Privacy = patch.Privacy
	end
	target.LastVisitedAt = os.time()

	PlayerDataService.MarkDirty(player)
	EconomyService.SendToast(player, "World Updated", string.format("%s is now set to %s.", target.Name, target.Privacy), "success")
	return { Success = true, Message = "Updated " .. target.Name .. " (" .. target.Privacy .. ")" }
end

return WorldManagementService
