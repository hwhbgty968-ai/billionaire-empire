--!strict
--[[
	BuildingService.luau
	Server-authoritative construction service supporting placement, moving,
	deleting (with 75% refund), server-side Undo/Redo (exploit-safe),
	plot bounds validation, and favourites persistence.
]]

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local BuildCatalog = require(ReplicatedStorage.Shared.Config.BuildCatalog)
local BusinessCatalog = require(ReplicatedStorage.Shared.Config.BusinessCatalog)
local GridMath = require(ReplicatedStorage.Shared.Utils.GridMath)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)
local PlotService = require(script.Parent.PlotService)
local SecurityService = require(script.Parent.SecurityService)
local StructureBuilder = require(script.Parent.Parent.Builders.StructureBuilder)

type StructureSave = DataTypes.StructureSave
type ActionResult = DataTypes.ActionResult

type UndoEntry = {
	Kind: string, -- "Place" | "Delete" | "Move"
	Structure: StructureSave,
	PrevX: number?,
	PrevY: number?,
	PrevZ: number?,
	PrevRotY: number?,
	RefundGiven: number?,
}

local BuildingService = {}

local _undoStacks: { [number]: { UndoEntry } } = {}
local _redoStacks: { [number]: { UndoEntry } } = {}

local function getStack(map: { [number]: { UndoEntry } }, userId: number): { UndoEntry }
	local stack = map[userId]
	if not stack then
		stack = {}
		map[userId] = stack
	end
	return stack
end

local function pushUndo(userId: number, entry: UndoEntry)
	local undo = getStack(_undoStacks, userId)
	table.insert(undo, entry)
	while #undo > GameConfig.Plots.MaxUndoHistory do
		table.remove(undo, 1)
	end
	-- Any new action clears redo stack
	_redoStacks[userId] = {}
end

local function cloneSave(s: StructureSave): StructureSave
	return {
		Uid = s.Uid,
		ItemId = s.ItemId,
		X = s.X,
		Y = s.Y,
		Z = s.Z,
		RotationY = s.RotationY,
		CostPaid = s.CostPaid,
	}
end

local function findStructureIndex(structures: { StructureSave }, uid: string): number?
	for i, s in ipairs(structures) do
		if s.Uid == uid then
			return i
		end
	end
	return nil
end

local function spawnStructureModel(player: Player, save: StructureSave)
	local slot = PlotService.GetPlayerPlot(player)
	local def = BuildCatalog.Get(save.ItemId)
	if not slot or not def then
		return
	end

	-- Remove any existing model with the same Uid
	for _, child in ipairs(slot.StructuresFolder:GetChildren()) do
		if child:GetAttribute("StructureUid") == save.Uid then
			child:Destroy()
		end
	end

	local worldPos = slot.Origin + Vector3.new(save.X, save.Y, save.Z)
	local baseCF = CFrame.new(worldPos) * CFrame.Angles(0, math.rad(save.RotationY), 0)
	local model = StructureBuilder.BuildStructureModel(def, baseCF, save.Uid, player.UserId)
	model.Parent = slot.StructuresFolder
end

local function destroyStructureModel(player: Player, uid: string)
	local slot = PlotService.GetPlayerPlot(player)
	if not slot then
		return
	end
	for _, child in ipairs(slot.StructuresFolder:GetChildren()) do
		if child:GetAttribute("StructureUid") == uid then
			child:Destroy()
		end
	end
end

function BuildingService.Init()
	-- Nothing asynchronous required on boot
end

function BuildingService.RestorePlayerStructures(player: Player)
	local data = PlayerDataService.GetData(player)
	if not data then
		return
	end
	for _, save in ipairs(data.Structures) do
		spawnStructureModel(player, save)
	end
end

function BuildingService.ClearPlayer(player: Player)
	_undoStacks[player.UserId] = nil
	_redoStacks[player.UserId] = nil
end

