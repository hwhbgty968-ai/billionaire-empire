--!strict
--[[
	init.client.luau
	Client bootstrap for BILLIONAIRE EMPIRE.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
ReplicatedStorage:WaitForChild("Shared", 30)

local ClientState = require(script.State.ClientState)
local AudioController = require(script.Controllers.AudioController)
local BuildController = require(script.Controllers.BuildController)
local ReferenceCameraRig = require(script.Controllers.ReferenceCameraRig)
local UIManager = require(script.UI.UIManager)

ClientState.Init()
AudioController.Init()
BuildController.Init()
UIManager.Init()
ReferenceCameraRig.Init()
