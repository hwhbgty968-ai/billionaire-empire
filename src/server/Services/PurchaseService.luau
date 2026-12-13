--!strict
--[[
	PurchaseService.luau
	Server-authoritative Roblox MarketplaceService handler:
	- Idempotent ProcessReceipt preventing duplicate rewards across retries
	- GamePass ownership verification on join & PromptGamePassPurchaseFinished
	- Safe placeholder guard (AssetId == 0) until owner approves live Roblox IDs
]]

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MonetisationCatalog = require(ReplicatedStorage.Shared.Config.MonetisationCatalog)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)
local BusinessService = require(script.Parent.BusinessService)
local SecurityService = require(script.Parent.SecurityService)

type ActionResult = DataTypes.ActionResult

local PurchaseService = {}

local function grantProduct(player: Player, def: MonetisationCatalog.ShopProductDef): boolean
	local data = PlayerDataService.GetData(player)
	if not data then
		return false
	end

	if def.Kind == "GamePass" then
		data.OwnedPasses[def.Id] = true
		PlayerDataService.MarkDirty(player)
		BusinessService.RefreshAllVisuals(player)
		EconomyService.BroadcastState(player)
		EconomyService.SendToast(player, "Pass Unlocked!", def.Name .. " is now active!", "success")
		return true
	elseif def.Kind == "DeveloperProduct" then
		if def.RewardCash and def.RewardCash > 0 then
			EconomyService.AddCash(player, def.RewardCash, true)
		end
		if def.BoostDurationSeconds and def.BoostDurationSeconds > 0 then
			local now = os.time()
			local base = math.max(now, data.BoostExpiresAt or 0)
			data.BoostExpiresAt = base + def.BoostDurationSeconds
		end
		PlayerDataService.MarkDirty(player)
		BusinessService.RefreshAllVisuals(player)
		EconomyService.BroadcastState(player)
		EconomyService.SendToast(player, "Purchase Complete!", def.Name .. " applied to your empire!", "success")
		return true
	end

	return false
end

function PurchaseService.VerifyGamePasses(player: Player)
	local data = PlayerDataService.GetData(player)
	if not data then
		return
	end
	for _, id in ipairs(MonetisationCatalog.Order) do
		local def = MonetisationCatalog.Get(id)
		if def and def.Kind == "GamePass" and def.AssetId > 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, def.AssetId)
			end)
			if ok and owns then
				data.OwnedPasses[def.Id] = true
			end
		end
	end
end

function PurchaseService.RequestPurchase(player: Player, shopItemId: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "RequestPurchase") then
		return { Success = false, Message = "Please wait a moment." }
	end
	if not SecurityService.IsValidString(shopItemId, 64) then
		return { Success = false, Message = "Invalid product ID." }
	end

	local def = MonetisationCatalog.Get(shopItemId)
	if not def then
		return { Success = false, Message = "Product not found." }
	end

	local data = PlayerDataService.GetData(player)
	if not data then
		return { Success = false, Message = "Profile not loaded." }
	end

	if def.Kind == "GamePass" and data.OwnedPasses[def.Id] then
		return { Success = false, Message = "You already own " .. def.Name .. "!" }
	end

	-- Safe placeholder guard until owner sets real approved Roblox AssetIds
	if def.AssetId <= 0 then
		EconomyService.SendToast(
			player,
			"Placeholder Product",
			def.Name .. " is configured with a placeholder ID awaiting owner approval.",
			"info"
		)
		return { Success = false, Message = "Product ID is a configurable placeholder awaiting owner approval." }
	end

	if def.Kind == "GamePass" then
		MarketplaceService:PromptGamePassPurchase(player, def.AssetId)
	else
		MarketplaceService:PromptProductPurchase(player, def.AssetId)
	end

	return { Success = true, Message = "Prompted purchase for " .. def.Name }
end

function PurchaseService.Init()
	-- Idempotent Developer Product receipt processor
	MarketplaceService.ProcessReceipt = function(receiptInfo)
		local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
		if not player then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end

		local data = PlayerDataService.GetData(player)
		if not data then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end

		local purchaseId = tostring(receiptInfo.PurchaseId)
		if data.ProcessedReceipts[purchaseId] then
			-- Already granted previously; acknowledge cleanly without double-granting
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end

		local def = MonetisationCatalog.FindByAssetId(receiptInfo.ProductId)
		if not def then
			warn("[PurchaseService] Unknown DeveloperProduct AssetId: " .. tostring(receiptInfo.ProductId))
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end

		local granted = grantProduct(player, def)
		if not granted then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end

		data.ProcessedReceipts[purchaseId] = true
		local saved = PlayerDataService.SavePlayer(player)
		if not saved then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end

		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, wasPurchased)
		if not wasPurchased then
			return
		end
		local def = MonetisationCatalog.FindByAssetId(passId)
		if def and def.Kind == "GamePass" then
			grantProduct(player, def)
		end
	end)
end

return PurchaseService
