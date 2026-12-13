--!strict
--[[
	InventoryService.luau
	Server-authoritative persistent Inventory, Shopping, Food Delivery, Home Storage,
	and Furniture Placement references for AVERON (Schema v9).
	Includes transaction-ID deduplication to prevent duplicate purchases.
]]

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ItemCatalog = require(ReplicatedStorage.Shared.Config.ItemCatalog)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)
local SecurityService = require(script.Parent.SecurityService)

type ActionResult = DataTypes.ActionResult

local InventoryService = {}

-- Per-player deduplication set for transaction IDs (prevents double-click / replay duplicates)
local _seenTxByUser: { [number]: { [string]: number } } = {}

local function checkAndMarkTx(userId: number, txId: any): boolean
	if type(txId) ~= "string" or #txId == 0 then
		return true
	end
	local cleanId = string.sub(txId, 1, 48)
	local map = _seenTxByUser[userId]
	if not map then
		map = {}
		_seenTxByUser[userId] = map
	end
	if map[cleanId] then
		return false -- Duplicate transaction!
	end
	map[cleanId] = os.time()
	return true
end

function InventoryService.BuyItem(player: Player, itemId: any, qtyRaw: any, txId: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "InventoryAction") then
		return { Success = false, Message = "Please wait a moment." }
	end
	if not SecurityService.IsValidString(itemId, 64) then
		return { Success = false, Message = "Invalid item ID." }
	end
	if not checkAndMarkTx(player.UserId, txId) then
		return { Success = false, Message = "Duplicate transaction ignored." }
	end

	local def = ItemCatalog.Get(itemId)
	if not def then
		return { Success = false, Message = "Item not found in catalog." }
	end

	local qty = if type(qtyRaw) == "number" and qtyRaw == qtyRaw then math.clamp(math.floor(qtyRaw), 1, 10) else 1
	if not def.Stackable then
		qty = 1
	end

	local data = PlayerDataService.GetData(player)
	if not data then
		return { Success = false, Message = "Profile not loaded." }
	end

	local owned = data.Inventory[itemId] or 0
	if owned + qty > def.MaxStack then
		return { Success = false, Message = string.format("Max capacity (%d) reached for %s.", def.MaxStack, def.Name) }
	end

	local totalCost = def.Price * qty
	if totalCost > 0 then
		if not EconomyService.SpendFromCashOrBank(player, totalCost) then
			return { Success = false, Message = string.format("Need $%d (Cash or Bank) to buy %s.", totalCost, def.Name) }
		end
		local label = if def.FoodDelivery then ("Food Delivery: " .. def.Name) else ("Shop: " .. def.Name)
		EconomyService.RecordTransaction(player, "purchase", -totalCost, label, "Cash")
	end

	data.Inventory[itemId] = owned + qty
	PlayerDataService.MarkDirty(player)
	EconomyService.BroadcastState(player)

	local toastTitle = if def.FoodDelivery then "Food Delivered!" else "Item Purchased"
	EconomyService.SendToast(player, toastTitle, string.format("Added %dx %s to your Inventory.", qty, def.Name), "success")
	return { Success = true, Message = string.format("Purchased %dx %s", qty, def.Name) }
end

function InventoryService.UseItem(player: Player, itemId: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "InventoryAction") then
		return { Success = false, Message = "Please wait." }
	end
	if not SecurityService.IsValidString(itemId, 64) then
		return { Success = false, Message = "Invalid item." }
	end
	local def = ItemCatalog.Get(itemId)
	local data = PlayerDataService.GetData(player)
	if not def or not data then
		return { Success = false, Message = "Item or profile unavailable." }
	end

	local qty = data.Inventory[itemId] or 0
	if qty <= 0 then
		return { Success = false, Message = "You do not own " .. def.Name .. "." }
	end

	if def.Consumable then
		data.Inventory[itemId] = if qty > 1 then (qty - 1) else nil
		if def.EnergyRestore and data.Profile then
			data.Profile.Energy = math.clamp(data.Profile.Energy + def.EnergyRestore, 0, 100)
		end
		if def.SkillBonusKey and def.SkillBonusXp and data.Profile and data.Profile.Skills then
			local cur = (data.Profile.Skills :: any)[def.SkillBonusKey] or 1
			(data.Profile.Skills :: any)[def.SkillBonusKey] = math.clamp(cur + math.max(1, math.floor(def.SkillBonusXp / 5)), 1, 100)
		end
		PlayerDataService.MarkDirty(player)
		EconomyService.BroadcastState(player)
		EconomyService.SendToast(player, "Used " .. def.Name, "Energy and skills updated!", "success")
		return { Success = true, Message = "Used " .. def.Name .. "." }

	elseif def.Equippable then
		data.Profile.EquippedItems[def.Category] = itemId
		PlayerDataService.MarkDirty(player)
		EconomyService.BroadcastState(player)
		EconomyService.SendToast(player, "Equipped", def.Name .. " is now equipped in " .. def.Category .. ".", "info")
		return { Success = true, Message = "Equipped " .. def.Name .. "." }
	end

	return { Success = true, Message = def.Name .. " is stored safely in your inventory." }
