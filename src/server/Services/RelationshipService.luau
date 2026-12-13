--!strict
--[[
	RelationshipService.luau
	Server-authoritative NPC Relationships, Dialogue Choices, Persistent Memories,
	Age-Appropriate Dating, Consent-Based Marriage, Shared Family Homes, and
	Household Activities for AVERON.
]]

local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NpcCatalog = require(ReplicatedStorage.Shared.Config.NpcCatalog)
local HousingCatalog = require(ReplicatedStorage.Shared.Config.HousingCatalog)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)
local SecurityService = require(script.Parent.SecurityService)

type ActionResult = DataTypes.ActionResult
type PlayerData = DataTypes.PlayerData
type NpcRelationshipSave = DataTypes.NpcRelationshipSave

local RelationshipService = {}

local function ensureRelationship(data: PlayerData, npcId: string): NpcRelationshipSave
	if not data.Relationships then
		data.Relationships = {}
	end
	local rel = data.Relationships[npcId]
	if not rel then
		rel = {
			Affinity = 0,
			Trust = 50,
			Stage = "stranger",
			LastInteractedAt = 0,
			Memories = {},
		}
		data.Relationships[npcId] = rel
	end
	return rel
end

local function pushMemory(rel: NpcRelationshipSave, tag: string, impact: number)
	table.insert(rel.Memories, 1, {
		Tag = string.sub(tag, 1, 64),
		Timestamp = os.time(),
		Impact = math.clamp(math.floor(impact + 0.5), -25, 25),
	})
	while #rel.Memories > NpcCatalog.MaxMemoriesPerNpc do
		table.remove(rel.Memories)
	end
end

function RelationshipService.TalkToNpc(player: Player, npcId: any, optionId: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "NpcInteract") then
		return { Success = false, Message = "Please wait a moment." }
	end
	if not SecurityService.IsValidString(npcId, 48) or not SecurityService.IsValidString(optionId, 48) then
		return { Success = false, Message = "Invalid dialogue request." }
	end
	local npcDef = NpcCatalog.Get(npcId)
	if not npcDef then
		return { Success = false, Message = "NPC not found." }
	end

	local chosen = nil
	for _, opt in ipairs(npcDef.DialogueOptions) do
		if opt.Id == optionId then
			chosen = opt
			break
		end
	end
	if not chosen then
		return { Success = false, Message = "Dialogue option not found." }
	end

	local data = PlayerDataService.GetData(player)
	if not data then
		return { Success = false, Message = "Profile not loaded." }
	end

	local rel = ensureRelationship(data, npcId)
	local now = os.time()
	if (now - rel.LastInteractedAt) < NpcCatalog.InteractionCooldownSeconds then
		local waitSec = NpcCatalog.InteractionCooldownSeconds - (now - rel.LastInteractedAt)
		return { Success = false, Message = string.format("%s is busy for %ds.", npcDef.Name, waitSec) }
	end

	rel.Affinity = math.clamp(rel.Affinity + chosen.AffinityDelta, -100, 100)
	rel.Trust = math.clamp(rel.Trust + chosen.TrustDelta, 0, 100)
	rel.Stage = NpcCatalog.GetStageForAffinity(rel.Affinity, rel.Stage)
	rel.LastInteractedAt = now

	if chosen.MemoryTag then
		pushMemory(rel, chosen.MemoryTag, chosen.AffinityDelta)
	end

	-- Positive/negative impact on household happiness if talking to spouse
	if data.Household and data.Household.SpouseNpcId == npcId then
		local hDelta = if chosen.AffinityDelta >= 0 then 5 else -8
		data.Household.Happiness = math.clamp(data.Household.Happiness + hDelta, 0, 100)
	end

	PlayerDataService.MarkDirty(player)
	EconomyService.BroadcastState(player)

	return {
		Success = true,
		Message = npcDef.Name .. ': "' .. chosen.Reply .. '"',
		Data = {
			Reply = chosen.Reply,
			Affinity = rel.Affinity,
			Trust = rel.Trust,
			Stage = rel.Stage,
		},
	}
end

