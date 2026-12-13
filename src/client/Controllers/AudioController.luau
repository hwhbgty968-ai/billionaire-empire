--!strict
--[[
	AudioController.luau
	Client-side UI & feedback sound manager with mute toggle (M key).
	Uses lightweight Sound instances parented to SoundService.
]]

local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local ClientState = require(script.Parent.Parent.State.ClientState)

local AudioController = {}

AudioController.Muted = false

local SOUND_IDS = {
	click = "rbxassetid://6895079853",
	success = "rbxassetid://4612375233",
	warning = "rbxassetid://4612373815",
	error = "rbxassetid://4612373815",
}

local _sounds: { [string]: Sound } = {}

function AudioController.Play(kind: string)
	if AudioController.Muted then
		return
	end
	local s = _sounds[kind]
	if s then
		s:Play()
	end
end

function AudioController.ToggleMute(): boolean
	AudioController.Muted = not AudioController.Muted
	return AudioController.Muted
end

function AudioController.Init()
	local folder = Instance.new("Folder")
	folder.Name = "BillionaireEmpireAudio"
	folder.Parent = SoundService

	for kind, assetId in pairs(SOUND_IDS) do
		local s = Instance.new("Sound")
		s.Name = kind
		s.SoundId = assetId
		s.Volume = if kind == "click" then 0.25 else 0.4
		s.Parent = folder
		_sounds[kind] = s
	end

	-- Automatically play audio feedback on server toasts
	ClientState.ToastReceived:Connect(function(payload: { Title: string, Message: string, Kind: string })
		if payload.Kind == "success" then
			AudioController.Play("success")
		elseif payload.Kind == "error" then
			AudioController.Play("error")
		else
			AudioController.Play("click")
		end
	end)

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then
			return
		end
		if input.KeyCode == Enum.KeyCode.M then
			local muted = AudioController.ToggleMute()
			ClientState.ToastReceived:Fire({
				Title = "Audio",
				Message = if muted then "Sound effects muted (Press M to unmute)." else "Sound effects unmuted.",
				Kind = "info",
			})
		end
	end)
end

return AudioController
