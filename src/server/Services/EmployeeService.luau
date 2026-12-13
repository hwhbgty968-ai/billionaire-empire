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

		local model = StructureBuilder.BuildNpcModel({
			Name = "Staff_" .. emp.Uid,
			CFrame = CFrame.lookAt(worldPos, lookAt),
			ShirtColor = Color3.fromRGB(def.UniformColor[1], def.UniformColor[2], def.UniformColor[3]),
			BadgeText = string.format("%s • %s Lv.%d", emp.Name, def.Title, emp.SkillLevel),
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
		string.format("%s joined your empire as a %s!", chosenName, def.Title),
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

	local cost = EmployeeCatalog.GetTrainCost(def, target.SkillLevel)
	if not EconomyService.SpendCash(player, cost) then
		return { Success = false, Message = "Not enough cash to train " .. target.Name .. "." }
	end

	target.SkillLevel += 1
	PlayerDataService.MarkDirty(player)

	rebuildStaffVisuals(player)
	BusinessService.RefreshAllVisuals(player)
	EconomyService.SyncLeaderstats(player)
	EconomyService.BroadcastState(player)
	EconomyService.SendToast(
		player,
		"Staff Promoted!",
		string.format("%s (%s) reached Skill Lv.%d!", target.Name, def.Title, target.SkillLevel),
		"success"
	)

	return { Success = true, Message = "Trained to Skill Lv." .. tostring(target.SkillLevel) }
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
