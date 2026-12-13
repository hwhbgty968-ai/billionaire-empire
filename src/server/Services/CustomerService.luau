--!strict
--[[
	CustomerService.luau
	Performance-optimized NPC customer simulation:
	- Spawns lightweight CFrame-lerped NPC customers (no heavy Humanoid physics)
	- Capped at MAX_CUSTOMERS_PER_PLOT per plot for silky 60 FPS multiplayer performance
	- Customers walk from the Starter Boulevard into owned businesses, browse,
	  react to CustomerSatisfaction, make server-authoritative purchases,
	  trigger floating +$XX revenue popups, and depart cleanly.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BusinessCatalog = require(ReplicatedStorage.Shared.Config.BusinessCatalog)
local Formatters = require(ReplicatedStorage.Shared.Utils.Formatters)

local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)
local PlotService = require(script.Parent.PlotService)
local StructureBuilder = require(script.Parent.Parent.Builders.StructureBuilder)

local CustomerService = {}

local MAX_CUSTOMERS_PER_PLOT = 5
local SPAWN_CHECK_INTERVAL = 2.5
local MOVE_STEP_DT = 0.08
local WALK_SPEED = 11 -- studs/sec

local CUSTOMER_COLORS = {
	Color3.fromRGB(56, 189, 248),
	Color3.fromRGB(139, 92, 246),
	Color3.fromRGB(245, 185, 66),
	Color3.fromRGB(16, 185, 129),
	Color3.fromRGB(244, 114, 182),
	Color3.fromRGB(248, 250, 252),
}

local HAPPY_COMMENTS = {
	"Amazing service!",
	"Love this place!",
	"Worth every dollar!",
	"5-star quality!",
}

local NEUTRAL_COMMENTS = {
	"Nice spot!",
	"Quick stop.",
	"Good selection.",
}

local _activeCountByUser: { [number]: number } = {}

local function walkModelTo(model: Model, targetPos: Vector3): boolean
	local primary = model.PrimaryPart
	if not primary then
		return false
	end

	while model.Parent do
		local curPos = Vector3.new(primary.Position.X, 0, primary.Position.Z)
		local delta = targetPos - curPos
		local dist = delta.Magnitude
		if dist <= 0.6 then
			return true
		end
		local stepDist = math.min(dist, WALK_SPEED * MOVE_STEP_DT)
		local nextPos = curPos + delta.Unit * stepDist
		local look = nextPos + delta.Unit
		model:PivotTo(CFrame.lookAt(nextPos + Vector3.new(0, 2.6, 0), look + Vector3.new(0, 2.6, 0)))
		task.wait(MOVE_STEP_DT)
	end
	return false
end

local function setNpcBadgeText(model: Model, text: string, color: Color3)
	local head = model:FindFirstChild("Head")
	if not head then
		return
	end
	local bb = head:FindFirstChild("NpcBadge")
	if not bb then
		return
	end
	local lbl = bb:FindFirstChild("BadgeLabel", true)
	if lbl and lbl:IsA("TextLabel") then
		lbl.Text = text
		lbl.TextColor3 = color
	end
end

local function spawnCustomerVisit(player: Player, businessId: string)
	local slot = PlotService.GetPlayerPlot(player)
	local data = PlayerDataService.GetData(player)
	local def = BusinessCatalog.Get(businessId)
	if not slot or not data or not def then
		return
	end

	local userId = player.UserId
	_activeCountByUser[userId] = (_activeCountByUser[userId] or 0) + 1

	task.spawn(function()
		local shirtColor = CUSTOMER_COLORS[math.random(1, #CUSTOMER_COLORS)]
		local entryX = math.random(-26, 26)
		local sidewalkZ = slot.FacingZSign * 44
		local spawnPos = slot.Origin + Vector3.new(entryX, 0, sidewalkZ)

		local bizPos = slot.Origin + Vector3.new(def.SlotOffset[1], 0, def.SlotOffset[2])
		local counterApproach = bizPos + Vector3.new(math.random(-3, 3), 0, def.FootprintZ / 2 + 2.5)
		local exitPos = slot.Origin + Vector3.new(-entryX, 0, sidewalkZ)

		local npc = StructureBuilder.BuildNpcModel({
			Name = "Customer_" .. businessId,
			CFrame = CFrame.new(spawnPos),
			ShirtColor = shirtColor,
			BadgeText = "Visiting " .. def.Name,
			BadgeColor = Color3.fromRGB(248, 250, 252),
		})
		npc.Parent = slot.CustomersFolder

		-- 1. Walk to business storefront
		local arrived = walkModelTo(npc, counterApproach)
		if arrived and npc.Parent and player.Parent then
			-- 2. Browse briefly
			task.wait(1.4)

			local curData = PlayerDataService.GetData(player)
			local bSave = if curData then curData.Businesses[businessId] else nil
			if curData and bSave and npc.Parent then
				-- 3. Server-authoritative customer purchase scaled by business level & satisfaction
				local metrics = EconomyService.ComputeMetrics(curData)
				local revPerSec = BusinessCatalog.GetRevenuePerSec(def, bSave.Level, metrics.EffectiveRevenueMultiplier)
				-- Each customer transaction equals ~2.2 seconds of store output
				local purchaseAmount = math.max(5, math.floor(revPerSec * 2.2 + 0.5))

				curData.CustomersServed += 1
				bSave.TotalEarned += purchaseAmount
				EconomyService.AddCash(player, purchaseAmount, true)
				EconomyService.BroadcastState(player)

				local comment = if metrics.CustomerSatisfaction >= 75
					then HAPPY_COMMENTS[math.random(1, #HAPPY_COMMENTS)]
					else NEUTRAL_COMMENTS[math.random(1, #NEUTRAL_COMMENTS)]
				setNpcBadgeText(npc, comment, Color3.fromRGB(16, 185, 129))

				StructureBuilder.SpawnFloatingPopup(
					counterApproach + Vector3.new(0, 6.5, 0),
					"+" .. Formatters.Currency(purchaseAmount),
					Color3.fromRGB(16, 185, 129),
					slot.CustomersFolder
				)

				task.wait(1.2)
			end

			-- 4. Walk back out to boulevard
			if npc.Parent then
				walkModelTo(npc, exitPos)
			end
		end

		if npc.Parent then
			npc:Destroy()
		end
		_activeCountByUser[userId] = math.max(0, (_activeCountByUser[userId] or 1) - 1)
	end)
end

function CustomerService.ClearPlayer(player: Player)
	_activeCountByUser[player.UserId] = nil
end

function CustomerService.Init()
	task.spawn(function()
		while true do
			task.wait(SPAWN_CHECK_INTERVAL)
			for _, player in ipairs(Players:GetPlayers()) do
				local data = PlayerDataService.GetData(player)
				local slot = PlotService.GetPlayerPlot(player)
				if data and slot then
					local ownedIds: { string } = {}
					for businessId in pairs(data.Businesses) do
						table.insert(ownedIds, businessId)
					end
					if #ownedIds > 0 then
						local metrics = EconomyService.ComputeMetrics(data)
						-- Higher satisfaction allows more concurrent customers up to cap
						local targetCap = math.clamp(
							math.floor(2 + (metrics.CustomerSatisfaction / 30)),
							2,
							MAX_CUSTOMERS_PER_PLOT
						)
						local current = _activeCountByUser[player.UserId] or 0
						if current < targetCap then
							local chosenBiz = ownedIds[math.random(1, #ownedIds)]
							spawnCustomerVisit(player, chosenBiz)
						end
					end
				end
			end
		end
	end)
end

return CustomerService
