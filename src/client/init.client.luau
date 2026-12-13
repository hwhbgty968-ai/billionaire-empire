--!strict
--[[
	init.client.luau
	Client bootstrap for BILLIONAIRE EMPIRE.
]]

local ClientState = require(script.State.ClientState)
local BuildController = require(script.Controllers.BuildController)
local UIManager = require(script.UI.UIManager)

ClientState.Init()
BuildController.Init()
UIManager.Init()
