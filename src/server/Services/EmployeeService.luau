--!strict
--[[
	EmployeeService.luau
	Server-authoritative employee management: hire across all 8 roles,
	train skill levels (1-5), fire staff, and render stylized 3D staff NPCs
	stationed on the player's plot.
]]

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EmployeeCatalog = require(ReplicatedStorage.Shared.Config.EmployeeCatalog)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)
local PlotService = require(script.Parent.PlotService)
local BusinessService = require(script.Parent.BusinessService)
local SecurityService = require(script.Parent.SecurityService)
local StructureBuilder = require(script.Parent.Parent.Builders.StructureBuilder)

type EmployeeSave = DataTypes.EmployeeSave
type ActionResult = DataTypes.ActionResult

local EmployeeService = {}

local function rebuildStaffVisuals(player: Player)
	local slot = PlotService.GetPlayerPlot(player)
	local data = PlayerDataService.GetData(player)
	if not slot or not data then
		return
	end

	slot.StaffFolder:ClearAllChildren()

	for i, emp in ipairs(data.Employees) do
		local def = EmployeeCatalog.Get(emp.RoleId)
		if not def then
			continue
		end

		-- Arrange staff neatly along the front plaza row of the plot
		local col = ((i - 1) % 6)
		local row = math.floor((i - 1) / 6)
		local offsetX = -22 + col * 8.5
		local offsetZ = slot.FacingZSign * (14 + row * 6)
		local worldPos = slot.Origin + Vector3.new(offsetX, 0, offsetZ)
		local lookAt = worldPos + Vector3.new(0, 0, slot.FacingZSign * 4)

		local rankTitle = EmployeeCatalog.GetRankTitle(emp.RoleId, emp.RankStep)
		local model = StructureBuilder.BuildNpcModel({
			Name = "Staff_" .. emp.Uid,
			CFrame = CFrame.lookAt(worldPos, lookAt),
			ShirtColor = Color3.fromRGB(def.UniformColor[1], def.UniformColor[2], def.UniformColor[3]),
			BadgeText = string.format("%s • %s Lv.%d", emp.Name, rankTitle, emp.SkillLevel),
			BadgeColor = Color3.fromRGB(def.BadgeColor[1], def.BadgeColor[2], def.BadgeColor[3]),
		})
		model:SetAttribute("EmployeeUid", emp.Uid)
		model.Parent = slot.StaffFolder
	end
end

function EmployeeService.RestorePlayerEmployees(player: Player)
	rebuildStaffVisuals(player)
end

