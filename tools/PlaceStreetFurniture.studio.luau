--!strict
--[[
	tools/PlaceStreetFurniture.studio.luau
	Prompt 4 of 10 — Studio-Only Deterministic Street Furniture Placement Tool.

	HOW TO RUN IN ROBLOX STUDIO (Edit Mode, zero runtime cost for players):
	1. Open the AVERON place in Roblox Studio (do NOT press Play).
	2. Open View -> Command Bar.
	3. Run:
	     require(game.ServerScriptService.Server.Builders.DistrictPlazaAndRoadsBuilder).RebuildStreetFurnitureInStudio()
	   OR paste this script into the Command Bar.

	It deterministically clears Workspace.BillionaireWorld.AveronStreetFurniture
	and re-places every bollard, glowing bench, slatted litter bin, bus shelter,
	info kiosk, bike rack, hydrant, and road sign from StreetFurnitureConfig.
]]

local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

if not RunService:IsStudio() or RunService:IsRunning() then
	warn("[PlaceStreetFurniture] Editor-only tool: run in Roblox Studio Edit mode (not during Play).")
	return
end

local serverFolder = ServerScriptService:FindFirstChild("Server")
if not serverFolder then
	warn("[PlaceStreetFurniture] ServerScriptService.Server not found. Connect Rojo first.")
	return
end

local builders = serverFolder:FindFirstChild("Builders")
local builderModule = builders and builders:FindFirstChild("DistrictPlazaAndRoadsBuilder")
if not builderModule or not builderModule:IsA("ModuleScript") then
	warn("[PlaceStreetFurniture] DistrictPlazaAndRoadsBuilder ModuleScript not found.")
	return
end

local DistrictPlazaAndRoadsBuilder = require(builderModule) :: any
local world = Workspace:FindFirstChild("BillionaireWorld")
if not world then
	world = Instance.new("Folder")
	world.Name = "BillionaireWorld"
	world.Parent = Workspace
end

local count = DistrictPlazaAndRoadsBuilder.RebuildStreetFurnitureInStudio(world)
print(string.format("[PlaceStreetFurniture] Deterministically placed %d street furniture assemblies in Studio Edit mode.", count))