end

function InventoryService.StoreItemAtHome(player: Player, itemId: any, qtyRaw: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "InventoryAction") then
		return { Success = false, Message = "Please wait." }
	end
	if not SecurityService.IsValidString(itemId, 64) then
		return { Success = false, Message = "Invalid item." }
	end
	if itemId == "averon_phone_pro" then
		return { Success = false, Message = "Keep your AVERON Smartphone with you!" }
	end
	local def = ItemCatalog.Get(itemId)
	local data = PlayerDataService.GetData(player)
	if not def or not data then
		return { Success = false, Message = "Item or profile unavailable." }
	end

	local qty = if type(qtyRaw) == "number" and qtyRaw == qtyRaw then math.max(1, math.floor(qtyRaw)) else 1
	local owned = data.Inventory[itemId] or 0
	if owned < qty then
		return { Success = false, Message = "Not enough in your personal inventory." }
	end

	data.Inventory[itemId] = if owned > qty then (owned - qty) else nil
	data.HomeStorage[itemId] = (data.HomeStorage[itemId] or 0) + qty
	PlayerDataService.MarkDirty(player)
	EconomyService.BroadcastState(player)
	return { Success = true, Message = string.format("Stored %dx %s in Home Storage.", qty, def.Name) }
end

function InventoryService.TakeItemFromHome(player: Player, itemId: any, qtyRaw: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "InventoryAction") then
		return { Success = false, Message = "Please wait." }
	end
	if not SecurityService.IsValidString(itemId, 64) then
		return { Success = false, Message = "Invalid item." }
	end
	local def = ItemCatalog.Get(itemId)
	local data = PlayerDataService.GetData(player)
	if not def or not data then
		return { Success = false, Message = "Item or profile unavailable." }
	end

	local qty = if type(qtyRaw) == "number" and qtyRaw == qtyRaw then math.max(1, math.floor(qtyRaw)) else 1
	local stored = data.HomeStorage[itemId] or 0
	if stored < qty then
		return { Success = false, Message = "Not enough in Home Storage." }
	end

	data.HomeStorage[itemId] = if stored > qty then (stored - qty) else nil
	data.Inventory[itemId] = math.min(def.MaxStack, (data.Inventory[itemId] or 0) + qty)
	PlayerDataService.MarkDirty(player)
	EconomyService.BroadcastState(player)
	return { Success = true, Message = string.format("Retrieved %dx %s from Home Storage.", qty, def.Name) }
end

function InventoryService.PlaceHomeFurniture(player: Player, itemId: any, slotRaw: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "InventoryAction") then
		return { Success = false, Message = "Please wait." }
	end
	if not SecurityService.IsValidString(itemId, 64) then
		return { Success = false, Message = "Invalid furniture item." }
	end
	local def = ItemCatalog.Get(itemId)
	local data = PlayerDataService.GetData(player)
	if not def or def.Category ~= "Furniture" or not data then
		return { Success = false, Message = "Only Furniture items can be placed in your home." }
	end

	local owned = data.Inventory[itemId] or 0
	if owned < 1 then
		return { Success = false, Message = "Buy " .. def.Name .. " in Shopping first." }
	end
	if #data.HomeFurniture >= 30 then
		return { Success = false, Message = "Home furniture limit reached (30)." }
	end

	local slot = if type(slotRaw) == "string" and #slotRaw > 0 then string.sub(slotRaw, 1, 24) else "living_room"
	data.Inventory[itemId] = if owned > 1 then (owned - 1) else nil
	table.insert(data.HomeFurniture, {
		Uid = "FURN_" .. string.sub(HttpService:GenerateGUID(false), 1, 6),
		ItemId = itemId,
		Slot = slot,
	})
	PlayerDataService.MarkDirty(player)
	EconomyService.BroadcastState(player)
	EconomyService.SendToast(player, "Home Decorated", def.Name .. " placed in your " .. slot .. "!", "success")
	return { Success = true, Message = "Placed " .. def.Name .. " in " .. slot }
end

function InventoryService.GetOverview(player: Player): any
	local data = PlayerDataService.GetData(player)
	if not data then
		return nil
	end
	local catalogList = {}
	for _, id in ipairs(ItemCatalog.OrderedIds) do
		local def = ItemCatalog.Items[id]
		if def then
			table.insert(catalogList, {
				Id = def.Id,
				Name = def.Name,
				Category = def.Category,
				Description = def.Description,
				Price = def.Price,
				Consumable = def.Consumable,
				Equippable = def.Equippable,
				FoodDelivery = def.FoodDelivery,
				OwnedQty = data.Inventory[id] or 0,
				StoredQty = data.HomeStorage[id] or 0,
				Equipped = (data.Profile and data.Profile.EquippedItems and data.Profile.EquippedItems[def.Category] == id),
			})
		end
	end

	return {
		Catalog = catalogList,
		HomeFurniture = data.HomeFurniture or {},
		Energy = if data.Profile then data.Profile.Energy else 100,
	}
end

function InventoryService.ClearPlayer(player: Player)
	_seenTxByUser[player.UserId] = nil
end

return InventoryService