function RelationshipService.DoSocialActivity(player: Player, npcId: any, activityId: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "NpcInteract") then
		return { Success = false, Message = "Please wait." }
	end
	if not SecurityService.IsValidString(npcId, 48) or not SecurityService.IsValidString(activityId, 48) then
		return { Success = false, Message = "Invalid activity request." }
	end
	local npcDef = NpcCatalog.Get(npcId)
	local actDef = NpcCatalog.GetActivity(activityId)
	if not npcDef or not actDef then
		return { Success = false, Message = "NPC or activity not found." }
	end
	local data = PlayerDataService.GetData(player)
	if not data then
		return { Success = false, Message = "Profile not loaded." }
	end

	local rel = ensureRelationship(data, npcId)
	local now = os.time()
	if (now - rel.LastInteractedAt) < NpcCatalog.InteractionCooldownSeconds then
		return { Success = false, Message = "Please wait a few seconds before the next outing." }
	end

	if actDef.CostCash > 0 then
		if not EconomyService.SpendFromCashOrBank(player, actDef.CostCash) then
			return { Success = false, Message = string.format("Need $%d (Cash or Bank) for %s.", actDef.CostCash, actDef.Name) }
		end
	end

	rel.Affinity = math.clamp(rel.Affinity + actDef.AffinityGain, -100, 100)
	rel.Trust = math.clamp(rel.Trust + actDef.TrustGain, 0, 100)
	rel.Stage = NpcCatalog.GetStageForAffinity(rel.Affinity, rel.Stage)
	rel.LastInteractedAt = now
	pushMemory(rel, "Enjoyed " .. actDef.Name, actDef.AffinityGain)

	if data.Household and data.Household.SpouseNpcId == npcId then
		data.Household.Happiness = math.clamp(data.Household.Happiness + actDef.HouseholdHappinessGain, 0, 100)
		data.Household.LastFamilyActivityAt = now
	end

	PlayerDataService.MarkDirty(player)
	EconomyService.BroadcastState(player)
	EconomyService.SendToast(player, actDef.Name, string.format("Great time with %s! (+%d Affinity)", npcDef.Name, actDef.AffinityGain), "success")
	return { Success = true, Message = string.format("Completed %s with %s!", actDef.Name, npcDef.Name) }
end

