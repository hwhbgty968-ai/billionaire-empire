--!strict
--[[
	CareerService.luau
	Server-authoritative Phase 3 Wave 1 Careers & Side Hustles:
	- 6 playable traditional careers with shifts, pay, cooldowns, and 5-rank promotions
	- 4 playable side hustles combinable with any main career, with skill levels 1-10
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CareerCatalog = require(ReplicatedStorage.Shared.Config.CareerCatalog)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)
local SecurityService = require(script.Parent.SecurityService)

type ActionResult = DataTypes.ActionResult

local CareerService = {}

-- Server-enforced cooldown timestamps per userId
local _lastShiftAt: { [number]: number } = {}
local _lastHustleAt: { [number]: { [string]: number } } = {}

function CareerService.ApplyCareer(player: Player, careerId: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "CareerAction") then
		return { Success = false, Message = "Please wait a moment." }
	end
	if not SecurityService.IsValidString(careerId, 64) then
		return { Success = false, Message = "Invalid career ID." }
	end

	local def = CareerCatalog.GetCareer(careerId)
	if not def then
		return { Success = false, Message = "Career not found." }
	end

	local data = PlayerDataService.GetData(player)
	if not data then
		return { Success = false, Message = "Profile not loaded." }
	end

	data.ActiveCareerId = careerId
	if not data.CareerProgress[careerId] then
		data.CareerProgress[careerId] = {
			RankIndex = 1,
			ShiftsCompleted = 0,
			TotalEarned = 0,
		}
	end

	PlayerDataService.MarkDirty(player)
	EconomyService.BroadcastState(player)
	EconomyService.SendToast(
		player,
		"Career Started!",
		string.format("You joined %s as %s!", def.Organization, def.Ranks[data.CareerProgress[careerId].RankIndex]),
		"success"
	)

	return { Success = true, Message = "Joined " .. def.Name }
end

function CareerService.WorkCareerShift(player: Player): ActionResult
	if not SecurityService.CheckRateLimit(player, "CareerAction") then
		return { Success = false, Message = "Too many requests." }
	end

	local data = PlayerDataService.GetData(player)
	if not data then
		return { Success = false, Message = "Profile not loaded." }
	end

	local careerId = data.ActiveCareerId
	if not careerId then
		return { Success = false, Message = "Apply for a career in your Smartphone first!" }
	end

	local def = CareerCatalog.GetCareer(careerId)
	if not def then
		return { Success = false, Message = "Career definition missing." }
	end

	local now = os.clock()
	local last = _lastShiftAt[player.UserId] or 0
	local remaining = def.ShiftCooldownSeconds - (now - last)
	if remaining > 0 then
		return { Success = false, Message = string.format("Next shift available in %ds.", math.ceil(remaining)) }
	end

	local prog = data.CareerProgress[careerId]
	if not prog then
		prog = { RankIndex = 1, ShiftsCompleted = 0, TotalEarned = 0 }
		data.CareerProgress[careerId] = prog
	end

	_lastShiftAt[player.UserId] = now
	local pay = CareerCatalog.GetShiftPay(def, prog.RankIndex)
	prog.ShiftsCompleted += 1
	prog.TotalEarned += pay

	-- Check promotion
	local promoted = false
	local targetRank = math.min(#def.Ranks, 1 + math.floor(prog.ShiftsCompleted / def.ShiftsPerPromotion))
	if targetRank > prog.RankIndex then
		prog.RankIndex = targetRank
		promoted = true
	end

	EconomyService.AddCash(player, pay, true)
	PlayerDataService.MarkDirty(player)
	EconomyService.BroadcastState(player)

	if promoted then
		EconomyService.SendToast(
			player,
			"CAREER PROMOTION!",
			string.format("Promoted to %s at %s! (+$%d shift pay)", def.Ranks[prog.RankIndex], def.Organization, pay),
			"success"
		)
	else
		EconomyService.SendToast(
			player,
			"Shift Completed",
			string.format("Earned $%d as %s.", pay, def.Ranks[prog.RankIndex]),
			"success"
		)
	end

	return { Success = true, Message = string.format("Earned $%d", pay) }
end

function CareerService.CompleteSideHustle(player: Player, hustleId: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "SideHustleAction") then
		return { Success = false, Message = "Too many requests." }
	end
	if not SecurityService.IsValidString(hustleId, 64) then
		return { Success = false, Message = "Invalid side hustle ID." }
	end

	local def = CareerCatalog.GetSideHustle(hustleId)
	if not def then
		return { Success = false, Message = "Side hustle not found." }
	end

	local data = PlayerDataService.GetData(player)
	if not data then
		return { Success = false, Message = "Profile not loaded." }
	end

	local now = os.clock()
	local userHustles = _lastHustleAt[player.UserId]
	if not userHustles then
		userHustles = {}
		_lastHustleAt[player.UserId] = userHustles
	end
	local last = userHustles[hustleId] or 0
	local remaining = def.CooldownSeconds - (now - last)
	if remaining > 0 then
		return { Success = false, Message = string.format("%s ready in %ds.", def.Name, math.ceil(remaining)) }
	end

	local save = data.SideHustles[hustleId]
	if not save then
		save = { Level = 1, CompletedCount = 0, TotalEarned = 0 }
		data.SideHustles[hustleId] = save
	end

	userHustles[hustleId] = now
	local payout = CareerCatalog.GetHustlePayout(def, save.Level)
	save.CompletedCount += 1
	save.TotalEarned += payout

	local newLevel = math.min(def.MaxLevel, 1 + math.floor(save.CompletedCount / 3))
	local leveledUp = newLevel > save.Level
	save.Level = newLevel

	EconomyService.AddCash(player, payout, true)
	PlayerDataService.MarkDirty(player)
	EconomyService.BroadcastState(player)

	if leveledUp then
		EconomyService.SendToast(
			player,
			"Side Hustle Level Up!",
			string.format("%s reached Lv.%d! (+$%d)", def.Name, save.Level, payout),
			"success"
		)
	else
		EconomyService.SendToast(
			player,
			def.Name,
			string.format("Completed gig and earned $%d!", payout),
			"success"
		)
	end

	return { Success = true, Message = string.format("Earned $%d", payout) }
end

function CareerService.ClearPlayer(player: Player)
	_lastShiftAt[player.UserId] = nil
	_lastHustleAt[player.UserId] = nil
end

return CareerService