local function overlapsOwnedBusiness(
	businesses: { [string]: any },
	lx: number,
	ly: number,
	lz: number,
	sx: number,
	sy: number,
	sz: number,
	rotY: number
): boolean
	local effX, effZ = GridMath.GetRotatedFootprint(sx, sz, rotY)
	for businessId in pairs(businesses) do
		local bDef = BusinessCatalog.Get(businessId)
		if bDef then
			if
				GridMath.BoxesOverlap(
					lx,
					ly,
					lz,
					effX,
					sy,
					effZ,
					bDef.SlotOffset[1],
					0,
					bDef.SlotOffset[2],
					bDef.FootprintX,
					16,
					bDef.FootprintZ
				)
			then
				return true
			end
		end
	end
	return false
end

function BuildingService.PlaceStructure(
	player: Player,
	itemId: any,
	localX: any,
	localY: any,
	localZ: any,
	rotY: any
): ActionResult
	if not SecurityService.CheckRateLimit(player, "PlaceStructure") then
		return { Success = false, Message = "Building too fast! Slow down a moment." }
	end
	if
		not SecurityService.IsValidString(itemId, 64)
		or not SecurityService.IsFiniteNumber(localX)
		or not SecurityService.IsFiniteNumber(localY)
		or not SecurityService.IsFiniteNumber(localZ)
		or not SecurityService.IsFiniteNumber(rotY)
	then
		SecurityService.RecordViolation(player, "InvalidPlacePayload")
		return { Success = false, Message = "Invalid placement parameters." }
	end

	local def = BuildCatalog.Get(itemId)
	if not def then
		return { Success = false, Message = "Unknown build item." }
	end

	local data = PlayerDataService.GetData(player)
	local slot = PlotService.GetPlayerPlot(player)
	if not data or not slot then
		return { Success = false, Message = "Your plot is not ready." }
	end

	local maxStructures = if data.OwnedPasses and data.OwnedPasses.architect_builder_pack
		then 400
		else GameConfig.Plots.MaxStructuresPerPlot
	if #data.Structures >= maxStructures then
		return { Success = false, Message = "Plot structure limit reached (" .. tostring(maxStructures) .. ")." }
	end

	local normRot = GridMath.NormalizeRotation(rotY)
	local snappedX = GridMath.Snap(localX, GameConfig.Plots.FineSnapStuds)
	local snappedY = math.max(0, GridMath.Snap(localY, 0.5))
	local snappedZ = GridMath.Snap(localZ, GameConfig.Plots.FineSnapStuds)

	if
		not GridMath.IsInsidePlotBounds(
			snappedX,
			snappedY,
			snappedZ,
			def.SizeX,
			def.SizeY,
			def.SizeZ,
			normRot,
			GameConfig.Plots.SizeX,
			GameConfig.Plots.SizeZ,
			GameConfig.Plots.MaxBuildHeight
		)
	then
		return { Success = false, Message = "Placement must stay inside your plot boundaries." }
	end

	if overlapsOwnedBusiness(data.Businesses, snappedX, snappedY, snappedZ, def.SizeX, def.SizeY, def.SizeZ, normRot) then
		return { Success = false, Message = "Cannot place structures inside an active business building." }
	end

	if not EconomyService.SpendCash(player, def.Cost) then
		return { Success = false, Message = "Not enough cash for " .. def.Name .. "." }
	end

	local save: StructureSave = {
		Uid = HttpService:GenerateGUID(false),
		ItemId = def.Id,
		X = snappedX,
		Y = snappedY,
		Z = snappedZ,
		RotationY = normRot,
		CostPaid = def.Cost,
	}

	table.insert(data.Structures, save)
	PlayerDataService.MarkDirty(player)
	spawnStructureModel(player, save)

	pushUndo(player.UserId, {
		Kind = "Place",
		Structure = cloneSave(save),
	})

	EconomyService.SyncLeaderstats(player)
	EconomyService.BroadcastState(player)

	return { Success = true, Message = "Placed " .. def.Name, Data = { Uid = save.Uid } }
end

