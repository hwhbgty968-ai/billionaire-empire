--!strict
--[[
	InteractionService.luau
	Consistent, server-authoritative contextual interaction system for AVERON:
	Doors, Computers, Furniture, Shops, Objects, Buildings, Vehicles, and NPCs.
	Enforces rate limits, distance validation (<= 18 studs), and uniform ProximityPrompts.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Network.Remotes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)
local SecurityService = require(script.Parent.SecurityService)

local InteractionService = {}

export type InteractionConfig = {
	Parent: BasePart,
	Kind: string, -- "Door" | "Computer" | "Furniture" | "Shop" | "Object" | "Building" | "Vehicle" | "NPC"
	ActionText: string,
	ObjectText: string,
	MaxDistance: number?,
	HoldDuration: number?,
	OnInteract: (player: Player) -> (),
}

function InteractionService.Register(cfg: InteractionConfig): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = cfg.ActionText
	prompt.ObjectText = cfg.ObjectText
	prompt.MaxActivationDistance = cfg.MaxDistance or 12
	prompt.HoldDuration = cfg.HoldDuration or 0
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("InteractionKind", cfg.Kind)
	prompt.Parent = cfg.Parent

	prompt.Triggered:Connect(function(player: Player)
		if not SecurityService.CheckRateLimit(player, "WorldInteract") then
			return
		end
		-- Server-side distance validation against exploits
		local char = player.Character
		local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
		if not hrp or not hrp:IsA("BasePart") then
			return
		end
		local maxAllowed = (cfg.MaxDistance or 12) + 8
		if (hrp.Position - cfg.Parent.Position).Magnitude > maxAllowed then
			return
		end
		cfg.OnInteract(player)
	end)

	return prompt
end

function InteractionService.AttachDoor(doorPart: BasePart, label: string)
	local isOpen = false
	local closedCFrame = doorPart.CFrame
	local openCFrame = closedCFrame * CFrame.new(doorPart.Size.X * 0.85, 0, 0)

	InteractionService.Register({
		Parent = doorPart,
		Kind = "Door",
		ActionText = "Open / Close",
		ObjectText = label,
		MaxDistance = 10,
		OnInteract = function(player: Player)
			local data = PlayerDataService.GetData(player)
			if data and data.Profile and data.Profile.Settings and data.Profile.Settings.DoorLocked then
				EconomyService.SendToast(player, label, "Door is locked. Toggle Door Lock in Smartphone -> Settings.", "warning")
				return
			end
			isOpen = not isOpen
			doorPart.CFrame = if isOpen then openCFrame else closedCFrame
			doorPart.CanCollide = not isOpen
			doorPart.Transparency = if isOpen then 0.55 else 0.15
		end,
	})
end

function InteractionService.AttachSeatFurniture(part: BasePart, label: string, energyBoost: number)
	InteractionService.Register({
		Parent = part,
		Kind = "Furniture",
		ActionText = "Relax",
		ObjectText = label,
		MaxDistance = 10,
		OnInteract = function(player: Player)
			local data = PlayerDataService.GetData(player)
			if data and data.Profile then
				data.Profile.Energy = math.clamp(data.Profile.Energy + energyBoost, 0, 100)
				PlayerDataService.MarkDirty(player)
				EconomyService.BroadcastState(player)
				EconomyService.SendToast(player, label, string.format("Rested comfortably! Energy: %d%%", data.Profile.Energy), "success")
			end
		end,
	})
end

function InteractionService.AttachComputer(part: BasePart, label: string)
	InteractionService.Register({
		Parent = part,
		Kind = "Computer",
		ActionText = "Use Workstation",
		ObjectText = label,
		MaxDistance = 10,
		OnInteract = function(player: Player)
			local data = PlayerDataService.GetData(player)
			if data and data.Profile and data.Profile.Skills then
				data.Profile.Skills.Tech = math.clamp(data.Profile.Skills.Tech + 1, 1, 100)
				PlayerDataService.MarkDirty(player)
				EconomyService.BroadcastState(player)
			end
			EconomyService.SendToast(player, label, "Workstation synced (+1 Tech Skill). Press Tab for ASX Stocks & Business Ops!", "info")
		end,
	})
end

function InteractionService.AttachStorage(part: BasePart, label: string)
	InteractionService.Register({
		Parent = part,
		Kind = "Object",
		ActionText = "Access Storage",
		ObjectText = label,
		MaxDistance = 10,
		OnInteract = function(player: Player)
			local ev = Remotes.GetEvent(Remotes.Events.ToastNotification)
			ev:FireClient(player, {
				Title = label,
				Message = "Open Smartphone -> Shop & Bag to store or retrieve personal items!",
				Kind = "info",
			})
		end,
	})
end

return InteractionService