function RelationshipService.RelationshipAction(player: Player, npcId: any, actionId: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "FamilyAction") then
		return { Success = false, Message = "Please wait." }
	end
	if not SecurityService.IsValidString(npcId, 48) or not SecurityService.IsValidString(actionId, 32) then
		return { Success = false, Message = "Invalid relationship action." }
	end
	local npcDef = NpcCatalog.Get(npcId)
	if not npcDef then
		return { Success = false, Message = "NPC not found." }
	end
	local data = PlayerDataService.GetData(player)
	if not data then
		return { Success = false, Message = "Profile not loaded." }
	end

	local rel = ensureRelationship(data, npcId)

	if actionId == "reconcile" then
		if rel.Affinity >= 15 then
			return { Success = false, Message = "Your relationship with " .. npcDef.Name .. " is already on good terms." }
		end
		rel.Affinity = math.min(20, rel.Affinity + 22)
		rel.Trust = math.min(100, rel.Trust + 12)
		rel.Stage = NpcCatalog.GetStageForAffinity(rel.Affinity, nil)
		pushMemory(rel, "Reconciled sincerely", 15)
		PlayerDataService.MarkDirty(player)
		EconomyService.BroadcastState(player)
		EconomyService.SendToast(player, "Reconciliation", npcDef.Name .. " appreciated your sincere apology.", "success")
		return { Success = true, Message = "Reconciled with " .. npcDef.Name .. "." }

	elseif actionId == "start_dating" then
		if not npcDef.Romanceable then
			return { Success = false, Message = npcDef.Name .. " prefers to remain friends." }
		end
		if data.Household.SpouseNpcId and data.Household.SpouseNpcId ~= npcId then
			return { Success = false, Message = "You are already married." }
		end
		if rel.Affinity < 55 or rel.Trust < 60 then
			return { Success = false, Message = "Build Affinity (55+) and Trust (60+) before asking " .. npcDef.Name .. " to date." }
		end
		rel.Stage = "dating"
		pushMemory(rel, "Started dating", 12)
		PlayerDataService.MarkDirty(player)
		EconomyService.BroadcastState(player)
		EconomyService.SendToast(player, "Dating!", "You and " .. npcDef.Name .. " are now dating!", "success")
		return { Success = true, Message = "Now dating " .. npcDef.Name .. "!" }

	elseif actionId == "propose" then
		if data.Household.SpouseNpcId then
			return { Success = false, Message = "You are already married." }
		end
		if rel.Stage ~= "dating" then
			return { Success = false, Message = "You must be dating " .. npcDef.Name .. " before proposing." }
		end
		if rel.Affinity < 80 or rel.Trust < 75 then
			pushMemory(rel, "Proposal felt too soon", -5)
			PlayerDataService.MarkDirty(player)
			return { Success = false, Message = npcDef.Name .. " says it's a little early — reach 80+ Affinity & 75+ Trust first!" }
		end
		rel.Stage = "engaged"
		data.Household.EngagedNpcId = npcId
		pushMemory(rel, "Said YES to marriage proposal!", 20)
		PlayerDataService.MarkDirty(player)
		EconomyService.BroadcastState(player)
		EconomyService.SendToast(player, "Engaged!", npcDef.Name .. " said YES! Plan your AVERON wedding anytime.", "success")
		return { Success = true, Message = "Engaged to " .. npcDef.Name .. "!" }

	elseif actionId == "marry" then
		if data.Household.SpouseNpcId then
			return { Success = false, Message = "You are already married." }
		end
		if data.Household.EngagedNpcId ~= npcId or rel.Stage ~= "engaged" then
			return { Success = false, Message = "Get engaged to " .. npcDef.Name .. " first." }
		end
		if data.Housing.CurrentHomeId == "community_shelter" then
			return { Success = false, Message = "Move into at least an Apartment before setting up a shared marital home." }
		end
		if not EconomyService.SpendFromCashOrBank(player, NpcCatalog.WeddingCostCash) then
			return { Success = false, Message = string.format("Need $%d (Cash or Bank) for the AVERON wedding venue.", NpcCatalog.WeddingCostCash) }
		end

		rel.Stage = "spouse"
		rel.Affinity = math.min(100, rel.Affinity + 15)
		data.Household.SpouseNpcId = npcId
		data.Household.EngagedNpcId = nil
		data.Household.MarriageAt = os.time()
		data.Household.SharedHomeId = data.Housing.CurrentHomeId
		data.Household.Happiness = 95
		pushMemory(rel, "Married in AVERON!", 25)
		PlayerDataService.MarkDirty(player)
		EconomyService.BroadcastState(player)
		EconomyService.SendToast(
			player,
			"Just Married!",
			string.format("Congratulations! You & %s now share a household (+$%d spouse contribution per rent cycle).", npcDef.Name, npcDef.SpouseIncomePerCycle),
			"success"
		)
		return { Success = true, Message = "Married " .. npcDef.Name .. "!" }

	elseif actionId == "separate" then
		if data.Household.SpouseNpcId ~= npcId and data.Household.EngagedNpcId ~= npcId and rel.Stage ~= "dating" then
			return { Success = false, Message = "No active romantic partnership with " .. npcDef.Name .. "." }
		end
		if data.Household.SpouseNpcId == npcId then
			data.Household.SpouseNpcId = nil
			data.Household.SharedHomeId = nil
		end
		if data.Household.EngagedNpcId == npcId then
			data.Household.EngagedNpcId = nil
		end
		rel.Affinity = math.max(-20, rel.Affinity - 25)
		rel.Stage = NpcCatalog.GetStageForAffinity(rel.Affinity, nil)
		pushMemory(rel, "Parted ways respectfully", -15)
		PlayerDataService.MarkDirty(player)
		EconomyService.BroadcastState(player)
		EconomyService.SendToast(player, "Relationship Update", "You and " .. npcDef.Name .. " have parted ways. Your property remains safe.", "info")
		return { Success = true, Message = "Separated respectfully from " .. npcDef.Name .. "." }
	end

	return { Success = false, Message = "Unknown relationship action." }
end