function EmployeeService.HireEmployee(player: Player, roleId: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "HireEmployee") then
		return { Success = false, Message = "Hiring too fast. Wait a moment." }
	end
	if not SecurityService.IsValidString(roleId, 64) then
		return { Success = false, Message = "Invalid employee role." }
	end

	local def = EmployeeCatalog.Get(roleId)
	if not def then
		return { Success = false, Message = "Employee role not found." }
	end

	local data = PlayerDataService.GetData(player)
	if not data then
		return { Success = false, Message = "Profile not loaded." }
	end

	if #data.Employees >= EmployeeCatalog.MaxEmployeesBase then
		return {
			Success = false,
			Message = string.format("Staff roster full (%d/%d).", #data.Employees, EmployeeCatalog.MaxEmployeesBase),
		}
	end

	if not EconomyService.SpendCash(player, def.HireCost) then
		return { Success = false, Message = "Not enough cash to hire a " .. def.Title .. "." }
	end

	local names = EmployeeCatalog.FirstNames
	local chosenName = names[math.random(1, #names)]

	local emp: EmployeeSave = {
		Uid = HttpService:GenerateGUID(false),
		RoleId = def.Id,
		Name = chosenName,
		SkillLevel = 1,
		HiredAt = os.time(),
		Experience = 0,
		Reliability = math.random(74, 98),
		JobSatisfaction = 80,
		Shift = "day",
		RankStep = 1,
		LastTrainedAt = 0,
	}

	table.insert(data.Employees, emp)
	PlayerDataService.MarkDirty(player)

	rebuildStaffVisuals(player)
	BusinessService.RefreshAllVisuals(player)
	EconomyService.SyncLeaderstats(player)
	EconomyService.BroadcastState(player)
	EconomyService.SendToast(
		player,
		"New Hire!",
		string.format("%s joined your team as a %s (Reliability %d%%)!", chosenName, def.Title, emp.Reliability or 85),
		"success"
	)

	return { Success = true, Message = "Hired " .. chosenName .. " (" .. def.Title .. ")" }
end

function EmployeeService.TrainEmployee(player: Player, uid: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "TrainEmployee") then
		return { Success = false, Message = "Training too fast. Wait a moment." }
	end
	if not SecurityService.IsValidString(uid, 64) then
		return { Success = false, Message = "Invalid employee ID." }
	end

	local data = PlayerDataService.GetData(player)
	if not data then
		return { Success = false, Message = "Profile not loaded." }
	end

	local target: EmployeeSave? = nil
	for _, emp in ipairs(data.Employees) do
		if emp.Uid == uid then
			target = emp
			break
		end
	end
	if not target then
		return { Success = false, Message = "Employee not found." }
	end

	local def = EmployeeCatalog.Get(target.RoleId)
	if not def then
		return { Success = false, Message = "Role definition missing." }
	end

	if target.SkillLevel >= def.MaxSkillLevel then
		return { Success = false, Message = target.Name .. " is already at max skill!" }
	end

	-- Gradual training: enforce cooldown so employees cannot be maxed out instantaneously
	local now = os.time()
	local elapsed = now - (target.LastTrainedAt or 0)
	if elapsed < EmployeeCatalog.TrainCooldownSeconds then
		local waitSec = EmployeeCatalog.TrainCooldownSeconds - elapsed
		return { Success = false, Message = string.format("%s is finishing training (%ds left).", target.Name, waitSec) }
	end

	local cost = EmployeeCatalog.GetTrainCost(def, target.SkillLevel)
	if not EconomyService.SpendCash(player, cost) then
		return { Success = false, Message = "Not enough cash to train " .. target.Name .. "." }
	end

	target.SkillLevel += 1
	target.Experience = math.min(1000, (target.Experience or 0) + 18)
	target.JobSatisfaction = math.min(100, (target.JobSatisfaction or 80) + 5)
	target.LastTrainedAt = now
	PlayerDataService.MarkDirty(player)

	rebuildStaffVisuals(player)
	BusinessService.RefreshAllVisuals(player)
	EconomyService.SyncLeaderstats(player)
	EconomyService.BroadcastState(player)
	EconomyService.SendToast(
		player,
		"Staff Trained!",
		string.format("%s reached Skill Lv.%d (+18 XP)!", target.Name, target.SkillLevel),
		"success"
	)

	return { Success = true, Message = "Trained to Skill Lv." .. tostring(target.SkillLevel) }
end

function EmployeeService.PromoteEmployee(player: Player, uid: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "PromoteEmployee") then
		return { Success = false, Message = "Too many promotion requests." }
	end
	if not SecurityService.IsValidString(uid, 64) then
		return { Success = false, Message = "Invalid employee ID." }
	end

	local data = PlayerDataService.GetData(player)
	if not data then
		return { Success = false, Message = "Profile not loaded." }
	end

	local target: EmployeeSave? = nil
	for _, emp in ipairs(data.Employees) do
		if emp.Uid == uid then
			target = emp
			break
		end
	end
	if not target then
		return { Success = false, Message = "Employee not found." }
	end

	local curStep = target.RankStep or 1
	local curExp = target.Experience or 0
	local curSat = target.JobSatisfaction or 80

	-- Promote to Manager from RankStep 4 (with strict Manager Ratio Guard!)
	if curStep >= 4 then
		if target.RoleId == "manager" then
			return { Success = false, Message = target.Name .. " is already at top executive rank!" }
		end
		if target.SkillLevel < 3 or curExp < 50 or curSat < 65 then
			return { Success = false, Message = "Requires Skill Lv.3+, 50+ XP, and 65%+ Satisfaction to become Manager." }
		end

		local opCount = 0
		local mgrCount = 0
		for _, emp in ipairs(data.Employees) do
			if emp.RoleId == "manager" then
				mgrCount += 1
			else
				opCount += 1
			end
		end
		-- After promoting this employee, operational staff drops by 1 and managers increase by 1
		if (opCount - 1) < ((mgrCount + 1) * 2) then
			return {
				Success = false,
				Message = "Manager Ratio Guard: keep at least 2 operational staff per manager!",
			}
		end

		local promoCost = 1200
		if not EconomyService.SpendCash(player, promoCost) then
			return { Success = false, Message = "Need $1,200 for Manager certification." }
		end

		target.RoleId = "manager"
		target.RankStep = 1
		target.JobSatisfaction = math.min(100, curSat + 15)
		PlayerDataService.MarkDirty(player)

		rebuildStaffVisuals(player)
		BusinessService.RefreshAllVisuals(player)
		EconomyService.SyncLeaderstats(player)
		EconomyService.BroadcastState(player)
		EconomyService.SendToast(player, "Executive Promotion!", target.Name .. " was promoted to Manager!", "success")
		return { Success = true, Message = target.Name .. " promoted to Manager!" }
	end

	-- Ladder step promotion (1 -> 2 -> 3 -> 4)
	local reqExp = curStep * 20
	local reqSkill = math.min(5, curStep + 1)
	if target.SkillLevel < reqSkill or curExp < reqExp then
		return {
			Success = false,
			Message = string.format("Requires Skill Lv.%d and %d XP to promote.", reqSkill, reqExp),
		}
	end

	local fee = curStep * 350
	if not EconomyService.SpendCash(player, fee) then
		return { Success = false, Message = string.format("Need $%d for promotion.", fee) }
	end

	target.RankStep = curStep + 1
	target.JobSatisfaction = math.min(100, curSat + 10)
	local newTitle = EmployeeCatalog.GetRankTitle(target.RoleId, target.RankStep)
	PlayerDataService.MarkDirty(player)

	rebuildStaffVisuals(player)
	BusinessService.RefreshAllVisuals(player)
	EconomyService.SyncLeaderstats(player)
	EconomyService.BroadcastState(player)
	EconomyService.SendToast(player, "Staff Promoted!", string.format("%s is now %s!", target.Name, newTitle), "success")
	return { Success = true, Message = "Promoted to " .. newTitle }
end

function EmployeeService.SetEmployeeShift(player: Player, uid: any, shiftId: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "SetEmployeeShift") then
		return { Success = false, Message = "Too many schedule changes." }
	end
	if not SecurityService.IsValidString(uid, 64) or not SecurityService.IsValidString(shiftId, 16) then
		return { Success = false, Message = "Invalid shift parameters." }
	end
	if not EmployeeCatalog.IsValidShift(shiftId) then
		return { Success = false, Message = "Shift must be day, evening, or night." }
	end

	local data = PlayerDataService.GetData(player)
	if not data then
		return { Success = false, Message = "Profile not loaded." }
	end

	for _, emp in ipairs(data.Employees) do
		if emp.Uid == uid then
			emp.Shift = shiftId
			PlayerDataService.MarkDirty(player)
			EconomyService.BroadcastState(player)
			return { Success = true, Message = string.format("%s assigned to %s shift.", emp.Name, shiftId) }
		end
	end
	return { Success = false, Message = "Employee not found." }
end

function EmployeeService.FireEmployee(player: Player, uid: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "FireEmployee") then
		return { Success = false, Message = "Too many requests." }
	end
	if not SecurityService.IsValidString(uid, 64) then
		return { Success = false, Message = "Invalid employee ID." }
	end

	local data = PlayerDataService.GetData(player)
	if not data then
		return { Success = false, Message = "Profile not loaded." }
	end

	local foundIdx: number? = nil
	for i, emp in ipairs(data.Employees) do
		if emp.Uid == uid then
			foundIdx = i
			break
		end
	end
	if not foundIdx then
		return { Success = false, Message = "Employee not found." }
	end

	local removed = table.remove(data.Employees, foundIdx) :: EmployeeSave
	PlayerDataService.MarkDirty(player)

	rebuildStaffVisuals(player)
	BusinessService.RefreshAllVisuals(player)
	EconomyService.SyncLeaderstats(player)
	EconomyService.BroadcastState(player)
	EconomyService.SendToast(player, "Staff Released", removed.Name .. " left your payroll.", "info")

	return { Success = true, Message = "Released " .. removed.Name }
end

return EmployeeService
