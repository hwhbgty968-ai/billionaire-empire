--!strict
--[[
	BuildController.luau
	Client-side interactive 3D construction controller:
	- Modes: "None" | "Place" | "Move" | "Delete"
	- Grid snap (4 studs) & Fine/Free snap (1 stud) toggle
	- 90-degree rotation (R key or mobile button)
	- Translucent ghost preview with Emerald (valid) / Red (invalid) indicator
	- Click/tap to place, move, or delete; Undo/Redo remote bindings
	- Works across PC mouse/keyboard, mobile touch, tablet, and console
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local BuildCatalog = require(ReplicatedStorage.Shared.Config.BuildCatalog)
local GridMath = require(ReplicatedStorage.Shared.Utils.GridMath)
local Remotes = require(ReplicatedStorage.Shared.Network.Remotes)
local Signal = require(ReplicatedStorage.Shared.Utils.Signal)

local ClientState = require(script.Parent.Parent.State.ClientState)

type BuildItemDef = BuildCatalog.BuildItemDef

local BuildController = {}

BuildController.Mode = "None" :: string -- "None" | "Place" | "Move" | "Delete"
BuildController.SelectedItemId = nil :: string?
BuildController.MovingUid = nil :: string?
BuildController.RotationY = 0
BuildController.UseGridSnap = true
BuildController.StateChanged = Signal.new()

local _ghostPart: Part? = nil
local _highlight: Highlight? = nil
local _hoveredUid: string? = nil
local _lastLocalX = 0
local _lastLocalY = 0
local _lastLocalZ = 0
local _lastValid = false
local _busy = false

local localPlayer = Players.LocalPlayer

local function getPlotOrigin(): Vector3?
	local state = ClientState.Get()
	if not state or not state.PlotOrigin then
		return nil
	end
	return Vector3.new(state.PlotOrigin[1], state.PlotOrigin[2], state.PlotOrigin[3])
end

local function destroyGhost()
	if _ghostPart then
		_ghostPart:Destroy()
		_ghostPart = nil
	end
end

local function clearHighlight()
	if _highlight then
		_highlight:Destroy()
		_highlight = nil
	end
	_hoveredUid = nil
end

local function createGhost(def: BuildItemDef)
	destroyGhost()
	local part = Instance.new("Part")
	part.Name = "BuildPreviewGhost"
	part.Size = Vector3.new(def.SizeX, def.SizeY, def.SizeZ)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.Material = Enum.Material.Neon
	part.Transparency = 0.55
	part.Color = Color3.fromRGB(16, 185, 129)
	part.Parent = Workspace
	_ghostPart = part
end

local function getRayFromPointer(): Ray?
	local camera = Workspace.CurrentCamera
	if not camera then
		return nil
	end
	local mousePos = UserInputService:GetMouseLocation()
	return camera:ViewportPointToRay(mousePos.X, mousePos.Y)
end

local function findOwnedStructureFromInstance(inst: Instance?): (Model?, string?, string?)
	local cur: Instance? = inst
	while cur and cur ~= Workspace do
		if cur:IsA("Model") then
			local uid = cur:GetAttribute("StructureUid")
			local ownerId = cur:GetAttribute("OwnerUserId")
			local itemId = cur:GetAttribute("ItemId")
			if type(uid) == "string" and ownerId == localPlayer.UserId and type(itemId) == "string" then
				return cur, uid, itemId
			end
		end
		cur = cur.Parent
	end
	return nil, nil, nil
end

function BuildController.SetPlaceMode(itemId: string)
	local def = BuildCatalog.Get(itemId)
	if not def then
		return
	end
	clearHighlight()
	BuildController.Mode = "Place"
	BuildController.SelectedItemId = itemId
	BuildController.MovingUid = nil
	createGhost(def)
	BuildController.StateChanged:Fire()
end

function BuildController.SetMoveMode()
	destroyGhost()
	clearHighlight()
	BuildController.Mode = "Move"
	BuildController.SelectedItemId = nil
	BuildController.MovingUid = nil
	BuildController.StateChanged:Fire()
end

function BuildController.SetDeleteMode()
	destroyGhost()
	clearHighlight()
	BuildController.Mode = "Delete"
	BuildController.SelectedItemId = nil
	BuildController.MovingUid = nil
	BuildController.StateChanged:Fire()
end

function BuildController.ExitBuildMode()
	destroyGhost()
	clearHighlight()
	BuildController.Mode = "None"
	BuildController.SelectedItemId = nil
	BuildController.MovingUid = nil
	BuildController.StateChanged:Fire()
end

function BuildController.Rotate()
	BuildController.RotationY = GridMath.NormalizeRotation(BuildController.RotationY + 90)
	BuildController.StateChanged:Fire()
end

function BuildController.ToggleSnap()
	BuildController.UseGridSnap = not BuildController.UseGridSnap
	BuildController.StateChanged:Fire()
end

function BuildController.Undo()
	if _busy then
		return
	end
	_busy = true
	task.spawn(function()
		local fn = Remotes.GetFunction(Remotes.Functions.UndoBuild)
		local ok, res = pcall(function()
			return fn:InvokeServer()
		end)
		if ok and res and not res.Success then
			ClientState.ToastReceived:Fire({ Title = "Undo", Message = res.Message, Kind = "warning" })
		end
		_busy = false
	end)
end

function BuildController.Redo()
	if _busy then
		return
	end
	_busy = true
	task.spawn(function()
		local fn = Remotes.GetFunction(Remotes.Functions.RedoBuild)
		local ok, res = pcall(function()
			return fn:InvokeServer()
		end)
		if ok and res and not res.Success then
			ClientState.ToastReceived:Fire({ Title = "Redo", Message = res.Message, Kind = "warning" })
		end
		_busy = false
	end)
end

function BuildController.ConfirmAction()
	if _busy or BuildController.Mode == "None" then
		return
	end

	if BuildController.Mode == "Place" and BuildController.SelectedItemId then
		if not _lastValid then
			ClientState.ToastReceived:Fire({
				Title = "Invalid Placement",
				Message = "Move the item inside your plot boundary.",
				Kind = "error",
			})
			return
		end
		_busy = true
		local itemId = BuildController.SelectedItemId
		local lx, ly, lz, rot = _lastLocalX, _lastLocalY, _lastLocalZ, BuildController.RotationY
		task.spawn(function()
			local fn = Remotes.GetFunction(Remotes.Functions.PlaceStructure)
			local ok, res = pcall(function()
				return fn:InvokeServer(itemId, lx, ly, lz, rot)
			end)
			if ok and res and not res.Success then
				ClientState.ToastReceived:Fire({ Title = "Cannot Place", Message = res.Message, Kind = "error" })
			end
			_busy = false
		end)
	elseif BuildController.Mode == "Move" then
		if not BuildController.MovingUid then
			-- Pick up hovered structure
			local ray = getRayFromPointer()
			if not ray then
				return
			end
			local result = Workspace:Raycast(ray.Origin, ray.Direction * 300)
			if result then
				local _, uid, itemId = findOwnedStructureFromInstance(result.Instance)
				if uid and itemId then
					local def = BuildCatalog.Get(itemId)
					if def then
						BuildController.MovingUid = uid
						BuildController.SelectedItemId = itemId
						clearHighlight()
						createGhost(def)
						BuildController.StateChanged:Fire()
					end
				end
			end
		else
			-- Drop moved structure at ghost position
			if not _lastValid then
				ClientState.ToastReceived:Fire({
					Title = "Invalid Position",
					Message = "Target position must be inside your plot.",
					Kind = "error",
				})
				return
			end
			_busy = true
			local uid = BuildController.MovingUid
			local lx, ly, lz, rot = _lastLocalX, _lastLocalY, _lastLocalZ, BuildController.RotationY
			task.spawn(function()
				local fn = Remotes.GetFunction(Remotes.Functions.MoveStructure)
				local ok, res = pcall(function()
					return fn:InvokeServer(uid, lx, ly, lz, rot)
				end)
				if ok and res then
					if res.Success then
						BuildController.MovingUid = nil
						BuildController.SelectedItemId = nil
						destroyGhost()
						BuildController.StateChanged:Fire()
					else
						ClientState.ToastReceived:Fire({ Title = "Cannot Move", Message = res.Message, Kind = "error" })
					end
				end
				_busy = false
			end)
		end
	elseif BuildController.Mode == "Delete" then
		if not _hoveredUid then
			return
		end
		_busy = true
		local uid = _hoveredUid
		task.spawn(function()
			local fn = Remotes.GetFunction(Remotes.Functions.DeleteStructure)
			local ok, res = pcall(function()
				return fn:InvokeServer(uid)
			end)
			if ok and res then
				ClientState.ToastReceived:Fire({
					Title = if res.Success then "Structure Removed" else "Delete Failed",
					Message = res.Message,
					Kind = if res.Success then "info" else "error",
				})
				clearHighlight()
			end
			_busy = false
		end)
	end
end

function BuildController.Init()
	-- Live ghost preview & hover highlight update
	RunService.RenderStepped:Connect(function()
		if BuildController.Mode == "None" then
			return
		end

		local ray = getRayFromPointer()
		if not ray then
			return
		end

		if (BuildController.Mode == "Place" or (BuildController.Mode == "Move" and BuildController.MovingUid)) and _ghostPart and BuildController.SelectedItemId then
			local def = BuildCatalog.Get(BuildController.SelectedItemId)
			local origin = getPlotOrigin()
			if not def or not origin then
				return
			end

			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			local excludeList: { Instance } = { _ghostPart }
			if localPlayer.Character then
				table.insert(excludeList, localPlayer.Character)
			end
			params.FilterDescendantsInstances = excludeList

			local hit = Workspace:Raycast(ray.Origin, ray.Direction * 400, params)
			local worldHit = if hit then hit.Position else nil
			if not worldHit then
				-- Intersect horizontal plane Y = origin.Y
				if math.abs(ray.Direction.Y) > 0.001 then
					local t = (origin.Y - ray.Origin.Y) / ray.Direction.Y
					if t > 0 then
						worldHit = ray.Origin + ray.Direction * t
					end
				end
			end

			if worldHit then
				local step = if BuildController.UseGridSnap then GameConfig.Plots.GridSnapStuds else GameConfig.Plots.FineSnapStuds
				local rel = worldHit - origin
				local lx = GridMath.Snap(rel.X, step)
				local ly = math.max(0, GridMath.Snap(rel.Y, 0.5))
				local lz = GridMath.Snap(rel.Z, step)
				local rot = BuildController.RotationY

				_lastLocalX, _lastLocalY, _lastLocalZ = lx, ly, lz
				_lastValid = GridMath.IsInsidePlotBounds(
					lx,
					ly,
					lz,
					def.SizeX,
					def.SizeY,
					def.SizeZ,
					rot,
					GameConfig.Plots.SizeX,
					GameConfig.Plots.SizeZ,
					GameConfig.Plots.MaxBuildHeight
				)

				local worldCenter = origin + Vector3.new(lx, ly + def.SizeY / 2, lz)
				_ghostPart.CFrame = CFrame.new(worldCenter) * CFrame.Angles(0, math.rad(rot), 0)
				_ghostPart.Color = if _lastValid then Color3.fromRGB(16, 185, 129) else Color3.fromRGB(239, 68, 68)
			end
		elseif BuildController.Mode == "Delete" or (BuildController.Mode == "Move" and not BuildController.MovingUid) then
			local hit = Workspace:Raycast(ray.Origin, ray.Direction * 300)
			if hit then
				local model, uid = findOwnedStructureFromInstance(hit.Instance)
				if model and uid then
					if _hoveredUid ~= uid then
						clearHighlight()
						_hoveredUid = uid
						local hl = Instance.new("Highlight")
						hl.Adornee = model
						hl.FillColor = if BuildController.Mode == "Delete"
							then Color3.fromRGB(239, 68, 68)
							else Color3.fromRGB(56, 189, 248)
						hl.FillTransparency = 0.55
						hl.OutlineColor = Color3.fromRGB(248, 250, 252)
						hl.Parent = model
						_highlight = hl
					end
					return
				end
			end
			clearHighlight()
		end
	end)

	-- Keyboard & pointer input bindings
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then
			return
		end
		if BuildController.Mode == "None" then
			return
		end

		if input.KeyCode == Enum.KeyCode.R then
			BuildController.Rotate()
		elseif input.KeyCode == Enum.KeyCode.G then
			BuildController.ToggleSnap()
		elseif input.KeyCode == Enum.KeyCode.Z and UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
			BuildController.Undo()
		elseif input.KeyCode == Enum.KeyCode.Y and UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
			BuildController.Redo()
		elseif input.KeyCode == Enum.KeyCode.Escape then
			BuildController.ExitBuildMode()
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			BuildController.ConfirmAction()
		end
	end)
end

return BuildController