function BuildingService.MoveStructure(
	player: Player,
	uid: any,
	localX: any,
	localY: any,
	localZ: any,
	rotY: any
): ActionResult
	if not SecurityService.CheckRateLimit(player, "MoveStructure") then
		return { Success = false, Message = "Moving too fast! Wait a moment." }
	end
	if
		not SecurityService.IsValidString(uid, 64)
		or not SecurityService.IsFiniteNumber(localX)
		or not SecurityService.IsFiniteNumber(localY)
		or not SecurityService.IsFiniteNumber(localZ)
		or not SecurityService.IsFiniteNumber(rotY)
	then
		return { Success = false, Message = "Invalid move parameters." }
	end

	local data = PlayerDataService.GetData(player)
	if not data then
		return { Success = false, Message = "Profile not loaded." }
	end

	local idx = findStructureIndex(data.Structures, uid)
	if not idx then
		return { Success = false, Message = "Structure not found on your plot." }
	end

	local save = data.Structures[idx]
	local def = BuildCatalog.Get(save.ItemId)
	if not def then
		return { Success = false, Message = "Item definition missing." }
	end

	local normRot = GridMath.NormalizeRotation(rotY)
	local snappedX = GridMath.Snap(localX, GameConfig.Plots.FineSnapStuds)
	local snappedY = math.max(0, GridMath.Snap(localY, 0.5))
	local snappedZ = GridMath.Snap(localZ, GameConfig.Plots.FineSnapStuds)

	if
		not GridMath.IsInsidePlotBounds(
			snappedX,
			snappedY,
			snappedZ,
			def.SizeX,
			def.SizeY,
			def.SizeZ,
			normRot,
			GameConfig.Plots.SizeX,
			GameConfig.Plots.SizeZ,
			GameConfig.Plots.MaxBuildHeight
		)
	then
		return { Success = false, Message = "Cannot move outside your plot boundaries." }
	end

	if overlapsOwnedBusiness(data.Businesses, snappedX, snappedY, snappedZ, def.SizeX, def.SizeY, def.SizeZ, normRot) then
		return { Success = false, Message = "Cannot move structures inside an active business building." }
	end

	local prevX, prevY, prevZ, prevRot = save.X, save.Y, save.Z, save.RotationY
	save.X = snappedX
	save.Y = snappedY
	save.Z = snappedZ
	save.RotationY = normRot

	PlayerDataService.MarkDirty(player)
	spawnStructureModel(player, save)

	pushUndo(player.UserId, {
		Kind = "Move",
		Structure = cloneSave(save),
		PrevX = prevX,
		PrevY = prevY,
		PrevZ = prevZ,
		PrevRotY = prevRot,
	})

	return { Success = true, Message = "Moved " .. def.Name }
end

function BuildingService.DeleteStructure(player: Player, uid: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "DeleteStructure") then
		return { Success = false, Message = "Deleting too fast! Wait a moment." }
	end
	if not SecurityService.IsValidString(uid, 64) then
		return { Success = false, Message = "Invalid structure ID." }
	end

	local data = PlayerDataService.GetData(player)
	if not data then
		return { Success = false, Message = "Profile not loaded." }
	end

	local idx = findStructureIndex(data.Structures, uid)
	if not idx then
		return { Success = false, Message = "Structure not found." }
	end

	local removed = table.remove(data.Structures, idx) :: StructureSave
	destroyStructureModel(player, removed.Uid)

	local refund = math.floor(removed.CostPaid * GameConfig.Economy.SellRefundRate + 0.5)
	if refund > 0 then
		EconomyService.AddCash(player, refund, false)
	end

	PlayerDataService.MarkDirty(player)

	pushUndo(player.UserId, {
		Kind = "Delete",
		Structure = cloneSave(removed),
		RefundGiven = refund,
	})

	EconomyService.SyncLeaderstats(player)
	EconomyService.BroadcastState(player)

	return { Success = true, Message = string.format("Deleted (Refunded $%d)", refund) }
end

