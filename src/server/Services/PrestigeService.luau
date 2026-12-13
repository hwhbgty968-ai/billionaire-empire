--!strict
--[[
	PrestigeService.luau
	Server-authoritative Empire Reset & Prestige progression.
	At $1,000,000+ Net Worth, players may Prestige to gain a permanent +50%
	Empire Revenue multiplier per Prestige Level while keeping all Collectibles,
	Achievements, and Showcase Endorsements.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local QuestCatalog = require(ReplicatedStorage.Shared.Config.QuestCatalog)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)
local PlotService = require(script.Parent.PlotService)
local BuildingService = require(script.Parent.BuildingService)
local BusinessService = require(script.Parent.BusinessService)
local EmployeeService = require(script.Parent.EmployeeService)
local SecurityService = require(script.Parent.SecurityService)

type ActionResult = DataTypes.ActionResult

local PrestigeService = {}

function PrestigeService.TriggerPrestige(player: Player): ActionResult
	if not SecurityService.CheckRateLimit(player, "TriggerPrestige") then
		return { Success = false, Message = "Please wait." }
	end

	local data = PlayerDataService.GetData(player)
	local slot = PlotService.GetPlayerPlot(player)
	if not data or not slot then
		return { Success = false, Message = "Profile or plot not ready." }
	end

	local metrics = EconomyService.ComputeMetrics(data)
	if metrics.NetWorth < QuestCatalog.PrestigeMinNetWorth then
		return {
			Success = false,
			Message = "Reach $1,000,000 Net Worth to unlock Empire Prestige!",
		}
	end

	-- Increment Prestige Level and reset operational empire while keeping Collectibles, Achievements, Relationships & Family
	data.PrestigeLevel += 1
	data.Cash = GameConfig.Economy.StartingCash * (1 + data.PrestigeLevel)
	data.BankBalance = 0
	data.Businesses = {}
	data.BusinessOps = {}
	data.Structures = {}
	data.Employees = {}
	data.Upgrades = {}
	data.UnlockedDistricts = {
		starter_district = true,
	}
	if data.StockPortfolio then
		data.StockPortfolio.Positions = {}
		data.StockPortfolio.LimitOrders = {}
	end

	-- Clear 3D plot visuals cleanly
	slot.BusinessesFolder:ClearAllChildren()
	slot.StructuresFolder:ClearAllChildren()
	slot.StaffFolder:ClearAllChildren()
	slot.CustomersFolder:ClearAllChildren()
	BuildingService.ClearPlayer(player)

	PlayerDataService.MarkDirty(player)
	BusinessService.RefreshAllVisuals(player)
	EmployeeService.RestorePlayerEmployees(player)
	EconomyService.SyncLeaderstats(player)
	EconomyService.BroadcastState(player)
	EconomyService.SendToast(
		player,
		"EMPIRE PRESTIGE LEVEL " .. tostring(data.PrestigeLevel) .. "!",
		string.format("Permanent +%d%% Revenue Multiplier unlocked!", data.PrestigeLevel * QuestCatalog.PrestigeBonusPerLevelPct),
		"success"
	)

	return { Success = true, Message = "Prestiged to Level " .. tostring(data.PrestigeLevel) }
end

return PrestigeService