function RelationshipService.FamilyAction(player: Player, actionId: any, arg: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "FamilyAction") then
		return { Success = false, Message = "Please wait." }
	end
	if not SecurityService.IsValidString(actionId, 32) then
		return { Success = false, Message = "Invalid family action." }
	end
	local data = PlayerDataService.GetData(player)
	if not data or not data.Household then
		return { Success = false, Message = "Profile not loaded." }
	end

	if actionId == "family_outing" then
		if not data.Household.SpouseNpcId and #data.Household.FamilyMembers == 0 then
			return { Success = false, Message = "Start a household or adopt a family member first." }
		end
		local cost = 60
		if not EconomyService.SpendFromCashOrBank(player, cost) then
			return { Success = false, Message = "Need $60 for a Family Day Out." }
		end
		data.Household.Happiness = math.min(100, data.Household.Happiness + 20)
		data.Household.LastFamilyActivityAt = os.time()
		if data.Household.SpouseNpcId then
			local rel = ensureRelationship(data, data.Household.SpouseNpcId)
			rel.Affinity = math.min(100, rel.Affinity + 6)
			pushMemory(rel, "Wonderful family day out", 8)
		end
		PlayerDataService.MarkDirty(player)
		EconomyService.BroadcastState(player)
		EconomyService.SendToast(player, "Family Time", "Everyone loved the AVERON family outing! (+20 Happiness)", "success")
		return { Success = true, Message = "Family Happiness boosted to " .. tostring(data.Household.Happiness) .. "%!" }

	elseif actionId == "adopt_child" or actionId == "adopt_pet" then
		if data.Housing.CurrentHomeId == "community_shelter" then
			return { Success = false, Message = "Move into a stable residence before growing your household." }
		end
		if #data.Household.FamilyMembers >= NpcCatalog.MaxFamilyMembers then
			return { Success = false, Message = "Maximum household size reached (6)." }
		end
		local isPet = (actionId == "adopt_pet")
		local cost = if isPet then NpcCatalog.PetAdoptionCostCash else NpcCatalog.AdoptionCostCash
		if not EconomyService.SpendFromCashOrBank(player, cost) then
			return { Success = false, Message = string.format("Need $%d (Cash or Bank).", cost) }
		end
		local defaultNames = if isPet then { "Nova", "Milo", "Luna", "Atlas", "Pip" } else { "Leo", "Aria", "Noah", "Chloe", "Sam", "Zoe" }
		local customName = if type(arg) == "string" and #arg >= 2 then string.sub(arg, 1, 20) else defaultNames[(#data.Household.FamilyMembers % #defaultNames) + 1]
		table.insert(data.Household.FamilyMembers, {
			Id = "FAM_" .. string.sub(HttpService:GenerateGUID(false), 1, 6),
			Name = customName,
			Kind = if isPet then "Pet" else "Child",
			JoinedAt = os.time(),
		})
		data.Household.Happiness = math.min(100, data.Household.Happiness + 15)
		PlayerDataService.MarkDirty(player)
		EconomyService.BroadcastState(player)
		EconomyService.SendToast(player, "Welcome Home!", customName .. " joined your AVERON family!", "success")
		return { Success = true, Message = customName .. " joined your household!" }
	end

	return { Success = false, Message = "Unknown family action." }
end

function RelationshipService.GetOverview(player: Player): any
	local data = PlayerDataService.GetData(player)
	if not data then
		return nil
	end
	local phase = NpcCatalog.GetSchedulePhase(Lighting.ClockTime)
	local npcs = {}
	for _, npcId in ipairs(NpcCatalog.OrderedIds) do
		local def = NpcCatalog.Items[npcId]
		if def then
			local rel = data.Relationships[npcId]
			local schedLoc = (def.Schedule :: any)[phase] or "AVERON City"
			table.insert(npcs, {
				Id = def.Id,
				Name = def.Name,
				Role = def.Role,
				Bio = def.Bio,
				Greeting = def.Greeting,
				Romanceable = def.Romanceable,
				SpouseIncomePerCycle = def.SpouseIncomePerCycle,
				CurrentLocation = schedLoc,
				SchedulePhase = phase,
				Affinity = if rel then rel.Affinity else 0,
				Trust = if rel then rel.Trust else 50,
				Stage = if rel then rel.Stage else "stranger",
				Memories = if rel then rel.Memories else {},
				DialogueOptions = def.DialogueOptions,
			})
		end
	end

	local homeDef = HousingCatalog.Get(data.Housing.CurrentHomeId)
	return {
		Npcs = npcs,
		Household = data.Household,
		CurrentHomeName = if homeDef then homeDef.Name else "Starter Apartment",
		Activities = NpcCatalog.SocialActivities,
		OrderedActivityIds = NpcCatalog.OrderedActivityIds,
		WeddingCostCash = NpcCatalog.WeddingCostCash,
		AdoptionCostCash = NpcCatalog.AdoptionCostCash,
		PetAdoptionCostCash = NpcCatalog.PetAdoptionCostCash,
	}
end

return RelationshipService