function BuildingService.Undo(player: Player): ActionResult
	if not SecurityService.CheckRateLimit(player, "UndoRedo") then
		return { Success = false, Message = "Please wait before undoing again." }
	end

	local data = PlayerDataService.GetData(player)
	if not data then
		return { Success = false, Message = "Profile not loaded." }
	end

	local undo = getStack(_undoStacks, player.UserId)
	if #undo == 0 then
		return { Success = false, Message = "Nothing to undo." }
	end

	local entry = table.remove(undo) :: UndoEntry
	local redo = getStack(_redoStacks, player.UserId)

	if entry.Kind == "Place" then
		local idx = findStructureIndex(data.Structures, entry.Structure.Uid)
		if idx then
			table.remove(data.Structures, idx)
			destroyStructureModel(player, entry.Structure.Uid)
			EconomyService.AddCash(player, entry.Structure.CostPaid, false)
			table.insert(redo, entry)
		end
	elseif entry.Kind == "Delete" then
		local costBack = entry.RefundGiven or 0
		if not EconomyService.SpendCash(player, costBack) then
			table.insert(undo, entry)
			return { Success = false, Message = "Not enough cash to restore deleted structure." }
		end
		local restored = cloneSave(entry.Structure)
		table.insert(data.Structures, restored)
		spawnStructureModel(player, restored)
		table.insert(redo, entry)
	elseif entry.Kind == "Move" then
		local idx = findStructureIndex(data.Structures, entry.Structure.Uid)
		if idx and entry.PrevX and entry.PrevY and entry.PrevZ and entry.PrevRotY then
			local s = data.Structures[idx]
			local curX, curY, curZ, curRot = s.X, s.Y, s.Z, s.RotationY
			s.X = entry.PrevX
			s.Y = entry.PrevY
			s.Z = entry.PrevZ
			s.RotationY = entry.PrevRotY
			spawnStructureModel(player, s)
			table.insert(redo, {
				Kind = "Move",
				Structure = cloneSave(s),
				PrevX = curX,
				PrevY = curY,
				PrevZ = curZ,
				PrevRotY = curRot,
			})
		end
	end

	PlayerDataService.MarkDirty(player)
	EconomyService.SyncLeaderstats(player)
	EconomyService.BroadcastState(player)
	return { Success = true, Message = "Undid " .. entry.Kind }
end

function BuildingService.Redo(player: Player): ActionResult
	if not SecurityService.CheckRateLimit(player, "UndoRedo") then
		return { Success = false, Message = "Please wait before redoing again." }
	end

	local data = PlayerDataService.GetData(player)
	if not data then
		return { Success = false, Message = "Profile not loaded." }
	end

	local redo = getStack(_redoStacks, player.UserId)
	if #redo == 0 then
		return { Success = false, Message = "Nothing to redo." }
	end

	local entry = table.remove(redo) :: UndoEntry
	local undo = getStack(_undoStacks, player.UserId)

	if entry.Kind == "Place" then
		if not EconomyService.SpendCash(player, entry.Structure.CostPaid) then
			table.insert(redo, entry)
			return { Success = false, Message = "Not enough cash to redo placement." }
		end
		local copy = cloneSave(entry.Structure)
		table.insert(data.Structures, copy)
		spawnStructureModel(player, copy)
		table.insert(undo, entry)
	elseif entry.Kind == "Delete" then
		local idx = findStructureIndex(data.Structures, entry.Structure.Uid)
		if idx then
			table.remove(data.Structures, idx)
			destroyStructureModel(player, entry.Structure.Uid)
			local refund = entry.RefundGiven or 0
			if refund > 0 then
				EconomyService.AddCash(player, refund, false)
			end
			table.insert(undo, entry)
		end
	elseif entry.Kind == "Move" then
		local idx = findStructureIndex(data.Structures, entry.Structure.Uid)
		if idx and entry.PrevX and entry.PrevY and entry.PrevZ and entry.PrevRotY then
			local s = data.Structures[idx]
			local curX, curY, curZ, curRot = s.X, s.Y, s.Z, s.RotationY
			s.X = entry.PrevX
			s.Y = entry.PrevY
			s.Z = entry.PrevZ
			s.RotationY = entry.PrevRotY
			spawnStructureModel(player, s)
			table.insert(undo, {
				Kind = "Move",
				Structure = cloneSave(s),
				PrevX = curX,
				PrevY = curY,
				PrevZ = curZ,
				PrevRotY = curRot,
			})
		end
	end

	PlayerDataService.MarkDirty(player)
	EconomyService.SyncLeaderstats(player)
	EconomyService.BroadcastState(player)
	return { Success = true, Message = "Redid " .. entry.Kind }
