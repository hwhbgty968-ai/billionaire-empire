--!strict
--[[
	SocialService.luau
	Multiplayer & social features:
	- Server player directory (profiles, Net Worth, Rank, Plot #)
	- Visiting other players' plots (Business Tours & City Showcases)
	- Permission-controlled Partnerships
	- Showcase Likes (once per session per target to prevent abuse)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)
local PlotService = require(script.Parent.PlotService)
local SecurityService = require(script.Parent.SecurityService)

type ActionResult = DataTypes.ActionResult

export type PlayerSummary = {
	UserId: number,
	DisplayName: string,
	Name: string,
	RankName: string,
	NetWorth: number,
	PlotIndex: number?,
	ShowcaseLikes: number,
	IsPartner: boolean,
}

local SocialService = {}

-- ownerUserId -> { [partnerUserId]: true }
local _partners: { [number]: { [number]: boolean } } = {}
-- likerUserId -> { [targetUserId]: true } (session anti-spam)
local _likedThisSession: { [number]: { [number]: boolean } } = {}

function SocialService.GetServerPlayers(requester: Player): { PlayerSummary }
	local list: { PlayerSummary } = {}
	local reqPartners = _partners[requester.UserId] or {}

	for _, other in ipairs(Players:GetPlayers()) do
		local data = PlayerDataService.GetData(other)
		if data then
			local metrics = EconomyService.ComputeMetrics(data)
			local plotIndex = PlotService.GetPlotMeta(other)
			table.insert(list, {
				UserId = other.UserId,
				DisplayName = other.DisplayName,
				Name = other.Name,
				RankName = metrics.RankName,
				NetWorth = metrics.NetWorth,
				PlotIndex = plotIndex,
				ShowcaseLikes = data.ShowcaseLikes,
				IsPartner = reqPartners[other.UserId] == true,
			})
		end
	end

	table.sort(list, function(a, b)
		return a.NetWorth > b.NetWorth
	end)

	return list
end

function SocialService.VisitPlayerPlot(visitor: Player, targetUserId: any): ActionResult
	if not SecurityService.CheckRateLimit(visitor, "VisitPlayerPlot") then
		return { Success = false, Message = "Please wait before visiting another plot." }
	end
	if not SecurityService.IsFiniteNumber(targetUserId) then
		return { Success = false, Message = "Invalid player ID." }
	end

	local target = Players:GetPlayerByUserId(targetUserId)
	if not target then
		return { Success = false, Message = "Player is no longer in this server." }
	end

	local slot = PlotService.GetPlayerPlot(target)
	if not slot then
		return { Success = false, Message = "Target player has no assigned plot." }
	end

	local char = visitor.Character
	local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
	if hrp and hrp:IsA("BasePart") then
		hrp.CFrame = CFrame.new(slot.SpawnPoint + Vector3.new(4, 0, 0))
		EconomyService.SendToast(visitor, "Business Tour", "Now visiting " .. target.DisplayName .. "'s Empire!", "info")
		if target ~= visitor then
			EconomyService.SendToast(target, "Plot Visitor", visitor.DisplayName .. " is touring your empire!", "info")
		end
		return { Success = true, Message = "Teleported to " .. target.DisplayName .. "'s plot." }
	end

	return { Success = false, Message = "Character not ready." }
end

function SocialService.LikeShowcase(liker: Player, targetUserId: any): ActionResult
	if not SecurityService.CheckRateLimit(liker, "LikeShowcase") then
		return { Success = false, Message = "Too many requests." }
	end
	if not SecurityService.IsFiniteNumber(targetUserId) then
		return { Success = false, Message = "Invalid player ID." }
	end
	if liker.UserId == targetUserId then
		return { Success = false, Message = "You cannot like your own showcase." }
	end

	local target = Players:GetPlayerByUserId(targetUserId)
	if not target then
		return { Success = false, Message = "Player not found." }
	end

	local seen = _likedThisSession[liker.UserId]
	if not seen then
		seen = {}
		_likedThisSession[liker.UserId] = seen
	end
	if seen[targetUserId] then
		return { Success = false, Message = "You already endorsed " .. target.DisplayName .. " this session." }
	end

	local targetData = PlayerDataService.GetData(target)
	if not targetData then
		return { Success = false, Message = "Target profile not loaded." }
	end

	seen[targetUserId] = true
	targetData.ShowcaseLikes += 1
	PlayerDataService.MarkDirty(target)
	EconomyService.BroadcastState(target)
	EconomyService.SendToast(target, "Showcase Endorsed!", liker.DisplayName .. " liked your empire showcase!", "success")

	return { Success = true, Message = "Endorsed " .. target.DisplayName .. "'s empire!" }
end

function SocialService.TogglePartner(owner: Player, targetUserId: any): ActionResult
	if not SecurityService.CheckRateLimit(owner, "TogglePartner") then
		return { Success = false, Message = "Too many requests." }
	end
	if not SecurityService.IsFiniteNumber(targetUserId) or owner.UserId == targetUserId then
		return { Success = false, Message = "Invalid partner target." }
	end

	local target = Players:GetPlayerByUserId(targetUserId)
	if not target then
		return { Success = false, Message = "Player not in server." }
	end

	local map = _partners[owner.UserId]
	if not map then
		map = {}
		_partners[owner.UserId] = map
	end

	if map[targetUserId] then
		map[targetUserId] = nil
		EconomyService.SendToast(owner, "Partnership Ended", target.DisplayName .. " is no longer a partner.", "info")
		return { Success = true, Message = "Removed partner " .. target.DisplayName }
	else
		map[targetUserId] = true
		EconomyService.SendToast(owner, "Partnership Active", target.DisplayName .. " is now a trusted partner!", "success")
		EconomyService.SendToast(target, "New Partnership", owner.DisplayName .. " added you as an empire partner!", "success")
		return { Success = true, Message = "Partnered with " .. target.DisplayName }
	end
end

function SocialService.IsPartner(ownerUserId: number, candidateUserId: number): boolean
	local map = _partners[ownerUserId]
	return if map then map[candidateUserId] == true else false
end

function SocialService.ClearPlayer(player: Player)
	_partners[player.UserId] = nil
	_likedThisSession[player.UserId] = nil
end

return SocialService
