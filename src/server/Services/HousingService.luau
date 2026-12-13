--!strict
--[[
	HousingService.luau
	Server-authoritative housing, rent billing, property ownership, respectful
	eviction grace, Community Shelter fallback, and guaranteed Hardship Recovery Grant
	(zero permanent progression locks).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HousingCatalog = require(ReplicatedStorage.Shared.Config.HousingCatalog)
local NpcCatalog = require(ReplicatedStorage.Shared.Config.NpcCatalog)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)
local SecurityService = require(script.Parent.SecurityService)

type ActionResult = DataTypes.ActionResult

local HousingService = {}

function HousingService.TeleportToHome(player: Player, bypassRateLimit: boolean?): boolean
	if not bypassRateLimit and not SecurityService.CheckRateLimit(player, "TeleportToHome") then
		return false
	end
	local data = PlayerDataService.GetData(player)
	if not data or not data.Housing then
		return false
	end
	local def = HousingCatalog.Get(data.Housing.CurrentHomeId) or HousingCatalog.Get("starter_apartment")
	if not def then
		return false
	end
	local char = player.Character
	if not char then
		return false
	end
	local hrp = char:FindFirstChild("HumanoidRootPart") or char:WaitForChild("HumanoidRootPart", 5)
	if hrp and hrp:IsA("BasePart") then
		local p = def.SpawnPosition
		local targetPos = Vector3.new(p[1], p[2] + 1.5, p[3])

		-- Hybrid Studio Map override: if user placed a spawn part inside Workspace.AveronStudioMap.Homes.<homeId>, use it!
		local studioMap = workspace:FindFirstChild("AveronStudioMap")
		local homesFolder = if studioMap then studioMap:FindFirstChild("Homes") else nil
		local customHome = if homesFolder then (homesFolder:FindFirstChild(def.Id) or homesFolder:FindFirstChild("starter_apartment")) else nil
		if customHome and customHome:IsA("BasePart") then
			targetPos = customHome.Position + Vector3.new(0, 3.5, 0)
		end

		pcall(function()
			player:RequestStreamAroundAsync(targetPos)
		end)
		if char.Parent then
			char:PivotTo(CFrame.new(targetPos))
			return true
		end
	end
	return false
end

function HousingService.PayRent(player: Player): ActionResult
	if not SecurityService.CheckRateLimit(player, "HousingAction") then
		return { Success = false, Message = "Please wait a moment." }
	end
	local data = PlayerDataService.GetData(player)
	if not data or not data.Housing then
		return { Success = false, Message = "Housing data not loaded." }
	end

	local homeId = data.Housing.CurrentHomeId
	local def = HousingCatalog.Get(homeId)
	if not def then
		return { Success = false, Message = "Invalid residence." }
	end

	if data.Housing.OwnedHomes[homeId] or def.RentPerCycle <= 0 then
		return { Success = false, Message = "No rent is due for " .. def.Name .. "." }
	end

	if not EconomyService.SpendFromCashOrBank(player, def.RentPerCycle) then
		return { Success = false, Message = string.format("Need $%d (Cash or Bank) to pay rent.", def.RentPerCycle) }
	end

	data.Housing.LastRentPaidAt = os.time()
	data.Housing.MissedRentCycles = 0
	data.Housing.InHardship = false
	PlayerDataService.MarkDirty(player)
	EconomyService.BroadcastState(player)
	EconomyService.SendToast(player, "Rent Paid", string.format("Paid $%d rent for %s.", def.RentPerCycle, def.Name), "success")

	return { Success = true, Message = "Paid rent for " .. def.Name }
end

function HousingService.RentHousing(player: Player, housingId: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "HousingAction") then
		return { Success = false, Message = "Please wait a moment." }
	end
	if not SecurityService.IsValidString(housingId, 64) then
		return { Success = false, Message = "Invalid property ID." }
	end

	local def = HousingCatalog.Get(housingId)
	if not def or not def.CanRent then
		return { Success = false, Message = "This property is not available for rent." }
	end

	local data = PlayerDataService.GetData(player)
	if not data then
		return { Success = false, Message = "Profile not loaded." }
	end

	if data.Housing.CurrentHomeId == housingId then
		return { Success = false, Message = "You already live in " .. def.Name .. "." }
	end

	local isOwned = data.Housing.OwnedHomes[housingId] == true
	if not isOwned and def.RentPerCycle > 0 then
		if not EconomyService.SpendFromCashOrBank(player, def.RentPerCycle) then
			return { Success = false, Message = string.format("Need $%d first-cycle rent.", def.RentPerCycle) }
		end
	end

	data.Housing.CurrentHomeId = housingId
	data.Housing.LastRentPaidAt = os.time()
	data.Housing.MissedRentCycles = 0
	data.Housing.InHardship = (housingId == "community_shelter")

	PlayerDataService.MarkDirty(player)
	EconomyService.BroadcastState(player)
	EconomyService.SendToast(player, "Residence Updated", "You moved into " .. def.Name .. "!", "success")

	return { Success = true, Message = "Moved into " .. def.Name }
end

function HousingService.BuyHousing(player: Player, housingId: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "HousingAction") then
		return { Success = false, Message = "Please wait a moment." }
	end
	if not SecurityService.IsValidString(housingId, 64) then
		return { Success = false, Message = "Invalid property ID." }
	end

	local def = HousingCatalog.Get(housingId)
	if not def or not def.CanBuy or def.BuyPrice <= 0 then
		return { Success = false, Message = "This property cannot be purchased." }
	end

	local data = PlayerDataService.GetData(player)
	if not data then
		return { Success = false, Message = "Profile not loaded." }
	end

	if data.Housing.OwnedHomes[housingId] then
		data.Housing.CurrentHomeId = housingId
		data.Housing.InHardship = false
		PlayerDataService.MarkDirty(player)
		EconomyService.BroadcastState(player)
		return { Success = true, Message = "Switched residence to owned " .. def.Name }
	end

	if not EconomyService.SpendFromCashOrBank(player, def.BuyPrice) then
		return { Success = false, Message = string.format("Need $%d (Cash or Bank) to buy %s.", def.BuyPrice, def.Name) }
	end

	data.Housing.OwnedHomes[housingId] = true
	data.Housing.CurrentHomeId = housingId
	data.Housing.MissedRentCycles = 0
	data.Housing.InHardship = false
	PlayerDataService.MarkDirty(player)
	EconomyService.SyncLeaderstats(player)
	EconomyService.BroadcastState(player)
	EconomyService.SendToast(player, "Property Purchased!", "You now own " .. def.Name .. " outright (zero rent)!", "success")

	return { Success = true, Message = "Purchased " .. def.Name }
end

function HousingService.ClaimHardshipGrant(player: Player): ActionResult
	if not SecurityService.CheckRateLimit(player, "HousingAction") then
		return { Success = false, Message = "Please wait a moment." }
	end
	local data = PlayerDataService.GetData(player)
	if not data or not data.Housing then
		return { Success = false, Message = "Profile not loaded." }
	end

	local totalFunds = data.Cash + (data.BankBalance or 0)
	local eligible = data.Housing.InHardship or totalFunds < 150
	if not eligible then
		return { Success = false, Message = "Community Assistance is reserved for players in financial hardship (<$150 total funds)." }
	end

	local now = os.time()
	local elapsed = now - (data.Housing.LastHardshipGrantAt or 0)
	if elapsed < HousingCatalog.HardshipGrantCooldownSeconds then
		local waitSecs = HousingCatalog.HardshipGrantCooldownSeconds - elapsed
		return { Success = false, Message = string.format("Next recovery grant available in %ds. Side hustles are always open!", waitSecs) }
	end

	data.Housing.LastHardshipGrantAt = now
	EconomyService.AddCash(player, HousingCatalog.HardshipGrantCash, true)
	PlayerDataService.MarkDirty(player)
	EconomyService.BroadcastState(player)
	EconomyService.SendToast(
		player,
		"Community Assistance",
		string.format("Received $%d recovery grant. Use Careers or Side Hustles to rebuild!", HousingCatalog.HardshipGrantCash),
		"success"
	)

	return { Success = true, Message = string.format("Received $%d recovery grant", HousingCatalog.HardshipGrantCash) }
end

function HousingService.Init()
	-- Fair rent billing & respectful eviction-grace loop (checks every 15s)
	task.spawn(function()
		while true do
			task.wait(15)
			local now = os.time()
			for _, player in ipairs(Players:GetPlayers()) do
				local data = PlayerDataService.GetData(player)
				if data and data.Housing then
					local homeId = data.Housing.CurrentHomeId
					local def = HousingCatalog.Get(homeId)
					local isOwned = data.Housing.OwnedHomes[homeId] == true

					if def and def.RentPerCycle > 0 and not isOwned then
						if (now - data.Housing.LastRentPaidAt) >= HousingCatalog.RentCycleSeconds then
							-- If married, spouse contributes toward shared household rent
							local effectiveRent = def.RentPerCycle
							if data.Household and data.Household.SpouseNpcId then
								local spDef = NpcCatalog.Get(data.Household.SpouseNpcId)
								if spDef then
									effectiveRent = math.max(0, def.RentPerCycle - spDef.SpouseIncomePerCycle)
									data.Household.SharedHomeId = homeId
								end
							end
							-- Try automatic payment from Cash or Bank first
							if effectiveRent <= 0 or EconomyService.SpendFromCashOrBank(player, effectiveRent) then
								data.Housing.LastRentPaidAt = now
								data.Housing.MissedRentCycles = 0
								data.Housing.InHardship = false
								EconomyService.SendToast(
									player,
									"Rent Auto-Paid",
									string.format("Paid $%d rent for %s.", effectiveRent, def.Name),
									"info"
								)
							else
								data.Housing.MissedRentCycles += 1
								data.Housing.LastRentPaidAt = now
								if data.Housing.MissedRentCycles >= HousingCatalog.EvictionGraceCycles then
									-- Respectful transition to free AVERON Community Shelter (never a dead end)
									data.Housing.CurrentHomeId = "community_shelter"
									data.Housing.MissedRentCycles = 0
									data.Housing.InHardship = true
									EconomyService.SendToast(
										player,
										"Temporary Shelter Support",
										"You moved to AVERON Community Shelter (free). Claim your $250 recovery grant or run Side Hustles in your Smartphone!",
										"warning"
									)
								else
									EconomyService.SendToast(
										player,
										"Rent Past Due",
										string.format("Missed rent ($%d) for %s. Earn funds via Careers or Hustles before the next cycle.", def.RentPerCycle, def.Name),
										"warning"
									)
								end
							end
							PlayerDataService.MarkDirty(player)
							EconomyService.BroadcastState(player)
						end
					end
				end
			end
		end
	end)
end

return HousingService