end

function BuildingService.ToggleFavourite(player: Player, itemId: any)
	if not SecurityService.CheckRateLimit(player, "ToggleFavourite") then
		return
	end
	if not SecurityService.IsValidString(itemId, 64) or not BuildCatalog.Get(itemId) then
		return
	end
	local data = PlayerDataService.GetData(player)
	if not data then
		return
	end
	if data.FavouriteBuildItems[itemId] then
		data.FavouriteBuildItems[itemId] = nil
	else
		data.FavouriteBuildItems[itemId] = true
	end
	PlayerDataService.MarkDirty(player)
	EconomyService.BroadcastState(player)
end

function BuildingService.ApplyTemplate(player: Player, templateId: any): ActionResult
	if not SecurityService.CheckRateLimit(player, "ApplyTemplate") then
		return { Success = false, Message = "Please wait before applying another template." }
	end
	if not SecurityService.IsValidString(templateId, 64) then
		return { Success = false, Message = "Invalid template ID." }
	end

	local BuildTemplates = require(ReplicatedStorage.Shared.Config.BuildTemplates)
	local tpl = BuildTemplates.Get(templateId)
	if not tpl then
		return { Success = false, Message = "Template not found." }
	end

	local data = PlayerDataService.GetData(player)
	local slot = PlotService.GetPlayerPlot(player)
	if not data or not slot then
		return { Success = false, Message = "Your plot is not ready." }
	end

	if (#data.Structures + #tpl.Parts) > GameConfig.Plots.MaxStructuresPerPlot then
		return { Success = false, Message = "Not enough structure capacity left on your plot." }
	end

	local totalCost = BuildTemplates.GetTotalCost(tpl)
	if not EconomyService.CanAfford(player, totalCost) then
		return { Success = false, Message = "Not enough cash for " .. tpl.Name .. "." }
	end

	-- Validate every part fits inside plot bounds and outside owned business footprints
	for _, part in ipairs(tpl.Parts) do
		local def = BuildCatalog.Get(part.ItemId)
		if not def then
			return { Success = false, Message = "Template contains invalid item." }
		end
		if
			not GridMath.IsInsidePlotBounds(
				part.X,
				part.Y,
				part.Z,
				def.SizeX,
				def.SizeY,
				def.SizeZ,
				part.RotationY,
				GameConfig.Plots.SizeX,
				GameConfig.Plots.SizeZ,
				GameConfig.Plots.MaxBuildHeight
			)
		then
			return { Success = false, Message = "Template exceeds plot bounds." }
		end
		if overlapsOwnedBusiness(data.Businesses, part.X, part.Y, part.Z, def.SizeX, def.SizeY, def.SizeZ, part.RotationY) then
			return { Success = false, Message = "Template overlaps an owned business building." }
		end
	end

	if not EconomyService.SpendCash(player, totalCost) then
		return { Success = false, Message = "Not enough cash." }
	end

	for _, part in ipairs(tpl.Parts) do
		local def = BuildCatalog.Get(part.ItemId)
		if def then
			local save: StructureSave = {
				Uid = HttpService:GenerateGUID(false),
				ItemId = def.Id,
				X = part.X,
				Y = part.Y,
				Z = part.Z,
				RotationY = GridMath.NormalizeRotation(part.RotationY),
				CostPaid = def.Cost,
			}
			table.insert(data.Structures, save)
			spawnStructureModel(player, save)
		end
	end

	PlayerDataService.MarkDirty(player)
	EconomyService.SyncLeaderstats(player)
	EconomyService.BroadcastState(player)
	EconomyService.SendToast(player, "Template Built!", tpl.Name .. " has been constructed on your plot!", "success")

	return { Success = true, Message = "Constructed " .. tpl.Name }
end

return BuildingService
