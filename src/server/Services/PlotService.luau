--!strict
--[[
	PlotService.luau
	Manages plot assignment, ownership protection, visual ownership signage,
	teleportation to player plot, and clean release on player leave.
]]

local WorldService = require(script.Parent.WorldService)
local SecurityService = require(script.Parent.SecurityService)

type PlotSlot = WorldService.PlotSlot

local PlotService = {}

local _ownerByPlotIndex: { [number]: number } = {} -- plotIndex -> userId
local _plotByUserId: { [number]: PlotSlot } = {} -- userId -> PlotSlot

function PlotService.Init()
	WorldService.Init()
end

function PlotService.AssignPlot(player: Player): PlotSlot?
	if _plotByUserId[player.UserId] then
		return _plotByUserId[player.UserId]
	end

	local plots = WorldService.GetPlots()
	for _, slot in ipairs(plots) do
		if not _ownerByPlotIndex[slot.Index] then
			_ownerByPlotIndex[slot.Index] = player.UserId
			_plotByUserId[player.UserId] = slot

			slot.Folder:SetAttribute("OwnerUserId", player.UserId)
			slot.SignLabel.Text = string.format("%s's\nEMPIRE", string.upper(player.DisplayName))
			slot.SignLabel.TextColor3 = Color3.fromRGB(245, 185, 66)
			for _, bp in ipairs(slot.BorderParts) do
				bp.Color = Color3.fromRGB(16, 185, 129)
			end
			return slot
		end
	end

	warn("[PlotService] No available plots for player: " .. player.Name)
	return nil
end

function PlotService.GetPlayerPlot(player: Player): PlotSlot?
	return _plotByUserId[player.UserId]
end

function PlotService.GetPlotMeta(player: Player): (number?, { number }?)
	local slot = _plotByUserId[player.UserId]
	if not slot then
		return nil, nil
	end
	return slot.Index, { slot.Origin.X, slot.Origin.Y, slot.Origin.Z }
end

function PlotService.TeleportPlayerToPlot(player: Player, bypassRateLimit: boolean?): boolean
	if not bypassRateLimit and not SecurityService.CheckRateLimit(player, "TeleportToPlot") then
		return false
	end
	local slot = _plotByUserId[player.UserId]
	if not slot then
		return false
	end
	local character = player.Character
	if not character then
		return false
	end
	local hrp = character:FindFirstChild("HumanoidRootPart") or character:WaitForChild("HumanoidRootPart", 5)
	if hrp and hrp:IsA("BasePart") then
		local targetPos = slot.SpawnPoint + Vector3.new(0, 1.5, 0)
		pcall(function()
			player:RequestStreamAroundAsync(targetPos)
		end)
		if character.Parent then
			character:PivotTo(CFrame.new(targetPos))
			return true
		end
	end
	return false
end

function PlotService.ReleasePlot(player: Player)
	local slot = _plotByUserId[player.UserId]
	if not slot then
		return
	end

	slot.BusinessesFolder:ClearAllChildren()
	slot.StructuresFolder:ClearAllChildren()
	slot.StaffFolder:ClearAllChildren()
	slot.CustomersFolder:ClearAllChildren()
	slot.Folder:SetAttribute("OwnerUserId", nil)
	slot.SignLabel.Text = string.format("PLOT #%d\nAVAILABLE", slot.Index)
	slot.SignLabel.TextColor3 = Color3.fromRGB(248, 250, 252)
	for _, bp in ipairs(slot.BorderParts) do
		bp.Color = Color3.fromRGB(56, 189, 248)
	end

	_ownerByPlotIndex[slot.Index] = nil
	_plotByUserId[player.UserId] = nil
end

return PlotService
