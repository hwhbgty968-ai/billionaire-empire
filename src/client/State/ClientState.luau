--!strict
--[[
	ClientState.luau
	Client-side reactive cache of the server-authoritative EconomySnapshot.
	Never mutates currency locally; always awaits server StateUpdated pushes.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Network.Remotes)
local Signal = require(ReplicatedStorage.Shared.Utils.Signal)
local DataTypes = require(ReplicatedStorage.Shared.Types.DataTypes)

type EconomySnapshot = DataTypes.EconomySnapshot

local ClientState = {}

ClientState.State = nil :: EconomySnapshot?
ClientState.Changed = Signal.new()
ClientState.ToastReceived = Signal.new()

function ClientState.Init()
	local stateEvent = Remotes.GetEvent(Remotes.Events.StateUpdated)
	stateEvent.OnClientEvent:Connect(function(snapshot: EconomySnapshot)
		ClientState.State = snapshot
		ClientState.Changed:Fire(snapshot)
	end)

	local toastEvent = Remotes.GetEvent(Remotes.Events.ToastNotification)
	toastEvent.OnClientEvent:Connect(function(payload: { Title: string, Message: string, Kind: string })
		ClientState.ToastReceived:Fire(payload)
	end)

	-- Fetch initial snapshot immediately
	local getInitial = Remotes.GetFunction(Remotes.Functions.GetInitialState)
	local ok, initial = pcall(function()
		return getInitial:InvokeServer()
	end)
	if ok and initial then
		ClientState.State = initial
		ClientState.Changed:Fire(initial)
	end
end

function ClientState.Get(): EconomySnapshot?
	return ClientState.State
end

return ClientState
