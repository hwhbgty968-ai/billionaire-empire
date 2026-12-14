--!strict
--[[
	BusinessService.luau
	Server-authoritative business founding, upgrading, 3D plot construction,
	and passive revenue generation loop.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local BusinessCatalog = require(ReplicatedStorage.Shared.Config.BusinessCatalog)
local UpgradeCatalog = require(ReplicatedStorage.Shared.Config.UpgradeCatalog)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)
local PlotService = require(script.Parent.PlotService)
local SecurityService = require(script.Parent.SecurityService)
local StructureBuilder = require(script.Parent.Parent.Builders.StructureBuilder)

type ActionResult = DataTypes.ActionResult

local BusinessService = {}

local function rebuildBusinessVisual(player: Player, businessId: string)
	local slot = PlotService.GetPlayerPlot(player)
	local data = PlayerDataService.GetData(player)
	if not slot or not data then
		return
	end

	local existing = slot.BusinessesFolder:FindFirstChild("Business_" .. businessId)
	if existing then
		existing:Destroy()
	end

	local bSave = data.Businesses[businessId]
	local def = BusinessCatalog.Get(businessId)
	if not bSave or not def then
		return
	end

	local metrics = EconomyService.ComputeMetrics(data)
	local revPerSec = BusinessCatalog.GetRevenuePerSec(def, bSave.Level, metrics.EffectiveRevenueMultiplier)
	local model = StructureBuilder.BuildBusinessModel(def, bSave.Level, slot.Origin, player.DisplayName, revPerSec)
	model.Parent = slot.BusinessesFolder
end

function BusinessService.RefreshAllVisuals(player: Player)
	local data = PlayerDataService.GetData(player)
	if not data then
		return
	end
	for businessId in pairs(data.Businesses) do
		rebuildBusinessVisual(player, businessId)
	end
end

function BusinessService.RestorePlayerBusinesses(player: Player)
	BusinessService.RefreshAllVisuals(player)
end

function BusinessService.FoundBusiness(player: Player, businessId: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "FoundBusiness") then
		return { Success = false, Message = "Too many requests. Please wait." }
	end
	if not SecurityService.IsValidString(businessId, 64) then
		return { Success = false, Message = "Invalid business ID." }
	end

	local def = BusinessCatalog.Get(businessId)
	if not def then
		return { Success = false, Message = "Business not found in catalog." }
	end

	local data = PlayerDataService.GetData(player)
	local slot = PlotService.GetPlayerPlot(player)
	if not data or not slot then
		return { Success = false, Message = "Plot or profile not ready." }
	end

	if data.Businesses[businessId] then
		return { Success = false, Message = "You already own " .. def.Name .. "." }
	end

	if not data.UnlockedDistricts[def.DistrictId] then
		return { Success = false, Message = "Unlock the required city district in the City map first!" }
	end

	if not EconomyService.SpendCash(player, def.FoundCost) then
		return { Success = false, Message = "Not enough cash to found " .. def.Name .. "." }
	end

	data.Businesses[businessId] = {
		Id = businessId,
		Level = 1,
		FoundedAt = os.time(),
		TotalEarned = 0,
	}
	PlayerDataService.MarkDirty(player)

	rebuildBusinessVisual(player, businessId)
	EconomyService.SyncLeaderstats(player)
	EconomyService.BroadcastState(player)
	EconomyService.SendToast(player, "Business Founded!", def.Name .. " is now open and generating income!", "success")

	return { Success = true, Message = "Founded " .. def.Name }
end

function BusinessService.UpgradeBusiness(player: Player, businessId: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "UpgradeBusiness") then
		return { Success = false, Message = "Too many requests. Please wait." }
	end
	if not SecurityService.IsValidString(businessId, 64) then
		return { Success = false, Message = "Invalid business ID." }
	end

	local def = BusinessCatalog.Get(businessId)
	if not def then
		return { Success = false, Message = "Business not found." }
	end

	local data = PlayerDataService.GetData(player)
	if not data then
		return { Success = false, Message = "Profile not loaded." }
	end

	local bSave = data.Businesses[businessId]
	if not bSave then
		return { Success = false, Message = "You do not own this business yet." }
	end

	if bSave.Level >= def.MaxLevel then
		return { Success = false, Message = def.Name .. " is already at max level!" }
	end

	local cost = BusinessCatalog.GetUpgradeCost(def, bSave.Level)
	if not EconomyService.SpendCash(player, cost) then
		return { Success = false, Message = "Not enough cash for upgrade." }
	end

	bSave.Level += 1
	PlayerDataService.MarkDirty(player)

	rebuildBusinessVisual(player, businessId)
	EconomyService.SyncLeaderstats(player)
	EconomyService.BroadcastState(player)
	EconomyService.SendToast(
		player,
		"Business Upgraded!",
		string.format("%s reached Level %d!", def.Name, bSave.Level),
		"success"
	)

	return { Success = true, Message = "Upgraded to Level " .. tostring(bSave.Level) }
end

function BusinessService.Init()
	-- Server-authoritative passive income, realistic loss drain, and employee XP tick
	task.spawn(function()
		local tickSeconds = GameConfig.Economy.IncomeTickSeconds
		local tickCounter = 0
		while true do
			task.wait(tickSeconds)
			tickCounter += 1
			for _, player in ipairs(Players:GetPlayers()) do
				local data = PlayerDataService.GetData(player)
				if data then
					local metrics = EconomyService.ComputeMetrics(data)
					local hasBusinesses = false
					for businessId, bSave in pairs(data.Businesses) do
						hasBusinesses = true
						local def = BusinessCatalog.Get(businessId)
						if def then
							local rev = BusinessCatalog.GetRevenuePerSec(def, bSave.Level, metrics.EffectiveRevenueMultiplier)
							local exp = BusinessCatalog.GetExpensePerSec(def, bSave.Level)
							bSave.TotalEarned += math.max(0, rev - exp) * tickSeconds
						end
					end

					-- Gradual employee experience gain every 15 seconds while businesses operate
					if hasBusinesses and (tickCounter % 15 == 0) and #data.Employees > 0 then
						for _, emp in ipairs(data.Employees) do
							emp.Experience = math.min(1000, (emp.Experience or 0) + 2)
						end
						PlayerDataService.MarkDirty(player)
					end

					local netTick = metrics.ProfitPerSec * tickSeconds
					if netTick > 0 then
						EconomyService.AddCash(player, netTick, true)
						EconomyService.BroadcastState(player)
					elseif netTick < 0 then
						-- Operating loss: drain Cash first, then Bank safely without ever going below $0
						local totalAvail = data.Cash + (data.BankBalance or 0)
						local deduct = math.min(totalAvail, math.abs(netTick))
						if deduct > 0 then
							EconomyService.SpendFromCashOrBank(player, deduct)
							EconomyService.BroadcastState(player)
						end
					end
				end
			end
		end
	end)
end

return BusinessService
